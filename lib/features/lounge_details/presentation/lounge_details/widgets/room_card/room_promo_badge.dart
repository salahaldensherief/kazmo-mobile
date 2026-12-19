import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

class RoomPromoBadge extends StatelessWidget {
  final String tag;
  const RoomPromoBadge({super.key, required this.tag});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s8,
        vertical: AppSpacingTokens.s4,
      ),
      decoration: BoxDecoration(
        color: colors.warning,
        borderRadius: BorderRadiusDirectional.only(
          topEnd: Radius.circular(AppRadiusTokens.dialog),
          bottomStart: Radius.circular(AppRadiusTokens.control),
        ),
      ),
      child: AppText(
        text: tag.toUpperCase(),
        variant: AppTextVariant.overline,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
    );
  }
}
