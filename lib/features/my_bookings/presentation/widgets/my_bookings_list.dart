import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/layout/app_refresh_indicator.dart';
import 'package:kazmo/art_core/widgets/layout/app_state_view.dart';
import 'package:kazmo/features/my_bookings/data/models/booking_model.dart';
import 'package:kazmo/features/my_bookings/presentation/widgets/booking_card.dart';

/// Scrollable list for one My Bookings tab with pull-to-refresh, empty state,
/// and consistent list insets.
class MyBookingsList extends StatelessWidget {
  final List<BookingModel> bookings;
  final String emptyTitle;
  final IconData emptyIcon;
  final bool isUpcomingTab;
  final int tabIndex;
  final String? highlightedBookingId;
  final String? cancellingBookingId;
  final Map<String, GlobalKey> cardKeys;
  final Future<void> Function() onRefresh;
  final ValueChanged<String> onCancelBooking;

  const MyBookingsList({
    super.key,
    required this.bookings,
    required this.emptyTitle,
    required this.emptyIcon,
    required this.isUpcomingTab,
    required this.tabIndex,
    required this.highlightedBookingId,
    required this.cancellingBookingId,
    required this.cardKeys,
    required this.onRefresh,
    required this.onCancelBooking,
  });

  @override
  Widget build(BuildContext context) {
    final target = highlightedBookingId;
    final pinned = target == null
        ? -1
        : bookings.indexWhere((booking) => booking.id == target);
    return AppRefreshIndicator(
      onRefresh: onRefresh,
      child: bookings.isEmpty
          ? LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(
                      start: AppSpacingTokens.s16,
                      end: AppSpacingTokens.s16,
                      bottom: AppSpacingTokens.s16,
                    ),
                    child: Center(
                      child: AppStateView.empty(
                        title: emptyTitle.tr(),
                        icon: emptyIcon,
                        actionLabel: AppStrings.findALounge.tr(),
                        onAction: () =>
                            context.goNamed(RouterKeys.home, extra: 0),
                      ),
                    ),
                  ),
                ),
              ),
            )
          : ListView.separated(
              key: ValueKey((tabIndex, target, pinned >= 0)),
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSpacingTokens.s16,
                AppSpacingTokens.s16,
                AppSpacingTokens.s16,
                AppSpacingTokens.s16,
              ),
              itemCount: bookings.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppSpacingTokens.s12),
              itemBuilder: (context, index) {
                // Keep a distant target mounted even when the list is lazy.
                final source = pinned <= 0 || index > pinned
                    ? index
                    : index == 0
                    ? pinned
                    : index - 1;
                final booking = bookings[source];
                final cardKey = cardKeys.putIfAbsent(
                  '${tabIndex}_${booking.id}',
                  () => GlobalKey(),
                );
                return KeyedSubtree(
                  key: cardKey,
                  child: BookingCard(
                    booking: booking,
                    isCancelling: booking.id == cancellingBookingId,
                    onCancel: () => onCancelBooking(booking.id),
                  ),
                );
              },
            ),
    );
  }
}
