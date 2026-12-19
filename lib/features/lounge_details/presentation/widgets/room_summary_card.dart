import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/features/lounge_details/data/models/room_model.dart';

/// Room identity card matching `screens-3x/room-details`:
/// overline + title on start, accent hourly price on end, neutral pills,
/// divider, and borderless 2x2 icon+label/value spec tiles.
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
    final activities = room.activityNames
        .where((name) => name.trim().isNotEmpty)
        .toList(growable: false);
    final roomType = (room.spaceTypeName ?? room.spaceType ?? '').trim();
    final overline = [
      if (roomType.isNotEmpty) roomType.toUpperCase(),
      if (activities.isNotEmpty) activities.first.toUpperCase(),
    ].join(' · ');
    final screenSize = room.screenSize.trim();
    final capacity = AppStrings.roomCapacity.tr(
      namedArgs: {'count': '${room.capacity}'},
    );
    final controllersLabel =
        '${room.controllersCount} ${AppStrings.controllers.tr()}';
    final priceNumber = price.truncateToDouble() == price
        ? price.toInt().toString()
        : price.toStringAsFixed(0);

    return PlaySpotSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (overline.isNotEmpty) ...[
                      AppText(
                        text: overline,
                        variant: AppTextVariant.overline,
                        color: tokens.inkMuted,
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
                  ],
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Directionality(
                    textDirection: ui.TextDirection.ltr,
                    child: AppText(
                      text: priceNumber,
                      variant: AppTextVariant.heading,
                      fontWeight: FontWeight.w700,
                      color: tokens.accentText,
                      style: const TextStyle(
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                  const SizedBox(height: AppSpacingTokens.s4),
                  AppText(
                    text:
                        '${AppStrings.egp.tr()} / ${AppStrings.hourUnit.tr()}',
                    variant: AppTextVariant.caption,
                    color: tokens.inkMuted,
                    maxLines: 1,
                  ),
                ],
              ),
            ],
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
              if (room.controllersCount > 0)
                PlaySpotStatusPill(
                  label: controllersLabel,
                  tone: PlaySpotStatusTone.neutral,
                ),
              if (screenSize.isNotEmpty)
                PlaySpotStatusPill(
                  label: screenSize,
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
                  icon: Icons.people_outline_rounded,
                  label: AppStrings.roomPlayers.tr(),
                  value: capacity,
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s8),
              Expanded(
                child: _SpecTile(
                  icon: Icons.sports_esports_outlined,
                  label: AppStrings.controllers.tr(),
                  value: '${room.controllersCount}',
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          Row(
            children: [
              Expanded(
                child: _SpecTile(
                  icon: Icons.tv_rounded,
                  label: AppStrings.screen.tr(),
                  value: screenSize.isEmpty ? '—' : screenSize,
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s8),
              Expanded(
                child: _SpecTile(
                  icon: Icons.sports_esports_outlined,
                  label: AppStrings.roomSpecActivity.tr(),
                  value: activities.isEmpty ? '—' : activities.join(' · '),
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
  final IconData icon;
  final String label;
  final String value;

  const _SpecTile({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(AppSpacingTokens.s12),
      decoration: BoxDecoration(
        color: tokens.surfaceSubtle,
        borderRadius: AppRadiusTokens.controlBorderRadius,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 13, color: tokens.inkMuted),
              const SizedBox(width: AppSpacingTokens.s4),
              Expanded(
                child: OpticalRowLabel(
                  child: AppText(
                    text: label,
                    variant: AppTextVariant.caption,
                    color: tokens.inkMuted,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s4),
          AppText(
            text: value,
            variant: AppTextVariant.label,
            fontWeight: FontWeight.w700,
            color: tokens.ink,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
