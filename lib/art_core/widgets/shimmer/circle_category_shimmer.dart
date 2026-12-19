import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/theme/app_sizes.dart';
import 'base_shimmer.dart';

class CircleCategoryShimmer extends StatelessWidget {
  const CircleCategoryShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppComponentTokens.extent100,
      child: ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: AppSpacingTokens.s16),
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 5,
        separatorBuilder: (context, index) =>
            const SizedBox(width: AppSpacingTokens.s12),
        itemBuilder: (context, index) {
          return BaseShimmer(
            width: AppComponentTokens.extent80,
            height: AppComponentTokens.extent75,
            borderRadius: AppSizes.r20,
          );
        },
      ),
    );
  }
}
