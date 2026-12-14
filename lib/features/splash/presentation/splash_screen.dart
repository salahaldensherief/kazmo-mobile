import 'dart:async';
import 'dart:developer' as dev;
import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/router/router_keys.dart';
import 'package:playspot/art_core/widgets/logo/logo_widget.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_motion_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/core/di.dart';
import 'package:playspot/features/app_status/domain/entities/app_status_type.dart';
import 'package:playspot/features/app_status/presentation/cubit/app_status_cubit.dart';
import 'package:playspot/features/app_status/presentation/widgets/soft_update_dialog.dart';
import 'package:playspot/features/auth/domain/repositories/auth_repository.dart';

import '../../../core/cache/caching_key.dart';
import '../../../core/cache/preference_manager.dart';
import '../../../core/services/location_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnim;
  late Animation<double> _scaleAnim;

  @override
  void initState() {
    super.initState();

    _safeRemoveNativeSplash();

    _controller = AnimationController(
      vsync: this,
      duration: AppMotionTokens.emphasized,
    );

    _fadeAnim = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeIn));

    _scaleAnim = Tween<double>(
      begin: 0.9,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutBack));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.forward();
    });

    _handleInitialization();
  }

  Future<void> _handleInitialization() async {
    unawaited(_fetchUserLocation());
    final minDisplayFuture = Future.delayed(const Duration(milliseconds: 300));

    final appStatusCubit = sl<AppStatusCubit>();
    final statusTypeFuture = appStatusCubit.checkAndListen();

    final results = await Future.wait([minDisplayFuture, statusTypeFuture]);
    final statusType = results[1] as AppStatusType;

    if (!mounted) return;

    if (statusType == AppStatusType.maintenance) {
      context.goNamed(
        RouterKeys.maintenance,
        extra: appStatusCubit.state.statusEntity,
      );
      return;
    }

    if (statusType == AppStatusType.forceUpdate) {
      context.goNamed(
        RouterKeys.forceUpdate,
        extra: {
          'entity': appStatusCubit.state.statusEntity,
          'version': appStatusCubit.state.currentAppVersion,
        },
      );
      return;
    }

    if (statusType == AppStatusType.softUpdate) {
      await SoftUpdateDialog.show(
        context,
        statusEntity: appStatusCubit.state.statusEntity,
        onDismiss: () => appStatusCubit.dismissSoftUpdate(),
      );
    }

    if (!mounted) return;

    final authRepo = sl<AuthRepository>();
    final user = authRepo.getCurrentUser();
    final pref = sl<PreferenceManager>();

    if (user != null) {
      context.goNamed(RouterKeys.home);
    } else if (pref.isFirstTime()) {
      context.goNamed(RouterKeys.onboarding);
    } else {
      context.goNamed(RouterKeys.signIn);
    }
  }

  Future<void> _fetchUserLocation() async {
    try {
      final locationService = sl<LocationService>();
      final permission = await locationService.checkPermission();
      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        final position = await locationService.getCurrentLocation();
        if (position != null) {
          final pref = sl<PreferenceManager>();
          await pref.saveCoordinates(position.latitude, position.longitude);

          final address = await locationService.getAddressFromLatLng(
            position.latitude,
            position.longitude,
          );
          if (address != null) {
            await pref.saveValue(CachingKey.currentAddress, address);
          }
        }
      }
    } on Object catch (e) {
      dev.log("SPLASH_LOCATION_FETCH_ERROR: $e");
    }
  }

  void _safeRemoveNativeSplash() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final size = View.of(context).physicalSize;
      if (size.width > 0 && size.height > 0) {
        FlutterNativeSplash.remove();
      } else {
        Future.delayed(const Duration(milliseconds: 100), () {
          if (mounted) {
            FlutterNativeSplash.remove();
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Directionality(
      textDirection: ui.TextDirection.ltr,
      child: Scaffold(
        backgroundColor: tokens.canvas,
        body: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.16),
                    radius: 0.7,
                    colors: [
                      tokens.accent.withValues(alpha: isDark ? 0.18 : 0.10),
                      tokens.accent.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
            SafeArea(
              child: Column(
                children: [
                  const Spacer(),
                  AnimatedBuilder(
                    animation: _controller,
                    builder: (context, _) {
                      final reduceMotion = MediaQuery.disableAnimationsOf(
                        context,
                      );
                      final progress = reduceMotion ? 1.0 : _controller.value;
                      return FadeTransition(
                        opacity: reduceMotion
                            ? const AlwaysStoppedAnimation(1.0)
                            : _fadeAnim,
                        child: ScaleTransition(
                          scale: reduceMotion
                              ? const AlwaysStoppedAnimation(1.0)
                              : _scaleAnim,
                          child: Column(
                            children: [
                              LogoWidget(
                                size: KazmoLogoSize.large,
                                showWordmark: false,
                                revealProgress: progress,
                              ),
                              const SizedBox(height: AppSpacingTokens.s16),
                              AppText(
                                text: 'KAZMO',
                                fontFamily: AppTypographyTokens.uiFontFamily,
                                fontSize: 32,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.9,
                                height: 1.05,
                                color: tokens.ink,
                              ),
                              const SizedBox(height: AppSpacingTokens.s8),
                              AppText(
                                text: AppStrings.splashTagline.tr(),
                                variant: AppTextVariant.overline,
                                letterSpacing: 3.1,
                                color: tokens.ink2,
                                textAlign: TextAlign.center,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacingTokens.s32),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      _SplashDot(opacity: 0.35),
                      SizedBox(width: AppSpacingTokens.s8),
                      _SplashDot(opacity: 0.65),
                      SizedBox(width: AppSpacingTokens.s8),
                      _SplashDot(opacity: 1),
                    ],
                  ),
                  const Spacer(),
                  Padding(
                    padding: const EdgeInsets.only(
                      bottom: 34,
                      left: AppSpacingTokens.s24,
                      right: AppSpacingTokens.s24,
                    ),
                    child: AppText(
                      text:
                          '${AppStrings.version.tr()} ${const String.fromEnvironment('APP_VERSION', defaultValue: '1.0.0')}',
                      variant: AppTextVariant.caption,
                      color: tokens.inkMuted,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SplashDot extends StatelessWidget {
  final double opacity;

  const _SplashDot({required this.opacity});

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: opacity,
      child: Container(
        width: 6,
        height: 6,
        decoration: BoxDecoration(
          color: AppColorTokens.of(context).accent,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
    );
  }
}
