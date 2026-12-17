import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/shimmer/kazmo_skeleton.dart';
import 'package:playspot/features/booking/data/models/booking_params.dart';

import '../booking_cubit.dart';
import '../booking_state.dart';
import 'booking_activity_selection.dart';
import 'booking_bottom_bar.dart';
import 'booking_header.dart';
import 'booking_rooms_chips.dart';
import 'booking_session_summary.dart';
import 'booking_slot_availability.dart';
import 'duration_selector.dart';
import 'time_slot_grid.dart';

/// Screen state machine: `loading`, the two availability variants and
/// `no-slots`. The sixth state, `price-changed`, is presented on demand by
/// `PriceChangedBottomSheet` and is not derived from booking availability.
enum _BookingPhase { loading, availabilityAll, availabilityOne, noSlots }

/// Booking body composition. Every section owns its own targeted BlocBuilder.
class BookingBody extends StatelessWidget {
  static const double bottomClearance = 108;

  final BookingDetailsParams params;

  const BookingBody({super.key, required this.params});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<BookingCubit, BookingState>(
      buildWhen: (previous, current) =>
          previous.status != current.status ||
          previous.selectedDate != current.selectedDate ||
          previous.startTime != current.startTime ||
          previous.durationMinutes != current.durationMinutes ||
          previous.bookedTimeSlots != current.bookedTimeSlots ||
          previous.slotPrices != current.slotPrices ||
          previous.holdToken != current.holdToken,
      builder: (context, state) {
        final phase = _resolvePhase(context, state);
        if (phase == _BookingPhase.loading) {
          return const Padding(
            padding: EdgeInsets.all(AppSpacingTokens.s16),
            child: KazmoSkeleton(variant: KazmoSkeletonVariant.page),
          );
        }

        return Stack(
          children: [
            SingleChildScrollView(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacingTokens.s16,
                AppSpacingTokens.s8,
                AppSpacingTokens.s16,
                bottomClearance,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  BookingHeader(selectedDate: params.selectedDate),
                  const SizedBox(height: AppSpacingTokens.s16),
                  BookingRoomsChips(rooms: params.rooms),
                  const SizedBox(height: AppSpacingTokens.s16),
                  const DurationSelector(),
                  const SizedBox(height: AppSpacingTokens.s16),
                  BookingActivitySelection(
                    rooms: params.rooms,
                    roomPlayModes: params.roomPlayModes,
                  ),
                  const SizedBox(height: AppSpacingTokens.s16),
                  TimeSlotGrid(lounge: params.lounge),
                  const SizedBox(height: AppSpacingTokens.s16),
                  BookingSessionSummary(params: params),
                ],
              ),
            ),
            BookingBottomBar(params: params),
          ],
        );
      },
    );
  }

  _BookingPhase _resolvePhase(BuildContext context, BookingState state) {
    if (state.status == BookingStatus.initial) {
      return _BookingPhase.loading;
    }
    if (state.status == BookingStatus.loading &&
        state.startTime == null &&
        state.bookedTimeSlots.isEmpty &&
        state.slotPrices.isEmpty) {
      return _BookingPhase.loading;
    }
    if (!BookingSlotAvailability.hasAvailableSlot(state, params.lounge)) {
      return _BookingPhase.noSlots;
    }
    final maxDuration = context
        .read<BookingCubit>()
        .getMaxAvailableDurationMinutes();
    return maxDuration <= 60
        ? _BookingPhase.availabilityOne
        : _BookingPhase.availabilityAll;
  }
}
