import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/features/active_session/domain/entities/active_session.dart';
import 'package:kazmo/features/active_session/presentation/active_session_cubit.dart';
import 'package:kazmo/features/active_session/presentation/active_session_state.dart';
import 'package:kazmo/features/active_session/presentation/widgets/show_session_review.dart';
import '../support/mock_visual_session_cubit.dart';
import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/core/error/failures.dart';
import 'package:kazmo/features/active_session/presentation/widgets/lounge_review_bottom_sheet.dart';
import '../support/local_translations_loader.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });
  Future<GlobalKey<NavigatorState>> mount(
    WidgetTester tester,
    Future<Either<Failure, void>> Function(double, String?) submit,
  ) async {
    tester.view.physicalSize = const Size(390, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final nav = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('en'), Locale('ar')],
        startLocale: const Locale('en'),
        saveLocale: false,
        path: 'assets/lang',
        assetLoader: const LocalTranslationsLoader(),
        child: Builder(
          builder: (context) => ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (_, child) => MaterialApp(
              navigatorKey: nav,
              locale: context.locale,
              supportedLocales: context.supportedLocales,
              localizationsDelegates: context.localizationDelegates,
              home: Scaffold(
                body: Builder(
                  builder: (context) => TextButton(
                    onPressed: () => showModalBottomSheet<bool>(
                      context: context,
                      isScrollControlled: true,
                      isDismissible: false,
                      enableDrag: false,
                      builder: (_) => LoungeReviewBottomSheet(
                        loungeName: 'Orbit',
                        onSubmit: submit,
                      ),
                    ),
                    child: const Text('Open review'),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Open review'));
    await tester.pumpAndSettle();
    return nav;
  }

  Future<void> tapSubmit(WidgetTester tester) async {
    await tester.ensureVisible(find.byType(AppButton));
    await tester.tap(find.byType(AppButton));
    await tester.pump();
  }

  for (final lang in ['ar', 'en']) {
    testWidgets(
      'completed session review returns to bookings only after confirmation $lang',
      (tester) async {
        tester.view.physicalSize = const Size(320, 800);
        tester.view.devicePixelRatio = 1;
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(tester.view.reset);
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final cubit = MockVisualSessionCubit();
        final session = ActiveSession(
          bookingId: 'ended',
          loungeId: 'l',
          loungeName: 'KAZMO',
          roomName: 'VIP',
          deviceName: 'PS5',
          startTime: DateTime(2026, 1, 1, 10),
          endTime: DateTime(2026, 1, 1, 11),
          basePrice: 100,
          status: 'completed',
        );
        final result = Completer<Either<Failure, void>>();
        when(() => cubit.isClosed).thenReturn(false);
        when(() => cubit.state).thenReturn(
          const ActiveSessionState(status: ActiveSessionStatus.empty),
        );
        when(
          () => cubit.submitReview(
            rating: 5,
            comment: null,
            reviewSession: session,
          ),
        ).thenAnswer((_) => result.future);
        final router = GoRouter(
          initialLocation: RouterKeys.activeSession,
          routes: [
            GoRoute(
              path: RouterKeys.activeSession,
              name: RouterKeys.activeSession,
              builder: (context, _) => Scaffold(
                body: Center(
                  child: TextButton(
                    onPressed: () => showSessionReview(context, session),
                    child: const Text('Rate'),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: RouterKeys.home,
              name: RouterKeys.home,
              builder: (_, state) => Scaffold(body: Text('tab-${state.extra}')),
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          EasyLocalization(
            supportedLocales: const [Locale('en'), Locale('ar')],
            startLocale: Locale(lang),
            saveLocale: false,
            path: 'assets/lang',
            assetLoader: const LocalTranslationsLoader(),
            child: Builder(
              builder: (context) => BlocProvider<ActiveSessionCubit>.value(
                value: cubit,
                child: MaterialApp.router(
                  routerConfig: router,
                  locale: context.locale,
                  supportedLocales: context.supportedLocales,
                  localizationsDelegates: context.localizationDelegates,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Rate'));
        await tester.pumpAndSettle();
        await tapSubmit(tester);
        expect(find.byType(LoungeReviewBottomSheet), findsOneWidget);
        result.complete(const Right(null));
        await tester.pumpAndSettle();
        expect(find.text('tab-1'), findsOneWidget);
      },
    );
  }

  testWidgets('pending stays open, blocks duplicate taps and back/dismiss', (
    tester,
  ) async {
    final pending = Completer<Either<Failure, void>>();
    var calls = 0;
    final nav = await mount(tester, (_, _) {
      calls++;
      return pending.future;
    });
    await tapSubmit(tester);
    expect(
      tester.widget<AppButton>(find.byType(AppButton)).behavior.isLoading,
      isTrue,
    );
    await tester.tap(find.byType(AppButton));
    await tester.pump();
    expect(calls, 1);
    expect(find.text('Thanks for your review!'), findsNothing);
    expect(
      tester
          .widget<IconButton>(find.byKey(const ValueKey('review-close')))
          .onPressed,
      isNull,
    );
    await nav.currentState?.maybePop();
    await tester.pump();
    expect(find.byType(LoungeReviewBottomSheet), findsOneWidget);
    pending.complete(const Left(ServerFailure('reviewSubmissionFailed')));
    await tester.pumpAndSettle();
  });

  testWidgets('success dismisses only after backend result', (tester) async {
    final pending = Completer<Either<Failure, void>>();
    await mount(tester, (_, _) => pending.future);
    await tapSubmit(tester);
    expect(find.byType(LoungeReviewBottomSheet), findsOneWidget);
    pending.complete(const Right(null));
    await tester.pumpAndSettle();
    expect(find.byType(LoungeReviewBottomSheet), findsNothing);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('backend failure displays error and permits retry', (
    tester,
  ) async {
    var calls = 0;
    await mount(
      tester,
      (_, _) async => ++calls == 1
          ? const Left(ServerFailure('reviewSubmissionFailed'))
          : const Right(null),
    );
    await tapSubmit(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('review-error')), findsOneWidget);
    expect(find.byType(LoungeReviewBottomSheet), findsOneWidget);
    expect(
      tester.widget<AppButton>(find.byType(AppButton)).behavior.isLoading,
      isFalse,
    );
    await tapSubmit(tester);
    await tester.pumpAndSettle();
    expect(calls, 2);
    expect(find.byType(LoungeReviewBottomSheet), findsNothing);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('unexpected callback exception keeps retry available', (
    tester,
  ) async {
    await mount(tester, (_, _) async => throw StateError('transport failed'));
    await tapSubmit(tester);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('review-error')), findsOneWidget);
    expect(
      tester.widget<AppButton>(find.byType(AppButton)).behavior.isEnabled,
      isTrue,
    );
  });

  testWidgets(
    'late completion after forced removal does not pop the next page',
    (tester) async {
      final pending = Completer<Either<Failure, void>>();
      final nav = await mount(tester, (_, _) => pending.future);
      await tapSubmit(tester);
      final sheetContext = tester.element(find.byType(LoungeReviewBottomSheet));
      final sheetRoute = ModalRoute.of(sheetContext);
      if (sheetRoute == null) fail('Expected sheet route');
      nav.currentState?.removeRoute(sheetRoute);
      unawaited(
        nav.currentState?.push(
          MaterialPageRoute<void>(
            builder: (_) => const Scaffold(body: Text('Next page')),
          ),
        ),
      );
      await tester.pumpAndSettle();
      pending.complete(const Right(null));
      await tester.pumpAndSettle();
      expect(find.text('Next page'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('late success does not pop a route above a mounted sheet', (
    tester,
  ) async {
    final pending = Completer<Either<Failure, void>>();
    final nav = await mount(tester, (_, _) => pending.future);
    await tapSubmit(tester);
    unawaited(
      nav.currentState?.push(
        MaterialPageRoute<void>(
          builder: (_) => const Scaffold(body: Text('Next page')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    pending.complete(const Right(null));
    await tester.pumpAndSettle();
    expect(find.text('Next page'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
