import 'package:bloc_test/bloc_test.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playspot/art_core/theme/app_theme.dart';
import 'package:playspot/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:playspot/art_core/widgets/cards/kazmo_meta_grid.dart';
import 'package:playspot/art_core/widgets/controls/kazmo_tabs.dart';
import 'package:playspot/art_core/widgets/feedback/kazmo_alert.dart';
import 'package:playspot/art_core/widgets/layout/app_state_view.dart';
import 'package:playspot/art_core/widgets/shimmer/kazmo_skeleton.dart';
import 'package:playspot/core/constants/booking_status.dart';
import 'package:playspot/features/my_bookings/data/models/booking_model.dart';
import 'package:playspot/features/my_bookings/presentation/my_bookings_cubit.dart';
import 'package:playspot/features/my_bookings/presentation/my_bookings_screen.dart';
import 'package:playspot/features/my_bookings/presentation/my_bookings_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/local_translations_loader.dart';

class _MockMyBookingsCubit extends MockCubit<MyBookingsState>
    implements MyBookingsCubit {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  Widget wrap(Widget child) {
    return EasyLocalization(
      supportedLocales: const [Locale('ar'), Locale('en')],
      startLocale: const Locale('en'),
      saveLocale: false,
      path: 'assets/lang',
      assetLoader: const LocalTranslationsLoader(),
      child: Builder(
        builder: (context) => MaterialApp(
          theme: AppTheme.lightTheme,
          locale: context.locale,
          supportedLocales: context.supportedLocales,
          localizationsDelegates: context.localizationDelegates,
          home: child,
        ),
      ),
    );
  }

  testWidgets(
    'MyBookingsScreen renders loading, error, empty, and upcoming card states',
    (tester) async {
      final cubit = _MockMyBookingsCubit();
      when(
        () => cubit.refreshBookingsIfStale(force: any(named: 'force')),
      ).thenAnswer((_) async {});

      when(
        () => cubit.state,
      ).thenReturn(const MyBookingsState(status: MyBookingsStatus.loading));
      await tester.pumpWidget(
        wrap(
          BlocProvider<MyBookingsCubit>.value(
            value: cubit,
            child: const MyBookingsScreen(
              key: ValueKey('loading'),
              isTab: true,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(KazmoSkeleton), findsOneWidget);
      expect(find.byType(KazmoTabs), findsOneWidget);

      when(() => cubit.state).thenReturn(
        const MyBookingsState(
          status: MyBookingsStatus.failure,
          errorMessage: 'Failed to load',
        ),
      );
      await tester.pumpWidget(
        wrap(
          BlocProvider<MyBookingsCubit>.value(
            value: cubit,
            child: const MyBookingsScreen(key: ValueKey('error'), isTab: true),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(AppStateView), findsOneWidget);

      when(
        () => cubit.state,
      ).thenReturn(const MyBookingsState(status: MyBookingsStatus.success));
      await tester.pumpWidget(
        wrap(
          BlocProvider<MyBookingsCubit>.value(
            value: cubit,
            child: const MyBookingsScreen(key: ValueKey('empty'), isTab: true),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(AppStateView), findsOneWidget);

      final upcoming = BookingModel(
        id: 'b-1',
        loungeName: 'Arena Lounge',
        loungeLocation: 'New Cairo',
        roomName: 'VIP 1',
        controllersCount: 2,
        screenSize: '55"',
        date: DateTime(2026, 12, 20),
        startTime: '18:00:00',
        endTime: '20:00:00',
        status: BookingStatus.pending,
        paymentStatus: 'pending',
        paymentMethod: 'manual_transfer',
        totalPrice: 200,
        startDateTime: DateTime(2026, 12, 20, 18, 0),
        lat: 30.0444,
        lng: 31.2357,
      );
      when(() => cubit.state).thenReturn(
        MyBookingsState(
          status: MyBookingsStatus.success,
          upcomingBookings: [upcoming],
        ),
      );
      await tester.pumpWidget(
        wrap(
          BlocProvider<MyBookingsCubit>.value(
            value: cubit,
            child: const MyBookingsScreen(key: ValueKey('loaded'), isTab: true),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Arena Lounge'), findsOneWidget);
      expect(find.byType(KazmoMetaGrid), findsOneWidget);
      expect(find.byType(KazmoAlert), findsOneWidget);
      expect(find.byType(PlaySpotStatusPill), findsAtLeastNWidgets(3));
      expect(tester.takeException(), isNull);
    },
  );
}
