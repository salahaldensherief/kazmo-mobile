import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/art_core/theme/app_theme.dart';
import 'package:playspot/features/notifications/data/models/notification_model.dart';
import 'package:playspot/features/notifications/presentation/widgets/notification_item.dart';
import '../support/local_translations_loader.dart';
import '../support/optical_fixture.dart';

void main() {
  setupOpticalFonts();
  for (final lang in ['ar', 'en']) {
    for (final width in [320.0, 390.0]) {
      for (final dark in [true, false]) {
        testWidgets('notification heading and time $lang $width dark=$dark', (
          tester,
        ) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = Size(width, 844);
          addTearDown(tester.view.reset);
          final ar = lang == 'ar';
          final title = ar ? 'تأكيد حجز غرفة الألعاب' : 'Booking confirmation';
          final timestamp = ar ? 'منذ 15د' : '15m';
          var tapped = false;
          await tester.pumpWidget(
            EasyLocalization(
              supportedLocales: const [Locale('en'), Locale('ar')],
              startLocale: Locale(lang),
              saveLocale: false,
              path: 'assets/lang',
              assetLoader: const LocalTranslationsLoader(),
              child: Builder(
                builder: (context) => MaterialApp(
                  theme: dark ? AppTheme.buildDark() : AppTheme.buildLight(),
                  locale: context.locale,
                  localizationsDelegates: context.localizationDelegates,
                  supportedLocales: context.supportedLocales,
                  home: Scaffold(
                    body: ListView(
                      children: [
                        NotificationItem(
                          notification: NotificationModel(
                            id: 'fixture',
                            title: title,
                            body: ar
                                ? 'تم تأكيد حجزك'
                                : 'Your booking was confirmed',
                            createdAt: DateTime.now().subtract(
                              const Duration(minutes: 15),
                            ),
                            type: NotificationType.booking,
                          ),
                          onTap: () => tapped = true,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
          addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
          for (final scale in [1.0, 2.0]) {
            tester.platformDispatcher.textScaleFactorTestValue = scale;
            await tester.pumpAndSettle();
            final heading = tester.getRect(find.text(title));
            final time = tester.getRect(find.text(timestamp));
            expect(heading.overlaps(time), isFalse);
            if (scale == 2) {
              expect(time.top, greaterThanOrEqualTo(heading.bottom));
            }
            expect(tester.takeException(), isNull);
          }
          await tester.tap(find.text(timestamp));
          expect(tapped, isTrue);
        });
      }
    }
  }
}
