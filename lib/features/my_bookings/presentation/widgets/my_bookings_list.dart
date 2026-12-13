import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/router/router_keys.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/layout/app_refresh_indicator.dart';
import 'package:playspot/art_core/widgets/layout/app_state_view.dart';
import 'package:playspot/features/my_bookings/data/models/booking_model.dart';
import 'package:playspot/features/my_bookings/presentation/widgets/booking_card.dart';

/// Scrollable list for one My Bookings tab with pull-to-refresh, empty state,
/// and floating bottom-nav clearance.
class MyBookingsList extends StatelessWidget {
  static const double _navClearance = 100;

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
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    return AppRefreshIndicator(
      onRefresh: onRefresh,
      child: bookings.isEmpty
          ? LayoutBuilder(
              builder: (context, constraints) => SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: constraints.maxHeight),
                  child: Padding(
                    padding: EdgeInsetsDirectional.only(
                      start: AppSpacingTokens.s16,
                      end: AppSpacingTokens.s16,
                      bottom: _navClearance + bottomInset,
                    ),
                    child: Center(
                      child: AppStateView.empty(
                        title: emptyTitle.tr(),
                        icon: emptyIcon,
                        actionLabel: isUpcomingTab
                            ? AppStrings.exploreLoungesAndBook.tr()
                            : null,
                        onAction: isUpcomingTab
                            ? () => context.goNamed(RouterKeys.home)
                            : null,
                      ),
                    ),
                  ),
                ),
              ),
            )
          : ListView.separated(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsetsDirectional.fromSTEB(
                AppSpacingTokens.s16,
                AppSpacingTokens.s16,
                AppSpacingTokens.s16,
                _navClearance + bottomInset,
              ),
              itemCount: bookings.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppSpacingTokens.s12),
              itemBuilder: (context, index) {
                final booking = bookings[index];
                final cardKey = cardKeys.putIfAbsent(
                  '${tabIndex}_${booking.id}',
                  () => GlobalKey(),
                );
                return KeyedSubtree(
                  key: cardKey,
                  child: BookingCard(
                    booking: booking,
                    isHighlighted: booking.id == highlightedBookingId,
                    isCancelling: booking.id == cancellingBookingId,
                    onCancel: () => onCancelBooking(booking.id),
                  ),
                );
              },
            ),
    );
  }
}
