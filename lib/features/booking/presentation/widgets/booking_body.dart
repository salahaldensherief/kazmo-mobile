import 'package:easy_localization/easy_localization.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/navigation/booking_flow_stepper.dart';
import 'package:kazmo/art_core/widgets/shimmer/kazmo_skeleton.dart';
import 'package:kazmo/features/booking/data/models/booking_params.dart';

import '../booking_cubit.dart';
import '../booking_state.dart';
import 'booking_activity_selection.dart';
import 'booking_bottom_bar.dart';
import 'booking_header.dart';
import 'booking_rooms_chips.dart';
import 'booking_session_summary.dart';
import 'duration_selector.dart';
import 'time_slot_grid.dart';

/// Booking body composition. Every section owns its own targeted BlocBuilder.
class BookingBody extends StatelessWidget {
  final BookingDetailsParams params;

  const BookingBody({super.key, required this.params});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<BookingCubit, BookingState, bool>(
      selector: (state) =>
          state.status == BookingStatus.initial ||
          (state.status == BookingStatus.loading &&
              state.startTime == null &&
              state.bookedTimeSlots.isEmpty &&
              state.slotPrices.isEmpty),
      builder: (context, initialLoading) {
        if (initialLoading) {
          return const Padding(
            padding: EdgeInsets.all(AppSpacingTokens.s16),
            child: KazmoSkeleton(variant: KazmoSkeletonVariant.page),
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacingTokens.s16,
                  AppSpacingTokens.s8,
                  AppSpacingTokens.s16,
                  AppSpacingTokens.s24,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const BookingFlowStepper(currentStep: 2),
                    const SizedBox(height: AppSpacingTokens.s16),
                    Semantics(
                      header: true,
                      child: AppText(
                        text: AppStrings.selectedRooms.tr(),
                        variant: AppTextVariant.subheading,
                      ),
                    ),
                    const SizedBox(height: AppSpacingTokens.s8),
                    BookingRoomsChips(rooms: params.rooms),
                    if (params.rooms.any(
                      (room) => room.activityOptions.isNotEmpty,
                    )) ...[
                      const SizedBox(height: AppSpacingTokens.s12),
                      BookingActivitySelection(rooms: params.rooms),
                    ],
                    const SizedBox(height: AppSpacingTokens.s24),
                    BlocSelector<BookingCubit, BookingState, DateTime>(
                      selector: (state) => state.selectedDate,
                      builder: (_, date) => BookingHeader(selectedDate: date),
                    ),
                    const SizedBox(height: AppSpacingTokens.s8),
                    if (params.rooms.length > 1) ...[
                      Semantics(
                        header: true,
                        child: AppText(
                          text: AppStrings.commonTimes.tr(),
                          variant: AppTextVariant.label,
                        ),
                      ),
                      const SizedBox(height: AppSpacingTokens.s8),
                    ],
                    TimeSlotGrid(
                      multiRoom: params.rooms.length > 1,
                      onEditRooms: () => BookingRoomsChips.editSelection(
                        context,
                        params.rooms,
                        null,
                      ),
                      lounge: params.lounge,
                      focusSelection: true,
                    ),
                    const Divider(height: AppSpacingTokens.s32),
                    const DurationSelector(),
                    const SizedBox(height: AppSpacingTokens.s12),
                    BookingSessionSummary(params: params),
                  ],
                ),
              ),
            ),
            BookingBottomBar(params: params),
          ],
        );
      },
    );
  }
}
