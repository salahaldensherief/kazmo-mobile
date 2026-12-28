import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:kazmo/core/cache/preference_manager.dart';
import 'package:kazmo/core/services/supabase_storage_service.dart';
import 'package:kazmo/core/utils/booking_error_formatter.dart';
import 'package:kazmo/features/booking/data/models/booking_params.dart';
import 'package:kazmo/features/booking/domain/repositories/booking_repository.dart';
import 'package:kazmo/features/checkout/data/repositories/checkout_repository_impl.dart';
import 'package:kazmo/features/checkout/domain/usecases/manage_checkout_hold_usecase.dart';
import 'package:kazmo/features/checkout/domain/usecases/quote_checkout_usecase.dart';
import 'package:kazmo/features/checkout/domain/usecases/submit_checkout_usecase.dart';
import 'package:kazmo/features/checkout/domain/usecases/watch_checkout_booking_usecase.dart';
import 'package:kazmo/features/checkout/presentation/checkout_cubit.dart';
import 'package:kazmo/features/checkout/presentation/checkout_state.dart';
import 'package:kazmo/features/home/data/models/lounge_model.dart';
import 'package:kazmo/features/lounge_details/data/models/room_model.dart';

class _MockBookingRepository extends Mock implements BookingRepository {}

class _MockPreferenceManager extends Mock implements PreferenceManager {}

class _MockStorageService extends Mock implements StorageService {}

class _MockRoomModel extends Mock implements RoomModel {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late _MockBookingRepository bookingRepository;
  late _MockPreferenceManager preferenceManager;
  late _MockStorageService storageService;
  late CheckoutCubit cubit;

  setUp(() {
    bookingRepository = _MockBookingRepository();
    preferenceManager = _MockPreferenceManager();
    storageService = _MockStorageService();

    final repo = CheckoutRepositoryImpl(
      bookingRepository,
      preferenceManager,
      storageService,
    );
    cubit = CheckoutCubit(
      QuoteCheckoutUseCase(repo),
      SubmitCheckoutUseCase(repo),
      ManageCheckoutHoldUseCase(repo),
      WatchCheckoutBookingUseCase(repo),
    );

    when(
      () => bookingRepository.releaseBookingHold(any()),
    ).thenAnswer((_) async => const Right(null));
  });

  tearDown(() async => cubit.close());

  CheckoutParams buildParams({
    required String loungeId,
    bool allowCashPayment = true,
  }) {
    final room = _MockRoomModel();
    when(() => room.id).thenReturn('room-$loungeId');
    when(() => room.hourlyRate).thenReturn(100);
    when(() => room.extraControllerPrice).thenReturn(20);
    return CheckoutParams(
      lounge: LoungeModel(
        id: loungeId,
        name: 'Lounge $loungeId',
        imageUrl: '',
        rating: 4.5,
        distance: 1.0,
        pricePerHour: 100,
        isOpen: true,
        openingTime: '00:00',
        closingTime: '23:59',
        walletNumber: '01012345678',
        allowCashPayment: allowCashPayment,
      ),
      rooms: [room],
      date: DateTime(2026, 12, 20),
      startTime: const TimeOfDay(hour: 15, minute: 0),
      duration: 60,
      originalRoomSubtotal: 100,
      discountedRoomSubtotal: 100,
      discountAmount: 0,
      discountPercentage: 0,
      addonsTotal: 0,
      totalPrice: 100,
      originalTotalPrice: 100,
      addOns: const [],
      holdToken: 'hold-$loungeId',
      holdExpiresAt: DateTime.now().add(const Duration(minutes: 10)),
    );
  }

  void stubQuote(Map<String, dynamic> quote) {
    when(
      () => bookingRepository.quoteBookingCheckout(
        holdToken: any(named: 'holdToken'),
        roomRequests: any(named: 'roomRequests'),
        extraItems: any(named: 'extraItems'),
        voucherCode: any(named: 'voucherCode'),
      ),
    ).thenAnswer((_) async => Right(quote));
  }

  test(
    '3 completed bookings at lounge A unlock cash; lounge B at 0 keeps cash locked',
    () async {
      stubQuote({
        'final_total': 100.0,
        'allow_cash_payment': true,
        'completed_bookings_at_lounge': 3,
        'cash_unlock_threshold': 3,
        'remaining_bookings_for_cash': 0,
        'cash_available': true,
      });

      await cubit.initCheckout(buildParams(loungeId: 'lounge-a'));
      expect(cubit.state.isCashEnabled, isTrue);
      expect(cubit.state.completedBookingsCount, 3);
      expect(cubit.state.remainingBookingsForCash, 0);

      cubit.selectPaymentMethod(PaymentMethod.cash);
      expect(cubit.state.selectedMethod, PaymentMethod.cash);

      // Different lounge starts at 0 -> cash locked with Arabic Fusha message
      stubQuote({
        'final_total': 100.0,
        'allow_cash_payment': true,
        'completed_bookings_at_lounge': 0,
        'cash_unlock_threshold': 3,
        'remaining_bookings_for_cash': 3,
        'cash_available': false,
      });

      await cubit.initCheckout(buildParams(loungeId: 'lounge-b'));
      expect(cubit.state.isCashEnabled, isFalse);
      expect(cubit.state.selectedMethod, PaymentMethod.vodafoneCash);
      expect(
        cubit.state.cashDisabledReason,
        'يتبقّى 3 حجوزات مكتملة في هذه الصالة لتفعيل الدفع نقداً.',
      );
    },
  );

  test(
    'remaining bookings Arabic Fusha message reflects 2 and 1 remaining',
    () async {
      stubQuote({
        'final_total': 100.0,
        'allow_cash_payment': true,
        'completed_bookings_at_lounge': 1,
        'cash_unlock_threshold': 3,
        'remaining_bookings_for_cash': 2,
        'cash_available': false,
      });

      await cubit.initCheckout(buildParams(loungeId: 'lounge-a'));
      expect(cubit.state.isCashEnabled, isFalse);
      expect(
        cubit.state.cashDisabledReason,
        'يتبقّى حجزان مكتملان في هذه الصالة لتفعيل الدفع نقداً.',
      );

      stubQuote({
        'final_total': 100.0,
        'allow_cash_payment': true,
        'completed_bookings_at_lounge': 2,
        'cash_unlock_threshold': 3,
        'remaining_bookings_for_cash': 1,
        'cash_available': false,
      });

      await cubit.initCheckout(buildParams(loungeId: 'lounge-a'));
      expect(cubit.state.isCashEnabled, isFalse);
      expect(
        cubit.state.cashDisabledReason,
        'يتبقّى حجز مكتمل واحد في هذه الصالة لتفعيل الدفع نقداً.',
      );
    },
  );

  test(
    'lounge with allow_cash_payment false keeps cash disabled at any count',
    () async {
      stubQuote({
        'final_total': 100.0,
        'allow_cash_payment': false,
        'completed_bookings_at_lounge': 10,
        'cash_unlock_threshold': 3,
        'remaining_bookings_for_cash': 0,
        'cash_available': false,
      });

      await cubit.initCheckout(
        buildParams(loungeId: 'lounge-no-cash', allowCashPayment: false),
      );
      expect(cubit.state.allowCashPayment, isFalse);
      expect(cubit.state.isCashEnabled, isFalse);
      cubit.selectPaymentMethod(PaymentMethod.cash);
      expect(cubit.state.selectedMethod, PaymentMethod.vodafoneCash);
    },
  );

  test(
    'require_prepaid_first_time overrides the cash unlock even with 3+ completed',
    () async {
      stubQuote({
        'final_total': 100.0,
        'allow_cash_payment': true,
        'require_prepaid_first_time': true,
        'completed_bookings_at_lounge': 5,
        'cash_unlock_threshold': 3,
        'remaining_bookings_for_cash': 0,
        'cash_available': false,
      });

      await cubit.initCheckout(buildParams(loungeId: 'lounge-prepaid'));
      expect(cubit.state.isCashEnabled, isFalse);
      expect(cubit.state.cashDisabledReason, 'loungeRequiresPrepayment');
      cubit.selectPaymentMethod(PaymentMethod.cash);
      expect(cubit.state.selectedMethod, PaymentMethod.vodafoneCash);
      expect(
        getBookingErrorMessage('CASH_REQUIRES_PREPAYMENT', false),
        'هذه الصالة تتطلب الدفع المسبق دائماً، ولا يتاح الدفع نقداً فيها.',
      );
    },
  );

  test(
    'booking error formatter returns plain Arabic Fusha for cash eligibility errors',
    () {
      expect(
        getBookingErrorMessage('CASH_REQUIRES_COMPLETED_BOOKINGS:3', true),
        'يتبقّى 3 حجوزات مكتملة في هذه الصالة لتفعيل الدفع نقداً.',
      );
      expect(
        getBookingErrorMessage('CASH_REQUIRES_COMPLETED_BOOKINGS:2', false),
        'يتبقّى حجزان مكتملان في هذه الصالة لتفعيل الدفع نقداً.',
      );
      expect(
        getBookingErrorMessage('CASH_REQUIRES_COMPLETED_BOOKINGS:1', true),
        'يتبقّى حجز مكتمل واحد في هذه الصالة لتفعيل الدفع نقداً.',
      );
      expect(
        getBookingErrorMessage('CASH_PAYMENT_DISABLED', true),
        'الدفع نقداً غير متاح في هذه الصالة.',
      );
    },
  );

  test(
    'trust-first cash policy maps multi-room, active limit, no-show rehab, and warning states from server quote',
    () async {
      // 1. Trust-first default: clean player with 0 completed bookings gets cash enabled
      stubQuote({
        'final_total': 100.0,
        'allow_cash_payment': true,
        'require_prepaid_first_time': false,
        'completed_bookings_at_lounge': 0,
        'cash_unlock_threshold': 3,
        'remaining_bookings_for_cash': 0,
        'cash_available': true,
        'cash_trust_status': 'trusted',
        'no_show_strikes_count': 0,
        'no_show_grace_minutes': 15,
      });
      await cubit.initCheckout(buildParams(loungeId: 'lounge-trust'));
      expect(cubit.state.isCashEnabled, isTrue);

      // 2. Strike 1 warning: cash stays enabled and quote carries warned status
      stubQuote({
        'final_total': 100.0,
        'allow_cash_payment': true,
        'require_prepaid_first_time': false,
        'completed_bookings_at_lounge': 0,
        'cash_unlock_threshold': 3,
        'remaining_bookings_for_cash': 0,
        'cash_available': true,
        'cash_trust_status': 'warned',
        'no_show_strikes_count': 1,
        'no_show_grace_minutes': 15,
      });
      await cubit.initCheckout(buildParams(loungeId: 'lounge-warned'));
      expect(cubit.state.isCashEnabled, isTrue);
      expect(cubit.state.serverQuote?['cash_trust_status'], 'warned');

      // 3. Multi-room cash blocked
      stubQuote({
        'final_total': 200.0,
        'allow_cash_payment': true,
        'require_prepaid_first_time': false,
        'completed_bookings_at_lounge': 0,
        'cash_unlock_threshold': 3,
        'remaining_bookings_for_cash': 0,
        'cash_available': false,
        'cash_block_reason': 'CASH_MULTI_ROOM_REQUIRES_DEPOSIT',
        'cash_trust_status': 'trusted',
      });
      await cubit.initCheckout(buildParams(loungeId: 'lounge-multi'));
      expect(cubit.state.isCashEnabled, isFalse);
      expect(cubit.state.cashDisabledReason, 'cashMultiDeposit');

      // 4. Active cash booking cap reached
      stubQuote({
        'final_total': 100.0,
        'allow_cash_payment': true,
        'require_prepaid_first_time': false,
        'completed_bookings_at_lounge': 0,
        'cash_unlock_threshold': 3,
        'remaining_bookings_for_cash': 0,
        'cash_available': false,
        'cash_block_reason': 'CASH_ACTIVE_BOOKING_LIMIT_REACHED',
        'cash_trust_status': 'trusted',
      });
      await cubit.initCheckout(buildParams(loungeId: 'lounge-cap'));
      expect(cubit.state.isCashEnabled, isFalse);
      expect(cubit.state.cashDisabledReason, 'cashActiveLimit');

      // 5. Strike 2+ deposit required with 2 rehab bookings remaining
      stubQuote({
        'final_total': 100.0,
        'allow_cash_payment': true,
        'require_prepaid_first_time': false,
        'completed_bookings_at_lounge': 0,
        'cash_unlock_threshold': 3,
        'remaining_bookings_for_cash': 2,
        'cash_available': false,
        'cash_block_reason': 'NO_SHOW_DEPOSIT_REQUIRED',
        'cash_trust_status': 'deposit_required',
        'no_show_strikes_count': 2,
      });
      await cubit.initCheckout(buildParams(loungeId: 'lounge-rehab'));
      expect(cubit.state.isCashEnabled, isFalse);
      expect(cubit.state.cashDisabledReason, 'cashRehab');
      expect(cubit.state.remainingBookingsForCash, 2);
    },
  );
}
