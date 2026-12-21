import 'dart:io';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playspot/art_core/assets_manager.dart';
import 'package:playspot/art_core/presentation/locale_cubit.dart';
import 'package:playspot/art_core/theme/app_theme.dart';
import 'package:playspot/features/onboarding/presentation/onboarding_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/local_translations_loader.dart';
import '../support/optical_fixture.dart';

class _MockLocaleCubit extends MockCubit<Locale> implements LocaleCubit {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupOpticalFonts();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    final orbitron = FontLoader('Orbitron')
      ..addFont(rootBundle.load('assets/fonts/Orbitron/Orbitron-Bold.ttf'))
      ..addFont(rootBundle.load('assets/fonts/Orbitron/Orbitron-SemiBold.ttf'));
    await orbitron.load();
  });

  final cases = [
    (
      name: 'onboarding-390-ar-dark-1.0',
      size: const Size(390, 844),
      isArabic: true,
      dark: true,
      scale: 1.0,
    ),
    (
      name: 'onboarding-390-en-light-1.0',
      size: const Size(390, 844),
      isArabic: false,
      dark: false,
      scale: 1.0,
    ),
    (
      name: 'onboarding-320-ar-dark-1.6',
      size: const Size(320, 568),
      isArabic: true,
      dark: true,
      scale: 1.6,
    ),
    (
      name: 'onboarding-320-en-light-1.6',
      size: const Size(320, 568),
      isArabic: false,
      dark: false,
      scale: 1.6,
    ),
  ];

  for (final c in cases) {
    testWidgets('onboarding renders cleanly: ${c.name}', (tester) async {
      tester.view.devicePixelRatio = 2.0;
      tester.view.physicalSize = Size(c.size.width * 2, c.size.height * 2);
      addTearDown(tester.view.reset);

      final locale = Locale(c.isArabic ? 'ar' : 'en');
      final localeCubit = _MockLocaleCubit();
      when(() => localeCubit.state).thenReturn(locale);
      addTearDown(localeCubit.close);

      final captureKey = GlobalKey();
      await tester.pumpWidget(
        EasyLocalization(
          supportedLocales: const [Locale('en'), Locale('ar')],
          path: 'assets/lang',
          assetLoader: const LocalTranslationsLoader(),
          startLocale: locale,
          saveLocale: false,
          child: Builder(
            builder: (context) => MaterialApp(
              debugShowCheckedModeBanner: false,
              locale: context.locale,
              supportedLocales: context.supportedLocales,
              localizationsDelegates: context.localizationDelegates,
              theme: c.dark ? AppTheme.buildDark() : AppTheme.buildLight(),
              home: MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(c.scale)),
                child: Directionality(
                  textDirection: c.isArabic
                      ? ui.TextDirection.rtl
                      : ui.TextDirection.ltr,
                  child: BlocProvider<LocaleCubit>.value(
                    value: localeCubit,
                    child: RepaintBoundary(
                      key: captureKey,
                      child: const OnBoardingPage(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        final ctx = tester.element(find.byType(OnBoardingPage));
        await precacheImage(const AssetImage(AssetsManager.onboarding1), ctx);
      });
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final outDir = Platform.environment['KAZMO_VISUAL_DIR'];
      if (outDir != null && outDir.isNotEmpty) {
        final boundary =
            captureKey.currentContext!.findRenderObject()!
                as RenderRepaintBoundary;
        await tester.runAsync(() async {
          await Directory(outDir).create(recursive: true);
          final image = await boundary.toImage(pixelRatio: 2.0);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          await File(
            '$outDir/${c.name}.png',
          ).writeAsBytes(bytes!.buffer.asUint8List());
        });
      }
    });
  }
}
