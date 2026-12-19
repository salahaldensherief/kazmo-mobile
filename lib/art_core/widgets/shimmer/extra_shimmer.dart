import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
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
          borderRadius: BorderRadius.circular(AppRadiusTokens.dialog),
        ),
        child: Row(
          children: [
            BaseShimmer(
              width: AppComponentTokens.extent30,
              height: AppComponentTokens.extent30,
            ),
            const SizedBox(width: AppSpacingTokens.s16),
            BaseShimmer(
              width: AppComponentTokens.extent100,
              height: AppComponentTokens.extent18,
            ),
            const Spacer(),
            BaseShimmer(
              width: AppComponentTokens.extent20,
              height: AppComponentTokens.extent20,
            ),
          ],
        ),
      ),
    );
  }
}
