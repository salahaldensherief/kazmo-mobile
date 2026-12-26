import 'dart:async';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:kazmo/core/error/failures.dart';
import 'package:kazmo/features/my_bookings/data/models/booking_model.dart';
import 'package:kazmo/features/my_bookings/domain/repositories/my_bookings_repository.dart';
import 'package:kazmo/features/my_bookings/presentation/my_bookings_cubit.dart';

class _Repository extends Mock implements MyBookingsRepository {}

void main() {
  test('pending refresh after disposal does not emit or fetch again', () async {
    final repository = _Repository();
    final pending = Completer<Either<Failure, List<BookingModel>>>();
    when(
      () => repository.getMyBookings(forceRefresh: any(named: 'forceRefresh')),
    ).thenAnswer((_) => pending.future);
    final cubit = MyBookingsCubit(repository);
    final refresh = cubit.getMyBookings();
    await cubit.getMyBookings();
    await cubit.close();
    pending.complete(const Right([]));
    await refresh;
    verify(
      () => repository.getMyBookings(forceRefresh: any(named: 'forceRefresh')),
    ).called(1);
  });
  test('forced highlight refresh waits for the queued request', () async {
    final repository = _Repository();
    final first = Completer<Either<Failure, List<BookingModel>>>();
    final second = Completer<Either<Failure, List<BookingModel>>>();
    var calls = 0;
    when(
      () => repository.getMyBookings(forceRefresh: true),
    ).thenAnswer((_) => ++calls == 1 ? first.future : second.future);
    when(
      () => repository.getMyRefundRequests(),
    ).thenAnswer((_) async => const Right([]));
    final cubit = MyBookingsCubit(repository);
    addTearDown(cubit.close);
    final load = cubit.getMyBookings();
    var done = false;
    final target = cubit.refreshBookingsIfStale(force: true).then((_) {
      done = true;
    });
    first.complete(const Right([]));
    await load;
    expect(calls, 2);
    expect(done, isFalse);
    second.complete(const Right([]));
    await target;
    expect(done, isTrue);
  });

  test('late cancellation failure is ignored after disposal', () async {
    final repository = _Repository();
    final pending = Completer<Either<Failure, void>>();
    when(
      () => repository.cancelBooking('booking', 'urgent'),
    ).thenAnswer((_) => pending.future);
    final cubit = MyBookingsCubit(repository);
    final cancel = cubit.cancelBooking('booking', 'urgent');
    await cubit.close();
    pending.complete(const Left(ServerFailure('fixture')));
    await cancel;
    verifyNever(
      () => repository.getMyBookings(forceRefresh: any(named: 'forceRefresh')),
    );
  });

  test(
    'passive refreshBookingsIfStale coalesces with an in-flight fetch',
    () async {
      final repository = _Repository();
      final pending = Completer<Either<Failure, List<BookingModel>>>();
      when(
        () =>
            repository.getMyBookings(forceRefresh: any(named: 'forceRefresh')),
      ).thenAnswer((_) => pending.future);

      final cubit = MyBookingsCubit(repository);
      final first = cubit.refreshBookingsIfStale(force: false);
      // Second passive call (e.g. lazy tab initState) while first is in-flight
      await cubit.refreshBookingsIfStale(force: false);

      pending.complete(const Right([]));
      await first;
      await Future<void>.delayed(Duration.zero);
      await cubit.close();

      verify(
        () =>
            repository.getMyBookings(forceRefresh: any(named: 'forceRefresh')),
      ).called(1);
    },
  );
}
