import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kazmo/art_core/theme/app_theme.dart';
import 'package:kazmo/art_core/widgets/logo/impact_painter.dart';
import 'package:kazmo/features/splash/presentation/kazmo_splash_lockup.dart';

void main() {
  for (final rtl in [false, true]) {
    for (final dark in [false, true]) {
      for (final width in [320.0, 390.0]) {
        testWidgets(
          'Splash reveal and reduced motion rtl=$rtl dark=$dark width=$width',
          (tester) async {
            await tester.binding.setSurfaceSize(Size(width, 640));
            addTearDown(() => tester.binding.setSurfaceSize(null));
            for (final step in [
              (0.0, false),
              (.2, false),
              (.6, false),
              (1.0, false),
              (0.0, true),
            ]) {
              await tester.pumpWidget(
                MaterialApp(
                  theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
                  home: MediaQuery(
                    data: MediaQueryData(
                      disableAnimations: step.$2,
                      textScaler: TextScaler.linear(1.5),
                    ),
                    child: Directionality(
                      textDirection: rtl
                          ? TextDirection.rtl
                          : TextDirection.ltr,
                      child: Scaffold(
                        body: Center(
                          child: KazmoSplashLockup(
                            animation: AlwaysStoppedAnimation(step.$1),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              );
              final painted = find.byWidgetPredicate(
                (w) => w is CustomPaint && w.painter is ImpactPainter,
              );
              expect(painted, findsOneWidget);
              final painter =
                  tester.widget<CustomPaint>(painted).painter as ImpactPainter;
              expect(painter.progress, step.$2 ? 1.0 : step.$1);
              expect(tester.getCenter(painted).dx, closeTo(width / 2, 1));
              expect(tester.getCenter(painted).dy, closeTo(320, 1));
              expect(tester.getSize(painted).width, lessThanOrEqualTo(width));
              if (step.$1 == 0.0 && !step.$2) {
                expect(tester.getSize(painted).width, closeTo(172.0, 0.5));
                expect(tester.getSize(painted).height, closeTo(31.05, 0.5));
              }
              expect(tester.takeException(), isNull);
            }
          },
        );
      }
    }
  }
}
