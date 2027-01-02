import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/theme/app_theme.dart';
import 'package:kazmo/art_core/widgets/logo/impact_painter.dart';
import 'package:kazmo/core/cache/preference_manager.dart';
import 'package:kazmo/core/di.dart';
import 'package:kazmo/core/services/location_service.dart';
import 'package:kazmo/features/app_status/domain/entities/app_status_type.dart';
import 'package:kazmo/features/app_status/presentation/cubit/app_status_cubit.dart';
import 'package:kazmo/features/app_status/presentation/cubit/app_status_state.dart';
import 'package:kazmo/features/auth/domain/repositories/auth_repository.dart';
import 'package:kazmo/features/splash/presentation/splash_screen.dart';
import 'package:mocktail/mocktail.dart';

class _MockAppStatusCubit extends Mock implements AppStatusCubit {}

class _MockAuthRepository extends Mock implements AuthRepository {}

class _MockPreferenceManager extends Mock implements PreferenceManager {}

class _MockLocationService extends Mock implements LocationService {}

void main() {
  late _MockAppStatusCubit appStatusCubit;
  late _MockAuthRepository authRepository;
  late _MockPreferenceManager preferenceManager;
  late _MockLocationService locationService;

  setUp(() async {
    await sl.reset();
    appStatusCubit = _MockAppStatusCubit();
    authRepository = _MockAuthRepository();
    preferenceManager = _MockPreferenceManager();
    locationService = _MockLocationService();

    when(() => appStatusCubit.state).thenReturn(const AppStatusState());
    when(
      () => appStatusCubit.checkAndListen(),
    ).thenAnswer((_) async => AppStatusType.normal);
    when(() => authRepository.getCurrentUser()).thenReturn(null);
    when(() => preferenceManager.isFirstTime()).thenReturn(false);
    when(
      () => locationService.checkPermission(),
    ).thenAnswer((_) async => LocationPermission.denied);

    sl.registerSingleton<AppStatusCubit>(appStatusCubit);
    sl.registerSingleton<AuthRepository>(authRepository);
    sl.registerSingleton<PreferenceManager>(preferenceManager);
    sl.registerSingleton<LocationService>(locationService);
  });

  tearDown(() async {
    await sl.reset();
  });

  GoRouter buildTestRouter({VoidCallback? onRevealComplete}) {
    return GoRouter(
      initialLocation: RouterKeys.splash,
      routes: [
        GoRoute(
          path: RouterKeys.splash,
          name: RouterKeys.splash,
          builder: (context, state) =>
              SplashScreen(onRevealComplete: onRevealComplete),
        ),
        GoRoute(
          path: RouterKeys.signIn,
          name: RouterKeys.signIn,
          builder: (context, state) =>
              const Scaffold(body: Center(child: Text('sign-in-target'))),
        ),
      ],
    );
  }

  ImpactPainter currentPainter(WidgetTester tester) {
    final finder = find.byWidgetPredicate(
      (w) => w is CustomPaint && w.painter is ImpactPainter,
    );
    return tester.widget<CustomPaint>(finder).painter as ImpactPainter;
  }

  testWidgets(
    'cold-launch splash survives a 2s frame stall and plays full reveal before post-startup work',
    (tester) async {
      var deferredStartupCalls = 0;
      final router = buildTestRouter(
        onRevealComplete: () => deferredStartupCalls++,
      );

      await tester.pumpWidget(
        MaterialApp.router(
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          routerConfig: router,
        ),
      );

      // Frame 0 + native splash settle frame.
      await tester.pump();
      await tester.pump();
      expect(currentPainter(tester).progress, 0.0);
      expect(deferredStartupCalls, 0);

      // Simulate a 2-second cold-start main-thread stall on the first ticker
      // step: clamping prevents the 1.75s reveal from jumping straight to 1.0.
      await tester.pump(const Duration(milliseconds: 16));
      await tester.pump(const Duration(seconds: 2));

      expect(find.byType(SplashScreen), findsOneWidget);
      expect(find.text('sign-in-target'), findsNothing);
      expect(deferredStartupCalls, 0);
      expect(currentPainter(tester).progress, lessThan(0.1));

      // Advance smoothly at 60fps across the remaining 1.75s duration.
      for (var i = 0; i < 120; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();

      expect(deferredStartupCalls, 1);
      expect(find.text('sign-in-target'), findsOneWidget);
      verify(() => locationService.checkPermission()).called(1);
    },
  );

  testWidgets(
    'cold-launch splash finishes immediately when reduced motion is enabled',
    (tester) async {
      var deferredStartupCalls = 0;
      final router = buildTestRouter(
        onRevealComplete: () => deferredStartupCalls++,
      );

      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: MaterialApp.router(
            theme: AppTheme.lightTheme,
            darkTheme: AppTheme.darkTheme,
            routerConfig: router,
          ),
        ),
      );

      await tester.pump();
      await tester.pump();
      await tester.pumpAndSettle();

      expect(deferredStartupCalls, 1);
      expect(find.text('sign-in-target'), findsOneWidget);
    },
  );
}
