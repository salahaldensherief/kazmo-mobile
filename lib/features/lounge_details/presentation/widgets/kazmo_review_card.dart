import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/avatar/kazmo_avatar.dart';
import 'package:playspot/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/rating/rating_display_widget.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

/// Review card: 32 px soft avatar, reviewer name and date, star rating, body
/// copy and the `Completed session` trust pill.
class KazmoReviewCard extends StatelessWidget {
  final String authorName;
  final String? avatarUrl;
  final DateTime createdAt;
  final double rating;
  final String? comment;

  const KazmoReviewCard({
    super.key,
    required this.authorName,
    required this.createdAt,
    required this.rating,
    this.avatarUrl,
    this.comment,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final trimmedName = authorName.trim();
    final body = comment?.trim() ?? '';
    final dateLabel = DateFormat('dd/MM/yyyy', 'en').format(createdAt);
    final url = avatarUrl?.trim();

    return PlaySpotSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              KazmoAvatar(
                size: 32,
                tone: KazmoAvatarTone.soft,
                initials: _initials(trimmedName),
                imageUrl: url == null || url.isEmpty ? null : url,
              ),
              const SizedBox(width: AppSpacingTokens.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: trimmedName,
                      variant: AppTextVariant.bodyStrong,
                      color: tokens.ink,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacingTokens.s4),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: AppText(
                        text: dateLabel,
                        variant: AppTextVariant.caption,
                        color: tokens.ink2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s8),
              RatingDisplayWidget(rating: rating, starSize: 13),
            ],
          ),
          if (body.isNotEmpty) ...[
            const SizedBox(height: AppSpacingTokens.s12),
            AppText(
              text: body,
              variant: AppTextVariant.body,
              color: tokens.ink2,
            ),
          ],
          const SizedBox(height: AppSpacingTokens.s12),
          PlaySpotStatusPill(
            label: AppStrings.reviewCompletedSession.tr(),
            tone: PlaySpotStatusTone.neutral,
            icon: Icons.verified_outlined,
          ),
        ],
      ),
    );
  }

  String _initials(String name) {
    if (name.isEmpty) return '';
    final parts = name.split(RegExp(r'\s+')).where((part) => part.isNotEmpty);
    return parts.take(2).map((part) => part.substring(0, 1)).join();
  }
}
