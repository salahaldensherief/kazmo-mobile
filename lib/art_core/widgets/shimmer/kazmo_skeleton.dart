import 'package:flutter/material.dart';

import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import 'base_shimmer.dart';

enum KazmoSkeletonVariant { page, list, home, profile, ticket }

class KazmoSkeleton extends StatelessWidget {
  final KazmoSkeletonVariant variant;
  final int rows;

  const KazmoSkeleton({super.key, required this.variant, this.rows = 3});

  @override
  Widget build(BuildContext context) {
    return switch (variant) {
      KazmoSkeletonVariant.page => _PageSkeleton(),
      KazmoSkeletonVariant.list => _ListSkeleton(rows: rows),
      KazmoSkeletonVariant.home => _HomeSkeleton(),
      KazmoSkeletonVariant.profile => _ProfileSkeleton(),
      KazmoSkeletonVariant.ticket => _TicketSkeleton(),
    };
  }
}

class _Bar extends StatelessWidget {
  final double width;
  final double height;
  final double radius;

  const _Bar({
    this.width = double.infinity,
    required this.height,
    this.radius = AppRadiusTokens.control,
  });

  @override
  Widget build(BuildContext context) {
    return BaseShimmer(width: width, height: height, borderRadius: radius);
  }
}

class _PageSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacingTokens.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Bar(height: 18, width: 160),
          const SizedBox(height: AppSpacingTokens.s16),
          const _Bar(height: 48, width: 120, radius: AppRadiusTokens.pill),
          const SizedBox(height: AppSpacingTokens.s16),
          for (var index = 0; index < 3; index++) ...[
            const _Bar(height: 88, radius: AppRadiusTokens.card),
            const SizedBox(height: AppSpacingTokens.s12),
          ],
        ],
      ),
    );
  }
}

class _ListSkeleton extends StatelessWidget {
  final int rows;

  const _ListSkeleton({required this.rows});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact =
            constraints.hasBoundedWidth && constraints.maxWidth < 160;
        return Column(
          children: [
            for (var index = 0; index < rows; index++)
              Padding(
                padding: const EdgeInsets.only(bottom: AppSpacingTokens.s12),
                child: compact
                    ? const _Bar(height: 52, radius: AppRadiusTokens.control)
                    : Row(
                        children: [
                          const _Bar(
                            width: 52,
                            height: 52,
                            radius: AppRadiusTokens.control,
                          ),
                          const SizedBox(width: AppSpacingTokens.s12),
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _Bar(height: 14),
                                SizedBox(height: AppSpacingTokens.s8),
                                _Bar(height: 12, width: 140),
                              ],
                            ),
                          ),
                          const SizedBox(width: AppSpacingTokens.s12),
                          const _Bar(
                            width: 48,
                            height: 48,
                            radius: AppRadiusTokens.control,
                          ),
                        ],
                      ),
              ),
          ],
        );
      },
    );
  }
}

class _HomeSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacingTokens.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const _Bar(height: 24, width: 150),
          const SizedBox(height: AppSpacingTokens.s8),
          const _Bar(height: 14, width: 110),
          const SizedBox(height: AppSpacingTokens.s16),
          Row(
            children: const [
              Expanded(child: _Bar(height: 44, radius: AppRadiusTokens.pill)),
              SizedBox(width: AppSpacingTokens.s8),
              _Bar(width: 44, height: 44, radius: AppRadiusTokens.control),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          Row(
            children: const [
              _Bar(width: 80, height: 36, radius: AppRadiusTokens.pill),
              SizedBox(width: AppSpacingTokens.s8),
              _Bar(width: 80, height: 36, radius: AppRadiusTokens.pill),
              SizedBox(width: AppSpacingTokens.s8),
              _Bar(width: 80, height: 36, radius: AppRadiusTokens.pill),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s16),
          const _Bar(height: 74, radius: AppRadiusTokens.card),
          const SizedBox(height: AppSpacingTokens.s16),
          Row(
            children: const [
              Expanded(child: _Bar(height: 82, radius: AppRadiusTokens.card)),
              SizedBox(width: AppSpacingTokens.s12),
              Expanded(child: _Bar(height: 82, radius: AppRadiusTokens.card)),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s16),
          Row(
            children: const [
              Expanded(child: _Bar(height: 96, radius: AppRadiusTokens.card)),
              SizedBox(width: AppSpacingTokens.s12),
              Expanded(child: _Bar(height: 96, radius: AppRadiusTokens.card)),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProfileSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacingTokens.s16),
      child: Column(
        children: [
          const _Bar(width: 58, height: 58, radius: AppRadiusTokens.pill),
          const SizedBox(height: AppSpacingTokens.s12),
          const _Bar(height: 20, width: 170),
          const SizedBox(height: AppSpacingTokens.s8),
          const _Bar(height: 14, width: 120),
          const SizedBox(height: AppSpacingTokens.s8),
          const _Bar(height: 24, width: 90, radius: AppRadiusTokens.pill),
          const SizedBox(height: AppSpacingTokens.s16),
          const _Bar(height: 154, radius: AppRadiusTokens.card),
          const SizedBox(height: AppSpacingTokens.s12),
          const _Bar(height: 154, radius: AppRadiusTokens.card),
          const SizedBox(height: AppSpacingTokens.s16),
          const _Bar(height: 120, radius: AppRadiusTokens.card),
          const SizedBox(height: AppSpacingTokens.s12),
          const _Bar(height: 160, radius: AppRadiusTokens.card),
        ],
      ),
    );
  }
}

class _TicketSkeleton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(AppSpacingTokens.s16),
      child: Column(
        children: const [
          _Bar(height: 178, radius: AppRadiusTokens.card),
          SizedBox(height: AppSpacingTokens.s12),
          _Bar(height: 54, radius: AppRadiusTokens.control),
        ],
      ),
    );
  }
}
