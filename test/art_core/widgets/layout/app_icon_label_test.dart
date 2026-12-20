import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/art_core/theme/app_optical_tokens.dart';
import 'package:playspot/art_core/theme/app_theme.dart';
import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

import '../../../support/optical_fixture.dart';

double _baselineOf(WidgetTester tester, Finder label) {
  final paragraph = tester.renderObject<RenderParagraph>(label);
  return tester.getTopLeft(label).dy +
      paragraph.computeDistanceToActualBaseline(TextBaseline.alphabetic);
}

Widget _app(Widget child) => MaterialApp(
  theme: AppTheme.buildLight(),
  home: Scaffold(
    body: Align(alignment: Alignment.topLeft, child: child),
  ),
);

void main() {
  setupOpticalFonts();

  testWidgets('Rule A centres the leading graphic on the label centre', (
    tester,
  ) async {
    const iconKey = Key('leading');
    await tester.pumpWidget(
      _app(
        const SizedBox(
          height: 48,
          width: 200,
          child: Center(
            child: AppIconLabel(
              leading: Icon(Icons.star, key: iconKey),
              leadingExtent: 18,
              label: 'Google',
              variant: AppTextVariant.label,
            ),
          ),
        ),
      ),
    );

    final appTextCentre = tester.getCenter(find.byType(AppText)).dy;
    final paintedCentre = tester.getCenter(find.text('Google')).dy;
    final iconRect = tester.getRect(find.byKey(iconKey));
    expect(iconRect.width, 18);
    expect(iconRect.height, 18);
    expect(iconRect.center.dy, closeTo(appTextCentre, .001));
    expect(
      paintedCentre - iconRect.center.dy,
      closeTo(
        AppOpticalTokens.renderedCapCentreOffset(
          context: tester.element(find.text('Google')),
          label: 'Google',
          fontSize: AppTextVariant.label.fontSize,
          fontWeight: AppTextVariant.label.fontWeight,
          height: AppTextVariant.label.height,
        ),
        .001,
      ),
    );
  });

  testWidgets('Rule A does not nudge Arabic labels', (tester) async {
    expect(AppOpticalTokens.capCentreOffset('تذكرني', 12), 0);
    const iconKey = Key('leading');
    await tester.pumpWidget(
      _app(
        const SizedBox(
          height: 48,
          width: 200,
          child: Center(
            child: AppIconLabel(
              leading: Icon(Icons.check, key: iconKey),
              leadingExtent: 18,
              label: 'تذكرني',
              variant: AppTextVariant.caption,
            ),
          ),
        ),
      ),
    );
    expect(tester.getCenter(find.byKey(iconKey)).dy, 24);
  });

  testWidgets('Rule C centres the graphic on the wrapped label centre', (
    tester,
  ) async {
    const iconKey = Key('leading');
    await tester.pumpWidget(
      _app(
        const SizedBox(
          width: 260,
          child: AppIconLabel(
            leading: Icon(Icons.place, key: iconKey),
            leadingExtent: 16,
            label: 'A multi-line label that wraps over two lines',
            variant: AppTextVariant.body,
            maxLines: 2,
            expandLabel: true,
          ),
        ),
      ),
    );

    final appTextCentre = tester.getCenter(find.byType(AppText)).dy;
    final iconRect = tester.getRect(find.byKey(iconKey));
    expect(iconRect.width, 16);
    expect(iconRect.height, 16);
    expect(iconRect.center.dy, closeTo(appTextCentre, .001));
  });

  testWidgets('AppBaselineRow shares one alphabetic baseline', (tester) async {
    await tester.pumpWidget(
      _app(
        const AppBaselineRow(
          gap: 4,
          children: [
            AppText(text: 'EGP', variant: AppTextVariant.caption),
            AppText(text: '120', variant: AppTextVariant.heading),
          ],
        ),
      ),
    );

    final baselineSmall =
        _baselineOf(tester, find.text('EGP')) -
        AppOpticalTokens.renderedCapCentreOffset(
          context: tester.element(find.text('EGP')),
          label: 'EGP',
          fontSize: AppTextVariant.caption.fontSize,
          fontWeight: AppTextVariant.caption.fontWeight,
          height: AppTextVariant.caption.height,
        );
    final baselineLarge =
        _baselineOf(tester, find.text('120')) -
        AppOpticalTokens.renderedCapCentreOffset(
          context: tester.element(find.text('120')),
          label: '120',
          fontSize: AppTextVariant.heading.fontSize,
          fontWeight: AppTextVariant.heading.fontWeight,
          height: AppTextVariant.heading.height,
        );
    expect(baselineSmall, closeTo(baselineLarge, 0.01));
    final leftRect = tester.getRect(find.text('EGP'));
    final rightRect = tester.getRect(find.text('120'));
    expect(rightRect.left - leftRect.right, closeTo(4, 0.01));
  });
}
