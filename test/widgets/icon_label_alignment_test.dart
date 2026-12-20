import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/art_core/theme/app_optical_tokens.dart';
import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import '../support/optical_fixture.dart';

void main() {
  setupOpticalFonts();
  testWidgets(
    'Latin labels stay optically centred at each system scale in RTL',
    (tester) async {
      await pumpAuthSurface(tester, 'ar');
      for (final scale in [1.0, 1.6, 2.0]) {
        tester.platformDispatcher.textScaleFactorTestValue = scale;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        await tester.pumpAndSettle();
        for (final text in ['Google', 'Facebook']) {
          final finder = find.text(text);
          final appText = find.ancestor(
            of: finder,
            matching: find.byType(AppText),
          );
          final row = find.ancestor(
            of: finder,
            matching: find.byType(AppIconLabel),
          );
          expect(
            tester.getCenter(row).dy,
            closeTo(tester.getCenter(appText).dy, .001),
          );
          expect(
            tester.getCenter(finder).dy - tester.getCenter(row).dy,
            closeTo(
              AppOpticalTokens.renderedCapCentreOffset(
                context: tester.element(finder),
                label: text,
                fontSize: AppTextVariant.label.fontSize,
                fontWeight: AppTextVariant.label.fontWeight,
                height: AppTextVariant.label.height,
              ),
              .001,
            ),
          );
        }
      }
    },
  );
}
