import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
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
        borderRadius: BorderRadius.circular(AppRadiusTokens.card),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          BaseShimmer(
            width: double.infinity,
            height: AppComponentTokens.extent110,
            borderRadius: AppComponentTokens.extent16,
          ),
          Padding(
            padding: EdgeInsets.all(AppSpacingTokens.s8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BaseShimmer(
                  width: AppComponentTokens.extent110,
                  height: AppComponentTokens.extent13,
                ),
                const SizedBox(height: AppSpacingTokens.s4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    BaseShimmer(
                      width: AppComponentTokens.extent35,
                      height: AppComponentTokens.extent10,
                    ),
                    BaseShimmer(
                      width: AppComponentTokens.extent50,
                      height: AppComponentTokens.extent10,
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacingTokens.s4),
                BaseShimmer(
                  width: AppComponentTokens.extent70,
                  height: AppComponentTokens.extent14,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
