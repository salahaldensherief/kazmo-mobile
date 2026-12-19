import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:flutter/material.dart';
import 'base_shimmer.dart';

class SearchLoungeCardShimmer extends StatelessWidget {
  const SearchLoungeCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(AppSpacingTokens.s12),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          BaseShimmer(
            width: AppComponentTokens.extent100,
            height: AppComponentTokens.extent100,
            borderRadius: AppComponentTokens.extent15,
          ),
          const SizedBox(width: AppSpacingTokens.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BaseShimmer(
                  width: AppComponentTokens.extent140,
                  height: AppComponentTokens.extent18,
                ),
                const SizedBox(height: AppSpacingTokens.s8),
                BaseShimmer(
                  width: AppComponentTokens.extent100,
                  height: AppComponentTokens.extent12,
                ),
                const SizedBox(height: AppSpacingTokens.s12),
                BaseShimmer(
                  width: AppComponentTokens.extent80,
                  height: AppComponentTokens.extent12,
                ),
                const SizedBox(height: AppSpacingTokens.s12),
                BaseShimmer(
                  width: AppComponentTokens.extent90,
                  height: AppComponentTokens.extent20,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s8),
          BaseShimmer(
            width: AppComponentTokens.extent80,
            height: AppComponentTokens.extent50,
            borderRadius: AppComponentTokens.extent15,
          ),
        ],
      ),
    );
  }
}
