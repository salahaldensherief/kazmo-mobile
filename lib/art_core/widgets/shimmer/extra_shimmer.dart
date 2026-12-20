import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:flutter/material.dart';
import 'base_shimmer.dart';

class ExtraShimmer extends StatelessWidget {
  const ExtraShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s16,
        vertical: AppSpacingTokens.s8,
      ),
      child: Container(
        padding: EdgeInsets.all(AppSpacingTokens.s16),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            BaseShimmer(width: 30, height: 30),
            const SizedBox(width: AppSpacingTokens.s16),
            BaseShimmer(width: 100, height: 18),
            const Spacer(),
            BaseShimmer(width: 20, height: 20),
          ],
        ),
      ),
    );
  }
}
