import 'package:flutter/material.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/shimmer/base_shimmer.dart';
import 'package:playspot/art_core/widgets/shimmer/kazmo_skeleton.dart';

/// Loading shape for the lounge details screen: a 236 px hero band followed by
/// two skeleton room rows.
class LoungeDetailsSkeleton extends StatelessWidget {
  const LoungeDetailsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const Column(
      children: [
        BaseShimmer(width: double.infinity, height: 236),
        Expanded(
          child: Padding(
            padding: EdgeInsets.all(AppSpacingTokens.s16),
            child: KazmoSkeleton(variant: KazmoSkeletonVariant.list, rows: 2),
          ),
        ),
      ],
    );
  }
}
