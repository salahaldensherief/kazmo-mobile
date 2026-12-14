import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/router/router_keys.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/cards/kazmo_stat_tile.dart';
import '../../../../art_core/widgets/layout/app_refresh_indicator.dart';
import '../../../../art_core/widgets/layout/app_state_view.dart';
import '../../../../art_core/widgets/navigation/kazmo_app_bar.dart';
import '../../../../art_core/widgets/shimmer/kazmo_skeleton.dart';
import '../../../../art_core/widgets/text/app_text.dart';
import '../../domain/entities/tournament_entity.dart';
import '../../domain/entities/user_tournament_participation_entity.dart';
import '../widgets/tournament_history_card.dart';
import 'tournament_history_cubit.dart';
import 'tournament_history_state.dart';

class TournamentHistoryScreen extends StatefulWidget {
  const TournamentHistoryScreen({super.key});

  @override
  State<TournamentHistoryScreen> createState() =>
      _TournamentHistoryScreenState();
}

class _TournamentHistoryScreenState extends State<TournamentHistoryScreen> {
  @override
  void initState() {
    super.initState();
    context.read<TournamentHistoryCubit>().loadHistory();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Scaffold(
      backgroundColor: tokens.canvas,
      body: SafeArea(
        child: Column(
          children: [
            KazmoAppBar(
              title: AppStrings.myTournamentHistory.tr(),
              onBack: () => Navigator.of(context).maybePop(),
            ),
            Expanded(
              child:
                  BlocBuilder<TournamentHistoryCubit, TournamentHistoryState>(
                    buildWhen: (prev, curr) =>
                        prev.status != curr.status ||
                        prev.participations != curr.participations ||
                        prev.errorMessage != curr.errorMessage,
                    builder: (context, state) {
                      if (state.status == TournamentHistoryStatus.loading) {
                        return const Padding(
                          padding: EdgeInsets.all(AppSpacingTokens.s16),
                          child: KazmoSkeleton(
                            variant: KazmoSkeletonVariant.list,
                            rows: 3,
                          ),
                        );
                      }

                      if (state.status == TournamentHistoryStatus.failure) {
                        return KazmoErrorState(
                          title:
                              state.errorMessage ??
                              AppStrings.somethingWentWrong,
                          onRetry: () => context
                              .read<TournamentHistoryCubit>()
                              .loadHistory(),
                        );
                      }

                      if (state.participations.isEmpty) {
                        return LayoutBuilder(
                          builder: (context, constraints) =>
                              AppRefreshIndicator(
                                onRefresh: () => context
                                    .read<TournamentHistoryCubit>()
                                    .loadHistory(),
                                child: ListView(
                                  physics:
                                      const AlwaysScrollableScrollPhysics(),
                                  children: [
                                    SizedBox(
                                      height: constraints.maxHeight,
                                      child: const KazmoEmptyState(
                                        title: AppStrings.noResults,
                                        icon: TablerIcons.trophy_off,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                        );
                      }

                      return _HistoryContentList(
                        participations: state.participations,
                        onRefresh: () => context
                            .read<TournamentHistoryCubit>()
                            .loadHistory(),
                        onOpenTournament: (tournamentId) => context.pushNamed(
                          RouterKeys.tournamentDetails,
                          pathParameters: {'id': tournamentId},
                        ),
                      );
                    },
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HistoryContentList extends StatelessWidget {
  final List<UserTournamentParticipationEntity> participations;
  final Future<void> Function() onRefresh;
  final ValueChanged<String> onOpenTournament;

  const _HistoryContentList({
    required this.participations,
    required this.onRefresh,
    required this.onOpenTournament,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final locale = context.locale.toString();
    final totalCount = participations.length;
    final completedCount = participations
        .where((p) => p.tournament?.status == TournamentStatus.completed)
        .length;
    final confirmedCount = participations
        .where(
          (p) =>
              p.participant.checkedIn ||
              p.participant.status == ParticipantStatus.confirmed,
        )
        .length;

    final grouped = <String, List<UserTournamentParticipationEntity>>{};
    for (final item in participations) {
      final date = item.participant.createdAt ?? item.tournament?.startDate;
      final monthKey = date != null
          ? DateFormat.yMMMM(locale).format(date)
          : AppStrings.tournaments.tr();
      grouped.putIfAbsent(monthKey, () => []).add(item);
    }

    return AppRefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacingTokens.s16),
        children: [
          Row(
            children: [
              Expanded(
                child: KazmoStatTile(
                  value: '$totalCount',
                  label: AppStrings.tournaments.tr(),
                  accent: true,
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s8),
              Expanded(
                child: KazmoStatTile(
                  value: '$completedCount',
                  label: AppStrings.tournamentCompleted.tr(),
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s8),
              Expanded(
                child: KazmoStatTile(
                  value: '$confirmedCount',
                  label: AppStrings.confirmed.tr(),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s16),
          for (final entry in grouped.entries) ...[
            AppText(
              text: entry.key,
              variant: AppTextVariant.overline,
              color: tokens.ink2,
            ),
            const SizedBox(height: AppSpacingTokens.s8),
            for (final item in entry.value) ...[
              TournamentHistoryCard(
                item: item,
                onTap: () {
                  final tournamentId = item.tournament?.id;
                  if (tournamentId != null) {
                    onOpenTournament(tournamentId);
                  }
                },
              ),
              const SizedBox(height: AppSpacingTokens.s12),
            ],
          ],
        ],
      ),
    );
  }
}
