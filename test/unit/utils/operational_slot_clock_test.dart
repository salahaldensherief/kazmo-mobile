import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/core/utils/booking_error_formatter.dart';
import 'package:playspot/features/booking/domain/services/operational_slot_clock.dart';

void main() {
  const clock = OperationalSlotClock();
  final day = DateTime(2030, 1, 31);

  test('overnight early-morning slot belongs to the following date', () {
    expect(
      clock.resolve(
        businessDate: day,
        slot: const TimeOfDay(hour: 1, minute: 30),
        opensAt: '18:00',
        closesAt: '03:00',
      ),
      DateTime(2030, 2, 1, 1, 30),
    );
  });

  test('morning venue does not shift morning slots to tomorrow', () {
    expect(
      clock.resolve(
        businessDate: day,
        slot: const TimeOfDay(hour: 8, minute: 0),
        opensAt: '07:00',
        closesAt: '22:00',
      ),
      DateTime(2030, 1, 31, 8),
    );
  });

  test('opening slot of a 24-hour venue stays on its business date', () {
    expect(
      clock.resolve(
        businessDate: day,
        slot: const TimeOfDay(hour: 9, minute: 0),
        opensAt: '09:00',
        closesAt: '09:00',
      ),
      DateTime(2030, 1, 31, 9),
    );
  });

  test('invalid operating hours do not invent a day offset', () {
    expect(
      clock.resolve(
        businessDate: day,
        slot: const TimeOfDay(hour: 1, minute: 0),
        opensAt: '-1:00',
        closesAt: '03:00',
      ),
      DateTime(2030, 1, 31, 1),
    );
  });

  test('minimum lead time is 60 minutes: 59m blocked, 60m and 61m allowed', () {
    expect(OperationalSlotClock.minimumBookingLeadTimeMinutes, 60);
    // 2030-01-31 12:00 UTC == 14:00 Africa/Cairo (UTC+2 in winter)
    final nowUtc = DateTime.utc(2030, 1, 31, 12, 1);
    final venueNow = clock.nowInVenue(instant: nowUtc);
    final businessDate = DateTime(venueNow.year, venueNow.month, venueNow.day);

    // 15:00 is 59 minutes after 14:01 -> blocked
    expect(
      clock.isBeforeMinimumLeadTime(
        businessDate: businessDate,
        slot: const TimeOfDay(hour: 15, minute: 0),
        opensAt: '10:00',
        closesAt: '23:00',
        nowInstant: nowUtc,
      ),
      isTrue,
    );

    // 15:02 (61 min after 14:01) -> allowed
    expect(
      clock.isBeforeMinimumLeadTime(
        businessDate: businessDate,
        slot: const TimeOfDay(hour: 15, minute: 2),
        opensAt: '10:00',
        closesAt: '23:00',
        nowInstant: nowUtc,
      ),
      isFalse,
    );

    // Default generateAvailableSlots excludes <60m slots; includeLeadTimeBlockedSlots retains them
    final bookable = clock.generateAvailableSlots(
      selectedDate: businessDate,
      opensAt: '10:00',
      closesAt: '23:00',
      nowInstant: nowUtc,
    );
    expect(bookable.contains(const TimeOfDay(hour: 15, minute: 0)), isFalse);
    expect(bookable.contains(const TimeOfDay(hour: 15, minute: 15)), isTrue);

    final visible = clock.generateAvailableSlots(
      selectedDate: businessDate,
      opensAt: '10:00',
      closesAt: '23:00',
      nowInstant: nowUtc,
      includeLeadTimeBlockedSlots: true,
    );
    expect(visible.contains(const TimeOfDay(hour: 14, minute: 15)), isTrue);
    expect(visible.contains(const TimeOfDay(hour: 15, minute: 0)), isTrue);
    expect(visible.contains(const TimeOfDay(hour: 15, minute: 15)), isTrue);
    expect(visible.contains(const TimeOfDay(hour: 14, minute: 0)), isFalse);
  });

  test('BOOKING_LEAD_TIME_TOO_SHORT formats to plain Arabic Fusha', () {
    const expected =
        'يجب أن يكون موعد بداية الحجز بعد ساعة واحدة على الأقل من الوقت الحالي.';
    expect(
      getBookingErrorMessage('BOOKING_LEAD_TIME_TOO_SHORT', false),
      expected,
    );
    expect(
      getBookingErrorMessage('BOOKING_LEAD_TIME_TOO_SHORT', true),
      expected,
    );
  });
}
