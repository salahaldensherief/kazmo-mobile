import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/art_core/theme/app_theme.dart';
import 'package:playspot/art_core/widgets/logo/logo_widget.dart';
import 'package:playspot/features/splash/presentation/kazmo_splash_lockup.dart';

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
              final opacity = tester
                  .widget<Opacity>(
                    find
                        .descendant(
                          of: find.byType(KazmoSplashLockup),
                          matching: find.byType(Opacity),
                        )
                        .first,
                  )
                  .opacity;
              expect(
                opacity,
                step.$2 || step.$1 == 1
                    ? equals(1)
                    : step.$1 <= .2
                    ? equals(0)
                    : inExclusiveRange(0, 1),
              );
              expect(
                tester
                    .widget<LogoWidget>(find.byType(LogoWidget).first)
                    .revealProgress,
                equals(1),
              );
              expect(find.text('KAZMO'), findsNothing);
              final k = tester.getCenter(
                find.byKey(const ValueKey('kazmo-logo-mark')),
              );
              if (opacity == 1) {
                final name = tester.getCenter(find.text('AZMO'));
                expect(name.dx, greaterThan(k.dx));
                expect(name.dy, closeTo(k.dy, 1));
              } else if (opacity == 0) {
                expect(k.dx, closeTo(width / 2, 1));
              }
              expect(tester.takeException(), isNull);
            }
          },
        );
      }
    }
  }
}
