import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:playspot/art_core/theme/app_theme.dart';
import 'package:playspot/features/home/presentation/widgets/kazmo_home_section_header.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/features/home/data/models/category_model.dart';
import 'package:playspot/features/home/presentation/widgets/kazmo_home_activity_filter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/local_translations_loader.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    await (FontLoader('Tajawal')
          ..addFont(rootBundle.load('assets/fonts/Tajawal/Tajawal-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Tajawal/Tajawal-Bold.ttf')))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });

  for (final language in ['ar', 'en']) {
    for (final width in [320.0, 390.0]) {
      for (final dark in [false, true]) {
        testWidgets(
          'activity filter selects and resets $language $width $dark',
          (tester) async {
            await tester.binding.setSurfaceSize(Size(width, 720));
            addTearDown(() => tester.binding.setSurfaceSize(null));
            final capture = GlobalKey();
            List<String> selected = [];
            await tester.pumpWidget(
              EasyLocalization(
                supportedLocales: const [Locale('ar'), Locale('en')],
                startLocale: Locale(language),
                saveLocale: false,
                path: 'assets/lang',
                assetLoader: const LocalTranslationsLoader(),
                child: Builder(
                  builder: (context) => MaterialApp(
                    locale: context.locale,
                    supportedLocales: context.supportedLocales,
                    localizationsDelegates: context.localizationDelegates,
                    theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
                    home: Scaffold(
                      body: RepaintBoundary(
                        key: capture,
                        child: StatefulBuilder(
                          builder: (context, setState) => Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              KazmoHomeSectionHeader(
                                text: 'allLounges'.tr(),
                                trailing: 'loungesCountLabel'.tr(args: ['4']),
                                action: KazmoHomeActivityFilter(
                                  categories: const [
                                    CategoryModel(
                                      id: 'football',
                                      nameAr: 'كرة القدم',
                                      nameEn: 'Football',
                                      iconKey: 'sports_esports',
                                    ),
                                  ],
                                  selectedCategoryIds: selected,
                                  isArabic: language == 'ar',
                                  onChanged: (ids) =>
                                      setState(() => selected = ids),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            final trigger = find.byIcon(Icons.tune_rounded);
            final directory = Platform.environment['KAZMO_HEADER_DIR'];
            if (directory != null) {
              await tester.runAsync(() async {
                final view = capture.currentContext?.findRenderObject();
                if (view is! RenderRepaintBoundary) {
                  throw StateError('Missing header');
                }
                final image = await view.toImage();
                final bytes = await image.toByteData(
                  format: ui.ImageByteFormat.png,
                );
                image.dispose();
                if (bytes == null) throw StateError('Encoding failed');
                await Directory(directory).create(recursive: true);
                await File(
                  '$directory/$language-$width-$dark.png',
                ).writeAsBytes(bytes.buffer.asUint8List());
              });
            }
            await tester.tap(trigger);
            await tester.pumpAndSettle();
            await tester.tap(find.byType(CheckboxListTile));
            await tester.pumpAndSettle();
            await tester.tap(find.text('done'.tr()));
            await tester.pumpAndSettle();
            expect(selected, ['football']);
            expect(find.textContaining('(1)'), findsOneWidget);
            await tester.tap(trigger);
            await tester.pumpAndSettle();
            await tester.tap(find.text('resetActivityFilter'.tr()));
            await tester.pumpAndSettle();
            expect(selected, isEmpty);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
}
