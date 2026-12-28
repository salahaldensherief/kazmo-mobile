import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/router/router_keys.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/buttons/app_button.dart';
import '../../../../art_core/widgets/buttons/res/button_behavior.dart';
import '../../../../art_core/widgets/buttons/res/button_content.dart';
import '../../../../art_core/widgets/cards/play_spot_surface_card.dart';
import '../../../../art_core/widgets/chips/play_spot_filter_pill.dart';
import '../../../../art_core/widgets/feedback/kazmo_alert.dart';
import '../../../../art_core/widgets/layout/app_refresh_indicator.dart';
import '../../../../art_core/widgets/layout/app_state_view.dart';
import '../../../../art_core/widgets/navigation/kazmo_app_bar.dart';
import '../../../../art_core/widgets/shimmer/kazmo_skeleton.dart';
import '../../../../art_core/widgets/text/app_text.dart';
import '../../../../art_core/widgets/text_field/home_search_bar.dart';
import '../../domain/entities/tournament_entity.dart';
import '../widgets/kazmo_tournament_card.dart';
import '../widgets/tournaments_feed_app_bar_actions.dart';
import '../widgets/tournaments_feed_filter_sheet.dart';
import 'tournaments_feed_cubit.dart';
import 'tournaments_feed_state.dart';

class TournamentsFeedScreen extends StatefulWidget {
  const TournamentsFeedScreen({super.key});

  @override
  State<TournamentsFeedScreen> createState() => _TournamentsFeedScreenState();
}

class _TournamentsFeedScreenState extends State<TournamentsFeedScreen> {
  final TextEditingController _searchController = TextEditingController();

  static const List<String> _statusFilters = [
    'All',
    'registration_open',
    'check_in_open',
    'in_progress',
    'completed',
  ];

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_onSearchControllerChanged);
    context.read<TournamentsFeedCubit>().loadTournaments();
  }

  void _onSearchControllerChanged() {
    final cubit = context.read<TournamentsFeedCubit>();
    if (_searchController.text.isEmpty && cubit.state.searchQuery.isNotEmpty) {
      cubit.onSearchChanged('');
    }
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchControllerChanged);
    _searchController.dispose();
    super.dispose();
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
              title: AppStrings.tournaments.tr(),
              end: TournamentsFeedAppBarActions(
                onFilterTap: () => _showFilterSheet(context),
                onHistoryTap: () =>
                    context.pushNamed(RouterKeys.tournamentHistory),
              ),
            ),
            BlocSelector<TournamentsFeedCubit, TournamentsFeedState, bool>(
              selector: (state) => state.isLocationDisabled,
              builder: (context, isLocationDisabled) {
                if (!isLocationDisabled) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsetsDirectional.fromSTEB(
                    AppSpacingTokens.s16,
                    AppSpacingTokens.s4,
                    AppSpacingTokens.s16,
                    AppSpacingTokens.s8,
                  ),
                  child: KazmoAlert(
                    tone: KazmoAlertTone.info,
                    icon: TablerIcons.location_off,
                    body: AppStrings.enableLocationForNearbyTournaments.tr(),
                  ),
                );
              },
            ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacingTokens.s16,
                AppSpacingTokens.s8,
                AppSpacingTokens.s16,
                AppSpacingTokens.s8,
              ),
              child: HomeSearchBar(
                controller: _searchController,
                hint: AppStrings.searchTournamentsHint.tr(),
                onChanged: context.read<TournamentsFeedCubit>().onSearchChanged,
              ),
            ),
            BlocSelector<TournamentsFeedCubit, TournamentsFeedState, String?>(
              selector: (state) => state.selectedStatus,
              builder: (context, selectedStatus) {
                return SizedBox(
                  height: 48,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacingTokens.s16,
                    ),
                    scrollDirection: Axis.horizontal,
                    itemCount: _statusFilters.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: AppSpacingTokens.s8),
                    itemBuilder: (context, index) {
                      final status = _statusFilters[index];
                      final isSelected = (selectedStatus ?? 'All') == status;
                      return PlaySpotFilterPill(
                        label: _localizeStatus(status),
                        selected: isSelected,
                        onTap: () => context
                            .read<TournamentsFeedCubit>()
                            .filterByStatus(status == 'All' ? null : status),
                      );
                    },
                  ),
                );
              },
            ),
            _FeedSectionHeader(
              onClearFilters: () {
                _searchController.clear();
                context.read<TournamentsFeedCubit>().clearFilters();
              },
            ),
            Expanded(
              child: BlocBuilder<TournamentsFeedCubit, TournamentsFeedState>(
                buildWhen: (previous, current) =>
                    previous.status != current.status ||
                    previous.tournaments != current.tournaments ||
                    previous.errorMessage != current.errorMessage,
                builder: (context, state) {
                  if (state.status == TournamentsFeedStatus.loading &&
                      state.tournaments.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.all(AppSpacingTokens.s16),
                      child: KazmoSkeleton(
                        variant: KazmoSkeletonVariant.list,
                        rows: 2,
                      ),
                    );
                  }

                  if (state.status == TournamentsFeedStatus.failure &&
                      state.tournaments.isEmpty) {
                    return KazmoErrorState(
                      title:
                          state.errorMessage ?? AppStrings.somethingWentWrong,
                      onRetry: () => context
                          .read<TournamentsFeedCubit>()
                          .loadTournaments(isRefresh: true),
                    );
                  }

                  if (state.tournaments.isEmpty) {
                    final hasFilters =
                        state.selectedGame != null ||
                        state.selectedStatus != null ||
                        state.searchQuery.isNotEmpty;
                    return LayoutBuilder(
                      builder: (context, constraints) => AppRefreshIndicator(
                        onRefresh: () => context
                            .read<TournamentsFeedCubit>()
                            .loadTournaments(isRefresh: true),
                        child: ListView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          children: [
                            SizedBox(
                              height: constraints.maxHeight,
                              child: KazmoEmptyState(
                                title: AppStrings.noTournamentsFound,
                                subtitle: AppStrings.tournamentsAndEventsDesc
                                    .tr(),
                                icon: TablerIcons.trophy_off,
                                actionLabel: hasFilters
                                    ? AppStrings.clearTournamentFilters.tr()
                                    : null,
                                onAction: hasFilters
                                    ? () {
                                        _searchController.clear();
                                        context
                                            .read<TournamentsFeedCubit>()
                                            .clearFilters();
                                      }
                                    : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return _TournamentsFeedList(
                    tournaments: state.tournaments,
                    onRefresh: () => context
                        .read<TournamentsFeedCubit>()
                        .loadTournaments(isRefresh: true),
                    onOpenDetails: (tournament) => context.pushNamed(
                      RouterKeys.tournamentDetails,
                      pathParameters: {'id': tournament.id},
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

  void _showFilterSheet(BuildContext context) {
    final cubit = context.read<TournamentsFeedCubit>();
    TournamentsFeedFilterSheet.show(
      context: context,
      cubit: cubit,
      statusFilters: _statusFilters,
      localizeStatus: _localizeStatus,
      onClearFilters: () {
        _searchController.clear();
        cubit.clearFilters();
      },
    );
  }

  String _localizeStatus(String key) {
    return switch (key) {
      'All' => AppStrings.all.tr(),
      'registration_open' => AppStrings.registrationOpen.tr(),
      'check_in_open' => AppStrings.checkInOpen.tr(),
      'in_progress' => AppStrings.tournamentInProgress.tr(),
      'completed' => AppStrings.tournamentCompleted.tr(),
      _ => key,
    };
  }
}

class _FeedSectionHeader extends StatelessWidget {
  final VoidCallback onClearFilters;

  const _FeedSectionHeader({required this.onClearFilters});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return BlocBuilder<TournamentsFeedCubit, TournamentsFeedState>(
      buildWhen: (prev, curr) =>
          prev.tournaments != curr.tournaments ||
          prev.selectedGame != curr.selectedGame ||
          prev.selectedStatus != curr.selectedStatus ||
          prev.searchQuery != curr.searchQuery,
      builder: (context, state) {
        final hasFilters =
            state.selectedGame != null ||
            state.selectedStatus != null ||
            state.searchQuery.isNotEmpty;
        if (state.tournaments.isEmpty && !hasFilters) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacingTokens.s16,
            AppSpacingTokens.s4,
            AppSpacingTokens.s16,
            AppSpacingTokens.s4,
          ),
          child: Row(
            children: [
              Expanded(
                child: AppText(
                  text: AppStrings.tournamentResultsCount.tr(
                    namedArgs: {'count': '${state.tournaments.length}'},
                  ),
                  variant: AppTextVariant.caption,
                  fontWeight: FontWeight.w600,
                  color: tokens.ink2,
                ),
              ),
              if (hasFilters)
                AppButton(
                  variant: AppButtonVariant.ghost,
                  size: AppButtonSize.compact,
                  content: ButtonContent(
                    label: AppStrings.clearTournamentFilters.tr(),
                  ),
                  behavior: ButtonBehavior.tap(onTap: onClearFilters),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _TournamentsFeedList extends StatelessWidget {
  final List<TournamentEntity> tournaments;
  final Future<void> Function() onRefresh;
  final ValueChanged<TournamentEntity> onOpenDetails;

  const _TournamentsFeedList({
    required this.tournaments,
    required this.onRefresh,
    required this.onOpenDetails,
  });

  bool _isPast(TournamentEntity t) =>
      t.status == TournamentStatus.completed ||
      t.status == TournamentStatus.cancelled;

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final active = tournaments.where((t) => !_isPast(t)).toList();
    final past = tournaments.where(_isPast).toList();

    return AppRefreshIndicator(
      onRefresh: onRefresh,
      child: ListView(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacingTokens.s16,
          AppSpacingTokens.s8,
          AppSpacingTokens.s16,
          AppSpacingTokens.s24,
        ),
        children: [
          if (active.isNotEmpty) ...[
            AppText(
              text: AppStrings.currentTournaments.tr(),
              variant: AppTextVariant.subheading,
              fontWeight: FontWeight.w700,
              color: tokens.ink,
            ),
            const SizedBox(height: AppSpacingTokens.s12),
            for (final tournament in active) ...[
              KazmoTournamentCard(
                tournament: tournament,
                onTap: () => onOpenDetails(tournament),
              ),
              const SizedBox(height: AppSpacingTokens.s12),
            ],
          ],
          if (past.isNotEmpty) ...[
            if (active.isNotEmpty) const SizedBox(height: AppSpacingTokens.s24),
            AppText(
              text: AppStrings.past.tr(),
              variant: AppTextVariant.subheading,
              fontWeight: FontWeight.w700,
              color: tokens.ink,
            ),
            const SizedBox(height: AppSpacingTokens.s12),
            for (final tournament in past) ...[
              KazmoTournamentCard(
                tournament: tournament,
                isPast: true,
                onTap: () => onOpenDetails(tournament),
              ),
              const SizedBox(height: AppSpacingTokens.s12),
            ],
          ],
          PlaySpotSurfaceCard(
            tone: PlaySpotCardTone.subtle,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(TablerIcons.info_circle, size: 18, color: tokens.ink2),
                const SizedBox(width: AppSpacingTokens.s8),
                Expanded(
                  child: AppText(
                    text: AppStrings.tournamentsAndEventsDesc.tr(),
                    variant: AppTextVariant.caption,
                    color: tokens.ink2,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
