import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/layout/app_state_view.dart';
import 'package:playspot/features/home/presentation/home_cubit.dart';
import 'package:playspot/features/home/presentation/home_state.dart';

class KazmoHomeEmptyView extends StatelessWidget {
  final HomeState state;

  const KazmoHomeEmptyView({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final selectedCity = state.selectedCity;
    final hasAreaFilter =
        (selectedCity != null && selectedCity.isNotEmpty) || state.hasLocation;
    final hasRadiusFilter =
        state.hasLocation &&
        (selectedCity == null || selectedCity.isEmpty) &&
        state.searchRadiusKm != null;
    final hasCategoryFilter = state.selectedCategoryIds.isNotEmpty;

    final String title;
    final String actionLabel;
    final VoidCallback onAction;
    if (hasRadiusFilter) {
      final radius = state.searchRadiusKm;
      title = AppStrings.noLoungesWithinRadius.tr(
        args: [(radius ?? 0).toInt().toString()],
      );
      actionLabel = AppStrings.searchFurther.tr();
      onAction = () => context.read<HomeCubit>().widenSearchRadius();
    } else if (hasAreaFilter || hasCategoryFilter) {
      title = AppStrings.noLoungesFound.tr();
      actionLabel = AppStrings.allLounges.tr();
      onAction = () => context.read<HomeCubit>().clearFilters();
    } else {
      title = AppStrings.noLoungesAvailable.tr();
      actionLabel = AppStrings.retry.tr();
      onAction = () => context.read<HomeCubit>().getHomeData();
    }

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacingTokens.s32),
      child: KazmoEmptyState(
        title: title,
        icon: Icons.search_off_rounded,
        actionLabel: actionLabel,
        onAction: onAction,
      ),
    );
  }
}
