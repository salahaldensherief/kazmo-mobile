import 'package:bloc_test/bloc_test.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playspot/art_core/theme/app_theme.dart';
import 'package:playspot/art_core/widgets/cards/kazmo_tier_card.dart';
import 'package:playspot/art_core/widgets/cards/lounge_card.dart';
import 'package:playspot/art_core/widgets/layout/app_state_view.dart';
import 'package:playspot/art_core/widgets/lists/kazmo_list_row.dart';
import 'package:playspot/art_core/widgets/shimmer/kazmo_skeleton.dart';
import 'package:playspot/features/favorites/presentation/favorites_cubit.dart';
import 'package:playspot/features/favorites/presentation/favorites_screen.dart';
import 'package:playspot/features/favorites/presentation/favorites_state.dart';
import 'package:playspot/features/home/data/models/lounge_model.dart';
import 'package:playspot/features/auth/data/models/user_model.dart';
import 'package:playspot/features/profile/presentation/profile/profile_cubit.dart';
import 'package:playspot/features/profile/presentation/profile/profile_screen.dart';
import 'package:playspot/features/profile/presentation/profile/profile_state.dart';
import 'package:playspot/features/profile/presentation/widgets/kazmo_share_card.dart';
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

  Widget wrap(Widget child) {
    return EasyLocalization(
      supportedLocales: const [Locale('ar'), Locale('en')],
      startLocale: const Locale('en'),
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
        pointsBalance: 350,
        user: UserModel(
          id: 'u-1',
          name: 'Salah Sherief',
          email: 'salah@kazmo.app',
          phone: '+201012345678',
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
    final progress = tester.getRect(find.text('350 / 100'));
    final percent = tester.getRect(find.text('100%'));
    expect(percent.left, greaterThan(progress.right));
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
          favoriteLounges: [lounge],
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
      expect(find.byType(LoungeCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
