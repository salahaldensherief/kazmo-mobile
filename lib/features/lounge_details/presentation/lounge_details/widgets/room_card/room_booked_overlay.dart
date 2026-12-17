import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/play_spot_theme.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'room_constants.dart';

class RoomBookedOverlay extends StatelessWidget {
  const RoomBookedOverlay({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = PlaySpotColors.of(context);
    return Positioned.fill(
      child: Container(
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.65),
          borderRadius: BorderRadius.circular(RoomConstants.borderRadius.r),
        ),
        child: Center(
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: AppSpacingTokens.s16,
              vertical: AppSpacingTokens.s8,
            ),
            decoration: BoxDecoration(
              color: colors.danger,
              borderRadius: BorderRadius.circular(999),
            ),
            child: AppText(
              text: AppStrings.booked.tr().toUpperCase(),
              fontSize: AppTypographyTokens.overlineSize,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: 1,
            ),
          ),
        ),
      ),
    );
  }
}
