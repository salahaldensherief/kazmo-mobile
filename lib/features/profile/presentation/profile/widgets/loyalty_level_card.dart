import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/widgets/cards/kazmo_tier_card.dart';

import '../profile_cubit.dart';
import '../profile_reward_labels.dart';
import '../profile_state.dart';

class LoyaltyLevelCard extends StatelessWidget {
  final bool compact;

  const LoyaltyLevelCard({super.key, this.compact = false});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileCubit, ProfileState>(
      buildWhen: (previous, current) =>
          previous.pointsBalance != current.pointsBalance ||
          previous.loyaltyStatus != current.loyaltyStatus,
      builder: (context, state) {
        final status = state.loyaltyStatus;
        final points = state.pointsBalance;
        final currentLevel = status?.currentLevel ?? 'Bronze';
        final rawNextPoints = status?.nextLevelPoints ?? 100;
        final multiplier = status?.multiplier ?? 1.0;
        final remaining =
            status?.pointsRemaining ??
            (rawNextPoints > points ? (rawNextPoints - points) : 0);
        final targetPoints = rawNextPoints > points
            ? rawNextPoints
            : (remaining > 0 ? points + remaining : points);
        final progressRatio = targetPoints > 0
            ? (points / targetPoints).clamp(0.0, 1.0)
            : 1.0;
        final formattedPoints = NumberFormat.decimalPattern(
          'en',
        ).format(points);
        final formattedNext = NumberFormat.decimalPattern(
          'en',
        ).format(targetPoints);
        final formattedRemaining = NumberFormat.decimalPattern(
          'en',
        ).format(remaining);

        final multiplierText = multiplier == multiplier.roundToDouble()
            ? '${multiplier.toInt()}x'
            : '${multiplier.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '')}x';

        final isTopTier = remaining <= 0;

        return KazmoTierCard(
          variant: compact
              ? KazmoTierCardVariant.compact
              : KazmoTierCardVariant.full,
          tier: ProfileRewardLabels.level(currentLevel),
          tierStyle: _resolveTierStyle(currentLevel),
          multiplier: multiplierText,
          points: formattedPoints,
          pointsLabel: AppStrings.points.tr(),
          nextTierText: isTopTier
              ? AppStrings.maxTierReached.tr()
              : AppStrings.nextLevelPoints.tr(args: [formattedRemaining]),
          progress: progressRatio,
          progressLabel: isTopTier ? null : '$formattedPoints / $formattedNext',
          progressTrailingLabel: isTopTier
              ? null
              : '${(progressRatio * 100).round()}%',
          redeemLabel: compact ? null : AppStrings.redeemPoints.tr(),
          onRedeem: compact
              ? null
              : () => context.pushNamed(RouterKeys.redeemPoints),
        );
      },
    );
  }

  KazmoLoyaltyTier _resolveTierStyle(String level) {
    final normalized = level.trim().toLowerCase();
    if (normalized.contains('gold') || normalized.contains('ذهب')) {
      return KazmoLoyaltyTier.gold;
    }
    if (normalized.contains('silver') || normalized.contains('فض')) {
      return KazmoLoyaltyTier.silver;
    }
    if (normalized.contains('plat') ||
        normalized.contains('diam') ||
        normalized.contains('بلات') ||
        normalized.contains('ماس')) {
      return KazmoLoyaltyTier.platinum;
    }
    return KazmoLoyaltyTier.bronze;
  }
}
