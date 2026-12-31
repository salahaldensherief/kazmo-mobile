import 'package:bloc_test/bloc_test.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_theme.dart';
import 'package:kazmo/art_core/widgets/cards/kazmo_tier_card.dart';
import 'package:kazmo/art_core/widgets/controls/kazmo_segmented_control.dart';
import 'package:kazmo/art_core/widgets/layout/app_state_view.dart';
import 'package:kazmo/art_core/widgets/shimmer/kazmo_skeleton.dart';
import 'package:kazmo/features/auth/data/models/user_model.dart';
import 'package:kazmo/features/profile/data/models/redemption_option_model.dart';
import 'package:kazmo/features/profile/presentation/profile/my_vouchers_screen.dart';
import 'package:kazmo/features/profile/presentation/profile/points_history_screen.dart';
import 'package:kazmo/features/profile/presentation/profile/profile_cubit.dart';
import 'package:kazmo/features/profile/presentation/profile/profile_state.dart';
import 'package:kazmo/features/profile/presentation/profile/redeem_points_screen.dart';
import 'package:kazmo/features/profile/presentation/widgets/kazmo_reward_option.dart';
import 'package:kazmo/features/profile/presentation/widgets/kazmo_ticket_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/local_translations_loader.dart';

class _MockProfileCubit extends MockCubit<ProfileState>
    implements ProfileCubit {}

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

  test(
    'a successful redemption without a code cannot reuse an old voucher',
    () {
      const before = ProfileState(lastRedeemedVoucherCode: 'OLD');
      expect(
        before
            .copyWith(status: ProfileStatus.redeemSuccess)
            .lastRedeemedVoucherCode,
        isNull,
      );
    },
  );

  testWidgets('filtered history keeps later pages reachable', (tester) async {
    final cubit = _MockProfileCubit();
    when(
      () => cubit.loadPointsHistory(refresh: any(named: 'refresh')),
    ).thenAnswer((_) async {});
    when(() => cubit.state).thenReturn(
      const ProfileState(
        status: ProfileStatus.success,
        hasMorePointsHistory: true,
        pointsHistory: [
          {
            'points': 20,
            'type': 'booking',
            'created_at': '2026-12-10T14:00:00Z',
          },
        ],
      ),
    );
    await tester.pumpWidget(
      wrap(
        BlocProvider<ProfileCubit>.value(
          value: cubit,
          child: const PointsHistoryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text(AppStrings.redeem.tr()));
    await tester.pumpAndSettle();
    expect(find.text(AppStrings.pointsHistoryLoadMore.tr()), findsOneWidget);
    expect(find.text(AppStrings.noPointsHistory.tr()), findsNothing);
  });

  testWidgets('RedeemPointsScreen renders skeleton, empty, and reward cards', (
    tester,
  ) async {
    final cubit = _MockProfileCubit();
    when(
      () => cubit.state,
    ).thenReturn(const ProfileState(status: ProfileStatus.loading));
    await tester.pumpWidget(
      wrap(
        BlocProvider<ProfileCubit>.value(
          value: cubit,
          child: const RedeemPointsScreen(key: ValueKey('loading')),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(KazmoSkeleton), findsOneWidget);

    final user = UserModel(
      id: 'u-1',
      name: 'Salah',
      email: 'salah@example.com',
      phone: '+201001234567',
      referralCode: 'KAZMO99',
    );
    const option = RedemptionOptionModel(
      id: 'opt-1',
      titleAr: 'ساعة مجانية',
      titleEn: 'Free Hour',
      descriptionAr: 'ساعة لعب مجانية',
      descriptionEn: 'One free gaming hour',
      pointsCost: 200,
      rewardType: 'free_hour',
      rewardValue: 1,
    );
    when(() => cubit.state).thenReturn(
      ProfileState(
        status: ProfileStatus.success,
        user: user,
        pointsBalance: 350,
        redemptionOptions: const [option],
      ),
    );
    await tester.pumpWidget(
      wrap(
        BlocProvider<ProfileCubit>.value(
          value: cubit,
          child: const RedeemPointsScreen(key: ValueKey('loaded')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(KazmoTierCard), findsOneWidget);
    expect(find.byType(KazmoRewardOption), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('PointsHistoryScreen renders balance banner and transactions', (
    tester,
  ) async {
    final cubit = _MockProfileCubit();
    when(
      () => cubit.loadPointsHistory(refresh: any(named: 'refresh')),
    ).thenAnswer((_) async {});
    when(() => cubit.state).thenReturn(
      const ProfileState(
        status: ProfileStatus.success,
        pointsBalance: 420,
        pointsHistory: [
          {
            'points': 100,
            'type': 'booking',
            'description_en': 'Booking bonus',
            'created_at': '2026-12-10T14:00:00Z',
          },
          {
            'points': -50,
            'type': 'redeem',
            'description_en': 'Voucher redeemed',
            'created_at': '2026-12-11T14:00:00Z',
          },
        ],
      ),
    );

    await tester.pumpWidget(
      wrap(
        BlocProvider<ProfileCubit>.value(
          value: cubit,
          child: const PointsHistoryScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('420'), findsOneWidget);
    expect(find.text('Booking bonus'), findsOneWidget);
    expect(find.text('Voucher redeemed'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('MyVouchersScreen renders skeleton and switches segmented tabs', (
    tester,
  ) async {
    final cubit = _MockProfileCubit();
    when(
      () => cubit.state,
    ).thenReturn(const ProfileState(status: ProfileStatus.loading));
    await tester.pumpWidget(
      wrap(
        BlocProvider<ProfileCubit>.value(
          value: cubit,
          child: const MyVouchersScreen(key: ValueKey('loading')),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byType(KazmoSkeleton), findsOneWidget);

    when(() => cubit.state).thenReturn(
      const ProfileState(
        status: ProfileStatus.success,
        myVouchers: [
          {
            'status': 'active',
            'code': 'KAZMO-100',
            'reward_type': 'discount',
            'reward_value': 50,
          },
          {'status': 'used', 'code': 'KAZMO-USED', 'reward_type': 'free_hour'},
        ],
      ),
    );
    await tester.pumpWidget(
      wrap(
        BlocProvider<ProfileCubit>.value(
          value: cubit,
          child: const MyVouchersScreen(key: ValueKey('loaded')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(KazmoSegmentedControl), findsOneWidget);
    expect(find.byType(KazmoTicketCard), findsOneWidget);
    expect(find.text('KAZMO-100'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('segment-1')));
    await tester.pumpAndSettle();
    expect(find.text('KAZMO-USED'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('segment-2')));
    await tester.pumpAndSettle();
    expect(find.byType(AppStateView), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
