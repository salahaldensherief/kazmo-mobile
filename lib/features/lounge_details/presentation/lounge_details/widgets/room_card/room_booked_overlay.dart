import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'room_constants.dart';

class RoomBookedOverlay extends StatelessWidget {
  const RoomBookedOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(RoomConstants.borderRadius),
        ),
        child: Center(
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: AppSpacingTokens.s16,
              vertical: AppSpacingTokens.s8,
            ),
            decoration: BoxDecoration(
              color: colors.danger,
              borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
            ),
            child: AppText(
              text: AppStrings.booked.tr().toUpperCase(),
              variant: AppTextVariant.overline,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
