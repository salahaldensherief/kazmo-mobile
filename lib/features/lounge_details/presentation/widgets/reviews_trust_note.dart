import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

/// Trust note pinned under the review list.
class ReviewsTrustNote extends StatelessWidget {
  const ReviewsTrustNote({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return PlaySpotSurfaceCard(
      tone: PlaySpotCardTone.subtle,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.shield_outlined, size: 18, color: tokens.accent),
          const SizedBox(width: AppSpacingTokens.s8),
          Expanded(
            child: AppText(
              text: AppStrings.reviewTrustNote.tr(),
              variant: AppTextVariant.caption,
              color: tokens.ink2,
            ),
          ),
        ],
      ),
    );
  }
}
