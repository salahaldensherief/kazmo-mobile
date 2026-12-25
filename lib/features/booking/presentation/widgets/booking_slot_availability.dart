import 'package:flutter/material.dart';
import 'package:playspot/features/booking/domain/services/operational_slot_clock.dart';
import 'package:playspot/features/home/data/models/lounge_model.dart';

import '../booking_state.dart';

/// Presentation-only view over the slots the booking cubit already loaded.
///
/// It never prices a slot and never mutates availability; it only filters the
/// operational start times using the cubit's supplied slot-price and booking
/// data so the grid, the sticky bar and the empty state stay consistent.
abstract final class BookingSlotAvailability {
  static const OperationalSlotClock _clock = OperationalSlotClock();

  static List<TimeOfDay> futureSlots(
    BookingState state,
    LoungeModel lounge, {
    DateTime? nowInstant,
  }) {
    final candidates = _clock.generateAvailableSlots(
      selectedDate: state.selectedDate,
      opensAt: lounge.openingTime,
      closesAt: lounge.closingTime,
      nowInstant: nowInstant,
    );

    if (state.slotPrices.isEmpty) return candidates;

    return candidates
        .where((slot) {
          final slotPrice = state.getSlotPrice(slot);
          return slotPrice == null || slotPrice.isValidPriced;
        })
        .toList(growable: false);
  }

  /// Slots shown in the picker, including upcoming slots within the 60-minute
  /// lead-time cutoff so they can be rendered as disabled with the reason
  /// instead of being silently hidden.
  static List<TimeOfDay> visibleSlots(
    BookingState state,
    LoungeModel lounge, {
    DateTime? nowInstant,
  }) {
    final candidates = _clock.generateAvailableSlots(
      selectedDate: state.selectedDate,
      opensAt: lounge.openingTime,
      closesAt: lounge.closingTime,
      nowInstant: nowInstant,
      includeLeadTimeBlockedSlots: true,
    );

    if (state.slotPrices.isEmpty) return candidates;

    return candidates
        .where((slot) {
          final slotPrice = state.getSlotPrice(slot);
          return slotPrice == null || slotPrice.isValidPriced;
        })
        .toList(growable: false);
  }

  static bool isLeadTimeBlocked(
    BookingState state,
    LoungeModel lounge,
    TimeOfDay slot, {
    DateTime? nowInstant,
  }) {
    return _clock.isBeforeMinimumLeadTime(
      businessDate: state.selectedDate,
      slot: slot,
      opensAt: lounge.openingTime,
      closesAt: lounge.closingTime,
      nowInstant: nowInstant,
    );
  }

  static bool isBooked(BookingState state, TimeOfDay slot) =>
      state.bookedTimeSlots.any((booked) => isSameSlot(booked, slot));

  static bool isSameSlot(TimeOfDay first, TimeOfDay second) =>
      first.hour == second.hour && first.minute == second.minute;

  static bool hasAvailableSlot(BookingState state, LoungeModel lounge) {
    return futureSlots(state, lounge).any((slot) => !isBooked(state, slot));
  }

  static List<TimeOfDay> bookedSlots(BookingState state, LoungeModel lounge) {
    return futureSlots(
      state,
      lounge,
    ).where((slot) => isBooked(state, slot)).toList(growable: false);
  }

  /// Whether [slot] falls inside the currently selected start + duration range.
  static bool isWithinSelection(
    BookingState state,
    LoungeModel lounge,
    TimeOfDay slot,
  ) {
    final start = state.startTime;
    if (start == null) return false;

    DateTime resolve(TimeOfDay value) => _clock.resolve(
      businessDate: state.selectedDate,
      slot: value,
      opensAt: lounge.openingTime,
      closesAt: lounge.closingTime,
    );

    final startAt = resolve(start);
    final candidate = resolve(slot);
    return !candidate.isBefore(startAt) &&
        candidate.isBefore(
          startAt.add(Duration(minutes: state.durationMinutes)),
        );
  }
}
