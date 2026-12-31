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
import 'package:kazmo/art_core/assets_manager.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/presentation/locale_cubit.dart';
import 'package:kazmo/art_core/theme/app_theme.dart';
import 'package:kazmo/features/onboarding/presentation/onboarding_screen.dart';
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
    for (final size in const [
      Size(360, 740),
      Size(390, 844),
      Size(1440, 900),
      Size(320, 568),
    ])
      for (final ar in [true, false])
        for (final dark in [true, false])
          (
            name:
                'onboarding-${size.width.toInt()}-${ar ? 'ar' : 'en'}-${dark ? 'dark' : 'light'}',
            size: size,
            isArabic: ar,
            dark: dark,
            scale: size.width == 320 ? 1.6 : 1.0,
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
        await precacheImage(const AssetImage(AssetsManager.onboarding2), ctx);
        await precacheImage(const AssetImage(AssetsManager.onboarding3), ctx);
      });
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final outDir = Platform.environment['KAZMO_VISUAL_DIR'];
      Future<void> snap(int step) async {
        if (outDir == null || outDir.isEmpty) return;
        final boundary = captureKey.currentContext?.findRenderObject();
        if (boundary is! RenderRepaintBoundary) {
          throw StateError('Missing capture boundary');
        }
        await tester.runAsync(() async {
          await Directory(outDir).create(recursive: true);
          final image = await boundary.toImage();
          try {
            final bytes = await image.toByteData(
              format: ui.ImageByteFormat.png,
            );
            if (bytes == null) throw StateError('Missing pixels');
            await File(
              '$outDir/${c.name}-$step.png',
            ).writeAsBytes(bytes.buffer.asUint8List());
          } finally {
            image.dispose();
          }
        });
      }

      final titles = [
        AppStrings.onboardingTitle1,
        AppStrings.onboardingTitle2,
        AppStrings.tournamentsAndEvents,
      ];
      for (var i = 0; i < titles.length; i++) {
        if (i > 0) {
          await tester.tap(find.byKey(const ValueKey('onboarding-next')));
          await tester.pumpAndSettle();
        }
        expect(tester.takeException(), isNull);
        expect(find.text(titles[i].tr()), findsOneWidget);
        expect(
          tester.getCenter(find.byKey(const ValueKey('onboarding-skip'))).dy,
          lessThan(72),
        );
        await snap(i + 1);
      }
      await tester.tap(find.byKey(const ValueKey('onboarding-back')));
      await tester.pumpAndSettle();
      expect(find.text(titles[1].tr()), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
