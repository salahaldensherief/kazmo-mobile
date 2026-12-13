import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/art_core/theme/app_theme.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/art_core/widgets/text/font_manager.dart';

void main() {
  Widget harness({required TextDirection direction, required Widget child}) {
    return MaterialApp(
      theme: AppTheme.buildLight(),
      home: Directionality(
        textDirection: direction,
        child: Scaffold(body: child),
      ),
    );
  }

  testWidgets('Tajawal is used for English and Arabic with no size scaling', (
    tester,
  ) async {
    late TextStyle inherited;
    late TextStyle overridden;
    await tester.pumpWidget(
      harness(
        direction: TextDirection.ltr,
        child: Builder(
          builder: (context) {
            inherited = FontsManager.getStyle(
              context: context,
              baseStyle: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w400,
              ),
            );
            overridden = FontsManager.getStyle(
              context: context,
              fontSize: 12,
              baseStyle: const TextStyle(fontSize: 18),
            );
            return const SizedBox.shrink();
          },
        ),
      ),
    );
    expect(inherited.fontSize, 18);
    expect(overridden.fontSize, 12);
    expect(inherited.fontWeight, FontWeight.w400);
    expect(inherited.fontFamily, 'Tajawal');
    expect(overridden.fontFamily, 'Tajawal');
  });

  testWidgets(
    'Arabic keeps the same weight, uses 0 tracking and +2 line height',
    (tester) async {
      await tester.pumpWidget(
        harness(
          direction: TextDirection.rtl,
          child: const Column(
            children: [
              AppText.body(text: 'body'),
              AppText.caption(text: 'caption'),
            ],
          ),
        ),
      );

      final body = tester.widget<Text>(find.text('body')).style;
      final caption = tester.widget<Text>(find.text('caption')).style;
      expect(body?.fontFamily, 'Tajawal');
      expect(body?.fontSize, 14);
      expect(body?.fontWeight, FontWeight.w400);
      expect(body?.letterSpacing, 0.0);
      expect(body?.height, closeTo(22 / 14, 0.0001));
      expect(caption?.fontSize, 12);
      expect(caption?.height, closeTo(20 / 12, 0.0001));
    },
  );

  testWidgets('all mobile typography roles match the board scale', (
    tester,
  ) async {
    await tester.pumpWidget(
      harness(
        direction: TextDirection.ltr,
        child: const Column(
          children: [
            AppText.caption(text: 'caption'),
            AppText.label(text: 'label'),
            AppText.body(text: 'body'),
            AppText.bodyStrong(text: 'bodyStrong'),
            AppText.subheading(text: 'subheading'),
            AppText.heading(text: 'heading'),
            AppText.display(text: 'display'),
            AppText.price(text: 'price'),
            AppText.overline(text: 'overline'),
            AppText.timer(text: 'timer'),
            AppText(text: 'custom', fontSize: 17),
          ],
        ),
      ),
    );

    TextStyle? styleFor(String text) =>
        tester.widget<Text>(find.text(text)).style;
    expect(styleFor('caption')?.fontSize, 12);
    expect(styleFor('caption')?.height, closeTo(18 / 12, 0.0001));
    expect(styleFor('label')?.fontSize, 13);
    expect(styleFor('body')?.fontSize, 14);
    expect(styleFor('body')?.fontWeight, FontWeight.w400);
    expect(styleFor('bodyStrong')?.fontSize, 14);
    expect(styleFor('bodyStrong')?.fontWeight, FontWeight.w600);
    expect(styleFor('subheading')?.fontSize, 16);
    expect(styleFor('heading')?.fontSize, 20);
    expect(styleFor('display')?.fontSize, 28);
    expect(styleFor('price')?.fontSize, 18);
    expect(styleFor('overline')?.fontSize, 11);
    expect(styleFor('timer')?.fontSize, 28);
    expect(
      styleFor('timer')?.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );
    expect(styleFor('custom')?.fontSize, 17);
    expect(styleFor('body')?.fontFamily, 'Tajawal');
  });
}
