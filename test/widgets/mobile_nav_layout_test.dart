import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/art_core/theme/app_theme.dart';
import 'package:playspot/art_core/widgets/navigation/kazmo_bottom_navigation.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    await (FontLoader('Tajawal')
          ..addFont(rootBundle.load('assets/fonts/Tajawal/Tajawal-Regular.ttf'))
          ..addFont(rootBundle.load('assets/fonts/Tajawal/Tajawal-Bold.ttf')))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  for (final width in [320.0, 390.0, 430.0]) {
    for (final arabic in [true, false]) {
      for (final dark in [true, false]) {
        testWidgets('bottom tabs width=$width rtl=$arabic dark=$dark', (
          tester,
        ) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = Size(width, 640);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final capture = GlobalKey();
          final items = [
            (Icons.home_rounded, arabic ? 'الرئيسية' : 'Home'),
            (Icons.calendar_month_rounded, arabic ? 'حجوزاتي' : 'Bookings'),
            (Icons.person_rounded, arabic ? 'حسابي' : 'Profile'),
          ];
          for (final scale in [1.0, 1.6, 2.0]) {
            int? tapped;
            await tester.pumpWidget(
              MaterialApp(
                theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
                home: Builder(
                  builder: (context) => MediaQuery(
                    data: MediaQuery.of(
                      context,
                    ).copyWith(textScaler: TextScaler.linear(scale)),
                    child: Directionality(
                      textDirection: arabic
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                      child: Scaffold(
                        body: Column(
                          children: [
                            const Spacer(),
                            RepaintBoundary(
                              key: capture,
                              child: KazmoBottomNavigation(
                                items: items,
                                selectedIndex: 1,
                                onChanged: (i) => tapped = i,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            final directory = Platform.environment['KAZMO_NAV_CAPTURE'];
            if (directory != null) {
              await tester.runAsync(() async {
                final b =
                    capture.currentContext?.findRenderObject()
                        as RenderRepaintBoundary;
                final img = await b.toImage();
                try {
                  final bytes = await img.toByteData(
                    format: ui.ImageByteFormat.png,
                  );
                  if (bytes == null) {
                    throw StateError('No image');
                  }
                  await File(
                    '$directory/nav-$width-$arabic-$dark-$scale.png',
                  ).writeAsBytes(bytes.buffer.asUint8List());
                } finally {
                  img.dispose();
                }
              });
            }
            for (var i = 0; i < items.length; i++) {
              final tab = find.byKey(ValueKey('bottom-nav-$i'));
              expect(tester.getSize(tab).height, greaterThanOrEqualTo(48));
              expect(tester.getSize(tab).width, greaterThanOrEqualTo(48));
              final paragraph = tester.renderObject<RenderParagraph>(
                find.descendant(of: tab, matching: find.byType(RichText)).last,
              );
              expect(paragraph.didExceedMaxLines, isFalse);
              final boxes = paragraph.getBoxesForSelection(
                TextSelection(baseOffset: 0, extentOffset: items[i].$2.length),
              );
              expect(
                boxes.map((b) => b.top).toSet(),
                hasLength(1),
                reason: 'Tab label must not split across lines at $scale',
              );
              await tester.tap(tab);
              await tester.pumpAndSettle();
              expect(tapped, i);
            }
            expect(tester.takeException(), isNull);
          }
        });
      }
    }
  }
}
