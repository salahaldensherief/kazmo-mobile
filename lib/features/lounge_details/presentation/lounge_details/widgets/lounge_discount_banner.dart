import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/features/home/data/models/lounge_model.dart';

class LoungeDiscountBanner extends StatelessWidget {
  final LoungeModel lounge;
  const LoungeDiscountBanner({super.key, required this.lounge});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Container(
      margin: const EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s16,
        vertical: AppSpacingTokens.s8,
      ),
      padding: const EdgeInsets.all(AppSpacingTokens.s16),
      decoration: BoxDecoration(
        color: colors.warningSoft,
        borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
        border: Border.all(color: colors.warning.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(Icons.local_offer_rounded, color: colors.warning, size: 20),
          const SizedBox(width: AppSpacingTokens.s8),
          Expanded(
            child: AppText(
              text:
                  lounge.getDiscountTitle(
                    context.locale.languageCode == 'ar',
                  ) ??
                  AppStrings.activeOffer.tr(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypographyTokens.label().copyWith(
                color: colors.ink,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s8),
          AppText(
            text: '${lounge.discountPercentage}%',
            style: AppTypographyTokens.title().copyWith(
              color: colors.warning,

              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
