import 'package:dartz/dartz.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/features/booking/data/models/booking_params.dart';
import 'package:kazmo/features/booking/domain/repositories/booking_repository.dart';
import 'package:kazmo/features/home/data/models/lounge_model.dart';
import 'package:kazmo/features/lounge_details/data/models/extra_model.dart';
import 'package:kazmo/features/lounge_details/data/models/room_model.dart';
import 'package:kazmo/features/lounge_details/domain/entities/lounge_operating_status.dart';
import 'package:kazmo/features/lounge_details/domain/repositories/lounge_details_repository.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/lounge_details_cubit.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/lounge_details_state.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/widgets/booking_canteen_panel.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/widgets/lounge_details_bottom_bar.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/widgets/room_card/room_play_mode_selector.dart';
import 'package:kazmo/art_core/theme/app_colors.dart';
import 'package:kazmo/features/tournaments/domain/usecases/get_tournaments_usecase.dart';
import 'package:kazmo/core/error/failures.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/local_translations_loader.dart';
import '../support/mock_home_repository.dart';

class _Details extends Mock implements LoungeDetailsRepository {}

class _Bookings extends Mock implements BookingRepository {}

class _Tournaments extends Mock implements GetTournamentsUseCase {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final lounge = LoungeModel.fromJson({'id': 'lounge'});
  final room = RoomModel.fromJson({'id': 'room', 'is_available': true});
  const water = ExtraModel(
    id: 'water',
    name: 'Water',
    nameAr: 'مياه',
    nameEn: 'Water',
    price: 18,
    category: 'drinks',
  );
  const popcorn = ExtraModel(
    id: 'popcorn',
    name: 'Popcorn',
    nameAr: 'فشار',
    nameEn: 'Popcorn',
    price: 40,
    category: 'snacks',
  );
  late LoungeDetailsCubit cubit;
  late _Details details;
  late GoRouter router;
  BookingDetailsParams? destination;
  bool showModeSelector = false;

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });
  setUp(() {
    destination = null;
    showModeSelector = false;
    details = _Details();
    when(
      () => details.getExtras('lounge', forceRefresh: true),
    ).thenAnswer((_) async => const Right([water]));
    cubit = LoungeDetailsCubit(
      details,
      MockHomeRepository(),
      _Bookings(),
      _Tournaments(),
    );
    cubit.emit(
      LoungeDetailsState(
        status: LoungeDetailsStatus.success,
        lounge: lounge,
        rooms: [room],
        selectedRoomIds: const {'room'},
        selectedDate: DateTime(2026, 10, 20),
        operatingStatus: const LoungeOperatingStatus(
          status: 'open',
          canBookOnline: true,
        ),
        extras: const [water],
      ),
    );
    router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => BlocProvider.value(
            value: cubit,
            child: Scaffold(
              body: Stack(
                children: [
                  if (showModeSelector)
                    Positioned(
                      top: 100,
                      left: 0,
                      right: 0,
                      child:
                          BlocBuilder<LoungeDetailsCubit, LoungeDetailsState>(
                            builder: (context, state) => RoomPlayModeSelector(
                              roomId: room.id,
                              mode: state.roomPlayModes[room.id] ?? 'single',
                              color: AppColors.neonBlue,
                            ),
                          ),
                    ),
                  LoungeDetailsBottomBar(lounge: lounge),
                ],
              ),
            ),
          ),
        ),
        GoRoute(
          path: RouterKeys.booking,
          name: RouterKeys.booking,
          builder: (context, state) {
            destination = state.extra as BookingDetailsParams;
            return const Scaffold(body: Text('booking destination'));
          },
        ),
      ],
    );
  });
  tearDown(() async {
    router.dispose();
    await cubit.close();
  });

  Future<void> mount(
    WidgetTester tester,
    String language, {
    Size size = const Size(390, 844),
    double scale = 1,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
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
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(scale)),
                child: child ?? const SizedBox.shrink(),
              ),
              locale: context.locale,
              supportedLocales: context.supportedLocales,
              localizationsDelegates: context.localizationDelegates,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final bookingButton = find.byWidgetPredicate(
    (w) => w is AppButton && w.variant == AppButtonVariant.primary,
  );
  final extrasButton = find.byWidgetPredicate(
    (w) => w is AppButton && w.variant == AppButtonVariant.secondary,
  );
  Future<void> continueBooking(WidgetTester tester) async {
    expect(find.byType(BookingCanteenPanel), findsNothing);
    expect(destination, isNull);
    await tester.tap(bookingButton);
    await tester.pumpAndSettle();
  }

  for (final language in ['ar', 'en']) {
    testWidgets('declining canteen clears extras and continues in $language', (
      tester,
    ) async {
      cubit.updateExtraQuantity(water.id, 1);
      await mount(tester, language);
      await tester.tap(extrasButton);
      await tester.pumpAndSettle();
      expect(find.byType(BookingCanteenPanel), findsOneWidget);
      expect(find.text(language == 'ar' ? 'مياه' : 'Water'), findsOneWidget);
      await tester.tap(
        find.text(language == 'ar' ? 'إزالة الإضافات' : 'Remove extras'),
      );
      await tester.pumpAndSettle();
      await continueBooking(tester);
      expect(destination?.extras, isEmpty);
      expect(cubit.state.selectedExtras, isEmpty);
      expect(find.text('booking destination'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('selected canteen item reaches booking parameters', (
    tester,
  ) async {
    await mount(tester, 'en');
    await tester.tap(extrasButton);
    await tester.pumpAndSettle();
    expect(find.byType(BottomSheet), findsNothing);
    expect(find.byType(Dialog), findsNothing);
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();
    expect(cubit.state.selectedExtras['water'], 1);
    await tester.tap(find.text('Save extras'));
    await tester.pumpAndSettle();
    await continueBooking(tester);
    expect(destination?.extras, [
      {
        'room_id': 'room',
        'id': 'water',
        'name': 'Water',
        'name_ar': water.nameAr,
        'name_en': water.nameEn,
        'price': 18.0,
        'quantity': 1,
      },
    ]);
    expect(tester.takeException(), isNull);
  });

  testWidgets('canteen categories filter products without losing selection', (
    tester,
  ) async {
    when(
      () => details.getExtras('lounge', forceRefresh: true),
    ).thenAnswer((_) async => const Right([water, popcorn]));
    cubit.emit(cubit.state.copyWith(extras: const [water, popcorn]));
    await mount(tester, 'en');
    await tester.tap(extrasButton);
    await tester.pumpAndSettle();

    expect(find.text('Water'), findsOneWidget);
    await tester.tap(find.text('Drinks'));
    await tester.pumpAndSettle();
    expect(find.text('Water'), findsOneWidget);
    expect(find.text('Popcorn'), findsNothing);
    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Snacks'));
    await tester.pumpAndSettle();
    expect(find.text('Water'), findsNothing);
    expect(find.text('Popcorn'), findsOneWidget);
    expect(cubit.state.selectedExtras['water'], 1);
  });

  testWidgets('selected multi mode survives the canteen step', (tester) async {
    showModeSelector = true;
    await mount(tester, 'en');
    await tester.tap(find.textContaining('Multi'));
    await tester.pumpAndSettle();
    expect(cubit.state.roomPlayModes[room.id], 'multi');
    await tester.tap(extrasButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Remove extras'));
    await tester.pumpAndSettle();
    await continueBooking(tester);

    expect(destination?.playMode, 'multi');
    expect(destination?.roomPlayModes[room.id], 'multi');
    expect(find.text('booking destination'), findsOneWidget);
  });

  testWidgets('closing the offer does not start a booking', (tester) async {
    await mount(tester, 'en');
    await tester.tap(extrasButton);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Close'));
    await tester.pumpAndSettle();
    expect(destination, isNull);
    expect(find.byType(BookingCanteenPanel), findsNothing);
  });

  testWidgets('lounge without live canteen items skips the offer', (
    tester,
  ) async {
    when(
      () => details.getExtras('lounge', forceRefresh: true),
    ).thenAnswer((_) async => const Right([]));
    cubit.updateExtraQuantity(water.id, 1);
    await mount(tester, 'en');
    await tester.tap(bookingButton);
    await tester.pumpAndSettle();

    expect(find.byType(BookingCanteenPanel), findsNothing);
    expect(destination?.extras, isEmpty);
    expect(cubit.state.selectedExtras, isEmpty);
    expect(find.text('booking destination'), findsOneWidget);
  });

  testWidgets('failed catalogue check keeps booking in place for retry', (
    tester,
  ) async {
    when(
      () => details.getExtras('lounge', forceRefresh: true),
    ).thenAnswer((_) async => const Left(ServerFailure('Offline')));
    await mount(tester, 'en');
    await tester.tap(extrasButton);
    await tester.pumpAndSettle();

    expect(find.byType(BookingCanteenPanel), findsNothing);
    expect(destination, isNull);
    expect(
      find.text('Could not refresh the details. Please try again.'),
      findsOneWidget,
    );
  });

  testWidgets('system back closes inline extras and preserves the room', (
    tester,
  ) async {
    await mount(tester, 'en');
    final rooms = cubit.state.selectedRoomIds;
    await tester.tap(extrasButton);
    await tester.pumpAndSettle();
    expect(find.byType(BookingCanteenPanel), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(BookingCanteenPanel), findsNothing);
    expect(cubit.state.selectedRoomIds, rooms);
    expect(bookingButton, findsOneWidget);
    expect(destination, isNull);
  });
  testWidgets('offer fits a narrow phone in Arabic', (tester) async {
    await mount(tester, 'ar', size: const Size(320, 640));
    await tester.tap(extrasButton);
    await tester.pumpAndSettle();
    expect(find.byType(BookingCanteenPanel), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  for (final lang in ['en', 'ar']) {
    testWidgets('extras remain usable at 200% on narrow $lang', (tester) async {
      await mount(tester, lang, size: const Size(320, 640), scale: 2);
      await tester.tap(extrasButton);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(BookingCanteenPanel), findsOneWidget);
      final add = find.descendant(
        of: find.byType(BookingCanteenPanel),
        matching: find.byIcon(Icons.add_rounded),
      );
      await tester.scrollUntilVisible(
        add,
        150,
        scrollable: find
            .descendant(
              of: find.byType(BookingCanteenPanel),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pumpAndSettle();
      expect(add.hitTestable(), findsWidgets);
    });
  }
}
