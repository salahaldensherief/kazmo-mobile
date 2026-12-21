import 'package:bloc_test/bloc_test.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playspot/art_core/widgets/animations/play_spot_entrance.dart';
import 'package:playspot/features/favorites/presentation/favorites_cubit.dart';
import 'package:playspot/features/favorites/presentation/favorites_state.dart';
import 'package:playspot/features/home/data/models/lounge_model.dart';
import 'package:playspot/features/home/presentation/widgets/kazmo_home_lounge_grid.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../support/local_translations_loader.dart';

class _Favorites extends MockCubit<FavoritesState> implements FavoritesCubit {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });
  testWidgets(
    'Reordering reveals the new leading cards without replaying on append',
    (tester) async {
      final favorites = _Favorites();
      when(
        () => favorites.state,
      ).thenReturn(const FavoritesState(status: FavoritesStatus.success));
      final items = List.generate(
        8,
        (i) => LoungeModel.fromJson({
          'id': 'r$i',
          'name': 'Arena $i',
          'image_url': '',
          'rating': 4.9,
          'price_per_hour': 120,
          'is_open': true,
        }),
      );
      final data = ValueNotifier(items.take(2).toList());
      addTearDown(data.dispose);
      await tester.pumpWidget(
        EasyLocalization(
          supportedLocales: const [Locale('en'), Locale('ar')],
          path: 'assets/lang',
          assetLoader: const LocalTranslationsLoader(),
          startLocale: const Locale('en'),
          child: Builder(
            builder: (context) => MaterialApp(
              locale: context.locale,
              supportedLocales: context.supportedLocales,
              localizationsDelegates: context.localizationDelegates,
              home: Scaffold(
                body: BlocProvider<FavoritesCubit>.value(
                  value: favorites,
                  child: ValueListenableBuilder(
                    valueListenable: data,
                    builder: (_, list, _) => CustomScrollView(
                      slivers: [KazmoHomeLoungeGrid(lounges: list)],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      double opacity() => tester
          .widget<Opacity>(
            find
                .descendant(
                  of: find.byType(PlaySpotEntrance).first,
                  matching: find.byType(Opacity),
                )
                .first,
          )
          .opacity;
      expect(opacity(), 1);
      data.value = [items[1], items[0]];
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 70));
      expect(opacity(), inExclusiveRange(0, 1));
      await tester.pumpAndSettle();
      data.value = [...data.value, ...items.skip(2)];
      await tester.pump();
      expect(opacity(), 1);
      expect(
        find.byType(PlaySpotEntrance).evaluate().length,
        lessThanOrEqualTo(6),
      );
      await tester.pumpAndSettle();
    },
  );
}
