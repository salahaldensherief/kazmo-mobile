import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/router/router_keys.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_radius_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/controls/kazmo_segmented_control.dart';
import '../../../../art_core/widgets/layout/app_dialog.dart';
import '../../../../art_core/widgets/layout/app_state_view.dart';
import '../../../../art_core/widgets/navigation/kazmo_app_bar.dart';
import '../../../../art_core/widgets/notifications/game_hud_toast.dart';
import '../../../../art_core/widgets/shimmer/base_shimmer.dart';
import '../../../../art_core/widgets/shimmer/kazmo_skeleton.dart';
import '../../domain/entities/tournament_entity.dart';
import '../bracket/tournament_bracket_view.dart';
import '../widgets/tournament_details_hero.dart';
import '../widgets/tournament_details_overview_section.dart';
import '../widgets/tournament_details_payment_sheet.dart';
import '../widgets/tournament_details_sticky_bar.dart';
import 'tournament_details_cubit.dart';
import 'tournament_details_state.dart';
import 'widgets/tournament_prize_podium_card.dart';
import 'widgets/tournament_prizes_tab.dart';

class TournamentDetailsScreen extends StatefulWidget {
  final String tournamentId;

  const TournamentDetailsScreen({super.key, required this.tournamentId});

  @override
  State<TournamentDetailsScreen> createState() =>
      _TournamentDetailsScreenState();
}

class _TournamentDetailsScreenState extends State<TournamentDetailsScreen> {
  int _selectedSegment = 0;

  @override
  void initState() {
    super.initState();
    context.read<TournamentDetailsCubit>().init(widget.tournamentId);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return BlocListener<TournamentDetailsCubit, TournamentDetailsState>(
      listenWhen: (previous, current) =>
          previous.errorMessage != current.errorMessage ||
          previous.successMessage != current.successMessage,
      listener: _handleStateMessages,
      child: Scaffold(
        backgroundColor: tokens.canvas,
        body: BlocBuilder<TournamentDetailsCubit, TournamentDetailsState>(
          buildWhen: (previous, current) =>
              previous.status != current.status ||
              previous.tournament != current.tournament ||
              previous.userParticipant != current.userParticipant ||
              previous.prizes != current.prizes ||
              previous.matches != current.matches ||
              previous.isRegistering != current.isRegistering ||
              previous.isSubmittingPayment != current.isSubmittingPayment ||
              previous.isCheckingIn != current.isCheckingIn ||
              previous.isWithdrawing != current.isWithdrawing,
          builder: (context, state) {
            if (state.status == TournamentDetailsStatus.loading &&
                state.tournament == null) {
              return const _TournamentDetailsLoadingView();
            }

            if (state.status == TournamentDetailsStatus.failure &&
                state.tournament == null) {
              return SafeArea(
                child: Column(
                  children: [
                    KazmoAppBar(title: AppStrings.tournamentDetails.tr()),
                    Expanded(
                      child: KazmoErrorState(
                        title:
                            state.errorMessage ?? AppStrings.somethingWentWrong,
                        onRetry: () => context
                            .read<TournamentDetailsCubit>()
                            .init(widget.tournamentId),
                      ),
                    ),
                  ],
                ),
              );
            }

            final tournament = state.tournament;
            if (tournament == null) {
              return const SizedBox.shrink();
            }

            final totalPrize = state.prizes.fold<double>(
              0.0,
              (sum, p) => sum + p.amount,
            );
            final hasDirections =
                (tournament.mapsLink?.trim().isNotEmpty ?? false) ||
                (tournament.latitude != null && tournament.longitude != null);

            return Stack(
              children: [
                Column(
                  children: [
                    TournamentDetailsHero(
                      tournament: tournament,
                      totalPrize: totalPrize,
                      onBack: () {
                        if (Navigator.canPop(context)) {
                          Navigator.of(context).maybePop();
                          return;
                        }
                        GoRouter.maybeOf(
                          context,
                        )?.goNamed(RouterKeys.home, extra: 0);
                      },
                      onShare: () => _shareTournament(tournament),
                    ),
                    Padding(
                      padding: const EdgeInsetsDirectional.fromSTEB(
                        AppSpacingTokens.s16,
                        AppSpacingTokens.s12,
                        AppSpacingTokens.s16,
                        AppSpacingTokens.s8,
                      ),
                      child: KazmoSegmentedControl(
                        labels: [
                          AppStrings.tournamentOverview.tr(),
                          AppStrings.tournamentBracket.tr(),
                          AppStrings.tournamentPrizes.tr(),
                        ],
                        selectedIndex: _selectedSegment,
                        onChanged: (index) =>
                            setState(() => _selectedSegment = index),
                      ),
                    ),
                    Expanded(
                      child: _buildSegmentBody(
                        context: context,
                        state: state,
                        tournament: tournament,
                        hasDirections: hasDirections,
                      ),
                    ),
                  ],
                ),
                TournamentDetailsStickyBar(
                  state: state,
                  onOpenPaymentModal: (isRetry) =>
                      _openPaymentSheet(context, state, tournament),
                  onConfirmWithdrawal: () => _confirmWithdrawal(context),
                  onOpenDirections: hasDirections
                      ? () => _openVenueMap(tournament)
                      : null,
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSegmentBody({
    required BuildContext context,
    required TournamentDetailsState state,
    required TournamentEntity tournament,
    required bool hasDirections,
  }) {
    return switch (_selectedSegment) {
      0 => SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacingTokens.s16,
          AppSpacingTokens.s8,
          AppSpacingTokens.s16,
          108,
        ),
        child: TournamentDetailsOverviewSection(
          tournament: tournament,
          userParticipant: state.userParticipant,
          onOpenDirections: hasDirections
              ? () => _openVenueMap(tournament)
              : null,
        ),
      ),
      1 => SingleChildScrollView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          0,
          AppSpacingTokens.s8,
          0,
          108,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TournamentBracketView(
              matches: state.matches,
              onMatchTap: (match) => context.pushNamed(
                RouterKeys.tournamentMatch,
                pathParameters: {'id': tournament.id, 'matchId': match.id},
              ),
            ),
            if (state.prizes.isNotEmpty) ...[
              const SizedBox(height: AppSpacingTokens.s16),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacingTokens.s16,
                ),
                child: TournamentPrizePodiumCard(prizes: state.prizes),
              ),
            ],
          ],
        ),
      ),
      _ => Padding(
        padding: const EdgeInsets.only(bottom: 108),
        child: TournamentPrizesTab(prizes: state.prizes),
      ),
    };
  }

  void _handleStateMessages(
    BuildContext context,
    TournamentDetailsState state,
  ) {
    final errorMsg = state.errorMessage;
    if (errorMsg != null) {
      GameHudToast.show(context, errorMsg, type: ToastType.error);
    }
    final successMsg = state.successMessage;
    if (successMsg != null) {
      if (successMsg == 'registeredSuccessfully') {
        final tournament = state.tournament;
        if (tournament != null) {
          AppDialog.show(
            context,
            barrierDismissible: false,
            type: AppDialogType.success,
            title: AppStrings.registeredSuccessfully,
            description: tournament.title,
            confirmText: AppStrings.close,
          );
        }
      } else {
        GameHudToast.show(context, successMsg.tr(), type: ToastType.success);
      }
    }
  }

  Future<void> _shareTournament(TournamentEntity tournament) async {
    final lounge = tournament.loungeName?.trim();
    final text = [
      tournament.title,
      tournament.game,
      if (lounge != null && lounge.isNotEmpty) lounge,
    ].join(' · ');
    try {
      await SharePlus.instance.share(ShareParams(text: text));
    } on Object {
      return;
    }
  }

  Future<void> _openVenueMap(TournamentEntity tournament) async {
    final link = tournament.mapsLink?.trim();
    final Uri? uri = (link != null && link.isNotEmpty)
        ? Uri.tryParse(link)
        : (tournament.latitude != null && tournament.longitude != null)
        ? Uri.parse(
            'https://www.google.com/maps/search/?api=1&query=${tournament.latitude},${tournament.longitude}',
          )
        : null;
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _openPaymentSheet(
    BuildContext context,
    TournamentDetailsState state,
    TournamentEntity tournament,
  ) {
    final cubit = context.read<TournamentDetailsCubit>();
    TournamentDetailsPaymentSheet.show(
      context: context,
      amount: tournament.entryFee,
      loungeId: tournament.loungeId ?? '',
      loungeName: tournament.loungeName ?? AppStrings.playSpot.tr(),
      paymentDeadline: state.userParticipant?.paymentDeadline,
      paymentDeadlineMinutes: tournament.paymentDeadlineMinutes,
      onConfirm: (method, receiptFile) {
        cubit.submitPayment(paymentMethod: method, receiptFile: receiptFile);
      },
    );
  }

  void _confirmWithdrawal(BuildContext context) {
    final cubit = context.read<TournamentDetailsCubit>();
    AppDialog.show(
      context,
      type: AppDialogType.confirm,
      title: AppStrings.withdrawFromTournament,
      description: AppStrings.withdrawConfirmation,
      confirmText: AppStrings.withdrawFromTournament,
      cancelText: AppStrings.cancel,
      onConfirm: cubit.withdrawFromTournament,
    );
  }
}

class _TournamentDetailsLoadingView extends StatelessWidget {
  const _TournamentDetailsLoadingView();

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      top: false,
      child: Column(
        children: [
          BaseShimmer(
            width: double.infinity,
            height: 250,
            borderRadius: AppRadiusTokens.heroBottom,
          ),
          Padding(
            padding: EdgeInsets.all(AppSpacingTokens.s16),
            child: KazmoSkeleton(variant: KazmoSkeletonVariant.list, rows: 2),
          ),
        ],
      ),
    );
  }
}
