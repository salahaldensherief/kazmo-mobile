import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playspot/art_core/theme/app_theme.dart';
import 'package:playspot/features/auth/domain/repositories/auth_repository.dart';
import 'package:playspot/features/auth/presentation/sign_in/signin_cubit.dart';
import 'package:playspot/features/auth/presentation/sign_in/widgets/signin_form.dart';
import 'package:playspot/features/auth/presentation/widgets/auth_social_row.dart';
import 'package:playspot/features/profile/domain/repositories/profile_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'local_translations_loader.dart';

class _AuthRepositoryStub extends Mock implements AuthRepository {}

class _ProfileRepositoryStub extends Mock implements ProfileRepository {}

/// Loads the real Tajawal and MaterialIcons fonts once for optical tests.
void setupOpticalFonts() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    final tajawal = FontLoader('Tajawal');
    for (final weight in ['Regular', 'Medium']) {
      tajawal.addFont(
        rootBundle.load('assets/fonts/Tajawal/Tajawal-$weight.ttf'),
      );
    }
    await tajawal.load();
    final materialIcons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await materialIcons.load();
  });
}

/// Pumps the sign-in social row and the Remember-me form at 360 x 800.
Future<void> pumpAuthSurface(
  WidgetTester tester,
  String languageCode, {
  bool rowsOnly = false,
}) async {
  tester.view.devicePixelRatio = 1;
  tester.view.physicalSize = const Size(360, 800);
  addTearDown(tester.view.reset);
  final cubit = SignInCubit(_AuthRepositoryStub(), _ProfileRepositoryStub());
  addTearDown(cubit.close);
  await tester.pumpWidget(
    EasyLocalization(
      supportedLocales: const [Locale('ar'), Locale('en')],
      startLocale: Locale(languageCode),
      saveLocale: false,
      path: 'assets/lang',
      assetLoader: const LocalTranslationsLoader(),
      child: Builder(
        builder: (context) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.buildLight(),
          locale: context.locale,
          supportedLocales: context.supportedLocales,
          localizationsDelegates: context.localizationDelegates,
          home: Scaffold(
            body: BlocProvider.value(
              value: cubit,
              child: rowsOnly
                  ? RepaintBoundary(
                      key: const Key('sign-in-rows'),
                      child: ColoredBox(
                        color: Theme.of(context).scaffoldBackgroundColor,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const AuthSocialRow(),
                            RememberMeRow(value: false, onChanged: (_) {}),
                          ],
                        ),
                      ),
                    )
                  : const Column(children: [AuthSocialRow(), SignInForm()]),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
}
