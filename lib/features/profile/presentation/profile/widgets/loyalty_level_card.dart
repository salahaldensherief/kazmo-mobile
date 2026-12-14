import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/router/router_keys.dart';
import 'package:playspot/art_core/widgets/cards/kazmo_tier_card.dart';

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
        final nextPoints = status?.nextLevelPoints ?? 100;
        final multiplier = status?.multiplier ?? 1.0;
        final progressRatio =
            status?.progressRatio ??
            (nextPoints > 0 ? (points / nextPoints).clamp(0.0, 1.0) : 1.0);
        final remaining =
            status?.pointsRemaining ??
            (nextPoints > points ? (nextPoints - points) : 0);
        final formattedPoints = NumberFormat.decimalPattern(
          'en',
        ).format(points);
        final formattedRemaining = NumberFormat.decimalPattern(
          'en',
        ).format(remaining);

        return KazmoTierCard(
          variant: compact
              ? KazmoTierCardVariant.compact
              : KazmoTierCardVariant.full,
          tier: ProfileRewardLabels.level(currentLevel),
          multiplier: '${multiplier.toStringAsFixed(1)}x',
          points: formattedPoints,
          pointsLabel: AppStrings.points.tr(),
          nextTierText: remaining > 0
              ? AppStrings.nextLevelPoints.tr(args: [formattedRemaining])
              : AppStrings.currentLevel.tr(),
          progress: progressRatio,
          progressLabel: '${(progressRatio * 100).round()}%',
          onRedeem: compact
              ? null
              : () => context.pushNamed(RouterKeys.redeemPoints),
        );
      },
    );
  }
}
