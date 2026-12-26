import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/controls/kazmo_tabs.dart';
import 'package:kazmo/art_core/widgets/layout/app_state_view.dart';
import 'package:kazmo/art_core/widgets/navigation/kazmo_app_bar.dart';
import 'package:kazmo/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:kazmo/art_core/widgets/shimmer/kazmo_skeleton.dart';
import 'package:kazmo/features/my_bookings/presentation/widgets/cancel_booking_reason_dialog.dart';
import 'package:kazmo/features/my_bookings/presentation/widgets/my_bookings_list.dart';
import 'package:kazmo/features/my_bookings/presentation/widgets/refund_requests_section.dart';

import 'my_bookings_cubit.dart';
import 'my_bookings_state.dart';

class MyBookingsScreen extends StatefulWidget {
  final bool isTab;
  final String? highlightedBookingId;
  final int? initialTabIndex;

  const MyBookingsScreen({
    super.key,
    this.isTab = false,
    this.highlightedBookingId,
    this.initialTabIndex,
  });

  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  final Map<String, GlobalKey> _cardKeys = {};
  late int _selectedTab;
  bool _hasHighlighted = false;
  bool _hasNotifiedMissingTarget = false;
  String? _previousCancellingId;

  @override
  void initState() {
    super.initState();
    final requested = widget.initialTabIndex;
    _selectedTab = (requested != null && requested >= 0 && requested <= 2)
        ? requested
        : 0;
    _refreshTarget();
  }

  int _refreshVersion = 0;
  bool _refreshingTarget = false;

  void _refreshTarget() {
    final version = ++_refreshVersion;
    final force = widget.highlightedBookingId?.isNotEmpty ?? false;
    _refreshingTarget = force;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || version != _refreshVersion) return;
      final cubit = context.read<MyBookingsCubit>();
      await cubit.refreshBookingsIfStale(force: force);
      if (!mounted || version != _refreshVersion) return;
      _refreshingTarget = false;
      _checkAndHighlightBooking(cubit.state);
    });
  }

  @override
  void didUpdateWidget(covariant MyBookingsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.highlightedBookingId != oldWidget.highlightedBookingId ||
        widget.initialTabIndex != oldWidget.initialTabIndex) {
      _hasHighlighted = false;
      _hasNotifiedMissingTarget = false;
      final requested = widget.initialTabIndex;
      if (requested != null &&
          requested >= 0 &&
          requested <= 2 &&
          _selectedTab != requested) {
        setState(() => _selectedTab = requested);
      }
      _refreshTarget();
    }
  }

  void _checkAndHighlightBooking(MyBookingsState state) {
    if (_refreshingTarget) return;
    final targetId = widget.highlightedBookingId;
    var targetTab = -1;
    if (targetId != null && targetId.isNotEmpty) {
      if (state.cancelledBookings.any((b) => b.id == targetId)) {
        targetTab = 2;
      } else if (state.pastBookings.any((b) => b.id == targetId)) {
        targetTab = 1;
      } else if (state.upcomingBookings.any((b) => b.id == targetId)) {
        targetTab = 0;
      } else if (state.status == MyBookingsStatus.success &&
          !_hasNotifiedMissingTarget) {
        _hasNotifiedMissingTarget = true;
        GameHudToast.show(
          context,
          AppStrings.notificationTargetUnavailable.tr(),
          type: ToastType.info,
        );
      }
    }

    final requested = widget.initialTabIndex;
    if ((targetId == null || targetId.isEmpty) &&
        targetTab == -1 &&
        requested != null &&
        requested >= 0 &&
        requested <= 2) {
      targetTab = requested;
    }

    if (targetTab != -1 && !_hasHighlighted) {
      _hasHighlighted = true;
      if (_selectedTab != targetTab) {
        setState(() => _selectedTab = targetTab);
      }
      if (targetId != null && targetId.isNotEmpty) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || targetId != widget.highlightedBookingId) return;
          final key =
              _cardKeys['${_selectedTab}_$targetId'] ?? _cardKeys[targetId];
          final cardContext = key?.currentContext;
          if (cardContext != null) {
            Scrollable.ensureVisible(
              cardContext,
              duration: const Duration(milliseconds: 200),
              curve: Curves.easeOutCubic,
              alignment: 0.25,
            );
          }
        });
        WidgetsBinding.instance.ensureVisualUpdate();
      }
    }
  }

  void _selectTab(int index) {
    if (_selectedTab == index) return;
    HapticFeedback.selectionClick();
    setState(() => _selectedTab = index);
  }

  Future<void> _showCancelConfirmation(
    BuildContext context,
    String bookingId,
  ) async {
    final cubit = context.read<MyBookingsCubit>();
    final matching = cubit.state.upcomingBookings.where(
      (b) => b.id == bookingId,
    );
    final booking = matching.isNotEmpty ? matching.first : null;
    // Only ask the refund question when money was actually paid.
    final isPrepaid =
        booking != null &&
        (booking.depositPaid ||
            booking.paymentStatus == 'paid' ||
            booking.paymentStatus == 'partial');
    var chosenRefundMethod = 'cash_at_lounge';

    final reason = await showDialog<String>(
      context: context,
      builder: (_) => CancelBookingReasonDialog(
        isPrepaid: isPrepaid,
        onRefundMethodSelected: (method) => chosenRefundMethod = method,
      ),
    );
    if (!context.mounted || reason == null) return;
    await cubit.cancelBooking(
      bookingId,
      reason,
      refundMethod: isPrepaid ? chosenRefundMethod : 'cash_at_lounge',
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final showBack =
        !widget.isTab && (context.canPop() || Navigator.canPop(context));

    return BlocListener<MyBookingsCubit, MyBookingsState>(
      listenWhen: (previous, current) =>
          previous.status != current.status ||
          previous.cancellingBookingId != current.cancellingBookingId ||
          previous.upcomingBookings != current.upcomingBookings ||
          previous.pastBookings != current.pastBookings ||
          previous.cancelledBookings != current.cancelledBookings,
      listener: (context, state) {
        _checkAndHighlightBooking(state);
        if (_previousCancellingId != null &&
            state.cancellingBookingId == null) {
          if (state.status == MyBookingsStatus.success) {
            GameHudToast.show(
              context,
              AppStrings.bookingCancelledSuccess.tr(),
              type: ToastType.success,
            );
          } else if (state.status == MyBookingsStatus.failure) {
            GameHudToast.show(
              context,
              state.errorMessage ?? AppStrings.somethingWentWrong.tr(),
              type: ToastType.error,
            );
          }
        }
        _previousCancellingId = state.cancellingBookingId;
      },
      child: Scaffold(
        backgroundColor: tokens.canvas,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              KazmoAppBar(
                title: AppStrings.myBookings.tr(),
                back: showBack,
                onBack: () {
                  if (context.canPop() || Navigator.canPop(context)) {
                    context.pop();
                  } else {
                    context.goNamed(RouterKeys.home);
                  }
                },
              ),
              BlocBuilder<MyBookingsCubit, MyBookingsState>(
                buildWhen: (previous, current) =>
                    previous.upcomingBookings.length !=
                        current.upcomingBookings.length ||
                    previous.pastBookings.length !=
                        current.pastBookings.length ||
                    previous.cancelledBookings.length !=
                        current.cancelledBookings.length,
                builder: (context, state) => Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacingTokens.s16,
                  ),
                  child: KazmoTabs(
                    labels: [
                      AppStrings.upcoming.tr(),
                      AppStrings.past.tr(),
                      AppStrings.cancelled.tr(),
                    ],
                    selectedIndex: _selectedTab,
                    onChanged: _selectTab,
                    counts: {
                      if (state.upcomingBookings.isNotEmpty)
                        0: state.upcomingBookings.length,
                    },
                  ),
                ),
              ),
              Expanded(
                child: BlocBuilder<MyBookingsCubit, MyBookingsState>(
                  buildWhen: (previous, current) =>
                      previous.status != current.status ||
                      previous.errorMessage != current.errorMessage ||
                      previous.cancellingBookingId !=
                          current.cancellingBookingId ||
                      previous.upcomingBookings != current.upcomingBookings ||
                      previous.pastBookings != current.pastBookings ||
                      previous.cancelledBookings != current.cancelledBookings ||
                      previous.refundRequests != current.refundRequests,
                  builder: (context, state) {
                    final allEmpty =
                        state.upcomingBookings.isEmpty &&
                        state.pastBookings.isEmpty &&
                        state.cancelledBookings.isEmpty;
                    if (state.status == MyBookingsStatus.loading && allEmpty) {
                      return const SingleChildScrollView(
                        padding: EdgeInsets.all(AppSpacingTokens.s16),
                        child: KazmoSkeleton(
                          variant: KazmoSkeletonVariant.list,
                          rows: 2,
                        ),
                      );
                    }
                    if (state.status == MyBookingsStatus.failure && allEmpty) {
                      return Padding(
                        padding: const EdgeInsets.all(AppSpacingTokens.s16),
                        child: AppStateView.error(
                          title:
                              state.errorMessage ??
                              AppStrings.errorLoadingBookings.tr(),
                          onRetry: () => context
                              .read<MyBookingsCubit>()
                              .refreshBookingsIfStale(force: true),
                        ),
                      );
                    }

                    final (
                      bookings,
                      emptyTitle,
                      emptyIcon,
                      isUpcoming,
                    ) = switch (_selectedTab) {
                      0 => (
                        state.upcomingBookings,
                        AppStrings.noUpcomingBookings,
                        Icons.calendar_today_outlined,
                        true,
                      ),
                      1 => (
                        state.pastBookings,
                        AppStrings.noPastBookings,
                        Icons.history_rounded,
                        false,
                      ),
                      _ => (
                        state.cancelledBookings,
                        AppStrings.noCancelledBookings,
                        Icons.cancel_presentation_outlined,
                        false,
                      ),
                    };

                    final list = MyBookingsList(
                      bookings: bookings,
                      emptyTitle: emptyTitle,
                      emptyIcon: emptyIcon,
                      isUpcomingTab: isUpcoming,
                      tabIndex: _selectedTab,
                      highlightedBookingId: widget.highlightedBookingId,
                      cancellingBookingId: state.cancellingBookingId,
                      cardKeys: _cardKeys,
                      onRefresh: () => context
                          .read<MyBookingsCubit>()
                          .refreshBookingsIfStale(force: true),
                      onCancelBooking: (id) =>
                          _showCancelConfirmation(context, id),
                    );

                    if (_selectedTab == 2 && state.refundRequests.isNotEmpty) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          RefundRequestsSection(requests: state.refundRequests),
                          Expanded(child: list),
                        ],
                      );
                    }
                    return list;
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
