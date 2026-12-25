import 'package:kazmo/art_core/theme/app_component_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:flutter/material.dart';
import 'base_shimmer.dart';

class CategoryShimmer extends StatelessWidget {
  const CategoryShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppComponentTokens.buttonCompactHeight,
      child: ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: AppSpacingTokens.s16),
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 4,
        separatorBuilder: (context, index) =>
            const SizedBox(width: AppSpacingTokens.s12),
        itemBuilder: (context, index) {
          return BaseShimmer(width: 100, height: 40, borderRadius: 25);
        },
      ),
    );
  }
}
