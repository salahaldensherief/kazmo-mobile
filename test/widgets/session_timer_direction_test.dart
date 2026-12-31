import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/features/active_session/presentation/widgets/timer_widget.dart';
import '../support/local_translations_loader.dart';

void main() {
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });
  for (final lang in ['ar', 'en']) {
    for (final kind in ['remaining', 'timeUp', 'elapsed']) {
      testWidgets(
        'native session clock $lang $kind keeps ordered components and clamps fixed expiry at 00:00:00',
        (tester) async {
          final duration = kind == 'timeUp'
              ? -const Duration(hours: 50, minutes: 6, seconds: 43)
              : const Duration(hours: 2, minutes: 3, seconds: 4);
          await tester.pumpWidget(
            EasyLocalization(
              supportedLocales: const [Locale('ar'), Locale('en')],
              startLocale: Locale(lang),
              saveLocale: false,
              path: 'assets/lang',
              assetLoader: const LocalTranslationsLoader(),
              child: ScreenUtilInit(
                designSize: const Size(390, 844),
                builder: (context, _) => MaterialApp(
                  locale: context.locale,
                  supportedLocales: context.supportedLocales,
                  localizationsDelegates: context.localizationDelegates,
                  home: Scaffold(
                    body: TimerWidget(
                      remaining: duration,
                      progress: 0,
                      statusColor: Colors.red,
                      labelOverride: kind == 'elapsed'
                          ? AppStrings.openTimeElapsed.tr().toUpperCase()
                          : null,
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final clock = find.text(kind == 'timeUp' ? '00:00:00' : '02:03:04');
          expect(clock, findsOneWidget);
          expect(tester.widget<Text>(clock).textDirection, TextDirection.ltr);
          final label = kind == 'elapsed'
              ? AppStrings.openTimeElapsed
              : kind == 'timeUp'
              ? AppStrings.sessionTimeUp
              : AppStrings.remaining;
          expect(find.text(label.tr().toUpperCase()), findsOneWidget);
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
