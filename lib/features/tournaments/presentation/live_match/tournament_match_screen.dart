import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/badges/play_spot_status_pill.dart';
import '../../../../art_core/widgets/buttons/app_button.dart';
import '../../../../art_core/widgets/buttons/res/button_behavior.dart';
import '../../../../art_core/widgets/buttons/res/button_content.dart';
import '../../../../art_core/widgets/cards/play_spot_surface_card.dart';
import '../../../../art_core/widgets/feedback/kazmo_alert.dart';
import '../../../../art_core/widgets/layout/app_dialog.dart';
import '../../../../art_core/widgets/layout/app_state_view.dart';
import '../../../../art_core/widgets/navigation/kazmo_app_bar.dart';
import '../../../../art_core/widgets/notifications/game_hud_toast.dart';
import '../../../../art_core/widgets/shimmer/kazmo_skeleton.dart';
import '../../../../art_core/widgets/text/app_text.dart';
import '../../domain/entities/tournament_entity.dart';
import '../widgets/kazmo_match_scoreboard.dart';
import '../widgets/match_countdown_timer.dart';
import '../widgets/tournament_match_dispute_sheet.dart';
import '../widgets/tournament_match_result_card.dart';
import 'tournament_match_cubit.dart';
import 'tournament_match_state.dart';

class TournamentMatchScreen extends StatefulWidget {
  final String tournamentId;
  final String matchId;

  const TournamentMatchScreen({
    super.key,
    required this.tournamentId,
    required this.matchId,
  });

  @override
  State<TournamentMatchScreen> createState() => _TournamentMatchScreenState();
}

class _TournamentMatchScreenState extends State<TournamentMatchScreen> {
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    context.read<TournamentMatchCubit>().loadMatch(
      tournamentId: widget.tournamentId,
      matchId: widget.matchId,
    );
  }

  Future<XFile?> _pickProofImage(ImageSource source) async {
    try {
      return await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1200,
      );
    } on Object catch (e) {
      if (mounted) {
        GameHudToast.show(
          context,
          AppStrings.errorPickingImage.tr(args: ['$e']),
          type: ToastType.error,
        );
      }
      return null;
    }
  }

  Future<void> _handlePickProof(ImageSource source) async {
    final picked = await _pickProofImage(source);
    if (picked != null && mounted) {
      context.read<TournamentMatchCubit>().setProofFile(picked);
    }
  }

  void _openDisputeSheet(BuildContext context, XFile? currentProof) {
    final cubit = context.read<TournamentMatchCubit>();
    TournamentMatchDisputeSheet.show(
      context: context,
      initialProofFile: currentProof,
      onPickImage: _pickProofImage,
      onProofChanged: cubit.setProofFile,
      onSubmitDispute: cubit.disputeResult,
    );
  }

  void _handleStateMessages(BuildContext context, TournamentMatchState state) {
    final errorMessage = state.errorMessage;
    if (errorMessage != null) {
      GameHudToast.show(context, errorMessage, type: ToastType.error);
    }
    final successMessage = state.successMessage;
    if (successMessage != null) {
      if (successMessage == 'resultSubmittedSuccess') {
        AppDialog.show(
          context,
          type: AppDialogType.success,
          title: AppStrings.resultSubmittedSuccess,
          description: AppStrings.pendingConfirmation,
          confirmText: AppStrings.done,
        );
      } else {
        GameHudToast.show(
          context,
          successMessage.tr(),
          type: ToastType.success,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return BlocListener<TournamentMatchCubit, TournamentMatchState>(
      listenWhen: (previous, current) =>
          previous.errorMessage != current.errorMessage ||
          previous.successMessage != current.successMessage,
      listener: _handleStateMessages,
      child: Scaffold(
        backgroundColor: tokens.canvas,
        body: SafeArea(
          child: BlocBuilder<TournamentMatchCubit, TournamentMatchState>(
            buildWhen: (previous, current) =>
                previous.status != current.status ||
                previous.match != current.match ||
                previous.currentParticipantId != current.currentParticipantId ||
                previous.player1Score != current.player1Score ||
                previous.player2Score != current.player2Score ||
                previous.proofFile != current.proofFile ||
                previous.isSubmittingResult != current.isSubmittingResult ||
                previous.isConfirmingResult != current.isConfirmingResult ||
                previous.isSubmittingDispute != current.isSubmittingDispute,
            builder: (context, state) {
              final match = state.match;
              final roundTitle = match != null && match.roundNumber > 0
                  ? AppStrings.round.tr(args: ['${match.roundNumber}'])
                  : AppStrings.matchDetails.tr();
              final isLive = match?.status == MatchStatus.inProgress;

              return Column(
                children: [
                  KazmoAppBar(
                    title: roundTitle,
                    end: isLive
                        ? PlaySpotStatusPill(
                            label: AppStrings.live.tr(),
                            tone: PlaySpotStatusTone.danger,
                            showDot: true,
                          )
                        : null,
                  ),
                  Expanded(
                    child: _buildBody(context: context, state: state),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildBody({
    required BuildContext context,
    required TournamentMatchState state,
  }) {
    if (state.status == MatchScreenStatus.loading && state.match == null) {
      return const KazmoSkeleton(variant: KazmoSkeletonVariant.page);
    }

    final match = state.match;
    if (match == null) {
      if (state.status == MatchScreenStatus.failure) {
        return KazmoErrorState(
          title: state.errorMessage ?? AppStrings.somethingWentWrong,
          onRetry: () => context.read<TournamentMatchCubit>().loadMatch(
            tournamentId: widget.tournamentId,
            matchId: widget.matchId,
          ),
        );
      }
      return const KazmoEmptyState(title: AppStrings.noResults);
    }

    final tokens = AppColorTokens.of(context);
    final cubit = context.read<TournamentMatchCubit>();
    String? currentUserId;
    try {
      currentUserId = Supabase.instance.client.auth.currentUser?.id;
    } on Object {
      currentUserId = null;
    }
    final currentParticipantId = state.currentParticipantId;
    final isPlayer1 =
        (currentParticipantId != null &&
            currentParticipantId == match.player1Id) ||
        (currentUserId != null && currentUserId == match.player1Id);
    final isPlayer2 =
        (currentParticipantId != null &&
            currentParticipantId == match.player2Id) ||
        (currentUserId != null && currentUserId == match.player2Id);
    final isParticipant = isPlayer1 || isPlayer2;
    final isSubmitter =
        (currentUserId != null && currentUserId == match.submittedBy) ||
        (currentParticipantId != null &&
            currentParticipantId == match.submittedBy);
    final canConfirmOrDispute = isParticipant && !isSubmitter;

    final isEditable =
        match.status == MatchStatus.inProgress ||
        match.status == MatchStatus.scheduled;
    final p1Name = match.player1Name ?? AppStrings.player1.tr();
    final p2Name = match.player2Name ?? AppStrings.player2.tr();
    final deadline = match.confirmationDeadline;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacingTokens.s16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (match.stationNumber != null) ...[
            PlaySpotSurfaceCard(
              tone: PlaySpotCardTone.padded,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AppText(
                          text: AppStrings.roomStation.tr(),
                          variant: AppTextVariant.overline,
                          color: tokens.ink2,
                        ),
                        const SizedBox(height: AppSpacingTokens.s4),
                        AppText(
                          text: '#${match.stationNumber}',
                          variant: AppTextVariant.subheading,
                          fontWeight: FontWeight.w700,
                          color: tokens.ink,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacingTokens.s12),
          ],
          if (match.status == MatchStatus.pendingConfirmation &&
              deadline != null) ...[
            MatchCountdownTimer(
              deadline: deadline,
              onExpired: canConfirmOrDispute ? cubit.confirmResult : null,
            ),
            const SizedBox(height: AppSpacingTokens.s12),
          ],
          KazmoMatchScoreboard(
            player1Name: p1Name,
            player1Avatar: match.player1Avatar,
            player2Name: p2Name,
            player2Avatar: match.player2Avatar,
            player1Score: state.player1Score,
            player2Score: state.player2Score,
            isEditable: isEditable && isParticipant,
            onDecrementPlayer1: () => cubit.updatePlayer1Score(
              (state.player1Score - 1).clamp(0, 999),
            ),
            onIncrementPlayer1: () =>
                cubit.updatePlayer1Score(state.player1Score + 1),
            onDecrementPlayer2: () => cubit.updatePlayer2Score(
              (state.player2Score - 1).clamp(0, 999),
            ),
            onIncrementPlayer2: () =>
                cubit.updatePlayer2Score(state.player2Score + 1),
          ),
          const SizedBox(height: AppSpacingTokens.s16),
          if (isEditable)
            TournamentMatchResultCard(
              isPlayer1Winning: isPlayer2
                  ? state.player2Score > state.player1Score
                  : state.player1Score > state.player2Score,
              isPlayer2Winning: isPlayer2
                  ? state.player1Score > state.player2Score
                  : state.player2Score > state.player1Score,
              canSubmit: isParticipant,
              disabledReason: isParticipant
                  ? null
                  : AppStrings.matchParticipantsOnly.tr(),
              proofFile: state.proofFile,
              isSubmittingResult: state.isSubmittingResult,
              isSubmittingDispute: state.isSubmittingDispute,
              onSelectWon: () {
                if (isPlayer2) {
                  if (state.player2Score <= state.player1Score) {
                    cubit.updatePlayer2Score(
                      (state.player1Score + 1).clamp(1, 999),
                    );
                  }
                } else if (state.player1Score <= state.player2Score) {
                  cubit.updatePlayer1Score(
                    (state.player2Score + 1).clamp(1, 999),
                  );
                }
              },
              onSelectLost: () {
                if (isPlayer2) {
                  if (state.player1Score <= state.player2Score) {
                    cubit.updatePlayer1Score(
                      (state.player2Score + 1).clamp(1, 999),
                    );
                  }
                } else if (state.player2Score <= state.player1Score) {
                  cubit.updatePlayer2Score(
                    (state.player1Score + 1).clamp(1, 999),
                  );
                }
              },
              onPickProofSource: _handlePickProof,
              onClearProof: () => cubit.setProofFile(null),
              onSubmitResult: cubit.submitResult,
              onOpenDispute: () => _openDisputeSheet(context, state.proofFile),
            ),
          if (match.status == MatchStatus.pendingConfirmation) ...[
            if (!canConfirmOrDispute) ...[
              KazmoAlert(
                tone: KazmoAlertTone.info,
                icon: Icons.hourglass_top_rounded,
                body: isSubmitter
                    ? AppStrings.awaitingOpponentConfirmation.tr()
                    : AppStrings.matchParticipantsOnly.tr(),
              ),
              const SizedBox(height: AppSpacingTokens.s8),
            ],
            AppButton(
              variant: AppButtonVariant.success,
              block: true,
              loading: state.isConfirmingResult,
              content: ButtonContent(label: AppStrings.confirmResult.tr()),
              behavior: ButtonBehavior.tap(
                isEnabled: canConfirmOrDispute && !state.isConfirmingResult,
                onTap: canConfirmOrDispute ? cubit.confirmResult : null,
              ),
            ),
            const SizedBox(height: AppSpacingTokens.s8),
            AppButton(
              variant: AppButtonVariant.danger,
              block: true,
              loading: state.isSubmittingDispute,
              content: ButtonContent(label: AppStrings.disputeResult.tr()),
              behavior: ButtonBehavior.tap(
                isEnabled: canConfirmOrDispute && !state.isSubmittingDispute,
                onTap: canConfirmOrDispute
                    ? () => _openDisputeSheet(context, state.proofFile)
                    : null,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
