import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/art_core/theme/app_optical_tokens.dart';
import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import '../support/optical_fixture.dart';

void main() {
  setupOpticalFonts();
  testWidgets('Latin cap line follows system scaling in RTL', (tester) async {
    await pumpAuthSurface(tester, 'ar');
    for (final scale in [1.0, 1.6, 2.0]) {
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();
      for (final text in ['Google', 'Facebook']) {
        final finder = find.text(text);
        final row = find.ancestor(
          of: finder,
          matching: find.byType(AppIconLabel),
        );
        final box = tester.renderObject<RenderParagraph>(finder);
        final baseline =
            box.computeDistanceToActualBaseline(TextBaseline.alphabetic) +
            tester.getTopLeft(finder).dy;
        expect(
          tester.getCenter(row).dy,
          closeTo(
            baseline - AppOpticalTokens.capHeightRatio * 13 * scale / 2,
            .5,
          ),
        );
      }
    }
  });
}
