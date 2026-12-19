import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../text/app_text.dart';
import '../text/price_widget.dart';

enum KazmoSummaryRowVariant { normal, discount, total }

class KazmoSummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final KazmoSummaryRowVariant variant;

  /// Optional supplied figure widget (for example a locale-safe `PriceWidget`).
  /// When present it replaces the plain-text value; nothing is derived here.
  final Widget? valueWidget;

  const KazmoSummaryRow({
    super.key,
    required this.label,
    this.value = '',
    this.variant = KazmoSummaryRowVariant.normal,
    this.valueWidget,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final isTotal = variant == KazmoSummaryRowVariant.total;
    final valueColor = switch (variant) {
      KazmoSummaryRowVariant.discount => tokens.success,
      KazmoSummaryRowVariant.total => tokens.accent,
      KazmoSummaryRowVariant.normal => tokens.ink,
    };

    return Container(
      constraints: const BoxConstraints(minHeight: 36),
      padding: EdgeInsets.only(
        top: isTotal ? AppSpacingTokens.s12 : AppSpacingTokens.s8,
        bottom: AppSpacingTokens.s8,
      ),
      decoration: isTotal
          ? BoxDecoration(
              border: Border(top: BorderSide(color: tokens.border)),
            )
          : null,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.baseline,
        textBaseline: TextBaseline.alphabetic,
        children: [
          Expanded(
            child: AppText(
              text: label,
              variant: isTotal
                  ? AppTextVariant.bodyStrong
                  : AppTextVariant.caption,
              color: isTotal ? tokens.ink : tokens.ink2,
              fontWeight: isTotal ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s12),
          if (valueWidget case final supplied?)
            supplied
          else if (isTotal)
            PriceWidget(
              amountText: value,
              showCurrency: false,
              color: valueColor,
            )
          else
            AppText(
              text: value,
              variant: AppTextVariant.bodyStrong,
              color: valueColor,
              textAlign: TextAlign.end,
            ),
        ],
      ),
    );
  }
}
