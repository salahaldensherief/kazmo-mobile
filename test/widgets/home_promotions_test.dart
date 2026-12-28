import 'package:bloc_test/bloc_test.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:kazmo/art_core/router/router_keys.dart';
import 'package:kazmo/art_core/theme/app_theme.dart';
import 'package:kazmo/features/home/data/models/promo_model.dart';
import 'package:kazmo/features/home/presentation/home_cubit.dart';
import 'package:kazmo/features/home/presentation/home_state.dart';
import 'package:kazmo/features/home/presentation/widgets/home_promotions.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../support/local_translations_loader.dart';

class _Home extends MockCubit<HomeState> implements HomeCubit {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });
  PromoModel item(String name, {bool expired = false}) => PromoModel(
    id: name,
    titleAr: 'تحدي الأصدقاء $name',
    titleEn: 'Friends Challenge $name',
    tagAr: 'للمعاينة فقط',
    tagEn: 'Preview only',
    hexColors: const [],
    iconKey: 'celebration',
    expiresAt: expired ? DateTime(2020) : null,
  );
  Future<void> mount(
    WidgetTester t,
    String lang,
    List<PromoModel> items, {
    bool reduced = false,
  }) async {
    final h = _Home();
    when(() => h.state).thenReturn(HomeState(promotions: items));
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = const Size(320, 720);
    addTearDown(t.view.reset);
    await t.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('ar'), Locale('en')],
        startLocale: Locale(lang),
        saveLocale: false,
        path: 'assets/lang',
        assetLoader: const LocalTranslationsLoader(),
        child: Builder(
          builder: (c) => MaterialApp(
            theme: AppTheme.lightTheme,
            locale: c.locale,
            localizationsDelegates: c.localizationDelegates,
            supportedLocales: c.supportedLocales,
            home: Scaffold(
              body: MediaQuery(
                data: MediaQuery.of(c).copyWith(
                  textScaler: TextScaler.linear(1.6),
                  disableAnimations: reduced,
                ),
                child: BlocProvider<HomeCubit>.value(
                  value: h,
                  child: const HomePromotions(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  for (final lang in ['ar', 'en']) {
    testWidgets('rotates valid offers and skips expired at 320dp 1.6x $lang', (
      t,
    ) async {
      await mount(t, lang, [item('old', expired: true), item('A'), item('B')]);
      expect(find.textContaining('A'), findsOneWidget);
      await t.pump(const Duration(seconds: 6));
      await t.pumpAndSettle();
      expect(find.textContaining('B'), findsOneWidget);
      await t.pumpWidget(const SizedBox.shrink());
    });
    testWidgets('manual swipe works with reduced motion $lang', (t) async {
      await mount(t, lang, [item('A'), item('B')], reduced: true);
      await t.pump(const Duration(seconds: 7));
      await t.pumpAndSettle();
      expect(find.textContaining('A'), findsOneWidget);
      await t.drag(find.byType(PageView), Offset(lang == 'ar' ? 280 : -280, 0));
      await t.pumpAndSettle();
      expect(find.textContaining('B'), findsOneWidget);
    });
  }
  testWidgets('no space for expired offers', (t) async {
    await mount(t, 'en', [item('old', expired: true)]);
    expect(find.byType(PageView), findsNothing);
    expect(t.getSize(find.byType(HomePromotions)).height, 0);
  });

  testWidgets('tapping a lounge promo navigates to lounge details', (t) async {
    String? openedLoungeId;
    final h = _Home();
    final promo = PromoModel(
      id: 'p-lounge',
      titleAr: 'عرض خاص',
      titleEn: 'Special Offer',
      tagAr: 'جديد',
      tagEn: 'New',
      hexColors: const [],
      iconKey: 'local_offer',
      loungeId: 'lounge-42',
    );
    when(() => h.state).thenReturn(HomeState(promotions: [promo]));

    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => BlocProvider<HomeCubit>.value(
            value: h,
            child: const Scaffold(body: HomePromotions()),
          ),
        ),
        GoRoute(
          path: RouterKeys.loungeDetails,
          name: RouterKeys.loungeDetails,
          builder: (_, state) {
            final map = state.extra as Map<String, dynamic>?;
            openedLoungeId = map?['loungeId'] as String?;
            return const Scaffold(body: Text('lounge-target'));
          },
        ),
      ],
    );
    addTearDown(router.dispose);

    await t.pumpWidget(
      EasyLocalization(
        supportedLocales: const [Locale('ar'), Locale('en')],
        startLocale: const Locale('ar'),
        saveLocale: false,
        path: 'assets/lang',
        assetLoader: const LocalTranslationsLoader(),
        child: Builder(
          builder: (c) => MaterialApp.router(
            routerConfig: router,
            theme: AppTheme.lightTheme,
            locale: c.locale,
            localizationsDelegates: c.localizationDelegates,
            supportedLocales: c.supportedLocales,
          ),
        ),
      ),
    );
    await t.pumpAndSettle();

    await t.tap(find.text('عرض خاص'));
    await t.pumpAndSettle();

    expect(openedLoungeId, 'lounge-42');
    expect(find.text('lounge-target'), findsOneWidget);
  });
}
