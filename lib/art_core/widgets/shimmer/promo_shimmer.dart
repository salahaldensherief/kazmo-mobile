import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'base_shimmer.dart';

class PromoShimmer extends StatelessWidget {
  const PromoShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 160.h,
      child: ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: AppSpacingTokens.s16),
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 2,
        separatorBuilder: (context, index) =>
            const SizedBox(width: AppSpacingTokens.s16),
        itemBuilder: (context, index) {
          return BaseShimmer(width: 320.w, height: 160.h, borderRadius: 24.r);
        },
      ),
    );
  }
}
