import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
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
          topEnd: Radius.circular(18.r),
          bottomStart: Radius.circular(10.r),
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
