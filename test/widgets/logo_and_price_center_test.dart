import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/art_core/theme/app_theme.dart';
import 'package:playspot/art_core/widgets/logo/logo_widget.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/art_core/widgets/text/price_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/local_translations_loader.dart';
import '../support/optical_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupOpticalFonts();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  testWidgets('LogoWidget static and animated(1.0) have identical gap and dy', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.buildLight(),
        home: const Scaffold(
          body: Column(
            children: [
              LogoWidget(key: ValueKey('static'), size: KazmoLogoSize.large),
              LogoWidget(
                key: ValueKey('anim'),
                size: KazmoLogoSize.large,
                wordmarkProgress: 1.0,
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final staticMark = tester.getRect(
      find.descendant(
        of: find.byKey(const ValueKey('static')),
        matching: find.byKey(const ValueKey('kazmo-logo-mark')),
      ),
    );
    final staticWord = tester.getRect(
      find.descendant(
        of: find.byKey(const ValueKey('static')),
        matching: find.text('AZMO'),
      ),
    );
    final animMark = tester.getRect(
      find.descendant(
        of: find.byKey(const ValueKey('anim')),
        matching: find.byKey(const ValueKey('kazmo-logo-mark')),
      ),
    );
    final animWord = tester.getRect(
      find.descendant(
        of: find.byKey(const ValueKey('anim')),
        matching: find.text('AZMO'),
      ),
    );

    expect(staticWord.center.dy, closeTo(staticMark.center.dy, 0.001));
    expect(animWord.center.dy, closeTo(animMark.center.dy, 0.001));
    expect(
      animWord.left - animMark.right,
      closeTo(staticWord.left - staticMark.right, 0.001),
    );
  });

  for (final scale in [1.0, 1.6, 2.0]) {
    testWidgets(
      'PriceWidget discountPair centres original, amount, and currency at scale=$scale',
      (tester) async {
        await tester.pumpWidget(
          EasyLocalization(
            supportedLocales: const [Locale('en'), Locale('ar')],
            path: 'assets/lang',
            assetLoader: const LocalTranslationsLoader(),
            startLocale: const Locale('en'),
            saveLocale: false,
            child: Builder(
              builder: (context) => MaterialApp(
                locale: context.locale,
                supportedLocales: context.supportedLocales,
                localizationsDelegates: context.localizationDelegates,
                theme: AppTheme.buildLight(),
                home: Scaffold(
                  body: MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(textScaler: TextScaler.linear(scale)),
                    child: const Center(
                      child: PriceWidget(
                        price: 185,
                        originalAmount: 200,
                        variant: KazmoMoneyVariant.discountPair,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final appTexts = find.descendant(
          of: find.byType(PriceWidget),
          matching: find.byType(AppText),
        );
        expect(appTexts, findsNWidgets(3));
        final origCenter = tester.getCenter(appTexts.at(0)).dy;
        final amountCenter = tester.getCenter(appTexts.at(1)).dy;
        final currencyCenter = tester.getCenter(appTexts.at(2)).dy;

        expect(origCenter, closeTo(amountCenter, 0.001));
        expect(currencyCenter, closeTo(amountCenter, 0.001));
      },
    );
  }
}
