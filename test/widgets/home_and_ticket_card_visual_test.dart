import 'dart:io';
import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/app_theme.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_style_config.dart';
import 'package:playspot/art_core/widgets/cards/lounge_card.dart';
import 'package:playspot/art_core/widgets/chips/play_spot_filter_pill.dart';
import 'package:playspot/art_core/widgets/controls/kazmo_segmented_control.dart';
import 'package:playspot/art_core/widgets/navigation/kazmo_bottom_navigation.dart';
import 'package:playspot/art_core/widgets/text_field/home_search_bar.dart';
import 'package:playspot/features/home/presentation/widgets/kazmo_home_header.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/local_translations_loader.dart';
import '../support/optical_fixture.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupOpticalFonts();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  for (final isArabic in [false, true]) {
    testWidgets(
      'Home controls and Gaming Ticket LoungeCard render cleanly (ar=$isArabic)',
      (tester) async {
        tester.view.devicePixelRatio = 2.0;
        tester.view.physicalSize = const Size(390 * 2, 844 * 2);
        addTearDown(tester.view.reset);

        final captureKey = GlobalKey();
        final locale = Locale(isArabic ? 'ar' : 'en');
        final dir = isArabic ? ui.TextDirection.rtl : ui.TextDirection.ltr;

        await tester.pumpWidget(
          EasyLocalization(
            supportedLocales: const [Locale('en'), Locale('ar')],
            path: 'assets/lang',
            assetLoader: const LocalTranslationsLoader(),
            startLocale: locale,
            saveLocale: false,
            child: Builder(
              builder: (context) => MaterialApp(
                debugShowCheckedModeBanner: false,
                locale: context.locale,
                supportedLocales: context.supportedLocales,
                localizationsDelegates: context.localizationDelegates,
                theme: AppTheme.buildDark(),
                home: Directionality(
                  textDirection: dir,
                  child: RepaintBoundary(
                    key: captureKey,
                    child: Scaffold(
                      backgroundColor: AppColorTokens.dark.canvas,
                      body: SafeArea(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            KazmoHomeHeader(
                              greeting: isArabic ? 'أهلاً، صلاح' : 'Hey, Salah',
                              locationText: isArabic
                                  ? 'ماونتن فيو'
                                  : 'Mountain View',
                              showLocationAction: false,
                              pointsBalance: 590,
                              initials: 'SE',
                              onProfileTap: () {},
                            ),
                            const SizedBox(height: AppSpacingTokens.s12),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacingTokens.s16,
                              ),
                              child: HomeSearchBar(
                                hint: isArabic
                                    ? 'ابحث عن صالات قريبة منك...'
                                    : 'Search lounges near you...',
                                onFilterTap: () {},
                              ),
                            ),
                            const SizedBox(height: AppSpacingTokens.s12),
                            SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacingTokens.s16,
                              ),
                              child: Row(
                                children: [
                                  for (final (i, label)
                                      in (isArabic
                                              ? [
                                                  'الكل',
                                                  'القاهرة',
                                                  'الإسكندرية',
                                                  'الجيزة',
                                                ]
                                              : [
                                                  'All',
                                                  'Cairo',
                                                  'Alexandria',
                                                  'Giza',
                                                ])
                                          .indexed) ...[
                                    if (i > 0)
                                      const SizedBox(
                                        width: AppSpacingTokens.s8,
                                      ),
                                    PlaySpotFilterPill(
                                      label: label,
                                      selected: i == 0,
                                      onTap: () {},
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacingTokens.s12),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacingTokens.s16,
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: AppButton(
                                      content: ButtonContent(
                                        label: isArabic ? 'النشاط' : 'Activity',
                                        icon: const Icon(
                                          Icons.tune_rounded,
                                          size: 16,
                                        ),
                                      ),
                                      buttonConfig: ButtonConfig.secondary(),
                                      behavior: ButtonBehavior.tap(
                                        onTap: () {},
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacingTokens.s12),
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: AppSpacingTokens.s16,
                              ),
                              child: KazmoSegmentedControl(
                                labels: isArabic
                                    ? const ['الأقرب', 'الأعلى تقييماً']
                                    : const ['Nearest', 'Top Rated'],
                                selectedIndex: 0,
                                onChanged: (_) {},
                              ),
                            ),
                            const SizedBox(height: AppSpacingTokens.s12),
                            Expanded(
                              child: GridView.count(
                                crossAxisCount: 2,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: AppSpacingTokens.s16,
                                ),
                                crossAxisSpacing: AppSpacingTokens.s12,
                                mainAxisSpacing: AppSpacingTokens.s12,
                                childAspectRatio: 173 / 236,
                                children: [
                                  KazmoLoungeCard(
                                    name: isArabic ? 'جيم زون' : 'Game Zone',
                                    isOpen: true,
                                    rating: 4.8,
                                    price: 112,
                                    hasDiscount: true,
                                    discountPercentage: 20,
                                    originalPriceText: '140',
                                    location: isArabic
                                        ? 'مدينة نصر'
                                        : 'Nasr City',
                                    distance: isArabic ? '800 م' : '800 m',
                                    compact: true,
                                    favoriteButton: const _FakeHeart(
                                      active: true,
                                    ),
                                  ),
                                  KazmoLoungeCard(
                                    name: isArabic
                                        ? 'بريك بوينت'
                                        : 'Break Point',
                                    isOpen: true,
                                    rating: 4.9,
                                    price: 90,
                                    location: isArabic
                                        ? 'مصر الجديدة'
                                        : 'Heliopolis',
                                    distance: isArabic ? '850 م' : '850 m',
                                    compact: true,
                                    favoriteButton: const _FakeHeart(
                                      active: false,
                                    ),
                                  ),
                                  KazmoLoungeCard(
                                    name: isArabic ? 'ريد أرينا' : 'Red Arena',
                                    isOpen: false,
                                    rating: 4.5,
                                    price: 100,
                                    location: isArabic ? 'الدقي' : 'Dokki',
                                    distance: isArabic ? '2.4 كم' : '2.4 km',
                                    compact: true,
                                    favoriteButton: const _FakeHeart(
                                      active: false,
                                    ),
                                  ),
                                  KazmoLoungeCard(
                                    name: isArabic ? 'ذا لاونج' : 'The Lounge',
                                    isOpen: true,
                                    rating: 0,
                                    price: 0,
                                    location: isArabic ? 'المعادي' : 'Maadi',
                                    distance: isArabic ? '7.3 كم' : '7.3 km',
                                    compact: true,
                                    favoriteButton: const _FakeHeart(
                                      active: true,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      bottomNavigationBar: KazmoBottomNavigation(
                        items: isArabic
                            ? const [
                                (Icons.home_outlined, 'الرئيسية'),
                                (Icons.calendar_today_outlined, 'حجوزاتي'),
                                (Icons.person_outline, 'حسابي'),
                              ]
                            : const [
                                (Icons.home_outlined, 'Home'),
                                (Icons.calendar_today_outlined, 'Bookings'),
                                (Icons.person_outline, 'Profile'),
                              ],
                        selectedIndex: 0,
                        onChanged: (_) {},
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byType(KazmoLoungeCard), findsNWidgets(4));

        final outDir = Platform.environment['KAZMO_VISUAL_DIR'];
        if (outDir != null && outDir.isNotEmpty) {
          final boundary =
              captureKey.currentContext!.findRenderObject()!
                  as RenderRepaintBoundary;
          await tester.runAsync(() async {
            final img = await boundary.toImage(pixelRatio: 2.0);
            final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
            await File(
              '$outDir/home-ticket-${isArabic ? 'ar' : 'en'}.png',
            ).writeAsBytes(bytes!.buffer.asUint8List());
          });
        }
      },
    );
  }
}

class _FakeHeart extends StatelessWidget {
  final bool active;
  const _FakeHeart({required this.active});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return SizedBox(
      width: 48,
      height: 48,
      child: Center(
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: tokens.surface,
            shape: BoxShape.circle,
            border: Border.all(
              color: active ? tokens.accentBorder : tokens.border,
            ),
          ),
          child: Icon(
            active ? Icons.favorite_rounded : Icons.favorite_border_rounded,
            color: active ? tokens.danger : tokens.ink,
            size: 16,
          ),
        ),
      ),
    );
  }
}
