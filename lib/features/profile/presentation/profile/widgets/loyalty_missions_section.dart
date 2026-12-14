import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/feedback/kazmo_progress_bar.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/features/profile/data/models/loyalty_mission_model.dart';

import '../profile_cubit.dart';
import '../profile_state.dart';

class LoyaltyMissionsSection extends StatelessWidget {
  const LoyaltyMissionsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return BlocBuilder<ProfileCubit, ProfileState>(
      buildWhen: (previous, current) =>
          previous.loyaltyMissions != current.loyaltyMissions ||
          previous.status != current.status,
      builder: (context, state) {
        final missions = state.loyaltyMissions;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(TablerIcons.target, color: tokens.accent, size: 20),
                const SizedBox(width: AppSpacingTokens.s8),
                Expanded(
                  child: AppText(
                    text: AppStrings.loyaltyMissions.tr(),
                    variant: AppTextVariant.heading,
                    fontWeight: FontWeight.w700,
                    color: tokens.ink,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacingTokens.s12),
            if (missions.isEmpty)
              const _EmptyMissionsCard()
            else
              Column(
                children: [
                  for (var i = 0; i < missions.length; i++) ...[
                    if (i > 0) const SizedBox(height: AppSpacingTokens.s12),
                    _MissionCard(mission: missions[i]),
                  ],
                ],
              ),
          ],
        );
      },
    );
  }
}

class _EmptyMissionsCard extends StatelessWidget {
  const _EmptyMissionsCard();

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return PlaySpotSurfaceCard(
      tone: PlaySpotCardTone.subtle,
      child: Column(
        children: [
          Icon(TablerIcons.target_off, color: tokens.inkMuted, size: 32),
          const SizedBox(height: AppSpacingTokens.s8),
          AppText(
            text: AppStrings.noActiveMissions.tr(),
            variant: AppTextVariant.caption,
            color: tokens.ink2,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _MissionCard extends StatelessWidget {
  final LoyaltyMissionModel mission;

  const _MissionCard({required this.mission});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final isArabic = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    final title = mission.getDisplayTitle(isArabic);
    final description = mission.getDisplayDescription(isArabic);

    final isDone =
        mission.isCompleted ||
        (mission.currentProgress >= mission.targetProgress &&
            mission.targetProgress > 0);
    final progressRatio = mission.targetProgress > 0
        ? (mission.currentProgress / mission.targetProgress).clamp(0.0, 1.0)
        : (mission.isCompleted ? 1.0 : 0.0);

    final statusTone = isDone
        ? PlaySpotStatusTone.success
        : mission.currentProgress > 0
        ? PlaySpotStatusTone.accent
        : PlaySpotStatusTone.neutral;
    final statusColor = isDone
        ? tokens.success
        : mission.currentProgress > 0
        ? tokens.accent
        : tokens.ink2;
    final statusSoft = isDone
        ? tokens.successSoft
        : mission.currentProgress > 0
        ? tokens.accentSoft
        : tokens.surfaceSubtle;
    final statusLabel = isDone
        ? AppStrings.completed.tr()
        : mission.currentProgress > 0
        ? AppStrings.inProgress.tr()
        : AppStrings.notStarted.tr();

    return PlaySpotSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: statusSoft,
                  borderRadius: AppRadiusTokens.controlBorderRadius,
                ),
                child: Icon(
                  isDone ? TablerIcons.circle_check : TablerIcons.trophy,
                  color: statusColor,
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: title,
                      variant: AppTextVariant.subheading,
                      fontWeight: FontWeight.w700,
                      color: tokens.ink,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    if (description.isNotEmpty) ...[
                      const SizedBox(height: AppSpacingTokens.s4),
                      AppText(
                        text: description,
                        variant: AppTextVariant.caption,
                        color: tokens.ink2,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s8),
              PlaySpotStatusPill(
                label: '+${mission.pointsReward}',
                tone: PlaySpotStatusTone.warning,
              ),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          Row(
            children: [
              Expanded(
                child: KazmoProgressBar(
                  value: progressRatio,
                  color: statusColor,
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s12),
              PlaySpotStatusPill(
                label:
                    '$statusLabel (${mission.currentProgress}/${mission.targetProgress})',
                tone: statusTone,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
