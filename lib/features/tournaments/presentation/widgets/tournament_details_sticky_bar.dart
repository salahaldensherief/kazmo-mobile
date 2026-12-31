import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/buttons/app_button.dart';
import '../../../../art_core/widgets/buttons/res/button_behavior.dart';
import '../../../../art_core/widgets/buttons/res/button_content.dart';
import '../../../../art_core/widgets/feedback/kazmo_alert.dart';
import '../../../../art_core/widgets/layout/sticky_bottom_bar.dart';
import '../../../../art_core/widgets/text/app_text.dart';
import '../../../../art_core/widgets/text/price_widget.dart';
import '../../domain/entities/tournament_entity.dart';
import '../tournament_details/tournament_details_cubit.dart';
import '../tournament_details/tournament_details_state.dart';

/// KAZMO v2 sticky bottom action bar for [TournamentDetailsScreen].
class TournamentDetailsStickyBar extends StatelessWidget {
  final TournamentDetailsState state;
  final ValueChanged<bool> onOpenPaymentModal;
  final VoidCallback onConfirmWithdrawal;
  final VoidCallback? onOpenDirections;
  final ValueChanged<String>? onOpenMatch;

  const TournamentDetailsStickyBar({
    super.key,
    required this.state,
    required this.onOpenPaymentModal,
    required this.onConfirmWithdrawal,
    this.onOpenDirections,
    this.onOpenMatch,
  });

  @override
  Widget build(BuildContext context) {
    final tournament = state.tournament;
    if (tournament == null) return const SizedBox.shrink();

    final content = _buildContent(context, tournament);
    if (content == null) return const SizedBox.shrink();

    return StickyBottomBar(child: content);
  }

  Widget? _buildContent(BuildContext context, TournamentEntity tournament) {
    final tokens = AppColorTokens.of(context);
    final participant = state.userParticipant;
    final regClosesAt = tournament.registrationClosesAt;
    final isRegistrationClosed =
        (regClosesAt != null && DateTime.now().isAfter(regClosesAt)) ||
        tournament.status == TournamentStatus.registrationClosed ||
        tournament.status == TournamentStatus.completed ||
        tournament.status == TournamentStatus.cancelled;

    if (participant != null &&
        (participant.status == ParticipantStatus.expired ||
            participant.status == ParticipantStatus.withdrawn ||
            participant.status == ParticipantStatus.cancelled ||
            participant.status == ParticipantStatus.eliminated ||
            participant.status == ParticipantStatus.noShow)) {
      final statusLabel = participant.status == ParticipantStatus.withdrawn
          ? AppStrings.withdrawSuccess.tr()
          : participant.status.toLocalizedName();
      if (tournament.status == TournamentStatus.registrationOpen &&
          !isRegistrationClosed) {
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KazmoAlert(
              tone: KazmoAlertTone.danger,
              icon: TablerIcons.info_circle,
              body: statusLabel,
            ),
            const SizedBox(height: AppSpacingTokens.s8),
            AppButton(
              variant: AppButtonVariant.primary,
              block: true,
              loading: state.isRegistering,
              content: ButtonContent(
                label: AppStrings.registerForTournament.tr(),
              ),
              behavior: ButtonBehavior.tap(
                onTap: () async {
                  final cubit = context.read<TournamentDetailsCubit>();
                  await cubit.registerForTournament();
                  if (!context.mounted) return;
                  if (tournament.entryFee > 0 &&
                      cubit.state.userParticipant != null) {
                    onOpenPaymentModal(false);
                  }
                },
              ),
            ),
          ],
        );
      }
      return KazmoAlert(
        tone: KazmoAlertTone.danger,
        icon: TablerIcons.info_circle,
        body: statusLabel,
      );
    }

    if (state.canCheckIn) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppButton(
            variant: AppButtonVariant.primary,
            block: true,
            loading: state.isCheckingIn,
            content: ButtonContent(label: AppStrings.checkIn.tr()),
            behavior: ButtonBehavior.tap(
              onTap: () => context.read<TournamentDetailsCubit>().checkIn(),
            ),
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          _SecondaryActionsRow(
            isWithdrawing: state.isWithdrawing,
            onOpenDirections: onOpenDirections,
            onConfirmWithdrawal: onConfirmWithdrawal,
          ),
        ],
      );
    }

    if (participant != null && participant.checkedIn) {
      final activeMatch = state.matches.cast<TournamentMatchEntity?>().firstWhere(
        (m) =>
            m != null &&
            (m.player1Id == participant.id || m.player2Id == participant.id) &&
            (m.status == MatchStatus.inProgress ||
                m.status == MatchStatus.pendingConfirmation ||
                m.status == MatchStatus.disputed ||
                m.status == MatchStatus.scheduled),
        orElse: () => null,
      );
      final openMatch = onOpenMatch;
      if (activeMatch != null && openMatch != null) {
        return AppButton(
          variant: AppButtonVariant.primary,
          block: true,
          content: ButtonContent(
            label: AppStrings.goToMyMatch.tr(),
            icon: const Icon(TablerIcons.swords, size: 18),
          ),
          behavior: ButtonBehavior.tap(
            onTap: () => openMatch(activeMatch.id),
          ),
        );
      }
      return null;
    }

    if (participant != null &&
        participant.status == ParticipantStatus.pendingPayment &&
        participant.paymentStatus == PaymentStatus.unpaid) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KazmoAlert(
            tone: KazmoAlertTone.warning,
            icon: TablerIcons.clock,
            body: AppStrings.tournamentPendingPaymentNotice.tr(),
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          AppButton(
            variant: AppButtonVariant.primary,
            block: true,
            loading: state.isSubmittingPayment,
            content: ButtonContent(label: AppStrings.uploadReceipt.tr()),
            behavior: ButtonBehavior.tap(
              onTap: () => onOpenPaymentModal(false),
            ),
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          _SecondaryActionsRow(
            isWithdrawing: state.isWithdrawing,
            onOpenDirections: onOpenDirections,
            onConfirmWithdrawal: onConfirmWithdrawal,
          ),
        ],
      );
    }

    if (participant != null &&
        participant.paymentStatus == PaymentStatus.rejected) {
      final reason = participant.paymentRejectionReason?.trim();
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KazmoAlert(
            tone: KazmoAlertTone.danger,
            icon: TablerIcons.alert_circle,
            title: AppStrings.paymentRejected.tr(),
            body: (reason != null && reason.isNotEmpty)
                ? AppStrings.paymentRejectedReason.tr(args: [reason])
                : AppStrings.uploadReceipt.tr(),
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          AppButton(
            variant: AppButtonVariant.primary,
            block: true,
            loading: state.isSubmittingPayment,
            content: ButtonContent(label: AppStrings.uploadReceipt.tr()),
            behavior: ButtonBehavior.tap(onTap: () => onOpenPaymentModal(true)),
          ),
        ],
      );
    }

    if (participant != null &&
        participant.paymentStatus == PaymentStatus.pending) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KazmoAlert(
            tone: KazmoAlertTone.warning,
            icon: TablerIcons.clock,
            body: AppStrings.manualTransfer.tr(),
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          _SecondaryActionsRow(
            isWithdrawing: state.isWithdrawing,
            onOpenDirections: onOpenDirections,
            onConfirmWithdrawal: onConfirmWithdrawal,
          ),
        ],
      );
    }

    if (participant != null &&
        participant.status == ParticipantStatus.confirmed) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KazmoAlert(
            tone: KazmoAlertTone.success,
            icon: TablerIcons.circle_check,
            body: AppStrings.tournamentConfirmedNotice.tr(),
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          _SecondaryActionsRow(
            isWithdrawing: state.isWithdrawing,
            onOpenDirections: onOpenDirections,
            onConfirmWithdrawal: onConfirmWithdrawal,
          ),
        ],
      );
    }

    if (participant != null &&
        participant.status == ParticipantStatus.waitlist) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KazmoAlert(
            tone: KazmoAlertTone.warning,
            icon: TablerIcons.hourglass,
            body: AppStrings.tournamentWaitlistNotice.tr(),
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          _SecondaryActionsRow(
            isWithdrawing: state.isWithdrawing,
            onOpenDirections: onOpenDirections,
            onConfirmWithdrawal: onConfirmWithdrawal,
          ),
        ],
      );
    }

    if (participant == null &&
        tournament.status == TournamentStatus.registrationOpen &&
        !isRegistrationClosed) {
      return Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                AppText(
                  text: AppStrings.entryFee.tr(),
                  variant: AppTextVariant.overline,
                  color: tokens.ink2,
                ),
                if (tournament.entryFee > 0)
                  PriceWidget(
                    price: tournament.entryFee,
                    size: KazmoMoneySize.price,
                    color: tokens.ink,
                  )
                else
                  AppText(
                    text: AppStrings.freeEntry.tr(),
                    variant: AppTextVariant.price,
                    color: tokens.ink,
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s12),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 160),
            child: AppButton(
              variant: AppButtonVariant.primary,
              loading: state.isRegistering,
              content: ButtonContent(
                label: AppStrings.registerForTournament.tr(),
              ),
              behavior: ButtonBehavior.tap(
                onTap: () async {
                  final cubit = context.read<TournamentDetailsCubit>();
                  await cubit.registerForTournament();
                  if (!context.mounted) return;
                  if (tournament.entryFee > 0 &&
                      cubit.state.userParticipant != null) {
                    onOpenPaymentModal(false);
                  }
                },
              ),
            ),
          ),
        ],
      );
    }

    return null;
  }
}

class _SecondaryActionsRow extends StatelessWidget {
  final bool isWithdrawing;
  final VoidCallback? onOpenDirections;
  final VoidCallback onConfirmWithdrawal;

  const _SecondaryActionsRow({
    required this.isWithdrawing,
    required this.onOpenDirections,
    required this.onConfirmWithdrawal,
  });

  @override
  Widget build(BuildContext context) {
    final directions = onOpenDirections;
    return Row(
      children: [
        if (directions != null) ...[
          Expanded(
            child: AppButton(
              variant: AppButtonVariant.secondary,
              block: true,
              content: ButtonContent(
                label: AppStrings.getDirections.tr(),
                icon: const Icon(TablerIcons.map_pin, size: 18),
              ),
              behavior: ButtonBehavior.tap(onTap: directions),
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s8),
        ],
        Expanded(
          child: AppButton(
            variant: AppButtonVariant.dangerOutline,
            block: true,
            loading: isWithdrawing,
            content: ButtonContent(
              label: AppStrings.withdrawFromTournament.tr(),
            ),
            behavior: ButtonBehavior.tap(
              isEnabled: !isWithdrawing,
              onTap: onConfirmWithdrawal,
            ),
          ),
        ),
      ],
    );
  }
}
