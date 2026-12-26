import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/features/lounge_details/data/models/room_model.dart';
import 'room_spec.dart';

class RoomQuickSpecs extends StatelessWidget {
  final RoomModel room;
  const RoomQuickSpecs({super.key, required this.room});

  @override
  Widget build(BuildContext context) {
    final equipment = room.equipmentSummary;
    final openTimeRate = room.effectiveOpenTimeHourlyRate;
    final capacityValue =
        room.minCapacity > 0 && room.minCapacity < room.maxCapacity
        ? '${room.minCapacity}–${room.maxCapacity}'
        : '${room.maxCapacity}';

    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacingTokens.s12,
      runSpacing: AppSpacingTokens.s4,
      children: [
        if (equipment != null)
          RoomSpec(icon: Icons.devices_other_outlined, value: equipment),
        if (room.requiresControllers && room.controllersCount > 0)
          RoomSpec(
            icon: Icons.videogame_asset_outlined,
            value: '${room.controllersCount} ${AppStrings.controllers.tr()}',
          ),
        if (room.requiresScreen && room.screenSize.trim().isNotEmpty)
          RoomSpec(icon: Icons.tv, value: room.screenSize),
        if (room.maxCapacity > 0)
          RoomSpec(
            icon: Icons.people_outline,
            value: AppStrings.roomCapacity.tr(
              namedArgs: {'count': capacityValue},
            ),
          ),
        if (room.openTimeEnabled)
          RoomSpec(
            icon: Icons.timer_outlined,
            value: openTimeRate != null
                ? '${AppStrings.openTimeDuration.tr()} · ${openTimeRate.toStringAsFixed(0)} ${AppStrings.egp.tr()}/${AppStrings.hourUnit.tr()}'
                : AppStrings.openTimeDuration.tr(),
          ),
      ],
    );
  }
}
