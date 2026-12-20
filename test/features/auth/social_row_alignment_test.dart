import 'dart:io';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/art_core/theme/app_optical_tokens.dart';
import 'package:playspot/art_core/theme/app_theme.dart';
import 'package:playspot/art_core/widgets/svg_icon/svg_icon_widget.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/features/auth/presentation/widgets/auth_social_row.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/local_translations_loader.dart';

Future<void> _loadTajawal() async {
  final loader = FontLoader('Tajawal');
  for (final file in [
    'assets/fonts/Tajawal/Tajawal-Regular.ttf',
    'assets/fonts/Tajawal/Tajawal-Medium.ttf',
    'assets/fonts/Tajawal/Tajawal-Bold.ttf',
  ]) {
    final f = File(file);
    if (f.existsSync()) {
      final bytes = await f.readAsBytes();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
  }
  await loader.load();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    await _loadTajawal();
  });

  double capCentreY(WidgetTester tester, Finder finder, double fontSize) {
    final top = tester.getTopLeft(finder).dy;
    final render = tester.renderObject<RenderParagraph>(finder);
    final baseline =
        top + render.computeDistanceToActualBaseline(TextBaseline.alphabetic);
    return baseline - AppOpticalTokens.capHeightRatio / 2 * fontSize;
  }

  for (final locale in [const Locale('en'), const Locale('ar')]) {
    testWidgets(
      'AuthSocialRow aligns icon centres to label cap centres (${locale.languageCode})',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          EasyLocalization(
            supportedLocales: const [Locale('en'), Locale('ar')],
            path: 'assets/lang',
            assetLoader: const LocalTranslationsLoader(),
            startLocale: locale,
            fallbackLocale: locale,
            saveLocale: false,
            child: Builder(
              builder: (context) => MaterialApp(
                locale: context.locale,
                supportedLocales: context.supportedLocales,
                localizationsDelegates: context.localizationDelegates,
                theme: AppTheme.lightTheme,
                home: const Scaffold(
                  body: Padding(
                    padding: EdgeInsets.all(16),
                    child: AuthSocialRow(),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        await tester.pumpAndSettle();

        expect(find.byType(AuthSocialRow), findsOneWidget);

        final icons = find.byType(SvgIconWidget);
        expect(icons, findsNWidgets(2));
        final googleIcon = tester.getRect(icons.at(0));
        final facebookIcon = tester.getRect(icons.at(1));

        expect(googleIcon.center.dy, closeTo(facebookIcon.center.dy, 0.5));
        expect(googleIcon.height, closeTo(facebookIcon.height, 0.5));

        final labels = find.descendant(
          of: find.byType(AuthSocialRow),
          matching: find.byType(Text),
        );
        expect(labels, findsNWidgets(2));

        final fontSize = AppTextVariant.label.fontSize;
        final googleText = (tester.widget<Text>(labels.at(0))).data ?? '';
        final facebookText = (tester.widget<Text>(labels.at(1))).data ?? '';

        if (!AppOpticalTokens.containsArabic(googleText)) {
          expect(
            googleIcon.center.dy,
            closeTo(capCentreY(tester, labels.at(0), fontSize), 0.5),
          );
        }
        if (!AppOpticalTokens.containsArabic(facebookText)) {
          expect(
            facebookIcon.center.dy,
            closeTo(capCentreY(tester, labels.at(1), fontSize), 0.5),
          );
        }
      },
    );
  }
}
