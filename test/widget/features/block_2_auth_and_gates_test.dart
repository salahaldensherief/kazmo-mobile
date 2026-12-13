import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playspot/art_core/presentation/locale_cubit.dart';
import 'package:playspot/art_core/theme/app_theme.dart';
import 'package:playspot/art_core/widgets/otp/app_otp_field.dart';
import 'package:playspot/features/app_status/presentation/screens/force_update_screen.dart';
import 'package:playspot/features/app_status/presentation/screens/maintenance_screen.dart';
import 'package:playspot/features/auth/domain/repositories/auth_repository.dart';
import 'package:playspot/features/auth/presentation/banned_account_screen.dart';
import 'package:playspot/features/auth/presentation/forgot_password/otp_verification_screen.dart';
import 'package:playspot/features/auth/presentation/sign_in/signin_cubit.dart';
import 'package:playspot/features/auth/presentation/sign_in/signin_screen.dart';
import 'package:playspot/features/auth/presentation/sign_up/complete_profile_screen.dart';
import 'package:playspot/features/auth/presentation/sign_up/signup_cubit.dart';
import 'package:playspot/features/auth/presentation/sign_up/signup_screen.dart';
import 'package:playspot/features/auth/presentation/widgets/auth_social_row.dart';
import 'package:playspot/features/onboarding/presentation/onboarding_screen.dart';
import 'package:playspot/features/profile/domain/repositories/profile_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../support/local_translations_loader.dart';

class _Auth extends Mock implements AuthRepository {}

class _Profile extends Mock implements ProfileRepository {}

class _Locale extends MockCubit<Locale> implements LocaleCubit {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  Widget app(
    Widget child, {
    bool dark = false,
    Locale? locale,
    ui.TextDirection direction = ui.TextDirection.ltr,
  }) {
    final activeLocale = locale ?? const Locale('en');
    return EasyLocalization(
      supportedLocales: const [Locale('en'), Locale('ar')],
      startLocale: activeLocale,
      saveLocale: false,
      path: 'assets/lang',
      assetLoader: const LocalTranslationsLoader(),
      child: Builder(
        builder: (context) => ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, _) => MaterialApp(
            theme: dark ? AppTheme.buildDark() : AppTheme.buildLight(),
            locale: context.locale,
            supportedLocales: context.supportedLocales,
            localizationsDelegates: context.localizationDelegates,
            home: Directionality(textDirection: direction, child: child),
          ),
        ),
      ),
    );
  }

  testWidgets('gates render in light/dark and AR/EN', (tester) async {
    for (final dark in [false, true]) {
      for (final locale in const [Locale('en'), Locale('ar')]) {
        await tester.pumpWidget(
          app(const MaintenanceScreen(), dark: dark, locale: locale),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          app(const ForceUpdateScreen(), dark: dark, locale: locale),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(
          app(
            const BannedAccountScreen(reason: 'Policy'),
            dark: dark,
            locale: locale,
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('sign-in, sign-up, OTP and complete profile build', (
    tester,
  ) async {
    final signIn = SignInCubit(_Auth(), _Profile());
    final signup = SignupCubit(_Auth(), _Profile());
    final localeCubit = _Locale();
    when(() => localeCubit.state).thenReturn(const Locale('en'));
    addTearDown(localeCubit.close);
    addTearDown(signIn.close);
    addTearDown(signup.close);

    for (final locale in const [Locale('en'), Locale('ar')]) {
      await tester.pumpWidget(
        app(
          BlocProvider<LocaleCubit>.value(
            value: localeCubit,
            child: BlocProvider<SignInCubit>.value(
              value: signIn,
              child: const SignInScreen(),
            ),
          ),
          locale: locale,
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        app(
          BlocProvider<LocaleCubit>.value(
            value: localeCubit,
            child: BlocProvider<SignupCubit>.value(
              value: signup,
              child: const SignUpScreen(),
            ),
          ),
          locale: locale,
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        app(
          BlocProvider<SignupCubit>.value(
            value: signup,
            child: const OTPVerificationScreen(),
          ),
          locale: locale,
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(
        app(
          BlocProvider<SignupCubit>.value(
            value: signup,
            child: const CompleteProfileScreen(userId: 'qa-user'),
          ),
          locale: locale,
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('onboarding builds in both directions', (tester) async {
    final locale = _Locale();
    when(() => locale.state).thenReturn(const Locale('en'));
    addTearDown(locale.close);
    for (final direction in [ui.TextDirection.ltr, ui.TextDirection.rtl]) {
      await tester.pumpWidget(
        app(
          BlocProvider<LocaleCubit>.value(
            value: locale,
            child: const OnBoardingPage(),
          ),
          direction: direction,
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('social row and OTP field expose 48 px targets', (tester) async {
    await tester.pumpWidget(
      app(
        const Scaffold(
          body: Padding(padding: EdgeInsets.all(16), child: AuthSocialRow()),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(tester.getSize(find.byType(AuthSocialRow)).height, 48);

    final controller = TextEditingController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      app(
        Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: AppOtpField(controller: controller, length: 6),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(AppOtpField)).height, 56);
  });
}
