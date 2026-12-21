import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playspot/art_core/router/app_router.dart';
import 'package:playspot/art_core/router/router_keys.dart';
import 'package:playspot/art_core/theme/app_theme.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/navigation/kazmo_app_bar.dart';
import 'package:playspot/features/auth/data/models/user_model.dart';
import 'package:playspot/features/auth/domain/repositories/auth_repository.dart';
import 'package:playspot/features/checkout/presentation/widgets/booking_confirmed_dialog.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  final sl = GetIt.instance;

  setUp(() async {
    await sl.reset();
  });

  tearDown(() async {
    await sl.reset();
  });

  testWidgets(
    'authenticated complete user is redirected away from guest auth routes to home',
    (tester) async {
      final authRepo = _MockAuthRepository();
      when(() => authRepo.getCurrentUser()).thenReturn(
        const UserModel(
          id: 'user-1',
          email: 'player@example.com',
          phone: '01012345678',
        ),
      );
      sl.registerSingleton<AuthRepository>(authRepo);

      final authStream = StreamController<AuthState>.broadcast();
      final appRouter = AppRouter(authStateStream: authStream.stream);

      for (final guestPath in [
        RouterKeys.signIn,
        RouterKeys.signUp,
        RouterKeys.onboarding,
      ]) {
        final testRouter = GoRouter(
          initialLocation: guestPath,
          redirect: appRouter.evaluateRedirect,
          routes: [
            GoRoute(
              path: RouterKeys.signIn,
              name: RouterKeys.signIn,
              builder: (_, _) => const Scaffold(body: Text('SIGN_IN')),
            ),
            GoRoute(
              path: RouterKeys.signUp,
              name: RouterKeys.signUp,
              builder: (_, _) => const Scaffold(body: Text('SIGN_UP')),
            ),
            GoRoute(
              path: RouterKeys.onboarding,
              name: RouterKeys.onboarding,
              builder: (_, _) => const Scaffold(body: Text('ONBOARDING')),
            ),
            GoRoute(
              path: RouterKeys.home,
              name: RouterKeys.home,
              builder: (_, _) => const Scaffold(body: Text('HOME_SCREEN')),
            ),
          ],
        );

        await tester.pumpWidget(MaterialApp.router(routerConfig: testRouter));
        await tester.pumpAndSettle();

        expect(find.text('HOME_SCREEN'), findsOneWidget);
      }

      appRouter.dispose();
      await authStream.close();
    },
  );

  testWidgets(
    'KazmoAppBar default back honors PopScope and falls back to home on deep link',
    (tester) async {
      var intercepted = false;

      final deepLinkRouter = GoRouter(
        initialLocation: RouterKeys.tournaments,
        routes: [
          GoRoute(
            path: RouterKeys.home,
            name: RouterKeys.home,
            builder: (_, state) =>
                Scaffold(body: Text('HOME_TAB_${state.extra}')),
          ),
          GoRoute(
            path: RouterKeys.tournaments,
            name: RouterKeys.tournaments,
            builder: (_, _) => const Scaffold(
              body: Column(children: [KazmoAppBar(title: 'Tournaments')]),
            ),
          ),
          GoRoute(
            path: RouterKeys.checkout,
            name: RouterKeys.checkout,
            builder: (_, _) => PopScope(
              canPop: false,
              onPopInvokedWithResult: (didPop, _) {
                if (!didPop) intercepted = true;
              },
              child: const Scaffold(
                body: Column(children: [KazmoAppBar(title: 'Checkout')]),
              ),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp.router(
          theme: AppTheme.lightTheme,
          routerConfig: deepLinkRouter,
        ),
      );
      await tester.pumpAndSettle();

      // Deep-linked screen with empty stack: tapping back falls back to Home.
      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(find.text('HOME_TAB_0'), findsOneWidget);

      // Push a PopScope-guarded screen and tap KazmoAppBar back: guard runs.
      unawaited(deepLinkRouter.pushNamed(RouterKeys.checkout));
      await tester.pumpAndSettle();
      expect(find.text('Checkout'), findsOneWidget);

      await tester.tap(find.byIcon(Icons.arrow_back_rounded));
      await tester.pumpAndSettle();
      expect(intercepted, isTrue);
      expect(find.text('Checkout'), findsOneWidget);
    },
  );

  testWidgets(
    'BookingConfirmedDialog invokes onClose when closing so checkout stack can exit cleanly',
    (tester) async {
      var closed = false;
      var viewedBookings = false;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    BookingConfirmedDialog.showPending(
                      context: context,
                      uploadFailed: false,
                      description: 'Pending review',
                      slotLabel: 'Today · 8:00 PM',
                      onViewBookings: () => viewedBookings = true,
                      onClose: () => closed = true,
                    );
                  },
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(BookingConfirmedDialog), findsOneWidget);

      // Tap the secondary Close button (second AppButton inside the dialog).
      final buttons = find.descendant(
        of: find.byType(BookingConfirmedDialog),
        matching: find.byType(AppButton),
      );
      await tester.tap(buttons.last);
      await tester.pumpAndSettle();

      expect(closed, isTrue);
      expect(viewedBookings, isFalse);
      expect(find.byType(BookingConfirmedDialog), findsNothing);
    },
  );

  test(
    'AppTheme uses directional Cupertino page transitions on Android and iOS',
    () {
      for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        expect(
          theme.pageTransitionsTheme.builders[TargetPlatform.android],
          isA<CupertinoPageTransitionsBuilder>(),
        );
        expect(
          theme.pageTransitionsTheme.builders[TargetPlatform.iOS],
          isA<CupertinoPageTransitionsBuilder>(),
        );
      }
    },
  );
}
