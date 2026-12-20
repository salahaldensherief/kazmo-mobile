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
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              BaseShimmer(width: 80, height: 16),
              BaseShimmer(width: 50, height: 12),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s20),
          BaseShimmer(width: 100, height: 12),
          const SizedBox(height: AppSpacingTokens.s8),
          BaseShimmer(width: 90, height: 12),
        ],
      ),
    );
  }
}
