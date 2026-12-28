import 'package:bloc_test/bloc_test.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:kazmo/art_core/theme/app_theme.dart';
import 'package:kazmo/art_core/widgets/avatar/kazmo_avatar.dart';
import 'package:kazmo/art_core/widgets/cards/kazmo_tier_card.dart';
import 'package:kazmo/art_core/widgets/cards/lounge_card.dart';
import 'package:kazmo/art_core/widgets/layout/app_state_view.dart';
import 'package:kazmo/art_core/widgets/lists/kazmo_list_row.dart';
import 'package:kazmo/art_core/widgets/shimmer/kazmo_skeleton.dart';
import 'package:kazmo/features/favorites/presentation/favorites_cubit.dart';
import 'package:kazmo/features/favorites/presentation/favorites_screen.dart';
import 'package:kazmo/features/favorites/presentation/favorites_state.dart';
import 'package:kazmo/features/home/data/models/lounge_model.dart';
import 'package:kazmo/features/auth/data/models/user_model.dart';
import 'package:kazmo/features/profile/data/models/loyalty_status_model.dart';
import 'package:kazmo/features/profile/presentation/profile/profile_cubit.dart';
import 'package:kazmo/features/profile/presentation/profile/profile_screen.dart';
import 'package:kazmo/features/profile/presentation/profile/profile_state.dart';
import 'package:kazmo/features/profile/presentation/widgets/kazmo_share_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/local_translations_loader.dart';

class _MockProfileCubit extends MockCubit<ProfileState>
    implements ProfileCubit {}

class _MockFavoritesCubit extends MockCubit<FavoritesState>
    implements FavoritesCubit {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  Widget wrap(Widget child, {Locale locale = const Locale('en')}) {
    return EasyLocalization(
      supportedLocales: const [Locale('ar'), Locale('en')],
      startLocale: locale,
      saveLocale: false,
      path: 'assets/lang',
      assetLoader: const LocalTranslationsLoader(),
      child: ScreenUtilInit(
        designSize: const Size(390, 844),
        builder: (context, _) => MaterialApp(
          theme: AppTheme.lightTheme,
          locale: context.locale,
          supportedLocales: context.supportedLocales,
          localizationsDelegates: context.localizationDelegates,
          home: child,
        ),
      ),
    );
  }

  for (final language in ['ar', 'en']) {
    testWidgets('Profile rewards fit 320dp at 1.6x ($language)', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 844);
      tester.platformDispatcher.textScaleFactorTestValue = 1.6;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final cubit = _MockProfileCubit();
      when(() => cubit.getUserData()).thenAnswer((_) async {});
      when(() => cubit.state).thenReturn(
        const ProfileState(
          status: ProfileStatus.success,
          pointsBalance: 350,
          user: UserModel(
            id: 'user',
            name: 'Ahmed',
            email: 'user@example.test',
            phone: '01000000000',
            referralCode: 'KAZMO99',
          ),
        ),
      );
      await tester.pumpWidget(
        wrap(
          BlocProvider<ProfileCubit>.value(
            value: cubit,
            child: const ProfileScreen(),
          ),
          locale: Locale(language),
        ),
      );
      await tester.pump();
      expect(find.byType(KazmoTierCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets('ProfileScreen renders loading, error, and loaded KAZMO cards', (
    tester,
  ) async {
    final cubit = _MockProfileCubit();
    when(() => cubit.getUserData()).thenAnswer((_) async {});

    when(
      () => cubit.state,
    ).thenReturn(const ProfileState(status: ProfileStatus.loading));
    await tester.pumpWidget(
      wrap(
        BlocProvider<ProfileCubit>.value(
          value: cubit,
          child: const ProfileScreen(key: ValueKey('loading')),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(KazmoSkeleton), findsOneWidget);

    when(() => cubit.state).thenReturn(
      const ProfileState(
        status: ProfileStatus.error,
        errorMessage: 'Network error',
      ),
    );
    await tester.pumpWidget(
      wrap(
        BlocProvider<ProfileCubit>.value(
          value: cubit,
          child: const ProfileScreen(key: ValueKey('error')),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(AppStateView), findsOneWidget);

    when(() => cubit.state).thenReturn(
      const ProfileState(
        status: ProfileStatus.success,
        pointsBalance: 590,
        loyaltyStatus: LoyaltyStatusModel(
          pointsBalance: 490,
          currentLevel: 'Bronze',
          nextLevelPoints: 500,
          multiplier: 1.0,
        ),
        user: UserModel(
          id: 'u-1',
          name: 'Salah Sherief',
          email: 'salah@kazmo.app',
          phone: '+201012345678',
          avatarUrl: 'https://example.com/avatar.jpg',
          referralCode: 'KAZMO99',
        ),
      ),
    );
    await tester.pumpWidget(
      wrap(
        BlocProvider<ProfileCubit>.value(
          value: cubit,
          child: const ProfileScreen(key: ValueKey('loaded')),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Salah Sherief'), findsOneWidget);
    expect(find.byType(KazmoTierCard), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(KazmoAvatar),
        matching: find.byType(CachedNetworkImage),
      ),
      findsOneWidget,
    );
    final progress = tester.getRect(find.text('590 / 600'));
    final percent = tester.getRect(find.text('98%'));
    expect(percent.left, greaterThan(progress.right));
    expect(
      tester.getTopLeft(find.byType(KazmoTierCard)).dy,
      lessThan(tester.getTopLeft(find.byType(KazmoListRow).first).dy),
    );
    expect(find.byType(KazmoShareCard), findsOneWidget);
    expect(find.byType(KazmoListRow), findsAtLeastNWidgets(6));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'FavoritesScreen renders loading, error, empty, and grid states',
    (tester) async {
      final cubit = _MockFavoritesCubit();
      when(() => cubit.getFavoriteLounges()).thenAnswer((_) async {});

      when(
        () => cubit.state,
      ).thenReturn(const FavoritesState(status: FavoritesStatus.loading));
      await tester.pumpWidget(
        wrap(
          BlocProvider<FavoritesCubit>.value(
            value: cubit,
            child: const FavoritesScreen(key: ValueKey('loading')),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(AppStateView), findsNothing);

      when(
        () => cubit.state,
      ).thenReturn(const FavoritesState(status: FavoritesStatus.failure));
      await tester.pumpWidget(
        wrap(
          BlocProvider<FavoritesCubit>.value(
            value: cubit,
            child: const FavoritesScreen(key: ValueKey('error')),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(AppStateView), findsOneWidget);

      when(
        () => cubit.state,
      ).thenReturn(const FavoritesState(status: FavoritesStatus.success));
      await tester.pumpWidget(
        wrap(
          BlocProvider<FavoritesCubit>.value(
            value: cubit,
            child: const FavoritesScreen(key: ValueKey('empty')),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(AppStateView), findsOneWidget);

      final lounge = LoungeModel.fromJson({
        'id': 'l-1',
        'name': 'Arena Lounge',
        'image_url': '',
        'rating': 4.9,
        'price_per_hour': 120,
        'is_open': true,
      });
      when(() => cubit.state).thenReturn(
        FavoritesState(
          status: FavoritesStatus.success,
          favoriteLounges: [
            LoungeModel.fromJson({
              ...lounge.toJson(),
              'id': 'l-2',
              'is_open': false,
              'name': 'Closed Arena',
            }),
            lounge,
          ],
        ),
      );
      await tester.pumpWidget(
        wrap(
          BlocProvider<FavoritesCubit>.value(
            value: cubit,
            child: const FavoritesScreen(key: ValueKey('loaded')),
          ),
        ),
      );
      await tester.pump();
      final cards = tester
          .widgetList<LoungeCard>(find.byType(LoungeCard))
          .toList();
      expect(cards.map((card) => card.lounge.id), ['l-1', 'l-2']);
      expect(
        tester.getTopLeft(find.byType(LoungeCard).first).dy,
        lessThan(tester.getTopLeft(find.byType(LoungeCard).last).dy),
      );
      expect(tester.takeException(), isNull);
    },
  );
}
