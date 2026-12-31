import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_component_tokens.dart';
import 'package:kazmo/art_core/theme/app_radius_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/widgets/cards/search_lounge_card.dart';
import 'package:kazmo/art_core/widgets/chips/play_spot_filter_pill.dart';
import 'package:kazmo/art_core/widgets/controls/kazmo_segmented_control.dart';
import 'package:kazmo/art_core/widgets/controls/kazmo_toggle.dart';
import 'package:kazmo/art_core/widgets/layout/app_bottom_sheet.dart';
import 'package:kazmo/art_core/widgets/layout/app_state_view.dart';
import 'package:kazmo/art_core/widgets/shimmer/kazmo_skeleton.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/art_core/widgets/text_field/home_search_bar.dart';
import 'package:kazmo/features/home/data/models/lounge_model.dart';
import 'package:kazmo/features/search/presentation/search_cubit.dart';
import 'package:kazmo/features/search/presentation/search_state.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  Timer? _debounceTimer;
  String _searchQuery = '';
  int _sortFilterIndex = 0; // 0: none, 1: highest rated, 2: nearest
  _SearchFilterSelection _filters = const _SearchFilterSelection();
  int _searchFieldResetToken = 0;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    _debounceTimer?.cancel();
    context.read<SearchCubit>().invalidatePendingSearch();
    setState(() => _searchQuery = value.trim());
    _debounceTimer = Timer(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      _runSearch();
    });
  }

  void _runSearch() {
    _debounceTimer?.cancel();
    final sortType = _sortFilterIndex == 1 ? 'top_rated' : 'nearest';
    unawaited(
      context.read<SearchCubit>().search(
        query: _searchQuery,
        isOpenOnly: _filters.openNow,
        sortType: sortType,
      ),
    );
  }

  void _resetAllFilters() {
    _debounceTimer?.cancel();
    setState(() {
      _sortFilterIndex = 0;
      _filters = const _SearchFilterSelection();
      _searchQuery = '';
      _searchFieldResetToken++;
    });
    _runSearch();
  }

  void _toggleOpenNow() {
    setState(() => _filters = _filters.copyWith(openNow: !_filters.openNow));
    _runSearch();
  }

  void _selectSort(int index) {
    setState(() => _sortFilterIndex = _sortFilterIndex == index ? 0 : index);
    _runSearch();
  }

  Future<void> _openFilters() async {
    final lounges = context.read<SearchCubit>().state.lounges;
    final selection = await AppBottomSheet.show<_SearchFilterSelection>(
      context: context,
      child: _SearchFilterSheet(
        initial: _filters,
        cities: _uniqueCities(lounges),
        activities: _uniqueActivities(lounges),
      ),
    );
    if (!mounted || selection == null) return;
    final openNowChanged = selection.openNow != _filters.openNow;
    setState(() => _filters = selection);
    if (openNowChanged) _runSearch();
  }

  List<LoungeModel> _applyFilters(List<LoungeModel> lounges) {
    final city = _filters.city?.trim().toLowerCase();
    final activity = _filters.activity;
    final maxDistance = _filters.maxDistanceKm;
    if (city == null && activity == null && maxDistance == null) return lounges;
    return lounges.where((lounge) {
      if (city != null) {
        final value = lounge.city?.trim().toLowerCase() ?? '';
        if (value != city) return false;
      }
      if (activity != null && !lounge.categoryIcons.contains(activity)) {
        return false;
      }
      if (maxDistance != null && lounge.distance > maxDistance) return false;
      return true;
    }).toList();
  }

  bool get _hasActiveFilters =>
      _filters.isActive || _searchQuery.isNotEmpty || _sortFilterIndex != 0;

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Scaffold(
      backgroundColor: tokens.canvas,
      body: SafeArea(
        child: Column(
          children: [
            _SearchTopBar(
              resetToken: _searchFieldResetToken,
              onChanged: _onSearchChanged,
              onBack: _onBack,
              onFilterTap: _openFilters,
            ),
            _QuickFiltersRow(
              openNow: _filters.openNow,
              sortFilterIndex: _sortFilterIndex,
              hasActiveFilters: _hasActiveFilters,
              onOpenNowTap: _toggleOpenNow,
              onSortTap: _selectSort,
              onClear: _resetAllFilters,
            ),
            Expanded(
              child: _SearchResults(
                filter: _applyFilters,
                hasActiveFilters: _hasActiveFilters,
                sortFilterIndex: _sortFilterIndex,
                onClearFilters: _resetAllFilters,
                onRetry: _runSearch,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _onBack() {
    if (Navigator.canPop(context)) {
      Navigator.of(context).maybePop();
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
    } else if (router != null) {
      router.goNamed(RouterKeys.home, extra: 0);
    }
  }

  static List<String> _uniqueCities(List<LoungeModel> lounges) {
    final values = <String>{};
    for (final lounge in lounges) {
      final city = lounge.city?.trim() ?? '';
      if (city.isNotEmpty) values.add(city);
    }
    return values.toList()..sort();
  }

  static List<String> _uniqueActivities(List<LoungeModel> lounges) {
    final values = <String>{};
    for (final lounge in lounges) {
      for (final key in lounge.categoryIcons) {
        final clean = key.trim();
        if (clean.isNotEmpty) values.add(clean);
      }
    }
    return values.toList()..sort();
  }
}

class _SearchTopBar extends StatelessWidget {
  final int resetToken;
  final ValueChanged<String> onChanged;
  final VoidCallback onBack;
  final VoidCallback onFilterTap;

  const _SearchTopBar({
    required this.resetToken,
    required this.onChanged,
    required this.onBack,
    required this.onFilterTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s16,
        AppSpacingTokens.s16,
        AppSpacingTokens.s16,
        0,
      ),
      child: Row(
        children: [
          _SearchBackButton(onTap: onBack),
          const SizedBox(width: AppSpacingTokens.s8),
          Expanded(
            child: HomeSearchBar(
              key: ValueKey('search-field-$resetToken'),
              onChanged: onChanged,
              hint: AppStrings.searchLoungesHint.tr(),
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s8),
          _FilterButton(onTap: onFilterTap),
        ],
      ),
    );
  }
}

class _SearchBackButton extends StatelessWidget {
  static const double _visualSize = 38;

  final VoidCallback onTap;

  const _SearchBackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Semantics(
      button: true,
      label: MaterialLocalizations.of(context).backButtonTooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: SizedBox(
            width: AppComponentTokens.minHitTarget,
            height: AppComponentTokens.minHitTarget,
            child: Center(
              child: Container(
                width: _visualSize,
                height: _visualSize,
                decoration: BoxDecoration(
                  color: tokens.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: tokens.border),
                ),
                child: Icon(
                  Icons.arrow_back_rounded,
                  size: 18,
                  color: tokens.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _FilterButton extends StatelessWidget {
  final VoidCallback onTap;

  const _FilterButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Semantics(
      button: true,
      label: AppStrings.searchFilters.tr(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: AppRadiusTokens.controlBorderRadius,
          child: SizedBox(
            width: AppComponentTokens.minHitTarget,
            height: AppComponentTokens.minHitTarget,
            child: Center(
              child: Container(
                width: AppComponentTokens.searchHeight,
                height: AppComponentTokens.searchHeight,
                decoration: BoxDecoration(
                  color: tokens.accent,
                  borderRadius: AppRadiusTokens.controlBorderRadius,
                ),
                child: Icon(
                  Icons.tune_rounded,
                  size: 20,
                  color: tokens.onAccent,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickFiltersRow extends StatelessWidget {
  final bool openNow;
  final int sortFilterIndex;
  final bool hasActiveFilters;
  final VoidCallback onOpenNowTap;
  final ValueChanged<int> onSortTap;
  final VoidCallback onClear;

  const _QuickFiltersRow({
    required this.openNow,
    required this.sortFilterIndex,
    required this.hasActiveFilters,
    required this.onOpenNowTap,
    required this.onSortTap,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: AppSpacingTokens.s12),
      child: SizedBox(
        height: AppComponentTokens.minHitTarget,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: AppSpacingTokens.s16),
          children: [
            if (hasActiveFilters) ...[
              _ClearFiltersButton(onTap: onClear),
              const SizedBox(width: AppSpacingTokens.s8),
            ],
            PlaySpotFilterPill(
              label: AppStrings.all.tr(),
              selected: !hasActiveFilters && !openNow && sortFilterIndex == 0,
              onTap: onClear,
            ),
            const SizedBox(width: AppSpacingTokens.s8),
            PlaySpotFilterPill(
              label: AppStrings.openNow.tr(),
              selected: openNow,
              onTap: onOpenNowTap,
            ),
            const SizedBox(width: AppSpacingTokens.s8),
            PlaySpotFilterPill(
              label: AppStrings.highestRated.tr(),
              selected: sortFilterIndex == 1,
              onTap: () => onSortTap(1),
            ),
            const SizedBox(width: AppSpacingTokens.s8),
            PlaySpotFilterPill(
              label: AppStrings.nearest.tr(),
              selected: sortFilterIndex == 2,
              onTap: () => onSortTap(2),
            ),
          ],
        ),
      ),
    );
  }
}

class _ClearFiltersButton extends StatelessWidget {
  final VoidCallback onTap;

  const _ClearFiltersButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Tooltip(
      message: AppStrings.clearSearchFilters.tr(),
      child: Semantics(
        button: true,
        label: AppStrings.clearSearchFilters.tr(),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: AppComponentTokens.minHitTarget,
              height: AppComponentTokens.minHitTarget,
              child: Center(
                child: Container(
                  width: AppComponentTokens.iconButtonLarge,
                  height: AppComponentTokens.iconButtonLarge,
                  decoration: BoxDecoration(
                    color: tokens.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: tokens.borderControl),
                  ),
                  child: Icon(
                    Icons.filter_alt_off_rounded,
                    size: 18,
                    color: tokens.accent,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchResults extends StatelessWidget {
  final List<LoungeModel> Function(List<LoungeModel> lounges) filter;
  final bool hasActiveFilters;
  final int sortFilterIndex;
  final VoidCallback onClearFilters;
  final VoidCallback onRetry;

  const _SearchResults({
    required this.filter,
    required this.hasActiveFilters,
    required this.sortFilterIndex,
    required this.onClearFilters,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<SearchCubit, SearchState>(
      buildWhen: (previous, current) =>
          previous.status != current.status ||
          previous.lounges != current.lounges,
      builder: (context, state) {
        if (state.status == SearchStatus.loading && state.lounges.isEmpty) {
          return const Padding(
            padding: EdgeInsetsDirectional.fromSTEB(
              AppSpacingTokens.s16,
              AppSpacingTokens.s16,
              AppSpacingTokens.s16,
              0,
            ),
            child: KazmoSkeleton(variant: KazmoSkeletonVariant.list, rows: 4),
          );
        }
        if (state.status == SearchStatus.failure) {
          return KazmoErrorState(
            title: AppStrings.somethingWentWrong,
            onRetry: onRetry,
          );
        }

        final lounges = filter(state.lounges);
        if (lounges.isEmpty) {
          return KazmoEmptyState(
            title: hasActiveFilters
                ? AppStrings.noResults.tr()
                : AppStrings.noLoungesFound.tr(),
            icon: Icons.search_off_rounded,
            actionLabel: hasActiveFilters
                ? AppStrings.clearTournamentFilters.tr()
                : null,
            onAction: hasActiveFilters ? onClearFilters : null,
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _ResultsHeader(
              count: lounges.length,
              sortFilterIndex: sortFilterIndex,
            ),
            Expanded(
              child: ListView.separated(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacingTokens.s16,
                  0,
                  AppSpacingTokens.s16,
                  AppSpacingTokens.s24,
                ),
                itemCount: lounges.length,
                separatorBuilder: (context, index) =>
                    const SizedBox(height: AppSpacingTokens.s12),
                itemBuilder: (context, index) =>
                    SearchLoungeCard(lounge: lounges[index]),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ResultsHeader extends StatelessWidget {
  final int count;
  final int sortFilterIndex;

  const _ResultsHeader({required this.count, required this.sortFilterIndex});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final sortLabel = sortFilterIndex == 1
        ? AppStrings.highestRated.tr()
        : AppStrings.nearest.tr();
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s16,
        AppSpacingTokens.s24,
        AppSpacingTokens.s16,
        AppSpacingTokens.s8,
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacingTokens.s8,
        runSpacing: AppSpacingTokens.s4,
        children: [
          AppText(
            text: AppStrings.loungesFoundCount.tr(args: ['$count']),
            variant: AppTextVariant.bodyStrong,
            fontWeight: FontWeight.w600,
            color: tokens.ink,
          ),
          AppText(
            text: AppStrings.sortedByLabel.tr(args: [sortLabel]),
            variant: AppTextVariant.caption,
            color: tokens.ink2,
          ),
        ],
      ),
    );
  }
}

/// Immutable presentation filter values for the search results list.
@immutable
class _SearchFilterSelection {
  final bool openNow;
  final String? city;
  final String? activity;
  final double? maxDistanceKm;

  const _SearchFilterSelection({
    this.openNow = false,
    this.city,
    this.activity,
    this.maxDistanceKm,
  });

  bool get isActive =>
      openNow || city != null || activity != null || maxDistanceKm != null;

  _SearchFilterSelection copyWith({bool? openNow}) {
    return _SearchFilterSelection(
      openNow: openNow ?? this.openNow,
      city: city,
      activity: activity,
      maxDistanceKm: maxDistanceKm,
    );
  }
}

class _SearchFilterSheet extends StatefulWidget {
  static const List<double> _distanceOptions = [5, 10, 25];

  final _SearchFilterSelection initial;
  final List<String> cities;
  final List<String> activities;

  const _SearchFilterSheet({
    required this.initial,
    required this.cities,
    required this.activities,
  });

  @override
  State<_SearchFilterSheet> createState() => _SearchFilterSheetState();
}

class _SearchFilterSheetState extends State<_SearchFilterSheet> {
  late String? _city = widget.initial.city;
  late String? _activity = widget.initial.activity;
  late double? _maxDistanceKm = widget.initial.maxDistanceKm;
  late bool _openNow = widget.initial.openNow;

  int get _distanceIndex {
    final value = _maxDistanceKm;
    if (value == null) return 0;
    return _SearchFilterSheet._distanceOptions.indexOf(value) + 1;
  }

  void _selectDistance(int index) {
    setState(() {
      _maxDistanceKm = index == 0
          ? null
          : _SearchFilterSheet._distanceOptions[index - 1];
    });
  }

  void _apply() {
    Navigator.of(context).pop(
      _SearchFilterSelection(
        openNow: _openNow,
        city: _city,
        activity: _activity,
        maxDistanceKm: _maxDistanceKm,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return KazmoSheet(
      title: AppStrings.searchFilters.tr(),
      actions: AppButton(
        variant: AppButtonVariant.primary,
        block: true,
        content: ButtonContent(label: AppStrings.done.tr()),
        behavior: ButtonBehavior.tap(onTap: _apply),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.cities.isNotEmpty)
              _SheetSection(
                title: AppStrings.filterByCity.tr(),
                child: _SheetChips(
                  options: [
                    for (final city in widget.cities)
                      _ChipOption(value: city, label: city),
                  ],
                  selectedValue: _city,
                  allLabel: AppStrings.all.tr(),
                  onSelected: (value) => setState(() => _city = value),
                ),
              ),
            _SheetSection(
              title: AppStrings.visibilityScopeRadius.tr(),
              child: KazmoSegmentedControl(
                labels: [
                  AppStrings.all.tr(),
                  for (final option in _SearchFilterSheet._distanceOptions)
                    '${option.toInt()} ${AppStrings.km.tr()}',
                ],
                selectedIndex: _distanceIndex,
                onChanged: _selectDistance,
              ),
            ),
            if (widget.activities.isNotEmpty)
              _SheetSection(
                title: AppStrings.filterByActivity.tr(),
                child: _SheetChips(
                  options: [
                    for (final activity in widget.activities)
                      _ChipOption(
                        value: activity,
                        label: _activityLabel(activity),
                      ),
                  ],
                  selectedValue: _activity,
                  allLabel: AppStrings.all.tr(),
                  onSelected: (value) => setState(() => _activity = value),
                ),
              ),
            const SizedBox(height: AppSpacingTokens.s8),
            KazmoToggle(
              kind: KazmoToggleKind.switchToggle,
              value: _openNow,
              label: AppStrings.openNow.tr(),
              onChanged: (value) => setState(() => _openNow = value),
            ),
          ],
        ),
      ),
    );
  }

  String _activityLabel(String value) {
    final clean = value.replaceAll(RegExp(r'[_-]+'), ' ').trim();
    if (clean.isEmpty) return value;
    return clean[0].toUpperCase() + clean.substring(1);
  }
}

class _SheetSection extends StatelessWidget {
  final String title;
  final Widget child;

  const _SheetSection({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.only(top: AppSpacingTokens.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppText(
            text: title,
            variant: AppTextVariant.label,
            fontWeight: FontWeight.w600,
            color: tokens.ink2,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          child,
        ],
      ),
    );
  }
}

class _SheetChips extends StatelessWidget {
  final List<_ChipOption> options;
  final String? selectedValue;
  final String allLabel;
  final ValueChanged<String?> onSelected;

  const _SheetChips({
    required this.options,
    required this.selectedValue,
    required this.allLabel,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacingTokens.s8,
      runSpacing: AppSpacingTokens.s8,
      children: [
        PlaySpotFilterPill(
          label: allLabel,
          selected: selectedValue == null,
          onTap: () => onSelected(null),
        ),
        for (final option in options)
          PlaySpotFilterPill(
            label: option.label,
            selected: selectedValue == option.value,
            onTap: () => onSelected(option.value),
          ),
      ],
    );
  }
}

@immutable
class _ChipOption {
  final String value;
  final String label;

  const _ChipOption({required this.value, required this.label});
}
