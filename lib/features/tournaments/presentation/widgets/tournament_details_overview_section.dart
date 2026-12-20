import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_component_tokens.dart';
import '../../../../art_core/theme/app_radius_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/avatar/kazmo_avatar.dart';
import '../../../../art_core/widgets/badges/play_spot_status_pill.dart';
import '../../../../art_core/widgets/buttons/app_button.dart';
import '../../../../art_core/widgets/buttons/res/button_behavior.dart';
import '../../../../art_core/widgets/buttons/res/button_content.dart';
import '../../../../art_core/widgets/cards/play_spot_surface_card.dart';
import '../../../../art_core/widgets/feedback/kazmo_progress_bar.dart';
import '../../../../art_core/widgets/text/app_text.dart';
import '../../../../art_core/widgets/text/price_widget.dart';
import '../../domain/entities/tournament_entity.dart';

/// Overview tab body for [TournamentDetailsScreen]: 4 info rows, overlapping
/// players avatar stack + progress bar + deadline, and subtle check-in rule card.
class TournamentDetailsOverviewSection extends StatelessWidget {
  final TournamentEntity tournament;
  final TournamentParticipantEntity? userParticipant;
  final VoidCallback? onOpenDirections;

  const TournamentDetailsOverviewSection({
    super.key,
    required this.tournament,
    this.userParticipant,
    this.onOpenDirections,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final locale = context.locale.toString();
    final isPaid = tournament.entryFee > 0;
    final startDate = tournament.startDate;
    final formattedDate = startDate != null
        ? DateFormat.yMMMd(locale).add_jm().format(startDate)
        : '—';
    final loungeName = tournament.loungeName?.trim();
    final hasLounge = loungeName != null && loungeName.isNotEmpty;
    final rawRules = tournament.rules?.trim();
    final checkInNote = (rawRules != null && rawRules.isNotEmpty)
        ? rawRules
        : (tournament.description?.trim().isNotEmpty ?? false)
        ? tournament.description ?? ''
        : AppStrings.noRulesProvided.tr();

    final isPaymentApproved =
        userParticipant?.paymentStatus == PaymentStatus.approved;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PlaySpotSurfaceCard(
          tone: PlaySpotCardTone.padded,
          child: Column(
            children: [
              _OverviewInfoRow(
                icon: TablerIcons.device_gamepad,
                label: AppStrings.filterByGame.tr(),
                value: tournament.game,
              ),
              Divider(color: tokens.border, height: AppSpacingTokens.s24),
              _OverviewInfoRow(
                icon: TablerIcons.building,
                label: AppStrings.loungeVenue.tr(),
                value: hasLounge ? loungeName : '—',
                trailing: onOpenDirections != null
                    ? AppButton(
                        variant: AppButtonVariant.soft,
                        size: AppButtonSize.compact,
                        content: ButtonContent(
                          label: AppStrings.getDirections.tr(),
                          icon: const Icon(TablerIcons.map_pin, size: 16),
                        ),
                        behavior: ButtonBehavior.tap(onTap: onOpenDirections),
                      )
                    : null,
              ),
              Divider(color: tokens.border, height: AppSpacingTokens.s24),
              _OverviewInfoRow(
                icon: TablerIcons.calendar_event,
                label: AppStrings.tournamentDate.tr(),
                value: formattedDate,
              ),
              Divider(color: tokens.border, height: AppSpacingTokens.s24),
              _OverviewInfoRow(
                icon: TablerIcons.ticket,
                label: AppStrings.entryFee.tr(),
                customValue: isPaid
                    ? PriceWidget(
                        price: tournament.entryFee,
                        size: KazmoMoneySize.compact,
                        color: tokens.ink,
                      )
                    : AppText(
                        text: AppStrings.freeEntry.tr(),
                        variant: AppTextVariant.bodyStrong,
                        color: tokens.success,
                      ),
                trailing: PlaySpotStatusPill(
                  label: isPaymentApproved
                      ? AppStrings.confirmed.tr()
                      : isPaid
                      ? AppStrings.entryFee.tr()
                      : AppStrings.freeEntry.tr(),
                  tone: isPaymentApproved || !isPaid
                      ? PlaySpotStatusTone.success
                      : PlaySpotStatusTone.warning,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacingTokens.s12),
        _PlayersSummaryCard(
          tournament: tournament,
          userParticipant: userParticipant,
        ),
        const SizedBox(height: AppSpacingTokens.s12),
        PlaySpotSurfaceCard(
          tone: PlaySpotCardTone.subtle,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(TablerIcons.clock_check, size: 18, color: tokens.ink2),
              const SizedBox(width: AppSpacingTokens.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: AppStrings.tournamentRules.tr(),
                      variant: AppTextVariant.bodyStrong,
                      color: tokens.ink,
                    ),
                    const SizedBox(height: AppSpacingTokens.s4),
                    AppText(
                      text: checkInNote,
                      variant: AppTextVariant.caption,
                      color: tokens.ink2,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OverviewInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String? value;
  final Widget? customValue;
  final Widget? trailing;

  const _OverviewInfoRow({
    required this.icon,
    required this.label,
    this.value,
    this.customValue,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final resolvedTrailing = trailing;
    final resolvedCustomValue = customValue;

    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: tokens.surfaceSubtle,
            borderRadius: AppRadiusTokens.controlBorderRadius,
          ),
          child: Icon(icon, size: 18, color: tokens.accent),
        ),
        const SizedBox(width: AppSpacingTokens.s12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                text: label,
                variant: AppTextVariant.caption,
                color: tokens.ink2,
              ),
              const SizedBox(height: AppSpacingTokens.s4),
              resolvedCustomValue ??
                  AppText(
                    text: value ?? '—',
                    variant: AppTextVariant.bodyStrong,
                    color: tokens.ink,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
            ],
          ),
        ),
        if (resolvedTrailing != null) ...[
          const SizedBox(width: AppSpacingTokens.s8),
          resolvedTrailing,
        ],
      ],
    );
  }
}

class _PlayersSummaryCard extends StatelessWidget {
  final TournamentEntity tournament;
  final TournamentParticipantEntity? userParticipant;

  const _PlayersSummaryCard({required this.tournament, this.userParticipant});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final locale = context.locale.toString();
    final bracketSize = tournament.bracketSize > 0
        ? tournament.bracketSize
        : tournament.maxParticipants;
    final registered = tournament.registeredParticipantsCount;
    final remaining = (bracketSize - registered).clamp(0, bracketSize);
    final progress = bracketSize > 0
        ? (registered / bracketSize).clamp(0.0, 1.0)
        : 0.0;
    final closesAt = tournament.registrationClosesAt;
    final checkInOpens = tournament.checkInOpensAt;
    final checkInCloses = tournament.checkInClosesAt;

    final visibleAvatars = registered.clamp(0, 5);
    final overflowCount = registered > 5 ? registered - 5 : 0;

    return PlaySpotSurfaceCard(
      tone: PlaySpotCardTone.padded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: AppText(
                  text: AppStrings.maxParticipants.tr(),
                  variant: AppTextVariant.subheading,
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                ),
              ),
              PlaySpotStatusPill(
                label: '$remaining ${AppStrings.remainingSeats.tr()}',
                tone: remaining > 0
                    ? PlaySpotStatusTone.success
                    : PlaySpotStatusTone.danger,
              ),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          Row(
            children: [
              if (visibleAvatars > 0) ...[
                _OverlappingAvatarStack(
                  count: visibleAvatars,
                  overflowCount: overflowCount,
                  userParticipant: userParticipant,
                ),
                const SizedBox(width: AppSpacingTokens.s12),
              ],
              Expanded(
                child: Directionality(
                  textDirection: ui.TextDirection.ltr,
                  child: AppText(
                    text: '$registered / $bracketSize',
                    variant: AppTextVariant.bodyStrong,
                    color: tokens.ink,
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          KazmoProgressBar(value: progress),
          if (closesAt != null) ...[
            const SizedBox(height: AppSpacingTokens.s12),
            AppText(
              text:
                  '${AppStrings.registrationClosesAt.tr()}: ${DateFormat.yMMMd(locale).add_jm().format(closesAt)}',
              variant: AppTextVariant.caption,
              color: tokens.ink2,
            ),
          ],
          if (checkInOpens != null) ...[
            const SizedBox(height: AppSpacingTokens.s4),
            AppText(
              text: checkInCloses != null
                  ? '${AppStrings.checkInWindow.tr()}: ${DateFormat.jm(locale).format(checkInOpens)} - ${DateFormat.jm(locale).format(checkInCloses)}'
                  : '${AppStrings.checkInWindow.tr()}: ${DateFormat.jm(locale).format(checkInOpens)}',
              variant: AppTextVariant.caption,
              color: tokens.ink2,
            ),
          ],
        ],
      ),
    );
  }
}

class _OverlappingAvatarStack extends StatelessWidget {
  final int count;
  final int overflowCount;
  final TournamentParticipantEntity? userParticipant;

  const _OverlappingAvatarStack({
    required this.count,
    required this.overflowCount,
    this.userParticipant,
  });

  static const double _avatarSize = AppComponentTokens.mobileAvatarXs;
  static const double _overlap = 7.0;
  static const double _borderWidth = 2.0;

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final totalItems = count + (overflowCount > 0 ? 1 : 0);
    final step = _avatarSize - _overlap;
    final totalWidth = _avatarSize + (totalItems - 1) * step;
    final tones = [
      KazmoAvatarTone.accent,
      KazmoAvatarTone.purple,
      KazmoAvatarTone.soft,
      KazmoAvatarTone.accent,
      KazmoAvatarTone.soft,
    ];

    return SizedBox(
      width: totalWidth,
      height: _avatarSize,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (var i = 0; i < count; i++)
            PositionedDirectional(
              start: i * step,
              top: 0,
              child: Container(
                width: _avatarSize,
                height: _avatarSize,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: tokens.surface,
                    width: _borderWidth,
                  ),
                ),
                child: KazmoAvatar(
                  size: _avatarSize - (_borderWidth * 2),
                  initials:
                      i == 0 &&
                          (userParticipant?.userName?.trim().isNotEmpty ??
                              false)
                      ? (userParticipant?.userName?.trim() ?? 'P')
                            .substring(0, 1)
                            .toUpperCase()
                      : 'P${i + 1}',
                  tone: tones[i % tones.length],
                ),
              ),
            ),
          if (overflowCount > 0)
            PositionedDirectional(
              start: count * step,
              top: 0,
              child: Container(
                width: _avatarSize,
                height: _avatarSize,
                decoration: BoxDecoration(
                  color: tokens.surfaceSubtle,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: tokens.surface,
                    width: _borderWidth,
                  ),
                ),
                alignment: Alignment.center,
                child: Directionality(
                  textDirection: ui.TextDirection.ltr,
                  child: AppText(
                    text: '+$overflowCount',
                    variant: AppTextVariant.overline,
                    color: tokens.ink2,
                    style: const TextStyle(
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
