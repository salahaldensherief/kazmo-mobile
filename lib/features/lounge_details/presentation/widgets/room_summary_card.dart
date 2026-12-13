import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/art_core/widgets/text/price_widget.dart';
import 'package:playspot/features/lounge_details/data/models/room_model.dart';

/// Room identity card: name, hourly price, neutral pills, divider and the two
/// by-two spec tiles.
class RoomSummaryCard extends StatelessWidget {
  final RoomModel room;
  final double price;
  final double? originalPrice;
  final bool isArabic;

  const RoomSummaryCard({
    super.key,
    required this.room,
    required this.price,
    required this.isArabic,
    this.originalPrice,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final activity = room.activityNames.where((name) => name.trim().isNotEmpty);
    final screenSize = room.screenSize.trim();
    final capacity = AppStrings.roomCapacity.tr(
      namedArgs: {'count': '${room.capacity}'},
    );
    final controllersCount = AppStrings.controllers.tr();

    return PlaySpotSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (activity.isNotEmpty) ...[
            AppText(
              text: activity.join(' · '),
              variant: AppTextVariant.overline,
              color: tokens.ink2,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: AppSpacingTokens.s4),
          ],
          AppText(
            text: room.getName(isArabic),
            variant: AppTextVariant.heading,
            fontWeight: FontWeight.w700,
            color: tokens.ink,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          PriceWidget(
            price: price,
            originalAmount: originalPrice,
            variant: originalPrice == null
                ? KazmoMoneyVariant.amount
                : KazmoMoneyVariant.discountPair,
            size: KazmoMoneySize.price,
            color: tokens.accent,
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          Wrap(
            spacing: AppSpacingTokens.s8,
            runSpacing: AppSpacingTokens.s8,
            children: [
              PlaySpotStatusPill(
                label: capacity,
                tone: PlaySpotStatusTone.neutral,
              ),
              PlaySpotStatusPill(
                label: controllersCount,
                tone: PlaySpotStatusTone.neutral,
              ),
              if (screenSize.isNotEmpty)
                PlaySpotStatusPill(
                  label: '$screenSize ${AppStrings.screen.tr()}',
                  tone: PlaySpotStatusTone.neutral,
                ),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          Divider(height: 1, color: tokens.border),
          const SizedBox(height: AppSpacingTokens.s12),
          Row(
            children: [
              Expanded(
                child: _SpecTile(
                  label: AppStrings.roomPlayers.tr(),
                  value: '${room.capacity}',
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s12),
              Expanded(
                child: _SpecTile(
                  label: AppStrings.controllers.tr(),
                  value: '${room.controllersCount}',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          Row(
            children: [
              Expanded(
                child: _SpecTile(
                  label: AppStrings.screen.tr(),
                  value: screenSize.isEmpty ? '—' : screenSize,
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s12),
              Expanded(
                child: _SpecTile(
                  label: AppStrings.extraControllers.tr(),
                  valueWidget: PriceWidget(
                    price: room.extraControllerPrice,
                    size: KazmoMoneySize.compact,
                    color: tokens.ink,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SpecTile extends StatelessWidget {
  final String label;
  final String? value;
  final Widget? valueWidget;

  const _SpecTile({required this.label, this.value, this.valueWidget});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final valueText = AppText(
      text: value ?? '—',
      variant: AppTextVariant.subheading,
      fontWeight: FontWeight.w600,
      color: tokens.ink,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );
    return PlaySpotSurfaceCard(
      tone: PlaySpotCardTone.subtle,
      borderRadius: AppRadiusTokens.card,
      padding: const EdgeInsets.all(AppSpacingTokens.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          valueWidget ?? valueText,
          const SizedBox(height: AppSpacingTokens.s4),
          AppText(
            text: label,
            variant: AppTextVariant.caption,
            color: tokens.ink2,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
