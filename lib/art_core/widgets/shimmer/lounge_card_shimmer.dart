import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:flutter/material.dart';
import 'base_shimmer.dart';

class LoungeCardShimmer extends StatelessWidget {
  const LoungeCardShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          BaseShimmer(
            width: double.infinity,
            height: 110,
            borderRadius: 16,
          ),
          Padding(
            padding: EdgeInsets.all(AppSpacingTokens.s8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BaseShimmer(width: 110, height: 13),
                const SizedBox(height: AppSpacingTokens.s4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    BaseShimmer(width: 35, height: 10),
                    BaseShimmer(width: 50, height: 10),
                  ],
                ),
                const SizedBox(height: AppSpacingTokens.s4),
                BaseShimmer(width: 70, height: 14),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
