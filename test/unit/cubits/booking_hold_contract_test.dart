import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:kazmo/core/error/failures.dart';
import 'package:kazmo/features/checkout/domain/services/checkout_payload_builder.dart';
import 'package:kazmo/features/booking/data/models/booking_params.dart';
import 'package:kazmo/features/booking/domain/repositories/booking_repository.dart';
import 'package:kazmo/features/booking/domain/repositories/booking_waitlist_repository.dart';
import 'package:kazmo/features/booking/domain/strategies/booking_slot_strategy.dart';
import 'package:kazmo/features/booking/domain/usecases/join_booking_waitlist_usecase.dart';
import 'package:kazmo/features/booking/presentation/booking_cubit.dart';
import 'package:kazmo/features/booking/presentation/booking_state.dart';
import 'package:kazmo/features/home/data/models/lounge_model.dart';
import 'package:kazmo/features/lounge_details/data/models/room_model.dart';

class _Repository extends Mock implements BookingRepository {}

class _Waitlist extends Mock implements BookingWaitlistRepository {}

class _Slots extends Mock implements BookingSlotStrategy {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _Repository repository;
  late _Slots slots;
  late _Waitlist waitlist;
  late BookingCubit cubit;
  final date = DateTime(2030, 1, 10);

  setUpAll(() => registerFallbackValue(date));
  setUp(() async {
    repository = _Repository();
    slots = _Slots();
    waitlist = _Waitlist();
    when(
      () => repository.getRoomBookingsForDate(
        any(),
        any(),
        roomId: any(named: 'roomId'),
      ),
    ).thenAnswer((_) async => const Right([]));
    when(
      () => repository.getRoomSlotsWithPrices(
        roomId: any(named: 'roomId'),
        date: any(named: 'date'),
      ),
    ).thenAnswer((_) async => const Right([]));
    when(
      () => slots.calculateBookedSlots(
        rawBookings: any(named: 'rawBookings'),
        roomId: any(named: 'roomId'),
        date: any(named: 'date'),
      ),
    ).thenReturn([]);
    when(
      () => repository.quoteBookingPrice(
        roomId: any(named: 'roomId'),
        date: any(named: 'date'),
        startTime: any(named: 'startTime'),
        endTime: any(named: 'endTime'),
        playMode: any(named: 'playMode'),
        extraControllers: any(named: 'extraControllers'),
      ),
    ).thenAnswer((_) async => const Left(ServerFailure('fixture')));
    cubit = BookingCubit(
      repository,
      slots,
      BookingDetailsParams(
        lounge: LoungeModel.fromJson({
          'id': 'l',
          'name': 'Fixture',
          'opening_time': '10:00:00',
          'closing_time': '23:00:00',
        }),
        room: RoomModel.fromJson({'id': 'r', 'lounge_id': 'l'}),
        selectedDate: date,
        extras: const [],
      ),
      joinWaitlist: JoinBookingWaitlistUseCase(waitlist),
      waitlistRepository: waitlist,
    );
    await Future<void>.delayed(Duration.zero);
    cubit.emit(
      cubit.state.copyWith(startTime: const TimeOfDay(hour: 14, minute: 0)),
    );
  });
  tearDown(() => cubit.close());

  void response(Map<String, dynamic> payload) {
    when(
      () => repository.acquireBookingHold(
        roomIds: any(named: 'roomIds'),
        startTime: any(named: 'startTime'),
        endTime: any(named: 'endTime'),
      ),
    ).thenAnswer((_) async => Right(payload));
  }

  test(
    'changing only the second room updates its quote and checkout payload',
    () async {
      final params = BookingDetailsParams(
        lounge: LoungeModel.fromJson({
          'id': 'l',
          'opening_time': '10:00:00',
          'closing_time': '23:00:00',
        }),
        rooms: [
          for (final id in ['a', 'b'])
            RoomModel.fromJson({
              'id': id,
              'lounge_id': 'l',
              'hourly_rate_single': 100,
              'hourly_rate_multi': 150,
            }),
        ],
        selectedDate: date,
        extras: const [],
        roomPlayModes: const {'a': 'single', 'b': 'single'},
      );
      final multi = BookingCubit(
        repository,
        slots,
        params,
        joinWaitlist: JoinBookingWaitlistUseCase(waitlist),
        waitlistRepository: waitlist,
      );
      addTearDown(multi.close);
      await Future<void>.delayed(Duration.zero);
      multi.selectPlayMode(PlayMode.multi, forRoom: 'b');
      final prices = multi.state.getCalculatedSubtotals(params, false);
      expect(prices['totalPrice'], 250);
      final requests = CheckoutPayloadBuilder.buildRoomRequests(
        CheckoutParams(
          lounge: params.lounge,
          rooms: params.rooms,
          roomsBreakdown:
              prices['roomsBreakdown'] as List<Map<String, dynamic>>,
          date: date,
          startTime: const TimeOfDay(hour: 14, minute: 0),
          duration: 60,
          originalRoomSubtotal: 250,
          discountedRoomSubtotal: 250,
          discountAmount: 0,
          discountPercentage: 0,
          addonsTotal: 0,
          totalPrice: 250,
          originalTotalPrice: 250,
          addOns: const [],
        ),
      );
      expect(requests.map((request) => request['play_mode']), [
        'single',
        'multi',
      ]);
    },
  );

  test('open time is cleared when switching to a future date', () async {
    final timed = BookingCubit(
      repository,
      slots,
      BookingDetailsParams(
        lounge: LoungeModel.fromJson({
          'id': 'l',
          'name': 'L',
          'opening_time': '10:00:00',
          'closing_time': '23:00:00',
          'allow_open_time_sessions': true,
          'open_time_hourly_rate': 75,
        }),
        room: RoomModel.fromJson({
          'id': 'r',
          'lounge_id': 'l',
          'open_time_enabled': true,
          'is_available': true,
        }),
        selectedDate: date,
        extras: const [],
      ),
      joinWaitlist: JoinBookingWaitlistUseCase(waitlist),
      waitlistRepository: waitlist,
      nowProvider: () => DateTime.utc(2030, 1, 10, 11),
    );
    addTearDown(timed.close);
    await Future<void>.delayed(Duration.zero);
    expect(timed.effectiveOpenTimeHourlyRate, 75);
    timed.selectOpenTime();
    expect(timed.state.isOpenTime, isTrue);
    timed.selectDate(date.add(const Duration(days: 1)));
    await Future<void>.delayed(Duration.zero);
    expect(timed.state.isOpenTime, isFalse);
    expect(timed.effectiveOpenTimeHourlyRate, isNull);
    timed.selectOpenTime();
    expect(timed.state.isOpenTime, isFalse);
  });
  test('multi selection reaches the server price quote', () async {
    final multiCubit = BookingCubit(
      repository,
      slots,
      BookingDetailsParams(
        lounge: LoungeModel.fromJson({
          'id': 'l',
          'opening_time': '10:00:00',
          'closing_time': '23:00:00',
        }),
        room: RoomModel.fromJson({'id': 'r', 'lounge_id': 'l'}),
        selectedDate: date,
        extras: const [],
        playMode: 'multi',
      ),
      joinWaitlist: JoinBookingWaitlistUseCase(waitlist),
      waitlistRepository: waitlist,
    );
    addTearDown(multiCubit.close);
    await Future<void>.delayed(Duration.zero);
    expect(multiCubit.state.playMode, PlayMode.multi);
    multiCubit.emit(
      multiCubit.state.copyWith(
        startTime: const TimeOfDay(hour: 14, minute: 0),
      ),
    );
    await multiCubit.fetchPriceQuote();
    verify(
      () => repository.quoteBookingPrice(
        roomId: 'r',
        date: any(named: 'date'),
        startTime: any(named: 'startTime'),
        endTime: any(named: 'endTime'),
        playMode: 'multi',
        extraControllers: 0,
      ),
    ).called(1);
  });

  test(
    'canonical expires_at accepts a successfully reserved empty slot',
    () async {
      final expiry = DateTime.now().toUtc().add(const Duration(minutes: 10));
      response({
        'success': true,
        'hold_token': 'hold-fixture',
        'expires_at': expiry.toIso8601String(),
      });
      expect(await cubit.verifyAvailabilityBeforeProceed(), isTrue);
      expect(cubit.state.status, BookingStatus.success);
      expect(cubit.state.holdToken, 'hold-fixture');
      expect(cubit.state.holdExpiresAt, expiry);
      expect(cubit.state.heldStartAt, DateTime(2030, 1, 10, 14));
    },
  );

  test(
    'a malformed hold cannot proceed or claim the slot is occupied',
    () async {
      response({'success': true, 'hold_token': 'hold-fixture'});
      expect(await cubit.verifyAvailabilityBeforeProceed(), isFalse);
      expect(cubit.state.errorMessage, 'bookingHoldFailed');
      expect(cubit.state.holdToken, isNull);
    },
  );

  test(
    'a real conflict keeps the server error and clears the selection',
    () async {
      response({'success': false, 'error_code': 'slot_overlap'});
      expect(await cubit.verifyAvailabilityBeforeProceed(), isFalse);
      expect(cubit.state.errorMessage, 'slot_overlap');
      expect(cubit.state.startTime, isNull);
      expect(cubit.state.holdToken, isNull);
    },
  );

  test(
    'an unexplained rejection is not reported as a booking conflict',
    () async {
      response({'success': false});
      expect(await cubit.verifyAvailabilityBeforeProceed(), isFalse);
      expect(cubit.state.errorMessage, 'bookingHoldFailed');
    },
  );
  test(
    'hold for abandoned selection is released and cannot advance checkout',
    () async {
      final pending = Completer<Either<Failure, Map<String, dynamic>>>();
      when(
        () => repository.acquireBookingHold(
          roomIds: any(named: 'roomIds'),
          startTime: any(named: 'startTime'),
          endTime: any(named: 'endTime'),
        ),
      ).thenAnswer((_) => pending.future);
      when(
        () => repository.releaseBookingHold('abandoned'),
      ).thenAnswer((_) async => const Right(null));
      final acquire = cubit.verifyAvailabilityBeforeProceed();
      cubit.selectDate(date.add(const Duration(days: 1)));
      pending.complete(
        Right({
          'success': true,
          'hold_token': 'abandoned',
          'expires_at': DateTime.now()
              .add(const Duration(minutes: 10))
              .toIso8601String(),
        }),
      );
      expect(await acquire, isFalse);
      expect(cubit.state.holdToken, isNull);
      verify(() => repository.releaseBookingHold('abandoned')).called(1);
    },
  );
}
