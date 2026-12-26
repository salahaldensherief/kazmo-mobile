import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/theme/app_theme.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/images/app_images.dart';
import 'package:kazmo/core/constants/booking_status.dart';
import 'package:kazmo/features/checkout/presentation/widgets/booking_confirmed_dialog.dart';
import 'package:kazmo/features/checkout/presentation/widgets/booking_qr_code.dart';
import 'package:kazmo/features/my_bookings/data/models/booking_model.dart';
import 'package:kazmo/features/my_bookings/presentation/my_bookings_cubit.dart';
import 'package:kazmo/features/my_bookings/presentation/my_bookings_screen.dart';
import 'package:kazmo/features/my_bookings/presentation/my_bookings_state.dart';
import 'package:kazmo/features/my_bookings/presentation/widgets/booking_card.dart';
import 'package:kazmo/features/my_bookings/presentation/widgets/booking_receipt_dialog.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockMyBookingsCubit extends Mock implements MyBookingsCubit {}

BookingModel _sampleBooking({
  String id = 'bk-12345678-abcd',
  String loungeName = 'KAZMO Arena',
  double totalPrice = 250,
  String? senderAccount = '01012345678',
  String? transactionReference = 'TX-998877',
  String? proofImageUrl = 'https://example.invalid/receipt.png',
}) {
  return BookingModel(
    id: id,
    loungeId: 'lounge-1',
    roomId: 'room-1',
    loungeName: loungeName,
    loungeLocation: 'Cairo',
    roomName: 'VIP Room 1',
    controllersCount: 2,
    screenSize: '65"',
    date: DateTime(2026, 12, 27),
    startTime: '20:00',
    endTime: '22:00',
    status: BookingStatus.upcoming,
    paymentStatus: 'partial',
    totalPrice: totalPrice,
    startDateTime: DateTime(2026, 12, 27, 20),
    paymentMethod: 'manual_transfer',
    depositPaid: true,
    senderAccount: senderAccount,
    transactionReference: transactionReference,
    proofImageUrl: proofImageUrl,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    await initializeDateFormatting('en');
    await initializeDateFormatting('ar');
  });

  testWidgets(
    '2a: BookingConfirmedDialog shows code & QR and passes highlightedBookingId to home route',
    (tester) async {
      Object? capturedExtra;
      final booking = _sampleBooking(id: 'bk-confirm-42');

      final router = GoRouter(
        initialLocation: '/trigger',
        routes: [
          GoRoute(
            path: '/trigger',
            builder: (context, _) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () {
                    BookingConfirmedDialog.showConfirmed(context, booking);
                  },
                  child: const Text('Show Confirmed'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: RouterKeys.home,
            name: RouterKeys.home,
            builder: (_, state) {
              capturedExtra = state.extra;
              return const Scaffold(body: Text('Home Landed'));
            },
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
      );

      await tester.tap(find.text('Show Confirmed'));
      await tester.pumpAndSettle();

      // Code and QR are both visible on confirmation dialog
      expect(find.byType(BookingConfirmedDialog), findsOneWidget);
      expect(find.byType(KazmoQRCode), findsOneWidget);
      expect(find.textContaining('bk-confirm-42'), findsOneWidget);

      // Primary button pops dialog and navigates with tabIndex: 1 + highlightedBookingId
      final buttons = find.descendant(
        of: find.byType(BookingConfirmedDialog),
        matching: find.byType(AppButton),
      );
      await tester.tap(buttons.first);
      await tester.pumpAndSettle();

      expect(find.byType(BookingConfirmedDialog), findsNothing);
      expect(find.text('Home Landed'), findsOneWidget);
      expect(capturedExtra, isA<Map<String, dynamic>>());
      final extraMap = capturedExtra! as Map<String, dynamic>;
      expect(extraMap['tabIndex'], 1);
      expect(extraMap['highlightedBookingId'], 'bk-confirm-42');
    },
  );

  testWidgets(
    '2a: MyBookingsScreen forces refresh for a distant target and highlights target booking when highlightedBookingId is passed',
    (tester) async {
      final cubit = _MockMyBookingsCubit();
      final other = _sampleBooking(id: 'bk-other-1', loungeName: 'Other Club');
      final target = _sampleBooking(
        id: 'bk-target-99',
        loungeName: 'Target Arena',
      );
      final loadedState = MyBookingsState(
        status: MyBookingsStatus.success,
        upcomingBookings: [
          other,
          for (var index = 0; index < 35; index++)
            _sampleBooking(id: 'distant-$index'),
          target,
        ],
      );

      when(() => cubit.state).thenReturn(loadedState);
      when(
        () => cubit.stream,
      ).thenAnswer((_) => const Stream<MyBookingsState>.empty());
      when(
        () => cubit.refreshBookingsIfStale(force: any(named: 'force')),
      ).thenAnswer((_) async {});
      when(() => cubit.close()).thenAnswer((_) async {});

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: BlocProvider<MyBookingsCubit>.value(
            value: cubit,
            child: const MyBookingsScreen(
              isTab: true,
              highlightedBookingId: 'bk-target-99',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      verify(() => cubit.refreshBookingsIfStale(force: true)).called(1);

      final cards = tester.widgetList<BookingCard>(find.byType(BookingCard));
      expect(cards.first.booking.id, 'bk-target-99');
      final targetCard = cards.firstWhere(
        (c) => c.booking.id == 'bk-target-99',
      );
      final otherCard = cards.firstWhere((c) => c.booking.id == 'bk-other-1');
      expect(targetCard.isHighlighted, isTrue);
      expect(otherCard.isHighlighted, isFalse);

      // Flush BookingCard's 3-second highlight timer before teardown.
      await tester.pump(const Duration(seconds: 4));
    },
  );

  testWidgets(
    '2b: BookingReceiptDialog shows receipt image, sender account, and transfer reference without repeating card fields',
    (tester) async {
      final booking = _sampleBooking(
        id: 'bk-99887766',
        loungeName: 'KAZMO Arena',
        totalPrice: 250,
        senderAccount: '01012345678',
        transactionReference: 'REF-7788',
      );

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (_, _) => MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: BookingReceiptDialog(
                booking: booking,
                showTimeline: false,
                receiptUrlResolver: (_) async =>
                    'https://example.invalid/receipt.png',
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      // Keeps ONLY what the card does not show
      expect(find.byType(AppImage), findsOneWidget);
      expect(find.text('01012345678'), findsOneWidget);
      expect(find.text('REF-7788'), findsOneWidget);

      // Does NOT repeat lounge name, booking id, total, or date
      expect(find.text('KAZMO Arena'), findsNothing);
      expect(find.textContaining('bk-99887'), findsNothing);
      expect(find.textContaining('250'), findsNothing);
      expect(find.text(AppStrings.loungeVenue), findsNothing);
      expect(find.text(AppStrings.bookingId), findsNothing);
      expect(find.text(AppStrings.receiptTotalAmount), findsNothing);
      expect(find.text(AppStrings.date), findsNothing);
    },
  );
}
