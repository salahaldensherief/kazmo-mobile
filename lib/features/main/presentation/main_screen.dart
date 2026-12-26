import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_tabler_icons/flutter_tabler_icons.dart';
import 'package:go_router/go_router.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/utils/app_logger.dart';
import 'package:kazmo/art_core/widgets/navigation/kazmo_bottom_navigation.dart';
import 'package:kazmo/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:kazmo/features/home/presentation/home_cubit.dart';
import 'package:kazmo/features/home/presentation/home_screen.dart';
import 'package:kazmo/features/profile/presentation/profile/profile_cubit.dart';
import 'package:kazmo/features/profile/presentation/profile/profile_state.dart';
import 'package:kazmo/features/profile/presentation/profile/profile_screen.dart';
import 'package:kazmo/features/my_bookings/presentation/my_bookings_screen.dart';

import '../../../art_core/presentation/locale_cubit.dart';
import '../../../art_core/router/router_keys.dart';
import '../../../art_core/widgets/layout/app_bottom_sheet.dart';
import '../../../core/notifications/notification_router.dart';
import '../../../core/notifications/push_notification_service.dart';
import '../../active_session/presentation/active_session_cubit.dart';
import '../../active_session/presentation/active_session_state.dart';
import '../../active_session/presentation/widgets/lounge_review_bottom_sheet.dart';
import '../../notifications/presentation/notifications_cubit.dart';
import '../../notifications/presentation/notifications_state.dart';
import '../../my_bookings/presentation/my_bookings_cubit.dart';
import '../../app_status/domain/entities/app_status_type.dart';
import '../../app_status/presentation/cubit/app_status_cubit.dart';
import '../../app_status/presentation/cubit/app_status_state.dart';
import '../../app_status/presentation/widgets/maintenance_banner.dart';

class MainScreen extends StatefulWidget {
  final int initialIndex;
  final int tabRequestVersion;
  final String? highlightedBookingId;
  const MainScreen({
    super.key,
    this.initialIndex = 0,
    this.tabRequestVersion = 0,
    this.highlightedBookingId,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with WidgetsBindingObserver {
  late int _selectedIndex;
  late final Set<int> _visitedTabs;
  int? _previousPointsBalance;
  String? _autoOpenedSessionId;

  final Map<int, DateTime> _lastRefreshTime = {};
  final Map<int, bool> _hasPendingRefresh = {};
  final Map<int, Timer?> _pendingRefreshTimers = {};

  static const Duration _refreshThreshold = Duration(seconds: 60);
  static const Duration _floorWindow = Duration(milliseconds: 1500);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _selectedIndex = widget.initialIndex;
    _visitedTabs = {widget.initialIndex};
    _previousPointsBalance = context.read<ProfileCubit>().state.pointsBalance;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final lang = context.locale.languageCode;
      // N-04: Sync profiles.language once after auth if it differs from current locale
      unawaited(context.read<LocaleCubit>().syncProfileLanguageIfNeeded());
      // N-07: Load server unread count and start realtime subscription at shell start
      unawaited(
        context.read<NotificationsCubit>().initializeUnreadAndRealtime(lang),
      );
      // N-16: Replay any notification tap that was deferred while signing in
      NotificationRouter.handlePending();
      if (_selectedIndex == 0) {
        context.read<ActiveSessionCubit>().loadActiveSession();
      } else {
        _refreshModuleData(_selectedIndex);
      }
      _lastRefreshTime[_selectedIndex] = DateTime.now();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      // N-20: Re-attempt FCM token sync on foreground resume if APNs was slow at launch
      unawaited(PushNotificationService.instance.retryTokenSyncIfNeeded());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    for (final timer in _pendingRefreshTimers.values) {
      timer?.cancel();
    }
    AppLogger.debug(
      "CLEAN_UP: MainScreen and Home branch disposed successfully.",
    );
    super.dispose();
  }

  void _onItemTapped(int index, {bool force = false}) {
    final now = DateTime.now();
    final lastRefresh = _lastRefreshTime[index];

    // 1.5s Floor Window: If triggered within 1.5s floor, queue a single pending refresh
    if (lastRefresh != null) {
      final elapsed = now.difference(lastRefresh);
      if (elapsed < _floorWindow) {
        if (!(_hasPendingRefresh[index] ?? false)) {
          _hasPendingRefresh[index] = true;
          final remainingFloor = _floorWindow - elapsed;

          _pendingRefreshTimers[index]?.cancel();
          _pendingRefreshTimers[index] = Timer(remainingFloor, () {
            if (mounted) {
              _hasPendingRefresh[index] = false;
              _onItemTapped(index, force: true);
            }
          });
        }

        if (_selectedIndex != index) {
          setState(() {
            _selectedIndex = index;
            _visitedTabs.add(index);
          });
        }
        return;
      }
    }

    final bool isStale =
        lastRefresh == null || now.difference(lastRefresh) > _refreshThreshold;

    if (force || isStale) {
      _lastRefreshTime[index] = now;
      _refreshModuleData(index, force: force);
    }

    if (_selectedIndex != index) {
      setState(() {
        _selectedIndex = index;
        _visitedTabs.add(index);
      });
    }
  }

  void _refreshModuleData(int index, {bool force = false}) {
    AppLogger.debug(
      "AUTO_REFRESH: Refreshing data for module index $index (force=$force)",
    );
    try {
      switch (index) {
        case 0:
          context.read<HomeCubit>().refreshHome();
          break;
        case 1:
          context.read<MyBookingsCubit>().refreshBookingsIfStale(force: force);
          break;
        case 2:
          context.read<ProfileCubit>().getUserData();
          break;
      }
      // Always refresh active session check
      context.read<ActiveSessionCubit>().loadActiveSession();
    } on Object catch (e) {
      AppLogger.debug("AUTO_REFRESH_ERROR: $e");
    }
  }

  @override
  void didUpdateWidget(covariant MainScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.tabRequestVersion != oldWidget.tabRequestVersion ||
        widget.initialIndex != oldWidget.initialIndex) {
      // Force-refresh when arriving from an external navigation (e.g. post-checkout)
      _onItemTapped(widget.initialIndex, force: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LocaleCubit>();
    final screens = [
      _visitedTabs.contains(0)
          ? HomeScreen(
              isActive: _selectedIndex == 0,
              onProfileTap: () => _onItemTapped(2),
            )
          : const SizedBox.shrink(),
      _visitedTabs.contains(1)
          ? MyBookingsScreen(
              isTab: true,
              highlightedBookingId: widget.highlightedBookingId,
            )
          : const SizedBox.shrink(),
      _visitedTabs.contains(2)
          ? const ProfileScreen()
          : const SizedBox.shrink(),
    ];
    final navigationItems = <(IconData, String)>[
      (TablerIcons.home, AppStrings.home.tr()),
      (TablerIcons.calendar, AppStrings.bookings.tr()),
      (TablerIcons.user, AppStrings.profile.tr()),
    ];

    return MultiBlocListener(
      listeners: [
        BlocListener<LocaleCubit, Locale>(
          listenWhen: (previous, current) => previous != current,
          listener: (context, locale) {
            _refreshModuleData(_selectedIndex, force: true);
          },
        ),
        BlocListener<ActiveSessionCubit, ActiveSessionState>(
          listenWhen: (prev, curr) =>
              prev.status != ActiveSessionStatus.loaded &&
              curr.status == ActiveSessionStatus.loaded &&
              curr.session != null,
          listener: (context, state) {
            final sessionId = state.session?.bookingId;
            if (sessionId == null || _autoOpenedSessionId == sessionId) {
              return;
            }
            // Only auto-open ActiveSession when MainScreen is the top route so
            // background refreshes never yank the user out of Checkout,
            // Lounge Details, or another active screen.
            if (ModalRoute.of(context)?.isCurrent != true) return;
            _autoOpenedSessionId = sessionId;
            try {
              context.pushNamed(RouterKeys.activeSession);
            } on Object catch (e) {
              AppLogger.debug('Active session navigation skipped: $e');
            }
          },
        ),
        BlocListener<ActiveSessionCubit, ActiveSessionState>(
          listenWhen: (prev, curr) =>
              prev.pendingReviewSession != curr.pendingReviewSession &&
              curr.pendingReviewSession != null,
          listener: (context, state) {
            final session = state.pendingReviewSession;
            if (session == null) return;
            final cubit = context.read<ActiveSessionCubit>();
            AppBottomSheet.show(
              context: context,
              enableDrag: false,
              isDismissible: false,
              child: LoungeReviewBottomSheet(
                loungeName: session.loungeName.isNotEmpty
                    ? session.loungeName
                    : session.roomName,
                onSubmit: (rating, comment) => cubit.submitReview(
                  rating: rating,
                  comment: comment,
                  reviewSession: session,
                ),
              ),
            ).whenComplete(() => cubit.releaseReviewPrompt(session.bookingId));
          },
        ),
        BlocListener<NotificationsCubit, NotificationsState>(
          listenWhen: (prev, curr) =>
              prev.pendingActiveSessionKey != curr.pendingActiveSessionKey &&
              curr.pendingActiveSessionKey != null,
          listener: (context, state) {
            context
                .read<NotificationsCubit>()
                .clearPendingActiveSessionNavigation();
            final currentPath = GoRouterState.of(context).uri.path;
            if (currentPath == RouterKeys.activeSession) return;
            context.pushNamed(RouterKeys.activeSession);
          },
        ),
        BlocListener<ProfileCubit, ProfileState>(
          listenWhen: (prev, curr) => curr.pointsBalance != prev.pointsBalance,
          listener: (context, state) {
            final prev = _previousPointsBalance ?? state.pointsBalance;
            if (prev > 0 && state.pointsBalance > prev) {
              final gainedPoints = state.pointsBalance - prev;
              GameHudToast.show(
                context,
                AppStrings.pointsEarnedToast.tr(
                  args: [
                    gainedPoints.toString(),
                    state.pointsBalance.toString(),
                  ],
                ),
                type: ToastType.success,
              );
            }
            _previousPointsBalance = state.pointsBalance;
          },
        ),
      ],
      child: PopScope(
        canPop: _selectedIndex == 0,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop && _selectedIndex != 0) {
            _onItemTapped(0);
          }
        },
        child: Scaffold(
          backgroundColor: AppColorTokens.of(context).canvas,
          body: Column(
            children: [
              BlocBuilder<AppStatusCubit, AppStatusState>(
                buildWhen: (previous, current) =>
                    previous.statusType != current.statusType ||
                    previous.statusEntity != current.statusEntity,
                builder: (context, appStatusState) {
                  if (appStatusState.statusType !=
                      AppStatusType.maintenanceRestricted) {
                    return const SizedBox.shrink();
                  }

                  return MaintenanceBanner(
                    customMessage:
                        appStatusState.statusEntity?.maintenanceMessage,
                  );
                },
              ),
              Expanded(
                child: IndexedStack(index: _selectedIndex, children: screens),
              ),
              RepaintBoundary(
                child: KazmoBottomNavigation(
                  items: navigationItems,
                  selectedIndex: _selectedIndex,
                  onChanged: _onItemTapped,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
