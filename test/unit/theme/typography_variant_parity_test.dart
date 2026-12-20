import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/art_core/theme/app_optical_tokens.dart';
import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

void main() {
  test('AppTextVariant matches AppTypographyTokens roles exactly', () {
    final pairs = <(AppTextVariant, TextStyle)>[
      (AppTextVariant.caption, AppTypographyTokens.caption()),
      (AppTextVariant.label, AppTypographyTokens.label()),
      (AppTextVariant.body, AppTypographyTokens.body()),
      (AppTextVariant.bodyStrong, AppTypographyTokens.bodyStrong()),
      (AppTextVariant.subheading, AppTypographyTokens.title()),
      (AppTextVariant.heading, AppTypographyTokens.heading()),
      (AppTextVariant.display, AppTypographyTokens.display()),
      (AppTextVariant.price, AppTypographyTokens.price()),
      (AppTextVariant.overline, AppTypographyTokens.overline()),
      (AppTextVariant.timer, AppTypographyTokens.timerDisplay()),
    ];

    for (final (variant, style) in pairs) {
      expect(
        variant.fontSize,
        style.fontSize,
        reason: '${variant.name} fontSize drifted from AppTypographyTokens',
      );
      expect(
        variant.fontWeight,
        style.fontWeight,
        reason: '${variant.name} fontWeight drifted from AppTypographyTokens',
      );
      expect(
        variant.height,
        closeTo(style.height ?? 0, 1e-6),
        reason: '${variant.name} line height drifted from AppTypographyTokens',
      );
    }
  });

  test('AppOpticalTokens ratios match measured Tajawal metrics', () {
    expect(AppOpticalTokens.capCentreOffsetRatio, closeTo(0.1735, 1e-6));
    expect(AppOpticalTokens.capCentreFromBoxTopRatio, closeTo(0.3265, 1e-6));
    expect(
      AppOpticalTokens.capCentreOffset('Google', 13),
      closeTo(2.2555, 1e-3),
    );
    expect(
      AppOpticalTokens.capCentreOffset('Remember me', 12),
      closeTo(2.082, 1e-3),
    );
    expect(AppOpticalTokens.capCentreOffset('تذكرني', 12), 0.0);
    expect(AppOpticalTokens.containsArabic('جوجل'), isTrue);
    expect(AppOpticalTokens.containsArabic('Google'), isFalse);
    expect(AppOpticalTokens.containsArabic('120 EGP'), isFalse);
    expect(AppOpticalTokens.containsArabic('120 ج.م'), isTrue);
  });
}
