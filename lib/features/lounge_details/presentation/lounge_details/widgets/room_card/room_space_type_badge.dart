import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/play_spot_icons.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/svg_icon/play_spot_svg_icon.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/features/lounge_details/data/models/room_model.dart';

import 'room_archetype.dart';
import 'room_theme_extension.dart';

class RoomSpaceTypeBadge extends StatelessWidget {
  final RoomModel room;
  final bool isArabic;
  final Color themeColor;

  const RoomSpaceTypeBadge({
    super.key,
    required this.room,
    required this.isArabic,
    required this.themeColor,
  });

  String _archetypeIcon(RoomArchetype archetype) {
    return switch (archetype) {
      RoomArchetype.vip => PlaySpotIcons.vipCrown,
      RoomArchetype.billiards => PlaySpotIcons.billiards,
      RoomArchetype.pingPong => PlaySpotIcons.pingPong,
      RoomArchetype.pc => PlaySpotIcons.pcRig,
      RoomArchetype.standard => PlaySpotIcons.gamepad,
    };
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final label = switch (room.spaceTypeName) {
      'private' => AppStrings.roomPrivate.tr(),
      'open_area' => AppStrings.openArea.tr(),
      'vip_room' => AppStrings.vipRoom.tr(),
      'standard_room' => AppStrings.standardRoom.tr(),
      _ => room.spaceType?.trim() ?? '',
    };
    if (label.isEmpty) return const SizedBox.shrink();
    final isNeutral =
        room.archetype == RoomArchetype.standard ||
        room.archetype == RoomArchetype.pc;
    return Container(
      margin: EdgeInsets.symmetric(vertical: AppSpacingTokens.s4),
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacingTokens.s8,
        vertical: AppSpacingTokens.s4,
      ),
      decoration: BoxDecoration(
        color: isNeutral ? colors.surfaceSubtle : room.archetypeSoftBg(colors),
        borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
        border: Border.all(
          color: isNeutral ? colors.border : themeColor.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PlaySpotSvgIcon(
            _archetypeIcon(room.archetype),
            size: AppComponentTokens.extent14,
          ),
          const SizedBox(width: AppSpacingTokens.s4),
          Flexible(
            child: AppText(
              text: label,
              variant: AppTextVariant.overline,
              fontWeight: FontWeight.w700,
              color: isNeutral ? colors.ink2 : themeColor,

              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
