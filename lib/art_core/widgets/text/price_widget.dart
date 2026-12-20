import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../app_strings.dart';
import '../../theme/app_spacing_tokens.dart';
import '../../theme/app_typography_tokens.dart';
import '../../theme/play_spot_theme.dart';
import 'app_text.dart';

enum KazmoMoneyVariant { amount, discountPair, negative, unknown }

enum KazmoMoneySize { price, compact, display }

/// Renders supplied money figures. It never calculates, rounds or derives a total.
class PriceWidget extends StatelessWidget {
  final double? price;
  final String? amountText;
  final double? originalAmount;
  final String? originalAmountText;
  final String? unknownNote;
  final KazmoMoneyVariant variant;
  final KazmoMoneySize size;
  final double? fontSize;
  final double? currencyFontSize;
  final Color? color;
  final bool showCurrency;
  final String? fontFamily;

  const PriceWidget({
    super.key,
    this.price,
    this.amountText,
    this.originalAmount,
    this.originalAmountText,
    this.unknownNote,
    this.variant = KazmoMoneyVariant.amount,
    this.size = KazmoMoneySize.price,
    this.fontSize,
    this.currencyFontSize,
    this.color,
    this.showCurrency = true,
    this.fontFamily,
  }) : assert(
         variant == KazmoMoneyVariant.unknown ||
             price != null ||
             amountText != null,
         'A supplied amount is required for non-unknown money.',
       );

  String _format(double value) {
    return NumberFormat('#,##0.##', 'en').format(value);
  }

  String get _amount {
    final supplied = amountText;
    if (supplied != null) return supplied;
    return _format(price ?? 0);
  }

  TextStyle _mainStyle(BuildContext context, Color ink) {
    final isArabic = Directionality.of(context).name == 'rtl';
    final base = switch (size) {
      KazmoMoneySize.compact => AppTypographyTokens.label(
        isArabic: isArabic,
        color: ink,
      ),
      KazmoMoneySize.display => AppTypographyTokens.display(
        isArabic: isArabic,
        color: ink,
      ),
      KazmoMoneySize.price => AppTypographyTokens.price(
        isArabic: isArabic,
        color: ink,
      ),
    };
    final resolved = fontSize == null
        ? base
        : base.copyWith(fontSize: fontSize);
    return resolved.copyWith(
      fontFamily: fontFamily ?? AppTypographyTokens.uiFontFamily,
      fontFeatures: const [ui.FontFeature.tabularFigures()],
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = PlaySpotColors.of(context);
    final ink = color ?? colors.ink;
    final isArabic = Directionality.of(context).name == 'rtl';
    final semanticColor = variant == KazmoMoneyVariant.negative
        ? colors.danger
        : ink;
    final mainStyle = _mainStyle(context, semanticColor);
    final currencyStyle =
        (currencyFontSize == null
                ? AppTypographyTokens.label(isArabic: isArabic, color: ink)
                : AppTypographyTokens.label(
                    isArabic: isArabic,
                    color: ink,
                  ).copyWith(fontSize: currencyFontSize))
            .copyWith(
              fontFeatures: const [ui.FontFeature.tabularFigures()],
              fontFamily: fontFamily ?? AppTypographyTokens.uiFontFamily,
            );

    if (variant == KazmoMoneyVariant.unknown) {
      return Directionality(
        textDirection: ui.TextDirection.ltr,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppText(
              text: '\u2014',
              style: mainStyle.copyWith(color: colors.inkMuted),
              textDirection: ui.TextDirection.ltr,
            ),
            if (unknownNote != null) ...[
              const SizedBox(width: AppSpacingTokens.s8),
              Flexible(
                child: AppText.caption(
                  text: unknownNote ?? '',
                  color: colors.inkMuted,
                ),
              ),
            ],
          ],
        ),
      );
    }

    final originalText =
        originalAmountText ??
        (originalAmount == null ? null : _format(originalAmount ?? 0));

    return Directionality(
      textDirection: ui.TextDirection.ltr,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          if (variant == KazmoMoneyVariant.discountPair &&
              originalText != null) ...[
            AppText(
              text: originalText,
              style:
                  AppTypographyTokens.caption(
                    isArabic: isArabic,
                    color: colors.inkMuted,
                  ).copyWith(
                    decoration: TextDecoration.lineThrough,
                    fontFeatures: const [ui.FontFeature.tabularFigures()],
                  ),
              textDirection: ui.TextDirection.ltr,
            ),
            const SizedBox(width: AppSpacingTokens.s4),
          ],
          AppText(
            text: _amount,
            style: mainStyle,
            textDirection: ui.TextDirection.ltr,
          ),
          if (showCurrency) ...[
            const SizedBox(width: AppSpacingTokens.s4),
            AppText(
              text: AppStrings.egp.tr(),
              style: currencyStyle,
              textDirection: ui.TextDirection.ltr,
            ),
          ],
        ],
      ),
    );
  }
}
