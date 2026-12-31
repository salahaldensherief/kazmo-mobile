import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_radius_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/features/lounge_details/data/models/room_model.dart';

import 'room_type_label.dart';

class RoomSummaryCard extends StatelessWidget {
  final RoomModel room;
  final bool isArabic;
  final double? openRate;
  const RoomSummaryCard({
    super.key,
    required this.room,
    required this.isArabic,
    this.openRate,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final type = roomTypeLabel(room);
    final equipment = room.activityNames
        .where((name) => name.trim().isNotEmpty)
        .join(' · ');
    final screen = room.screenSize.trim();
    final description = room.getDescription(isArabic).trim();
    final specs = [
      if (equipment.isNotEmpty || type.isNotEmpty)
        _SpecTile(
          icon: Icons.sports_esports_outlined,
          label: AppStrings.roomSpecActivity.tr(),
          value: equipment.isEmpty ? type : equipment,
        ),
      if (screen.isNotEmpty && screen != '0')
        _SpecTile(
          icon: Icons.tv_rounded,
          label: AppStrings.screen.tr(),
          value: screen,
        ),
      if (room.controllersCount > 0)
        _SpecTile(
          icon: Icons.gamepad_outlined,
          label: AppStrings.controllers.tr(),
          value: room.controllersCount.toString(),
        ),
      if (room.openTimeEnabled)
        _SpecTile(
          icon: Icons.timer_outlined,
          label: AppStrings.openTimeDuration.tr(),
          value: openRate == null
              ? AppStrings.roomAvailable.tr()
              : [
                  openRate?.toStringAsFixed(2),
                  AppStrings.egp.tr(),
                  '/',
                  AppStrings.hourUnit.tr(),
                ].join(' '),
        ),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(
          text: room.getName(isArabic),
          variant: AppTextVariant.heading,
          maxLines: 3,
          overflow: TextOverflow.ellipsis,
        ),
        if (room.capacity > 0)
          AppText(
            text: AppStrings.roomCapacity.tr(
              namedArgs: {'count': room.capacity.toString()},
            ),
            variant: AppTextVariant.caption,
            color: tokens.ink2,
          ),
        if (description.isNotEmpty) ...[
          const SizedBox(height: AppSpacingTokens.s8),
          AppText(text: description, variant: AppTextVariant.body),
        ],
        if (specs.isNotEmpty) ...[
          const SizedBox(height: AppSpacingTokens.s16),
          LayoutBuilder(
            builder: (context, box) {
              final narrow = MediaQuery.textScalerOf(context).scale(1) > 1.3;
              return Wrap(
                spacing: AppSpacingTokens.s8,
                runSpacing: AppSpacingTokens.s8,
                children: [
                  for (final tile in specs)
                    SizedBox(
                      width: narrow
                          ? box.maxWidth
                          : (box.maxWidth - AppSpacingTokens.s8) / 2,
                      child: tile,
                    ),
                ],
              );
            },
          ),
        ],
      ],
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
                child: AppText(
                  text: label,
                  variant: AppTextVariant.caption,
                  color: tokens.inkMuted,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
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
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
