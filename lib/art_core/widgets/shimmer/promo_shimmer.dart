import 'package:kazmo/art_core/theme/app_component_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:flutter/material.dart';
import 'base_shimmer.dart';

class PromoShimmer extends StatelessWidget {
  const PromoShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: AppComponentTokens.promoBannerHeight,
      child: ListView.separated(
        padding: EdgeInsets.symmetric(horizontal: AppSpacingTokens.s16),
        scrollDirection: Axis.horizontal,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 2,
        separatorBuilder: (context, index) =>
            const SizedBox(width: AppSpacingTokens.s16),
        itemBuilder: (context, index) {
          return BaseShimmer(width: 320, height: 160, borderRadius: 24);
        },
      ),
    );
  }
}
