import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

void main() {
  for (final role in AppTextVariant.values) {
    test('Tajawal metrics for ${role.name}', () {
      final style = switch (role) {
        AppTextVariant.caption => AppTypographyTokens.caption,
        AppTextVariant.label => AppTypographyTokens.label,
        AppTextVariant.body => AppTypographyTokens.body,
        AppTextVariant.bodyStrong => AppTypographyTokens.bodyStrong,
        AppTextVariant.subheading => AppTypographyTokens.title,
        AppTextVariant.heading => AppTypographyTokens.heading,
        AppTextVariant.display => AppTypographyTokens.display,
        AppTextVariant.price => AppTypographyTokens.price,
        AppTextVariant.overline => AppTypographyTokens.overline,
        AppTextVariant.featureTitle => AppTypographyTokens.featureTitle,
        AppTextVariant.liveClock => AppTypographyTokens.liveClock,
        AppTextVariant.timer => AppTypographyTokens.timerDisplay,
      };
      for (final ar in [false, true]) {
        final t = style(isArabic: ar);
        expect(t.fontSize, role.fontSize);
        expect(t.fontWeight, role.fontWeight);
        expect(
          t.height! * role.fontSize,
          closeTo(role.lineHeightPx + (ar ? 2 : 0), .001),
        );
      }
    });
  }
}
