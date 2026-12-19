import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import '../../../../../art_core/theme/app_color_tokens.dart';
import '../../../../../art_core/widgets/text/app_text.dart';
import 'package:playspot/features/lounge_details/data/models/extra_model.dart';
import 'quantity_selector.dart';

class ExtraRow extends StatelessWidget {
  final ExtraModel extra;
  const ExtraRow({super.key, required this.extra});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(vertical: AppSpacingTokens.s8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: extra.name,
                  variant: AppTextVariant.body,
                  color: colors.ink,
                  fontWeight: FontWeight.bold,
                ),
                AppText(
                  text: "${extra.price.toInt()} ${AppStrings.egp.tr()}",
                  variant: AppTextVariant.caption,
                  color: colors.secondaryAccent,
                ),
              ],
            ),
          ),
          QuantitySelector(extraId: extra.id),
        ],
      ),
    );
  }
}
