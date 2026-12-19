import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/art_core/theme/app_optical_tokens.dart';
import 'package:playspot/art_core/widgets/controls/kazmo_toggle.dart';
import 'package:playspot/art_core/widgets/svg_icon/svg_icon_widget.dart';
import 'package:playspot/features/auth/presentation/widgets/auth_social_row.dart';

import '../../support/optical_fixture.dart';

double _baselineOf(WidgetTester tester, Finder label) {
  final paragraph = tester.renderObject<RenderParagraph>(label);
  return tester.getTopLeft(label).dy +
      paragraph.computeDistanceToActualBaseline(TextBaseline.alphabetic);
}

void main() {
  setupOpticalFonts();

  for (final lang in ['en', 'ar']) {
    testWidgets('social labels and controls share the cap line ($lang)', (
      tester,
    ) async {
      await pumpAuthSurface(tester, lang);

      final icons = find.descendant(
        of: find.byType(AuthSocialRow),
        matching: find.byType(SvgIconWidget),
      );
      expect(icons, findsNWidgets(2));
      final labels = ['Google', 'Facebook'];
      final baselines = <double>[];
      final iconCentres = <double>[];

      for (var i = 0; i < labels.length; i++) {
        final label = find.text(labels[i]);
        final baseline = _baselineOf(tester, label);
        final iconRect = tester.getRect(icons.at(i));
        final capCentre = baseline - AppOpticalTokens.capHeightRatio / 2 * 13;
        baselines.add(baseline);
        iconCentres.add(iconRect.center.dy);
        expect(
          iconRect.center.dy,
          closeTo(capCentre, 0.5),
          reason: '${labels[i]} icon must centre on its label cap line',
        );
        expect(iconRect.width, 18);
        expect(iconRect.height, 18);
      }
      expect(baselines[0], closeTo(baselines[1], 0.01));
      expect(iconCentres[0], closeTo(iconCentres[1], 0.01));
      expect(tester.getRect(icons.at(0)).top, tester.getRect(icons.at(1)).top);
      expect(
        tester.getRect(icons.at(0)).height,
        tester.getRect(icons.at(1)).height,
      );

      final rememberText = lang == 'ar' ? 'تذكرني' : 'Remember me';
      final rememberLabel = find.text(rememberText);
      final rememberBaseline = _baselineOf(tester, rememberLabel);
      final toggleCentre = tester.getCenter(find.byType(KazmoToggle));
      final target = AppOpticalTokens.containsArabic(rememberText)
          ? tester.getCenter(rememberLabel).dy
          : rememberBaseline - AppOpticalTokens.capHeightRatio / 2 * 12;
      expect(
        toggleCentre.dy,
        closeTo(target, 0.5),
        reason: 'Remember-me checkbox must centre on its label cap line',
      );
    });
  }
}
