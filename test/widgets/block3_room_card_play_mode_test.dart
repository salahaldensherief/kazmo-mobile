import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_theme.dart';
import 'package:kazmo/art_core/widgets/chips/play_spot_filter_pill.dart';
import 'package:kazmo/features/booking/presentation/booking_cubit.dart';
import 'package:kazmo/features/booking/presentation/booking_state.dart';
import 'package:kazmo/features/booking/presentation/widgets/booking_activity_selection.dart';
import 'package:kazmo/features/lounge_details/data/models/room_json_decoder.dart';
import 'package:kazmo/features/lounge_details/data/models/room_model.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/kazmo_room_card.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/local_translations_loader.dart';

class _MockBookingCubit extends Mock implements BookingCubit {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  group('3a/3b RoomJsonDecoder & RoomModel', () {
    test(
      'maps description, device/room/resource, min_capacity, open_time_* and defaults pricing_model to per_room_hour',
      () {
        final room = RoomJsonDecoder({
          'id': 'room-1',
          'lounge_id': 'lounge-1',
          'name_ar': 'غرفة VIP 1',
          'name_en': 'VIP Room 1',
          'description_ar': 'شاشة 65 بوصة وصوت محيطي',
          'description_en': '65 inch 4K screen with surround sound',
          'device_type': 'PS5',
          'room_type': 'private',
          'resource_type': 'console_room',
          'resource_attributes': {'hdr': true},
          'min_capacity': 2,
          'max_capacity': 6,
          'hourly_rate_single': 100,
          'hourly_rate_multi': 140,
          'is_available': true,
          'open_time_enabled': true,
          'open_time_pricing_mode': 'multiplier',
          'open_time_price_multiplier': 1.2,
          'open_time_minimum_minutes': 30,
          'open_time_rounding_minutes': 15,
          'open_time_max_minutes': 240,
          'open_time_buffer_before_booking_minutes': 10,
        }).decode();

        // Matches database default per_room_hour when pricing_model is absent
        expect(room.pricingModel, 'per_room_hour');
        expect(room.supportsPlayModePricing, isFalse);

        // Distinct single/multi rates detected accurately
        expect(room.hasDistinctPlayModeRates, isTrue);
        expect(room.calculateOriginalRate(playMode: 'single'), 100);
        expect(room.calculateOriginalRate(playMode: 'multi'), 140);

        // Metadata mapped
        expect(room.getDescription(true), 'شاشة 65 بوصة وصوت محيطي');
        expect(
          room.getDescription(false),
          '65 inch 4K screen with surround sound',
        );
        expect(room.deviceType, 'PS5');
        expect(room.roomType, 'private');
        expect(room.resourceType, 'console_room');
        expect(room.resourceAttributes['hdr'], isTrue);
        expect(room.equipmentSummary, 'PS5');
        expect(room.minCapacity, 2);
        expect(room.maxCapacity, 6);

        // Open-time fields mapped & multiplier computed
        expect(room.openTimeEnabled, isTrue);
        expect(room.openTimePricingMode, 'multiplier');
        expect(room.openTimePriceMultiplier, 1.2);
        expect(room.openTimeMinimumMinutes, 30);
        expect(room.openTimeRoundingMinutes, 15);
        expect(room.openTimeMaxMinutes, 240);
        expect(room.openTimeBufferBeforeBookingMinutes, 10);
        expect(room.effectiveOpenTimeHourlyRate, 120.0);
        final restored = RoomJsonDecoder(room.toJson()).decode();
        expect(restored, room);
        expect(restored.openTimeRateFor(playMode: 'multi'), 168);
      },
    );

    test(
      'open time honors the selected mode and ignores inactive custom prices',
      () {
        final room = RoomJsonDecoder({
          'id': 'qa',
          'lounge_id': 'l',
          'hourly_rate_single': 80,
          'hourly_rate_multi': 105.25,
          'open_time_enabled': true,
          'open_time_pricing_mode': 'same_hourly',
          'open_time_custom_hourly_rate': 999,
          'open_time_price_multiplier': 2,
        }).decode();
        expect(room.openTimeRateFor(playMode: 'multi'), 105.25);
        expect(room.effectiveOpenTimeHourlyRate, 80);
      },
    );

    test('equal single and multi rates do not expose play mode selector', () {
      final room = RoomJsonDecoder({
        'id': 'room-2',
        'lounge_id': 'lounge-1',
        'name_en': 'Standard 1',
        'max_capacity': 4,
        'hourly_rate_single': 80,
        'hourly_rate_multi': 80,
        'is_available': true,
      }).decode();

      expect(room.hasDistinctPlayModeRates, isFalse);
      expect(room.effectiveOpenTimeHourlyRate, isNull);
    });
  });

  testWidgets(
    '3a/3b KazmoRoomCard renders description, open-time label, and interactive collapsed play mode',
    (tester) async {
      tester.view.physicalSize = const Size(320, 860);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      String? pickedMode;

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(1.6)),
            child: child ?? const SizedBox.shrink(),
          ),
          home: Scaffold(
            body: KazmoRoomCard(
              name: 'VIP Room 1',
              subtitle: 'PS5 · 2–6 players',
              description: '4K screen with surround sound',
              openTimeLabel: 'Open time · 120 EGP/hr',
              price: 100,
              statusLabel: 'Available',
              playMode: 'single',
              onPlayModeChanged: (mode) => pickedMode = mode,
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('4K screen with surround sound'), findsOneWidget);
      expect(find.text('Open time · 120 EGP/hr'), findsOneWidget);
      expect(find.text(AppStrings.singlePlay), findsOneWidget);
      expect(find.text(AppStrings.multiPlay), findsOneWidget);

      await tester.tap(find.text(AppStrings.multiPlay));
      await tester.pump();
      expect(pickedMode, 'multi');
    },
  );

  testWidgets(
    '3b BookingActivitySelection lets player toggle play mode when room rates differ',
    (tester) async {
      final cubit = _MockBookingCubit();
      final state = BookingState(
        selectedDate: DateTime(2026, 12, 27),
        playMode: PlayMode.single,
      );
      when(() => cubit.state).thenReturn(state);
      when(
        () => cubit.stream,
      ).thenAnswer((_) => const Stream<BookingState>.empty());
      when(() => cubit.selectPlayMode(PlayMode.multi)).thenReturn(null);
      when(() => cubit.close()).thenAnswer((_) async {});

      const room = RoomModel(
        id: 'room-1',
        loungeId: 'lounge-1',
        nameAr: 'غرفة 1',
        nameEn: 'Room 1',
        activityNames: [],
        maxCapacity: 4,
        hourlyRateSingle: 100,
        hourlyRateMulti: 150,
        isAvailable: true,
        images: [],
        featuresAr: [],
        featuresEn: [],
      );

      await tester.pumpWidget(
        EasyLocalization(
          supportedLocales: const [Locale('en'), Locale('ar')],
          startLocale: const Locale('ar'),
          saveLocale: false,
          path: 'assets/lang',
          assetLoader: const LocalTranslationsLoader(),
          child: Builder(
            builder: (context) => MaterialApp(
              theme: AppTheme.lightTheme,
              locale: context.locale,
              supportedLocales: context.supportedLocales,
              localizationsDelegates: context.localizationDelegates,
              home: Scaffold(
                body: BlocProvider<BookingCubit>.value(
                  value: cubit,
                  child: const BookingActivitySelection(rooms: [room]),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PlaySpotFilterPill), findsNWidgets(2));
      await tester.tap(find.text(AppStrings.multiPlay.tr()));
      await tester.pumpAndSettle();

      verify(() => cubit.selectPlayMode(PlayMode.multi)).called(1);
    },
  );
}
