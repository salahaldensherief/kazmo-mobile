import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/presentation/locale_cubit.dart';
import 'package:playspot/art_core/router/router_keys.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/avatar/kazmo_avatar.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/cards/lounge_card.dart';
import 'package:playspot/art_core/widgets/chips/play_spot_filter_pill.dart';
import 'package:playspot/art_core/widgets/controls/kazmo_segmented_control.dart';
import 'package:playspot/art_core/widgets/feedback/kazmo_alert.dart';
import 'package:playspot/art_core/widgets/layout/app_refresh_indicator.dart';
import 'package:playspot/art_core/widgets/layout/app_state_view.dart';
import 'package:playspot/art_core/widgets/navigation/kazmo_app_bar.dart';
import 'package:playspot/art_core/widgets/shimmer/kazmo_skeleton.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/art_core/widgets/text_field/home_search_bar.dart';
import 'package:playspot/core/cache/preference_manager.dart';
import 'package:playspot/core/di.dart';
import 'package:playspot/core/services/location_service.dart';
import 'package:playspot/features/home/data/models/category_model.dart';
import 'package:playspot/features/home/data/models/lounge_model.dart';
import 'package:playspot/features/home/presentation/home_cubit.dart';
import 'package:playspot/features/home/presentation/home_state.dart';
import 'package:playspot/features/home/presentation/widgets/kazmo_category_card.dart';
import 'package:playspot/features/home/presentation/widgets/kazmo_live_banner.dart';
import 'package:playspot/features/notifications/presentation/notifications_cubit.dart';
import 'package:playspot/features/notifications/presentation/notifications_state.dart';

class HomeScreen extends StatelessWidget {
  final bool isActive;
  final VoidCallback? onProfileTap;

  const HomeScreen({super.key, this.isActive = true, this.onProfileTap});

  @override
  Widget build(BuildContext context) {
    return TickerMode(
      enabled: isActive,
      child: _HomeView(isActive: isActive, onProfileTap: onProfileTap),
    );
  }
}

class _HomeView extends StatefulWidget {
  final bool isActive;
  final VoidCallback? onProfileTap;

  const _HomeView({required this.isActive, this.onProfileTap});

  @override
  State<_HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<_HomeView> {
  static const double _rootTabScrollClearance = 100;

  late final String userName;
  late final String currentLocation;
  final ScrollController _scrollController = ScrollController();
  late final HomeCubit _homeCubit;
  bool _isLoadingMoreTriggered = false;
  bool _initialized = false;

  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    _homeCubit = context.read<HomeCubit>();
    final pref = sl<PreferenceManager>();
    userName = pref.fullName() ?? '';
    currentLocation = pref.getValue('CURRENT_ADDRESS');

    _scrollController.addListener(_onScroll);

    _lifecycleListener = AppLifecycleListener(
      onResume: () {
        if (mounted && widget.isActive) {
          context.read<HomeCubit>().startLocationListening();
        }
      },
      onPause: () {
        if (mounted) {
          context.read<HomeCubit>().stopLocationListening();
        }
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.isActive) _initializeHome();
    });
  }

  void _initializeHome() {
    if (_initialized) return;
    _initialized = true;
    _homeCubit.init();
    _homeCubit.startLocationListening();
    context.read<NotificationsCubit>().getNotifications(
      context.locale.languageCode,
    );
  }

  @override
  void didUpdateWidget(covariant _HomeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isActive == oldWidget.isActive) return;
    if (widget.isActive) {
      if (_initialized) {
        _homeCubit.startLocationListening();
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && widget.isActive) _initializeHome();
        });
      }
    } else {
      _homeCubit.stopLocationListening();
    }
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    _homeCubit.stopLocationListening();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    final maxScroll = _scrollController.position.maxScrollExtent;
    final currentPixels = _scrollController.position.pixels;

    if (maxScroll > 100 && currentPixels >= maxScroll - 200) {
      final state = context.read<HomeCubit>().state;
      final canLoadMore =
          !_isLoadingMoreTriggered &&
          !state.isLoungesLoading &&
          state.status != HomeStatus.loading &&
          state.status != HomeStatus.refreshing &&
          state.status != HomeStatus.loadingMore &&
          !state.hasReachedMax &&
          state.nearestLounges.isNotEmpty;

      if (canLoadMore) {
        _isLoadingMoreTriggered = true;
        context.read<HomeCubit>().loadMore();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LocaleCubit>();
    final tokens = AppColorTokens.of(context);
    return BlocListener<HomeCubit, HomeState>(
      listenWhen: (previous, current) =>
          previous.status != current.status ||
          previous.isLoungesLoading != current.isLoungesLoading,
      listener: (context, state) {
        if (state.status != HomeStatus.loadingMore) {
          _isLoadingMoreTriggered = false;
        }
      },
      child: Scaffold(
        backgroundColor: tokens.canvas,
        body: SafeArea(
          bottom: false,
          child: BlocBuilder<HomeCubit, HomeState>(
            buildWhen: _shouldRebuild,
            builder: (context, state) {
              if (_isFatalError(state)) {
                return _HomeErrorView(
                  onRetry: () => context.read<HomeCubit>().getHomeData(),
                );
              }
              if (_isInitialLoading(state)) {
                return const SingleChildScrollView(
                  child: KazmoSkeleton(variant: KazmoSkeletonVariant.home),
                );
              }
              return _HomeScrollView(
                state: state,
                scrollController: _scrollController,
                userName: userName,
                currentLocation: currentLocation,
                onProfileTap: widget.onProfileTap,
              );
            },
          ),
        ),
      ),
    );
  }

  bool _shouldRebuild(HomeState previous, HomeState current) {
    return previous.status != current.status ||
        previous.isLoungesLoading != current.isLoungesLoading ||
        previous.nearestLounges != current.nearestLounges ||
        previous.categories != current.categories ||
        previous.isCategoriesLoading != current.isCategoriesLoading ||
        previous.availableCities != current.availableCities ||
        previous.selectedCity != current.selectedCity ||
        previous.selectedCategoryIds != current.selectedCategoryIds ||
        previous.pointsBalance != current.pointsBalance ||
        previous.currentAddress != current.currentAddress ||
        previous.isAddressOutdated != current.isAddressOutdated ||
        previous.locationStatus != current.locationStatus ||
        previous.isManualCitySelection != current.isManualCitySelection ||
        previous.sortType != current.sortType ||
        previous.hasLocation != current.hasLocation ||
        previous.hasReachedMax != current.hasReachedMax;
  }

  bool _isFatalError(HomeState state) =>
      state.status == HomeStatus.failure &&
      state.nearestLounges.isEmpty &&
      !state.isLoungesLoading;

  bool _isInitialLoading(HomeState state) =>
      state.nearestLounges.isEmpty &&
      !state.isLoungesLoading &&
      (state.status == HomeStatus.initial ||
          state.status == HomeStatus.loading);
}

class _HomeScrollView extends StatelessWidget {
  final HomeState state;
  final ScrollController scrollController;
  final String userName;
  final String currentLocation;
  final VoidCallback? onProfileTap;

  const _HomeScrollView({
    required this.state,
    required this.scrollController,
    required this.userName,
    required this.currentLocation,
    this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = context.locale.languageCode == 'ar';
    final address = (state.currentAddress ?? currentLocation).trim();
    final showLocationAction =
        state.locationStatus == LocationFixStatus.permissionDenied ||
        state.locationStatus == LocationFixStatus.permissionDeniedForever ||
        state.locationStatus == LocationFixStatus.serviceDisabled;
    final locationText = address.isEmpty
        ? AppStrings.locationUnavailable.tr()
        : state.isAddressOutdated
        ? '$address \u00B7 ${AppStrings.locationMayBeOutdated.tr()}'
        : address;
    final displayName = _displayName(userName);
    final showOffline = state.status == HomeStatus.failure;
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final lounges = state.nearestLounges;

    return AppRefreshIndicator(
      onRefresh: () => context.read<HomeCubit>().refreshHome(),
      child: CustomScrollView(
        controller: scrollController,
        physics: const AlwaysScrollableScrollPhysics(),
        slivers: [
          if (showOffline)
            SliverToBoxAdapter(
              child: _OfflineAlert(
                onRetry: () => context.read<HomeCubit>().getHomeData(),
              ),
            ),
          SliverToBoxAdapter(
            child: _HomeHeader(
              greeting: AppStrings.heyUser.tr(args: [displayName]),
              locationText: showLocationAction
                  ? '${AppStrings.turnOnLocation.tr()} \u00B7 $locationText'
                  : locationText,
              showLocationAction: showLocationAction,
              onLocationTap: showLocationAction
                  ? () => context.read<HomeCubit>().openLocationSettings()
                  : null,
              pointsBalance: state.pointsBalance,
              initials: _initials(userName),
              onProfileTap: onProfileTap,
            ),
          ),
          SliverToBoxAdapter(
            child: _SearchRow(
              onSearchTap: () => context.pushNamed(RouterKeys.search),
            ),
          ),
          if (state.availableCities.isNotEmpty || state.isManualCitySelection)
            SliverToBoxAdapter(
              child: _CityPills(
                cities: state.availableCities,
                selectedCity: state.selectedCity,
                isManualCitySelection: state.isManualCitySelection,
                onSelected: (city) =>
                    context.read<HomeCubit>().selectCity(city),
                onEnableAutoCity: () =>
                    context.read<HomeCubit>().enableAutoCity(),
              ),
            ),
          const SliverToBoxAdapter(child: KazmoLiveBanner()),
          if (state.categories.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: _SectionHeader(text: AppStrings.browseByCategory.tr()),
            ),
            _CategoryGrid(
              categories: state.categories,
              selectedCategoryIds: state.selectedCategoryIds,
              isArabic: isArabic,
              onToggle: (categoryId) =>
                  context.read<HomeCubit>().toggleCategory(categoryId),
            ),
          ],
          SliverToBoxAdapter(
            child: _SectionHeader(text: AppStrings.allLounges.tr()),
          ),
          SliverToBoxAdapter(
            child: _SortControl(
              sortType: state.sortType,
              hasLocation: state.hasLocation,
              onChanged: (type) =>
                  context.read<HomeCubit>().changeSortType(type),
            ),
          ),
          if (lounges.isEmpty)
            SliverToBoxAdapter(child: _HomeEmptyView(state: state))
          else
            _LoungeGrid(lounges: lounges),
          if ((state.isLoungesLoading ||
                  state.status == HomeStatus.loadingMore) &&
              lounges.isNotEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsetsDirectional.fromSTEB(
                  AppSpacingTokens.s16,
                  AppSpacingTokens.s12,
                  AppSpacingTokens.s16,
                  0,
                ),
                child: KazmoSkeleton(
                  variant: KazmoSkeletonVariant.list,
                  rows: 1,
                ),
              ),
            ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: _HomeViewState._rootTabScrollClearance + bottomInset,
            ),
          ),
        ],
      ),
    );
  }

  static String _displayName(String fullName) {
    final clean = fullName.trim();
    if (clean.isEmpty) return AppStrings.guestUser.tr();
    return clean.split(' ').first;
  }

  static String _initials(String fullName) {
    final parts = fullName
        .trim()
        .split(' ')
        .where((part) => part.trim().isNotEmpty)
        .toList();
    if (parts.isEmpty) return '';
    final first = parts.first.substring(0, 1);
    final last = parts.length > 1 ? parts.last.substring(0, 1) : '';
    return '$first$last'.toUpperCase();
  }
}

class _HomeErrorView extends StatelessWidget {
  final VoidCallback onRetry;

  const _HomeErrorView({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        KazmoAppBar(title: AppStrings.home.tr(), back: false),
        Expanded(
          child: KazmoErrorState(
            title: AppStrings.somethingWentWrong,
            onRetry: onRetry,
          ),
        ),
      ],
    );
  }
}

class _OfflineAlert extends StatelessWidget {
  final VoidCallback onRetry;

  const _OfflineAlert({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s16,
        AppSpacingTokens.s12,
        AppSpacingTokens.s16,
        0,
      ),
      child: KazmoAlert(
        tone: KazmoAlertTone.warning,
        icon: Icons.wifi_off_rounded,
        body: AppStrings.noInternetConnection.tr(),
        action: AppButton(
          variant: AppButtonVariant.secondary,
          size: AppButtonSize.compact,
          content: ButtonContent(label: AppStrings.retry.tr()),
          behavior: ButtonBehavior.tap(onTap: onRetry),
        ),
      ),
    );
  }
}

class _HomeHeader extends StatelessWidget {
  final String greeting;
  final String locationText;
  final bool showLocationAction;
  final VoidCallback? onLocationTap;
  final int pointsBalance;
  final String initials;
  final VoidCallback? onProfileTap;

  const _HomeHeader({
    required this.greeting,
    required this.locationText,
    required this.showLocationAction,
    this.onLocationTap,
    required this.pointsBalance,
    required this.initials,
    this.onProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s16,
        AppSpacingTokens.s16,
        AppSpacingTokens.s16,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: greeting,
                  variant: AppTextVariant.heading,
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                _LocationRow(
                  text: locationText,
                  isActionable: showLocationAction,
                  onTap: onLocationTap,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s8),
          _PointsPill(balance: pointsBalance),
          const SizedBox(width: AppSpacingTokens.s8),
          Semantics(
            button: onProfileTap != null,
            label: AppStrings.profile.tr(),
            child: InkWell(
              onTap: onProfileTap,
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: AppComponentTokens.minHitTarget,
                height: AppComponentTokens.minHitTarget,
                child: Center(
                  child: KazmoAvatar(
                    size: AppComponentTokens.mobileAvatarSm,
                    tone: KazmoAvatarTone.purple,
                    initials: initials,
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

class _LocationRow extends StatelessWidget {
  final String text;
  final bool isActionable;
  final VoidCallback? onTap;

  const _LocationRow({
    required this.text,
    required this.isActionable,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final row = Row(
      children: [
        Icon(
          Icons.place_outlined,
          size: 14,
          color: isActionable ? tokens.accent : tokens.ink2,
        ),
        const SizedBox(width: AppSpacingTokens.s4),
        Expanded(
          child: AppText(
            text: text,
            variant: AppTextVariant.caption,
            fontWeight: FontWeight.w600,
            color: isActionable ? tokens.accent : tokens.ink2,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
    if (onTap == null) return row;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadiusTokens.badgeBorderRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppComponentTokens.minHitTarget,
          ),
          child: Align(alignment: AlignmentDirectional.centerStart, child: row),
        ),
      ),
    );
  }
}

class _PointsPill extends StatelessWidget {
  final int balance;

  static const double _pillHeight = 34;

  const _PointsPill({required this.balance});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Semantics(
      button: true,
      label: '${AppStrings.points.tr()} $balance',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.pushNamed(RouterKeys.pointsHistory),
          borderRadius: AppRadiusTokens.pillBorderRadius,
          child: SizedBox(
            height: AppComponentTokens.minHitTarget,
            child: Center(
              child: Container(
                height: _pillHeight,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacingTokens.s12,
                ),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: AppRadiusTokens.pillBorderRadius,
                  border: Border.all(color: tokens.border),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.star_rounded, size: 16, color: tokens.warning),
                    const SizedBox(width: AppSpacingTokens.s4),
                    Directionality(
                      textDirection: ui.TextDirection.ltr,
                      child: AppText(
                        text: '$balance',
                        variant: AppTextVariant.label,
                        fontWeight: FontWeight.w700,
                        color: tokens.ink,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _SearchRow extends StatelessWidget {
  final VoidCallback onSearchTap;

  static const double _notificationButtonSize = AppComponentTokens.searchHeight;

  const _SearchRow({required this.onSearchTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s16,
        AppSpacingTokens.s12,
        AppSpacingTokens.s16,
        0,
      ),
      child: Row(
        children: [
          Expanded(
            child: HomeSearchBar(
              readOnly: true,
              onTap: onSearchTap,
              onFilterTap: onSearchTap,
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s8),
          const _NotificationButton(size: _notificationButtonSize),
        ],
      ),
    );
  }
}

class _NotificationButton extends StatelessWidget {
  final double size;

  const _NotificationButton({required this.size});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Semantics(
      button: true,
      label: AppStrings.notifications.tr(),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.pushNamed(RouterKeys.notifications),
          borderRadius: AppRadiusTokens.controlBorderRadius,
          child: SizedBox(
            width: AppComponentTokens.minHitTarget,
            height: AppComponentTokens.minHitTarget,
            child: Center(
              child: Container(
                width: size,
                height: size,
                decoration: BoxDecoration(
                  color: tokens.surface,
                  borderRadius: AppRadiusTokens.controlBorderRadius,
                  border: Border.all(color: tokens.border),
                ),
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Icon(
                      Icons.notifications_none_rounded,
                      size: 20,
                      color: tokens.ink,
                    ),
                    BlocBuilder<NotificationsCubit, NotificationsState>(
                      buildWhen: (previous, current) =>
                          previous.unreadCount != current.unreadCount,
                      builder: (context, state) {
                        if (state.unreadCount <= 0) {
                          return const SizedBox.shrink();
                        }
                        return PositionedDirectional(
                          top: 8,
                          end: 8,
                          child: Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: tokens.danger,
                              shape: BoxShape.circle,
                              border: Border.all(color: tokens.surface),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _CityPills extends StatelessWidget {
  final List<Map<String, dynamic>> cities;
  final String? selectedCity;
  final bool isManualCitySelection;
  final ValueChanged<String?> onSelected;
  final VoidCallback onEnableAutoCity;

  const _CityPills({
    required this.cities,
    required this.selectedCity,
    required this.isManualCitySelection,
    required this.onSelected,
    required this.onEnableAutoCity,
  });

  @override
  Widget build(BuildContext context) {
    final showAutoPill = isManualCitySelection;
    final itemCount = cities.length + 1 + (showAutoPill ? 1 : 0);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s16,
        AppSpacingTokens.s8,
        AppSpacingTokens.s16,
        0,
      ),
      child: SizedBox(
        height: AppComponentTokens.minHitTarget,
        child: ListView.separated(
          scrollDirection: Axis.horizontal,
          itemCount: itemCount,
          separatorBuilder: (context, index) =>
              const SizedBox(width: AppSpacingTokens.s8),
          itemBuilder: (context, index) {
            if (showAutoPill && index == 0) {
              return PlaySpotFilterPill(
                label: AppStrings.automaticCity.tr(),
                icon: Icons.my_location_rounded,
                variant: PlaySpotFilterPillVariant.accentSoft,
                onTap: onEnableAutoCity,
              );
            }
            final cityIndex = showAutoPill ? index - 1 : index;
            if (cityIndex == 0) {
              return PlaySpotFilterPill(
                label: AppStrings.all.tr(),
                selected: selectedCity == null,
                onTap: () => onSelected(null),
              );
            }
            final city = cities[cityIndex - 1]['city']?.toString() ?? '';
            return PlaySpotFilterPill(
              label: city,
              selected: selectedCity == city,
              onTap: () => onSelected(city),
            );
          },
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String text;

  const _SectionHeader({required this.text});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s16,
        AppSpacingTokens.s20,
        AppSpacingTokens.s16,
        AppSpacingTokens.s12,
      ),
      child: AppText(
        text: text,
        variant: AppTextVariant.subheading,
        fontWeight: FontWeight.w700,
        color: tokens.ink,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _CategoryGrid extends StatelessWidget {
  final List<CategoryModel> categories;
  final List<String> selectedCategoryIds;
  final bool isArabic;
  final ValueChanged<String> onToggle;

  const _CategoryGrid({
    required this.categories,
    required this.selectedCategoryIds,
    required this.isArabic,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacingTokens.s16),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: AppSpacingTokens.s12,
          mainAxisSpacing: AppSpacingTokens.s12,
          mainAxisExtent: 86,
        ),
        delegate: SliverChildBuilderDelegate((context, index) {
          final category = categories[index];
          final id = category.id;
          return KazmoCategoryCard(
            key: ValueKey('category-$id'),
            name: category.getName(isArabic),
            icon: category.icon,
            imageUrl: category.imageUrl,
            selected: selectedCategoryIds.contains(id),
            onTap: () => onToggle(id),
          );
        }, childCount: categories.length),
      ),
    );
  }
}

class _SortControl extends StatelessWidget {
  final LoungeSortType sortType;
  final bool hasLocation;
  final ValueChanged<LoungeSortType> onChanged;

  const _SortControl({
    required this.sortType,
    required this.hasLocation,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final selectedIndex = hasLocation && sortType == LoungeSortType.nearest
        ? 0
        : 1;
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s16,
        0,
        AppSpacingTokens.s16,
        0,
      ),
      child: KazmoSegmentedControl(
        labels: [
          hasLocation
              ? AppStrings.nearest.tr()
              : AppStrings.nearestLocationOff.tr(),
          AppStrings.topRated.tr(),
        ],
        selectedIndex: selectedIndex,
        onChanged: (index) => onChanged(
          index == 0 ? LoungeSortType.nearest : LoungeSortType.topRated,
        ),
      ),
    );
  }
}

class _LoungeGrid extends StatelessWidget {
  final List<LoungeModel> lounges;

  const _LoungeGrid({required this.lounges});

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s16,
        AppSpacingTokens.s12,
        AppSpacingTokens.s16,
        0,
      ),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: AppSpacingTokens.s12,
          mainAxisSpacing: AppSpacingTokens.s12,
          mainAxisExtent: 232,
        ),
        delegate: SliverChildBuilderDelegate((context, index) {
          final lounge = lounges[index];
          final id = lounge.id;
          final heroTag = 'lounge_${id}_main';
          return LoungeCard(
            key: ValueKey(id),
            lounge: lounge,
            heroTag: heroTag,
            compact: true,
            onTap: () {
              context.pushNamed(
                RouterKeys.loungeDetails,
                extra: {'lounge': lounge, 'heroTag': heroTag},
              );
            },
          );
        }, childCount: lounges.length),
      ),
    );
  }
}

class _HomeEmptyView extends StatelessWidget {
  final HomeState state;

  const _HomeEmptyView({required this.state});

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
