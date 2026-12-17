import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'base_shimmer.dart';

class ExtraShimmer extends StatelessWidget {
  const ExtraShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s16,
        vertical: AppSpacingTokens.s8,
      ),
      child: Container(
        padding: EdgeInsets.all(AppSpacingTokens.s16),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20.r),
        ),
        child: Row(
          children: [
            BaseShimmer(width: 30.w, height: 30.h),
            const SizedBox(width: AppSpacingTokens.s16),
            BaseShimmer(width: 100.w, height: 18.h),
            const Spacer(),
            BaseShimmer(width: 20.w, height: 20.h),
          ],
        ),
      ),
    );
  }
}
