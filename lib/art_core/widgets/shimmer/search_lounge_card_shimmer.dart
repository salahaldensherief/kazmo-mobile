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
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          BaseShimmer(width: 100, height: 100, borderRadius: 15),
          const SizedBox(width: AppSpacingTokens.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BaseShimmer(width: 140, height: 18),
                const SizedBox(height: AppSpacingTokens.s8),
                BaseShimmer(width: 100, height: 12),
                const SizedBox(height: AppSpacingTokens.s12),
                BaseShimmer(width: 80, height: 12),
                const SizedBox(height: AppSpacingTokens.s12),
                BaseShimmer(width: 90, height: 20),
              ],
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s8),
          BaseShimmer(width: 80, height: 50, borderRadius: 15),
        ],
      ),
    );
  }
}
