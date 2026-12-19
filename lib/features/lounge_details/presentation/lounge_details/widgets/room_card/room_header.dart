import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/theme/play_spot_icons.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/svg_icon/play_spot_svg_icon.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/features/lounge_details/data/models/room_model.dart';

import 'room_archetype.dart';
import 'room_theme_extension.dart';

class RoomHeader extends StatelessWidget {
  final RoomModel room;
  final bool isArabic;
  final bool isAvailable;
  final bool isExpanded;
  final Color themeColor;

  const RoomHeader({
    super.key,
    required this.room,
    required this.isArabic,
    required this.isAvailable,
    required this.isExpanded,
    required this.themeColor,
  });

  String _archetypeSvg(RoomArchetype archetype) {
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
    final softBg = room.archetypeSoftBg(colors);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: isAvailable ? softBg : colors.surfaceSubtle,
            borderRadius: BorderRadius.circular(AppRadiusTokens.control),
            border: Border.all(
              color: isAvailable
                  ? themeColor.withValues(alpha: 0.2)
                  : colors.border,
            ),
          ),
          alignment: Alignment.center,
          child: Opacity(
            opacity: isAvailable ? 1.0 : 0.45,
            child: PlaySpotSvgIcon(_archetypeSvg(room.archetype), size: 22),
          ),
        ),
        SizedBox(width: AppSpacingTokens.s12),
        Expanded(
          child: AppText(
            text: room.getDisplayTitle(isArabic),
            variant: AppTextVariant.subheading,
            fontWeight: FontWeight.w700,
            color: isAvailable ? colors.ink : colors.ink2,
            maxLines: isExpanded ? 5 : 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (room.hasExpandableDetails)
          Icon(
            isExpanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down,
            color: colors.ink2,
            size: 20,
          ),
      ],
    );
  }
}
