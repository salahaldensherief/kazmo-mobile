import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/presentation/locale_cubit.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/widgets/controls/kazmo_segmented_control.dart';
import 'package:kazmo/art_core/widgets/feedback/kazmo_alert.dart';
import 'package:kazmo/art_core/widgets/layout/app_refresh_indicator.dart';
import 'package:kazmo/art_core/widgets/layout/app_state_view.dart';
import 'package:kazmo/art_core/widgets/navigation/kazmo_app_bar.dart';
import 'package:kazmo/art_core/widgets/shimmer/kazmo_skeleton.dart';
import 'package:kazmo/core/cache/preference_manager.dart';
import 'package:kazmo/core/di.dart';
import 'package:kazmo/core/services/location_service.dart';
import 'package:kazmo/features/home/presentation/home_cubit.dart';
import 'package:kazmo/features/home/presentation/home_state.dart';
import 'package:kazmo/features/home/presentation/widgets/kazmo_home_activity_filter.dart';
import 'package:kazmo/features/home/presentation/widgets/kazmo_home_city_pills.dart';
import 'package:kazmo/features/home/presentation/widgets/kazmo_home_empty_view.dart';
import 'package:kazmo/features/home/presentation/widgets/kazmo_home_header.dart';
import 'package:kazmo/features/home/presentation/widgets/kazmo_home_lounge_grid.dart';
import 'package:kazmo/features/home/presentation/widgets/kazmo_home_search_row.dart';
import 'package:kazmo/features/home/presentation/widgets/home_promotions.dart';
import 'package:kazmo/features/home/presentation/widgets/kazmo_home_section_header.dart';
import 'package:kazmo/features/home/presentation/widgets/kazmo_live_banner.dart';
import 'package:kazmo/features/notifications/presentation/notifications_cubit.dart';
import 'package:kazmo/features/profile/presentation/profile/profile_cubit.dart';
import 'package:kazmo/features/profile/presentation/profile/profile_state.dart';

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
  late final String userName;
  late final String? cachedAvatarUrl;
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
    cachedAvatarUrl = pref.getUserData()?.avatarUrl;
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
      if (mounted && widget.isActive) unawaited(_initializeHome());
    });
  }

  Future<void> _initializeHome() async {
    if (_initialized) return;
    _initialized = true;
    context.read<NotificationsCubit>().getNotifications(
      context.locale.languageCode,
    );
    await _homeCubit.init();
    if (mounted && widget.isActive) {
      _homeCubit.startLocationListening();
    }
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
          if (mounted && widget.isActive) unawaited(_initializeHome());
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
                cachedAvatarUrl: cachedAvatarUrl,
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
      (state.status == HomeStatus.initial ||
          state.status == HomeStatus.loading ||
          state.isLoungesLoading);
}

class _HomeScrollView extends StatelessWidget {
  final HomeState state;
  final ScrollController scrollController;
  final String userName;
  final String? cachedAvatarUrl;
  final String currentLocation;
  final VoidCallback? onProfileTap;

  const _HomeScrollView({
    required this.state,
    required this.scrollController,
    required this.userName,
    this.cachedAvatarUrl,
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
            child: Builder(
              builder: (context) {
                final profileCubit = context.read<ProfileCubit?>();
                if (profileCubit == null) {
                  return KazmoHomeHeader(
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
                    avatarUrl: cachedAvatarUrl,
                    onProfileTap: onProfileTap,
                  );
                }
                return BlocSelector<
                  ProfileCubit,
                  ProfileState,
                  (String?, String?)
                >(
                  bloc: profileCubit,
                  selector: (pState) =>
                      (pState.user?.name, pState.user?.avatarUrl),
                  builder: (context, profileInfo) {
                    final pName = profileInfo.$1?.trim();
                    final activeName = (pName != null && pName.isNotEmpty)
                        ? pName
                        : userName;
                    final resolvedDisplay = _displayName(activeName);
                    final pAvatar = profileInfo.$2?.trim();
                    final resolvedAvatar =
                        (pAvatar != null && pAvatar.isNotEmpty)
                        ? pAvatar
                        : cachedAvatarUrl;
                    return KazmoHomeHeader(
                      greeting: AppStrings.heyUser.tr(args: [resolvedDisplay]),
                      locationText: showLocationAction
                          ? '${AppStrings.turnOnLocation.tr()} \u00B7 $locationText'
                          : locationText,
                      showLocationAction: showLocationAction,
                      onLocationTap: showLocationAction
                          ? () =>
                                context.read<HomeCubit>().openLocationSettings()
                          : null,
                      pointsBalance: state.pointsBalance,
                      initials: _initials(activeName),
                      avatarUrl: resolvedAvatar,
                      onProfileTap: onProfileTap,
                    );
                  },
                );
              },
            ),
          ),
          const SliverToBoxAdapter(child: KazmoLiveBanner()),
          SliverToBoxAdapter(
            child: KazmoHomeSearchRow(
              onSearchTap: () => context.pushNamed(RouterKeys.search),
            ),
          ),
          const SliverToBoxAdapter(child: HomePromotions()),
          if (state.availableCities.isNotEmpty || state.isManualCitySelection)
            SliverToBoxAdapter(
              child: KazmoHomeCityPills(
                cities: state.availableCities,
                selectedCity: state.selectedCity,
                isManualCitySelection: state.isManualCitySelection,
                onSelected: (city) =>
                    context.read<HomeCubit>().selectCity(city),
                onEnableAutoCity: () =>
                    context.read<HomeCubit>().enableAutoCity(),
              ),
            ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacingTokens.s16,
                AppSpacingTokens.s12,
                AppSpacingTokens.s16,
                0,
              ),
              child: KazmoSegmentedControl(
                fixedPrimary: true,
                labels: [
                  state.hasLocation
                      ? AppStrings.nearest.tr()
                      : AppStrings.nearestLocationOff.tr(),
                  AppStrings.topRated.tr(),
                ],
                selectedIndex:
                    state.hasLocation &&
                        state.sortType == LoungeSortType.nearest
                    ? 0
                    : 1,
                onChanged: (index) => context.read<HomeCubit>().changeSortType(
                  index == 0 ? LoungeSortType.nearest : LoungeSortType.topRated,
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: KazmoHomeSectionHeader(
              text: AppStrings.allLounges.tr(),
              trailing: lounges.isNotEmpty
                  ? AppStrings.loungesCountLabel.tr(
                      args: [lounges.length.toString()],
                    )
                  : null,
              action: state.categories.isNotEmpty
                  ? KazmoHomeActivityFilter(
                      categories: state.categories,
                      selectedCategoryIds: state.selectedCategoryIds,
                      isArabic: isArabic,
                      onChanged: context
                          .read<HomeCubit>()
                          .setActivityCategories,
                    )
                  : null,
            ),
          ),
          if (lounges.isEmpty)
            SliverToBoxAdapter(child: KazmoHomeEmptyView(state: state))
          else
            KazmoHomeLoungeGrid(lounges: lounges),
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
          SliverToBoxAdapter(child: SizedBox(height: AppSpacingTokens.s16)),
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
