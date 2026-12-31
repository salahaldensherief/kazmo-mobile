import 'package:kazmo/features/lounge_details/presentation/widgets/room_extras_tray.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/lounge_booking_selection.dart';
import 'package:kazmo/features/checkout/domain/services/checkout_payload_builder.dart';
import 'package:kazmo/features/checkout/presentation/widgets/checkout_value_pair.dart';
import 'package:kazmo/art_core/widgets/text/price_widget.dart';
import 'package:kazmo/features/booking/presentation/widgets/booking_header.dart';
import 'package:kazmo/features/booking/presentation/widgets/booking_rooms_chips.dart';
import 'package:kazmo/features/booking/presentation/widgets/booking_bottom_bar.dart';
import 'package:kazmo/features/booking/presentation/widgets/booking_session_summary.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/room_type_label.dart';
import 'package:kazmo/features/checkout/presentation/widgets/checkout_labels.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/theme/app_theme.dart';
import 'package:kazmo/art_core/widgets/navigation/booking_flow_stepper.dart';
import 'package:kazmo/features/booking/data/models/booking_params.dart';
import 'package:kazmo/features/booking/domain/entities/room_slot_price.dart';
import 'package:kazmo/features/booking/domain/repositories/booking_repository.dart';
import 'package:kazmo/features/booking/presentation/booking_cubit.dart';
import 'package:kazmo/features/booking/presentation/booking_state.dart';
import 'package:kazmo/features/booking/presentation/widgets/booking_activity_selection.dart';
import 'package:kazmo/features/booking/presentation/widgets/booking_body.dart';
import 'package:kazmo/features/booking/presentation/widgets/duration_selector.dart';
import 'package:kazmo/features/booking/presentation/widgets/time_slot_grid.dart';
import 'package:kazmo/features/checkout/presentation/checkout_cubit.dart';
import 'package:kazmo/features/checkout/presentation/checkout_state.dart';
import 'package:kazmo/features/checkout/presentation/widgets/checkout_body.dart';
import 'package:kazmo/features/home/data/models/lounge_model.dart';
import 'package:kazmo/features/lounge_details/data/models/extra_model.dart';
import 'package:kazmo/features/lounge_details/data/models/room_model.dart';
import 'package:kazmo/features/lounge_details/domain/entities/lounge_operating_status.dart';
import 'package:kazmo/features/lounge_details/domain/repositories/lounge_details_repository.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/lounge_details_cubit.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/lounge_details_state.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/widgets/booking_canteen_panel.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/widgets/lounge_details_bottom_bar.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_inline_extras_carousel.dart';
import 'package:kazmo/features/profile/presentation/profile/profile_cubit.dart';
import 'package:kazmo/features/profile/presentation/profile/profile_state.dart';
import 'package:kazmo/features/tournaments/domain/usecases/get_tournaments_usecase.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/local_translations_loader.dart';
import '../support/mock_booking_cubit.dart';
import '../support/mock_home_repository.dart';

class _MockDetailsRepo extends Mock implements LoungeDetailsRepository {}

class _MockBookingRepo extends Mock implements BookingRepository {}

class _MockTournaments extends Mock implements GetTournamentsUseCase {}

class _MockCheckoutCubit extends MockCubit<CheckoutState>
    implements CheckoutCubit {}

class _MockProfileCubit extends MockCubit<ProfileState>
    implements ProfileCubit {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const coffee = ExtraModel(
    id: 'coffee',
    name: 'Iced Coffee',
    nameAr: 'آيس كوفي',
    nameEn: 'Iced Coffee',
    price: 45,
    category: 'drinks',
  );
  const nachos = ExtraModel(
    id: 'nachos',
    name: 'Nachos',
    nameAr: 'ناتشوز بالجبنة',
    nameEn: 'Cheese Nachos',
    price: 65,
    category: 'snacks',
  );
  const soldOut = ExtraModel(
    id: 'sold',
    name: 'Sold Out',
    nameAr: 'نفذت الكمية',
    nameEn: 'Sold Out',
    price: 30,
    category: 'drinks',
    isAvailable: false,
  );

  final lounge = LoungeModel(
    id: 'lounge-1',
    name: 'KAZMO Arena',
    imageUrl: '',
    rating: 4.8,
    distance: 1.2,
    pricePerHour: 120,
    isOpen: true,
    openingTime: '10:00',
    closingTime: '23:00',
  );

  final room = RoomModel(
    id: 'room-1',
    loungeId: 'lounge-1',
    spaceType: 'vip_room',
    nameAr: 'غرفة VIP بلايستيشن 5',
    nameEn: 'VIP PS5 Room',
    activityNames: const ['PS5'],
    maxCapacity: 4,
    hourlyRateSingle: 150,
    hourlyRateMulti: 200,
    isAvailable: true,
    images: const [],
    featuresAr: const ['تكييف', 'واي فاي'],
    featuresEn: const ['AC', 'WiFi'],
  );

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    await initializeDateFormatting('ar');
    await initializeDateFormatting('en');
    registerFallbackValue(const TimeOfDay(hour: 18, minute: 0));
  });

  Future<void> pumpApp(
    WidgetTester tester,
    Widget child, {
    Locale locale = const Locale('ar'),
    Size size = const Size(390, 844),
    double textScale = 1.0,
    bool dark = true,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('ar'), Locale('en')],
        startLocale: locale,
        saveLocale: false,
        path: 'assets/lang',
        assetLoader: const LocalTranslationsLoader(),
        child: Builder(
          builder: (context) => ScreenUtilInit(
            designSize: const Size(390, 844),
            builder: (_, _) => MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
              locale: context.locale,
              supportedLocales: context.supportedLocales,
              localizationsDelegates: context.localizationDelegates,
              builder: (context, widget) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(textScale)),
                child: widget ?? const SizedBox.shrink(),
              ),
              home: Scaffold(body: child),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  group('BookingFlowStepper', () {
    for (final locale in [const Locale('ar'), const Locale('en')]) {
      testWidgets(
        'renders all 3 steps cleanly at 320dp and 1.6x scale (${locale.languageCode})',
        (tester) async {
          await pumpApp(
            tester,
            const Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                children: [
                  BookingFlowStepper(currentStep: 1),
                  SizedBox(height: 12),
                  BookingFlowStepper(currentStep: 2),
                  SizedBox(height: 12),
                  BookingFlowStepper(currentStep: 3),
                ],
              ),
            ),
            locale: locale,
            size: const Size(320, 640),
            textScale: 1.6,
          );

          expect(
            find.text(locale.languageCode == 'ar' ? 'الغرفة' : 'Room'),
            findsNWidgets(3),
          );
          expect(
            find.text(locale.languageCode == 'ar' ? 'الموعد' : 'Time'),
            findsNWidgets(3),
          );
          expect(
            find.text(locale.languageCode == 'ar' ? 'الدفع' : 'Payment'),
            findsNWidgets(3),
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  });

  group('LoungeInlineExtrasCarousel & live footer', () {
    late LoungeDetailsCubit cubit;
    late _MockDetailsRepo detailsRepo;

    setUp(() {
      detailsRepo = _MockDetailsRepo();
      when(
        () => detailsRepo.getExtras(lounge.id, forceRefresh: true),
      ).thenAnswer((_) async => const Right([coffee, nachos]));

      cubit = LoungeDetailsCubit(
        detailsRepo,
        MockHomeRepository(),
        _MockBookingRepo(),
        _MockTournaments(),
      );
      cubit.emit(
        LoungeDetailsState(
          status: LoungeDetailsStatus.success,
          lounge: lounge,
          rooms: [room],
          selectedRoomIds: {room.id},
          selectedDate: DateTime(2026, 12, 28),
          operatingStatus: const LoungeOperatingStatus(
            status: 'open',
            canBookOnline: true,
          ),
          extras: const [coffee, nachos, soldOut],
        ),
      );
    });

    tearDown(() async => cubit.close());

    testWidgets(
      'two 320dp room trays keep separate quantities through menu, payload and removal',
      (tester) async {
        final other = RoomModel.fromJson({...room.toJson(), 'id': 'room-2'});
        cubit.emit(
          cubit.state.copyWith(
            rooms: [room, other],
            selectedRoomIds: {room.id, other.id},
          ),
        );
        await pumpApp(
          tester,
          BlocProvider<LoungeDetailsCubit>.value(
            value: cubit,
            child: SingleChildScrollView(
              child: Column(
                children: [
                  RoomExtrasTray(room: room),
                  RoomExtrasTray(room: other),
                ],
              ),
            ),
          ),
          locale: const Locale('ar'),
          size: const Size(320, 844),
          textScale: 1.6,
        );
        final trays = find.byType(RoomExtrasTray);
        for (var i = 0; i < 2; i++) {
          final plus = find
              .descendant(
                of: trays.at(i),
                matching: find.byIcon(Icons.add_rounded),
              )
              .first;
          await tester.ensureVisible(plus);
          await tester.tap(plus);
          await tester.pumpAndSettle();
        }
        cubit.updateExtraQuantity(coffee.id, 1, roomId: other.id);
        await tester.pumpAndSettle();
        expect(cubit.state.extraCount, 3);
        expect(cubit.state.extrasTotal, 135);
        final params = LoungeBookingSelection(cubit.state, lounge).params;
        final checkout = CheckoutParams(
          lounge: lounge,
          rooms: [room, other],
          date: DateTime(2030),
          startTime: const TimeOfDay(hour: 12, minute: 0),
          duration: 60,
          originalRoomSubtotal: 200,
          discountedRoomSubtotal: 200,
          discountAmount: 0,
          discountPercentage: 0,
          addonsTotal: 135,
          totalPrice: 335,
          originalTotalPrice: 335,
          addOns: params?.extras ?? [],
        );
        expect(CheckoutPayloadBuilder.buildExtraItems(checkout), [
          {'room_id': room.id, 'extra_id': coffee.id, 'quantity': 1},
          {'room_id': other.id, 'extra_id': coffee.id, 'quantity': 2},
        ]);
        final menu = find.text(AppStrings.roomMenu.tr()).last;
        await tester.ensureVisible(menu);
        await tester.tap(menu);
        await tester.pumpAndSettle();
        expect(find.byType(BookingCanteenPanel), findsOneWidget);
        final minus = find
            .descendant(
              of: find.byType(BookingCanteenPanel),
              matching: find.byIcon(Icons.remove_rounded),
            )
            .first;
        await Scrollable.ensureVisible(tester.element(minus), alignment: .5);
        await tester.pumpAndSettle();
        expect(minus.hitTestable(), findsOneWidget);
        await tester.tap(minus);
        await tester.pumpAndSettle();
        expect(cubit.state.extrasFor(other.id)[coffee.id], 1);
        cubit.toggleRoomSelection(room.id);
        expect(cubit.state.roomExtras, {
          other.id: {coffee.id: 1},
        });
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'displays available extras inline, supports 1-tap add/stepper, and updates live footer',
      (tester) async {
        final openSignal = ValueNotifier<int>(0);
        addTearDown(openSignal.dispose);

        await pumpApp(
          tester,
          BlocProvider<LoungeDetailsCubit>.value(
            value: cubit,
            child: LayoutBuilder(
              builder: (context, box) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: LoungeInlineExtrasCarousel(
                        onViewAll: () => openSignal.value++,
                      ),
                    ),
                  ),
                  LoungeDetailsBottomBar(
                    lounge: lounge,
                    panelHeight: box.maxHeight,
                    openMenuSignal: openSignal,
                    showSecondaryExtrasButton: false,
                  ),
                ],
              ),
            ),
          ),
          locale: const Locale('ar'),
        );

        // Available items visible, sold out hidden
        expect(find.text('آيس كوفي'), findsOneWidget);
        expect(find.text('ناتشوز بالجبنة'), findsOneWidget);
        expect(find.text('نفذت الكمية'), findsNothing);

        // Inline category filter pills work without opening a modal
        await tester.tap(find.text('المشروبات'));
        await tester.pumpAndSettle();
        expect(find.text('آيس كوفي'), findsOneWidget);
        expect(find.text('ناتشوز بالجبنة'), findsNothing);
        await tester.tap(find.text('الكل'));
        await tester.pumpAndSettle();

        // Live footer shows selected room name and hourly rate (150) with no stacked extras CTA
        expect(find.textContaining('غرفة VIP بلايستيشن 5'), findsOneWidget);
        expect(find.text('150'), findsOneWidget);

        // Tap + on first inline extra tile -> turns into stepper & shows clear extras breakdown in footer
        await tester.tap(find.byIcon(Icons.add_rounded).first);
        await tester.pumpAndSettle();

        expect(cubit.state.selectedExtras[coffee.id], 1);
        expect(find.text('150'), findsOneWidget);
        expect(find.textContaining('+ 45'), findsOneWidget);

        // Clear extras in 1 tap directly from inline header
        await tester.tap(find.text('حذف'));
        await tester.pumpAndSettle();
        expect(cubit.state.selectedExtras, isEmpty);
        expect(tester.takeException(), isNull);
      },
    );

    for (final mode in ['inline-ar', 'inline-en', 'auto-ar']) {
      final autoPrompt = mode == 'auto-ar';
      final language = mode.endsWith('ar') ? 'ar' : 'en';
      testWidgets('continue respects optional canteen mode ($mode)', (
        tester,
      ) async {
        BookingDetailsParams? reachedParams;
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => BlocProvider<LoungeDetailsCubit>.value(
                value: cubit,
                child: Scaffold(
                  body: LayoutBuilder(
                    builder: (_, box) => Column(
                      children: [
                        const Expanded(child: SizedBox.shrink()),
                        LoungeDetailsBottomBar(
                          lounge: lounge,
                          panelHeight: box.maxHeight,
                          showSecondaryExtrasButton: false,
                          autoPromptExtrasOnContinue: autoPrompt,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: RouterKeys.booking,
              name: RouterKeys.booking,
              builder: (_, state) {
                reachedParams = state.extra as BookingDetailsParams?;
                return const Scaffold(body: Text('booking-step-2'));
              },
            ),
          ],
        );
        addTearDown(router.dispose);

        tester.view.physicalSize = const Size(320, 844);
        tester.platformDispatcher.textScaleFactorTestValue = 1.6;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          EasyLocalization(
            supportedLocales: const [Locale('ar'), Locale('en')],
            startLocale: Locale(language),
            saveLocale: false,
            path: 'assets/lang',
            assetLoader: const LocalTranslationsLoader(),
            child: Builder(
              builder: (context) => ScreenUtilInit(
                designSize: const Size(390, 844),
                builder: (_, _) => MaterialApp.router(
                  routerConfig: router,
                  theme: AppTheme.darkTheme,
                  locale: context.locale,
                  supportedLocales: context.supportedLocales,
                  localizationsDelegates: context.localizationDelegates,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text(AppStrings.continueToBooking.tr()));
        if (!autoPrompt) {
          await tester.tap(find.text(AppStrings.continueToBooking.tr()));
        }
        await tester.pumpAndSettle();
        if (!autoPrompt) {
          expect(find.byType(BookingCanteenPanel), findsNothing);
          expect(find.text('booking-step-2'), findsOneWidget);
          expect(reachedParams?.extras, isEmpty);
          router.pop();
          await tester.pumpAndSettle();
          expect(find.text(AppStrings.continueToBooking.tr()), findsOneWidget);
          expect(router.canPop(), isFalse);
          await tester.tap(find.text(AppStrings.continueToBooking.tr()));
          await tester.pumpAndSettle();
          expect(find.text('booking-step-2'), findsOneWidget);
          expect(tester.takeException(), isNull);
          return;
        }
        expect(find.byType(BookingCanteenPanel), findsOneWidget);
        final menu = find.descendant(
          of: find.byType(BookingCanteenPanel),
          matching: find.byType(CustomScrollView),
        );
        await tester.drag(menu, const Offset(0, -1500));
        await tester.pumpAndSettle();
        expect(find.text('تخطي ومتابعة الحجز'), findsOneWidget);
        await tester.drag(menu, const Offset(0, 1500));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('إضافة').first);
        await tester.pumpAndSettle();

        // Adding coffee switches CTA to continue with extras and proceeds in 1 tap
        await tester.tap(find.text('إضافة').first);
        await tester.pumpAndSettle();
        await tester.drag(menu, const Offset(0, -1500));
        await tester.pumpAndSettle();
        expect(find.text('كمّل الحجز (+45 ج.م)'), findsOneWidget);

        await tester.tap(find.text('كمّل الحجز (+45 ج.م)'));
        await tester.pumpAndSettle();
        expect(find.text('booking-step-2'), findsOneWidget);
        expect(reachedParams?.extras, hasLength(1));
        expect(reachedParams?.extras.first['id'], coffee.id);
      });
    }
    testWidgets(
      'BookingActivitySelection hides completely when room has no activities and equal rates',
      (tester) async {
        final bookingCubit = MockBookingCubit();
        when(() => bookingCubit.state).thenReturn(
          BookingState(
            status: BookingStatus.success,
            selectedDate: DateTime(2026, 12, 28),
          ),
        );
        const flatRoom = RoomModel(
          id: 'flat-1',
          loungeId: 'lounge-1',
          nameAr: 'قاعة PC',
          nameEn: 'PC Arena',
          activityNames: ['PC'],
          maxCapacity: 5,
          hourlyRateSingle: 120,
          hourlyRateMulti: 120,
          isAvailable: true,
          images: [],
          featuresAr: [],
          featuresEn: [],
        );

        await pumpApp(
          tester,
          BlocProvider<BookingCubit>.value(
            value: bookingCubit,
            child: const BookingActivitySelection(rooms: [flatRoom]),
          ),
          locale: const Locale('ar'),
        );

        expect(find.text('نظام اللعب'), findsNothing);
        expect(find.text('لعب فردي'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'inline extras carousel fits 320dp at 1.6x scale without overflow',
      (tester) async {
        cubit.updateExtraQuantity(coffee.id, 2);

        await pumpApp(
          tester,
          BlocProvider<LoungeDetailsCubit>.value(
            value: cubit,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: LoungeInlineExtrasCarousel(onViewAll: () {}),
            ),
          ),
          locale: const Locale('ar'),
          size: const Size(320, 640),
          textScale: 1.6,
        );

        expect(find.text('آيس كوفي'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('BookingBody & CheckoutBody hierarchy', () {
    for (final locale in [const Locale('ar'), const Locale('en')]) {
      for (final multi in [false, true]) {
        testWidgets(
          'Step 2 (multi=$multi) keeps independent play modes and reachable summary ($locale)',
          (tester) async {
            final bookingCubit = MockBookingCubit();
            final tomorrow = DateTime.now().add(const Duration(days: 1));
            when(() => bookingCubit.state).thenReturn(
              BookingState(
                status: BookingStatus.success,
                selectedDate: tomorrow,
                startTime: const TimeOfDay(hour: 18, minute: 0),
                durationMinutes: 60,
                slotPrices: const [
                  RoomSlotPrice(
                    slotStart: '18:00:00',
                    slotEnd: '19:00:00',
                    isAvailable: true,
                    hourlyRate: 150,
                    ruleType: 'standard',
                    isPeak: false,
                  ),
                ],
              ),
            );
            when(
              () => bookingCubit.getMaxAvailableDurationMinutes(),
            ).thenReturn(180);
            when(() => bookingCubit.supportsOpenTime).thenReturn(false);
            when(
              () => bookingCubit.effectiveOpenTimeHourlyRate,
            ).thenReturn(null);
            when(() => bookingCubit.selectStartTime(any())).thenReturn(null);

            final params = BookingDetailsParams(
              lounge: lounge,
              rooms: [
                room,
                if (multi)
                  RoomModel.fromJson({
                    ...room.toJson(),
                    'id': 'other',
                    'hourly_rate_single': 100,
                    'hourly_rate_multi': 150,
                  }),
              ],
              selectedDate: tomorrow,
              extras: const [],
              playMode: 'single',
            );

            await pumpApp(
              tester,
              BlocProvider<BookingCubit>.value(
                value: bookingCubit,
                child: BookingBody(params: params),
              ),
              locale: locale,
              size: const Size(320, 844),
              textScale: 1.6,
            );

            expect(find.byType(BookingFlowStepper), findsOneWidget);
            final stepperY = tester
                .getTopLeft(find.byType(BookingFlowStepper))
                .dy;
            final timeSlotY = tester.getTopLeft(find.byType(TimeSlotGrid)).dy;
            final durationY = tester
                .getTopLeft(find.byType(DurationSelector))
                .dy;

            final roomsY = tester.getTopLeft(find.byType(BookingRoomsChips)).dy;
            final headingY = tester.getTopLeft(find.byType(BookingHeader)).dy;
            if (multi) {
              expect(find.text(AppStrings.bookingAddRoom.tr()), findsNothing);
              expect(find.text(AppStrings.commonTimes.tr()), findsOneWidget);
              expect(find.text(AppStrings.multiPlay.tr()), findsNothing);
            } else {
              expect(find.text(AppStrings.bookingAddRoom.tr()), findsOneWidget);
            }
            expect(stepperY, lessThan(roomsY));
            expect(roomsY, lessThan(headingY));
            expect(headingY, lessThan(timeSlotY));
            expect(timeSlotY, lessThan(durationY));
            final expand = find.text(AppStrings.bookingAllTimes.tr());
            await tester.ensureVisible(expand);
            await tester.tap(expand);
            await tester.pumpAndSettle();
            expect(find.text(AppStrings.bookingNearTime.tr()), findsOneWidget);
            final grid = tester.widget<GridView>(
              find.descendant(
                of: find.byType(TimeSlotGrid),
                matching: find.byType(GridView),
              ),
            );
            expect(
              grid.childrenDelegate.estimatedChildCount,
              lessThanOrEqualTo(12),
            );
            final collapse = find.text(AppStrings.bookingNearTime.tr());
            await tester.ensureVisible(collapse);
            await tester.tap(collapse);
            await tester.pumpAndSettle();
            expect(expand, findsOneWidget);
            final summary = find.byType(BookingSessionSummary);
            await Scrollable.ensureVisible(
              tester.element(summary),
              alignment: 1,
            );
            await tester.pumpAndSettle();
            expect(
              tester.getBottomLeft(summary).dy,
              lessThanOrEqualTo(
                tester.getTopLeft(find.byType(BookingBottomBar)).dy,
              ),
            );
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
    for (final language in ['ar', 'en']) {
      testWidgets(
        'CheckoutBody at 320dp and 1.6x hides absent equipment ($language)',
        (tester) async {
          final checkoutCubit = _MockCheckoutCubit();
          final profileCubit = _MockProfileCubit();
          when(() => profileCubit.state).thenReturn(const ProfileState());
          final voucherController = TextEditingController();
          addTearDown(voucherController.dispose);

          when(() => checkoutCubit.state).thenReturn(
            const CheckoutState(
              status: CheckoutStatus.initial,
              hasVodafoneCash: true,
              hasInstaPay: true,
              allowCashPayment: true,
              isCashEnabled: false,
              completedBookingsCount: 1,
              cashUnlockThreshold: 3,
              remainingBookingsForCash: 2,
              serverQuote: {
                'completed_bookings_at_lounge': 1,
                'final_total': 195.0,
                'original_total': 195.0,
                'base_total': 150.0,
                'extras_total': 45.0,
                'lounge_credit_balance': 20.0,
                'credit_applied': 20.0,
                'payable_after_credit': 175.0,
                'reservation_deposit': {
                  'required': true,
                  'percentage': 20,
                  'amount': 39.0,
                  'remaining_at_lounge': 136.0,
                },
              },
            ),
          );

          final params = CheckoutParams(
            lounge: lounge,
            rooms: [room],
            date: DateTime(2026, 12, 28),
            startTime: const TimeOfDay(hour: 18, minute: 0),
            duration: 60,
            originalRoomSubtotal: 150,
            discountedRoomSubtotal: 150,
            discountAmount: 0,
            discountPercentage: 0,
            addonsTotal: 45,
            totalPrice: 195,
            originalTotalPrice: 195,
            addOns: const [
              {
                'id': 'coffee',
                'name': 'آيس كوفي',
                'price': 45.0,
                'quantity': 1,
              },
            ],
          );

          await pumpApp(
            tester,
            BlocProvider<ProfileCubit>.value(
              value: profileCubit,
              child: BlocProvider<CheckoutCubit>.value(
                value: checkoutCubit,
                child: CheckoutBody(
                  params: params,
                  voucherController: voucherController,
                ),
              ),
            ),
            locale: Locale(language),
            size: const Size(320, 844),
            textScale: 1.6,
          );
          expect(find.text(AppStrings.checkoutDueToday.tr()), findsOneWidget);
          expect(
            find.text(checkoutCubit.state.formattedRemainingTime),
            findsOneWidget,
          );
          final pairs = find.byType(CheckoutValuePair);
          expect(pairs, findsNWidgets(2));
          for (final pair in [pairs.first, pairs.last]) {
            final bounds = tester.getRect(pair);
            final actual = tester.getCenter(
              find
                  .descendant(of: pair, matching: find.byType(PriceWidget))
                  .first,
            );
            expect(
              actual.dx,
              closeTo(
                bounds.left + bounds.width * (language == 'ar' ? 0.75 : 0.25),
                1,
              ),
            );
          }
          final amounts = find.descendant(
            of: pairs.first,
            matching: find.byType(PriceWidget),
          );
          expect(
            tester.getCenter(amounts.first).dy,
            closeTo(tester.getCenter(amounts.last).dy, 1),
          );
          expect(find.text('1 / 3'), findsOneWidget);
          expect(
            find.text(AppStrings.cashDisabledRemainingTwo.tr()),
            findsOneWidget,
          );
          expect(
            find.text(AppStrings.checkoutBalanceAtVenue.tr()),
            findsNWidgets(2),
          );
          await tester.drag(
            find.byType(SingleChildScrollView).first,
            const Offset(0, -2200),
          );
          await tester.pumpAndSettle();
          expect(roomTypeLabel(room), AppStrings.vipRoom.tr());
          expect(roomTypeLabel(room), isNot(contains('_')));
          expect(
            CheckoutLabels.roomLine(params, language == 'ar'),
            room.getName(language == 'ar'),
          );
          expect(find.byType(BookingFlowStepper), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  });
}
