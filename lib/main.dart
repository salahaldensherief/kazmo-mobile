import 'dart:async';
import 'package:google_fonts/google_fonts.dart';
import 'core/config/local_acceptance.dart';
import 'core/constants/app_config.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:kazmo/art_core/helper/screens_size_handler.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_theme.dart';
import 'package:kazmo/art_core/widgets/layout/phone_top_inset.dart';
import 'package:kazmo/art_core/theme/play_spot_theme.dart';

import 'package:flutter/foundation.dart';
import 'package:kazmo/art_core/utils/app_logger.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:kazmo/firebase_options.dart';

import 'art_core/router/app_router.dart';
import 'art_core/router/router_keys.dart';
import 'package:kazmo/core/services/play_spot_secure_storage.dart';
import 'package:kazmo/core/services/secure_supabase_auth_options.dart';
import 'package:kazmo/features/auth/domain/repositories/auth_repository.dart';
import 'core/di.dart';
import 'core/services/network_connectivity_service.dart';
import 'art_core/widgets/notifications/network_status_banner.dart';
import 'core/notifications/firebase_background_handler.dart';
import 'core/notifications/local_notification_service.dart';
import 'core/notifications/push_notification_service.dart';
import 'core/utils/app_bloc_observer.dart';

import 'package:kazmo/features/profile/domain/repositories/profile_repository.dart';
import 'package:kazmo/art_core/theme/theme_mode_controller.dart';

import 'core/services/play_spot_live_activity_service.dart';
import 'core/services/deep_link_service.dart';
import 'core/datasources/local/app_cache_local_data_source.dart';

void main() async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  if (!kIsWeb) {
    FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  }
  validateLocalAcceptanceTarget(
    enabled: localAcceptance,
    url: AppConfig.supabaseUrl,
  );
  validateLocalAcceptancePublicKey(
    enabled: localAcceptance,
    key: AppConfig.supabaseAnonKey,
  );
  if (localAcceptance) GoogleFonts.config.allowRuntimeFetching = false;

  SystemChrome.setSystemUIOverlayStyle(
    SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      statusBarBrightness: Brightness.dark,
      systemNavigationBarColor: PlaySpotColors.dark.canvas,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  Bloc.observer = AppBlocObserver();

  FlutterError.onError = (details) {
    // Console-only in debug; Crashlytics fatal report below avoids double-reporting.
    if (kDebugMode) {
      FlutterError.presentError(details);
      AppLogger.debug('FLUTTER ERROR: ${details.exception}');
    }
    if (!kIsWeb && !localAcceptance) {
      FirebaseCrashlytics.instance.recordFlutterFatalError(details);
    }
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    if (kDebugMode) {
      debugPrint('[APP-ERROR] unhandled ${error.runtimeType}');
      debugPrintStack(stackTrace: stack);
      AppLogger.debug('PLATFORM ERROR: $error');
    }
    if (!kIsWeb && !localAcceptance) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    }
    return true;
  };

  await Future.wait([
    if (!localAcceptance)
      Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform),
    EasyLocalization.ensureInitialized(),
    init(),
    _safeInitSupabase(),
  ]);

  // Explicitly enable Crashlytics collection for production error tracking
  if (!kIsWeb && !localAcceptance) {
    await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(true);
  }

  NetworkConnectivityService().initialize();

  if (!kIsWeb && !localAcceptance) {
    FirebaseMessaging.onBackgroundMessage(handleFirebaseBackgroundMessage);
  }

  runApp(
    EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('ar')],
      path: 'assets/lang',
      fallbackLocale: const Locale('en'),
      child: const MyApp(),
    ),
  );

  _initLightweightStartupServices();
}

Future<void> _safeInitSupabase() async {
  try {
    await initSupabase();
  } on Object catch (e, stack) {
    AppLogger.warning(
      'SUPABASE INIT ERROR (clearing corrupted session and continuing signed out): $e',
    );
    AppLogger.error('SUPABASE INIT STACK', e, stack);
    // Wipe the entire secure storage store so a corrupted KeyStore entry
    // (e.g. BadPaddingException on Android) cannot cause removePersistedSession
    // / storage.delete to fail again and leave the app without a Supabase client.
    try {
      await PlaySpotSecureStorage.instance.deleteAll();
    } on Object catch (_) {}
    try {
      final options = SecureSupabaseAuthOptions.forUrl(AppConfig.supabaseUrl);
      await options.localStorage?.removePersistedSession();
    } on Object catch (_) {}
    try {
      await sl<AuthRepository>().signOut();
    } on Object catch (_) {}
    try {
      await initSupabase();
    } on Object catch (retryErr, retryStack) {
      AppLogger.error('SUPABASE INIT RETRY ERROR', retryErr, retryStack);
    }
  }
}

bool _postSplashServicesStarted = false;

/// Pure-Dart listeners that must be attached immediately at launch without
/// firing heavy native plugin channels during the splash reveal animation.
void _initLightweightStartupServices() {
  if (localAcceptance) return;
  try {
    sl<DeepLinkService>().handleInitialPlatformRoute();
    sl<DeepLinkService>().attachToRouteInformationProvider(
      _appRouter.router.routeInformationProvider,
    );
  } on Object catch (e, st) {
    AppLogger.error('DEEP LINK LISTENER INIT EXCEPTION', e, st);
  }
}

/// Heavy native/plugin startup work deferred until the splash reveal finishes
/// so cold-launch frame stalls do not skip the Flutter splash animation.
void _initPostSplashServices() {
  if (localAcceptance || _postSplashServicesStarted) return;
  _postSplashServicesStarted = true;
  try {
    LocalNotificationService.instance
        .initialize()
        .then((_) {
          PushNotificationService.instance.initialize(
            localNotifications: LocalNotificationService.instance,
            profileRepository: sl<ProfileRepository>(),
          );
          LocalNotificationService.instance.handlePendingInitialNotification();
        })
        .catchError((Object e, StackTrace st) {
          AppLogger.error('NOTIFICATION INIT ERROR', e, st);
        });
  } on Object catch (e, st) {
    AppLogger.error('POST APP NOTIFICATION INIT EXCEPTION', e, st);
  }

  try {
    unawaited(sl<AppCacheLocalDataSource>().hydratePersonalCache());
  } on Object catch (e, st) {
    AppLogger.error('PERSONAL CACHE HYDRATION EXCEPTION', e, st);
  }

  try {
    PlaySpotLiveActivityService.instance.init().catchError((
      Object e,
      StackTrace st,
    ) {
      AppLogger.error('LIVE ACTIVITY INIT ERROR', e, st);
    });
  } on Object catch (e, st) {
    AppLogger.error('LIVE ACTIVITY INIT EXCEPTION', e, st);
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

final _appRouter = AppRouter(onSplashComplete: _initPostSplashServices);

final _arTheme = AppTheme.buildDark(fontFamily: 'Tajawal');

final _enTheme = AppTheme.buildDark();

final _arLightTheme = AppTheme.buildLight(fontFamily: 'Tajawal');

final _enLightTheme = AppTheme.buildLight();

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    ThemeModeController.instance.load();
    // If router redirect bypassed SplashScreen (e.g. banned user), ensure the
    // preserved native splash is still dismissed and deferred services start.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final path =
          _appRouter.router.routerDelegate.currentConfiguration.uri.path;
      if (path != RouterKeys.splash) {
        if (!kIsWeb) {
          FlutterNativeSplash.remove();
        }
        _initPostSplashServices();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: DeviceTypeHelper.getSize(context),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return AnimatedBuilder(
          animation: ThemeModeController.instance,
          builder: (context, _) {
            final mode = ThemeModeController.instance.mode;
            final platformBrightness = MediaQuery.platformBrightnessOf(context);
            final isDark =
                mode == ThemeMode.dark ||
                (mode == ThemeMode.system &&
                    platformBrightness == Brightness.dark);
            final overlayStyle = isDark
                ? SystemUiOverlayStyle(
                    statusBarColor: Colors.transparent,
                    statusBarIconBrightness: Brightness.light,
                    statusBarBrightness: Brightness.dark,
                    systemNavigationBarColor: AppColorTokens.dark.canvas,
                    systemNavigationBarIconBrightness: Brightness.light,
                  )
                : SystemUiOverlayStyle(
                    statusBarColor: Colors.transparent,
                    statusBarIconBrightness: Brightness.dark,
                    statusBarBrightness: Brightness.light,
                    systemNavigationBarColor: AppColorTokens.light.canvas,
                    systemNavigationBarIconBrightness: Brightness.dark,
                  );

            return AnnotatedRegion<SystemUiOverlayStyle>(
              value: overlayStyle,
              child: MaterialApp.router(
                debugShowCheckedModeBanner: false,
                title: 'KAZMO',
                locale: context.locale,
                supportedLocales: context.supportedLocales,
                localizationsDelegates: [
                  ...context.localizationDelegates,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                theme: context.locale.languageCode == 'ar'
                    ? _arLightTheme
                    : _enLightTheme,
                darkTheme: context.locale.languageCode == 'ar'
                    ? _arTheme
                    : _enTheme,
                themeMode: mode,
                scrollBehavior: const MaterialScrollBehavior().copyWith(
                  overscroll: false,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                ),
                routerConfig: _appRouter.router,
                builder: (context, child) {
                  return PhoneTopInset(
                    child: NetworkStatusWrapper(
                      child: child ?? const SizedBox.shrink(),
                    ),
                  );
                },
              ),
            );
          },
        );
      },
    );
  }
}
