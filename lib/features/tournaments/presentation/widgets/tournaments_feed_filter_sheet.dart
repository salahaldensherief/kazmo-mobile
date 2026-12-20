import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/buttons/app_button.dart';
import '../../../../art_core/widgets/buttons/res/button_behavior.dart';
import '../../../../art_core/widgets/buttons/res/button_content.dart';
import '../../../../art_core/widgets/chips/play_spot_filter_pill.dart';
import '../../../../art_core/widgets/layout/app_bottom_sheet.dart';
import '../../../../art_core/widgets/text/app_text.dart';
import '../tournaments_feed/tournaments_feed_cubit.dart';
import '../tournaments_feed/tournaments_feed_state.dart';

/// Filter bottom sheet for [TournamentsFeedScreen] with Game + Status chips.
class TournamentsFeedFilterSheet extends StatelessWidget {
  final List<String> statusFilters;
  final String Function(String key) localizeStatus;
  final VoidCallback onClearFilters;

  const TournamentsFeedFilterSheet({
    super.key,
    required this.statusFilters,
    required this.localizeStatus,
    required this.onClearFilters,
  });

  static Future<void> show({
    required BuildContext context,
    required TournamentsFeedCubit cubit,
    required List<String> statusFilters,
    required String Function(String key) localizeStatus,
    required VoidCallback onClearFilters,
  }) {
    return AppBottomSheet.show<void>(
      context: context,
      child: BlocProvider.value(
        value: cubit,
        child: TournamentsFeedFilterSheet(
          statusFilters: statusFilters,
          localizeStatus: localizeStatus,
          onClearFilters: onClearFilters,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final cubit = context.read<TournamentsFeedCubit>();

    return BlocBuilder<TournamentsFeedCubit, TournamentsFeedState>(
      buildWhen: (prev, curr) =>
          prev.selectedStatus != curr.selectedStatus ||
          prev.selectedGame != curr.selectedGame ||
          prev.availableGames != curr.availableGames,
      builder: (context, state) {
        final hasActiveFilter =
            state.selectedStatus != null || state.selectedGame != null;
        return KazmoSheet(
          title: AppStrings.filterTournaments.tr(),
          onClose: () => Navigator.of(context).pop(),
          actions: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              AppButton(
                variant: AppButtonVariant.primary,
                block: true,
                content: ButtonContent(label: AppStrings.done.tr()),
                behavior: ButtonBehavior.tap(
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
              if (hasActiveFilter) ...[
                const SizedBox(height: AppSpacingTokens.s8),
                AppButton(
                  variant: AppButtonVariant.ghost,
                  block: true,
                  size: AppButtonSize.compact,
                  content: ButtonContent(
                    label: AppStrings.clearTournamentFilters.tr(),
                  ),
                  behavior: ButtonBehavior.tap(onTap: onClearFilters),
                ),
              ],
            ],
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.only(top: AppSpacingTokens.s12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: AppStrings.filterByStatus.tr(),
                  variant: AppTextVariant.overline,
                  color: tokens.ink2,
                ),
                const SizedBox(height: AppSpacingTokens.s8),
                Wrap(
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacingTokens.s8,
                  runSpacing: AppSpacingTokens.s4,
                  children: [
                    for (final status in statusFilters)
                      PlaySpotFilterPill(
                        label: localizeStatus(status),
                        selected: (state.selectedStatus ?? 'All') == status,
                        onTap: () => cubit.filterByStatus(
                          status == 'All' ? null : status,
                        ),
                      ),
                  ],
                ),
                if (state.availableGames.isNotEmpty) ...[
                  const SizedBox(height: AppSpacingTokens.s16),
                  AppText(
                    text: AppStrings.filterByGame.tr(),
                    variant: AppTextVariant.overline,
                    color: tokens.ink2,
                  ),
                  const SizedBox(height: AppSpacingTokens.s8),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacingTokens.s8,
                    runSpacing: AppSpacingTokens.s4,
                    children: [
                      for (final game in <String?>[
                        null,
                        ...state.availableGames,
                      ])
                        PlaySpotFilterPill(
                          label: game ?? AppStrings.all.tr(),
                          selected: state.selectedGame == game,
                          onTap: () => cubit.filterByGame(game),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
