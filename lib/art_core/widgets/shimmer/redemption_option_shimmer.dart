import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:flutter/material.dart';
import 'base_shimmer.dart';

class RedemptionOptionShimmer extends StatelessWidget {
  const RedemptionOptionShimmer({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s20,
        vertical: AppSpacingTokens.s8,
      ),
      child: BaseShimmer(
        width: double.infinity,
        height: AppComponentTokens.extent100,
        borderRadius: AppComponentTokens.extent20,
      ),
    );
  }
}
