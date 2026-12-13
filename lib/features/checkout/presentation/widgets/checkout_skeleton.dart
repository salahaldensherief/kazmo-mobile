import 'package:flutter/material.dart';

import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/shimmer/base_shimmer.dart';

/// Shaped first paint for the checkout screen: countdown banner, summary card
/// and one payment row.
class CheckoutSkeleton extends StatelessWidget {
  const CheckoutSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s16,
        AppSpacingTokens.s12,
        AppSpacingTokens.s16,
        AppSpacingTokens.s16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BaseShimmer(
            width: double.infinity,
            height: 74,
            borderRadius: AppRadiusTokens.card,
          ),
          SizedBox(height: AppSpacingTokens.s12),
          BaseShimmer(
            width: double.infinity,
            height: 190,
            borderRadius: AppRadiusTokens.card,
          ),
          SizedBox(height: AppSpacingTokens.s12),
          BaseShimmer(
            width: double.infinity,
            height: 64,
            borderRadius: AppRadiusTokens.card,
          ),
        ],
      ),
    );
  }
}
