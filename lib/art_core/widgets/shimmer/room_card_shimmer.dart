import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:flutter/material.dart';
import 'base_shimmer.dart';

class RoomCardShimmer extends StatelessWidget {
  final double? height;
  const RoomCardShimmer({super.key, this.height});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: EdgeInsets.all(AppSpacingTokens.s12),
      decoration: BoxDecoration(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              BaseShimmer(
                width: AppComponentTokens.extent80,
                height: AppComponentTokens.extent16,
              ),
              BaseShimmer(
                width: AppComponentTokens.extent50,
                height: AppComponentTokens.extent12,
              ),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s20),
          BaseShimmer(
            width: AppComponentTokens.extent100,
            height: AppComponentTokens.extent12,
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          BaseShimmer(
            width: AppComponentTokens.extent90,
            height: AppComponentTokens.extent12,
          ),
        ],
      ),
    );
  }
}
