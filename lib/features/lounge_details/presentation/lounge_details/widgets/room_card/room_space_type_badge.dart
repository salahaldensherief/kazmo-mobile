import 'package:kazmo/art_core/theme/app_radius_tokens.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/room_type_label.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:flutter/material.dart';
import 'package:kazmo/art_core/theme/play_spot_icons.dart';
import 'package:kazmo/art_core/theme/play_spot_theme.dart';
import 'package:kazmo/art_core/widgets/svg_icon/play_spot_svg_icon.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/features/lounge_details/data/models/room_model.dart';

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
    final colors = PlaySpotColors.of(context);
    final label = roomTypeLabel(room);
    if (label.isEmpty) return const SizedBox.shrink();
    final isNeutral =
        room.archetype == RoomArchetype.standard ||
        room.archetype == RoomArchetype.pc;
    return Container(
      margin: EdgeInsetsDirectional.symmetric(vertical: AppSpacingTokens.s4),
      padding: EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacingTokens.s8,
        vertical: AppSpacingTokens.s4,
      ),
      decoration: BoxDecoration(
        color: isNeutral ? colors.surfaceSunken : room.archetypeSoftBg(colors),
        borderRadius: AppRadiusTokens.pillBorderRadius,
        border: Border.all(
          color: isNeutral ? colors.border : themeColor.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          PlaySpotSvgIcon(_archetypeIcon(room.archetype), size: 14),
          const SizedBox(width: AppSpacingTokens.s4),
          Flexible(
            child: AppText(
              text: label,
              variant: AppTextVariant.overline,
              fontWeight: FontWeight.w700,
              color: isNeutral ? colors.inkSecondary : themeColor,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
