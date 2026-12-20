import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/art_core/theme/app_optical_tokens.dart';
import 'package:playspot/art_core/theme/app_theme.dart';
import 'package:playspot/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/chips/play_spot_filter_pill.dart';
import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import '../support/optical_fixture.dart';

void main() {
  setupOpticalFonts();
  for (final rtl in [false, true]) {
    for (final width in [320.0, 390.0]) {
      for (final dark in [false, true]) {
        testWidgets(
          'paired controls share a centre rtl=$rtl width=$width dark=$dark',
          (tester) async {
            tester.view.devicePixelRatio = 1;
            tester.view.physicalSize = Size(width, 844);
            addTearDown(tester.view.reset);
            final labels = rtl
                ? ['متاح', 'الأقرب', 'متابعة', 'رقم 12']
                : ['Open', 'Nearest', 'Continue', 'Unit 12'];
            for (final scale in [1.0, 1.6, 2.0]) {
              await tester.pumpWidget(
                MaterialApp(
                  theme: dark ? AppTheme.buildDark() : AppTheme.buildLight(),
                  home: Scaffold(
                    body: Builder(
                      builder: (context) => MediaQuery(
                        data: MediaQuery.of(
                          context,
                        ).copyWith(textScaler: TextScaler.linear(scale)),
                        child: Directionality(
                          textDirection: rtl
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                          child: Column(
                            children: [
                              PlaySpotStatusPill(
                                label: labels[0],
                                icon: Icons.check,
                                trailingIcon: Icons.star,
                              ),
                              PlaySpotFilterPill(
                                label: labels[1],
                                icon: Icons.place,
                                onTap: () {},
                              ),
                              AppButton(
                                content: ButtonContent(
                                  label: labels[2],
                                  icon: const Icon(Icons.add),
                                  trailingIcon: const Icon(Icons.arrow_forward),
                                ),
                              ),
                              AppIconLabel(
                                leading: const Icon(Icons.gamepad),
                                leadingExtent: 18,
                                label: labels[3],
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
              final sizes = [
                AppTextVariant.overline.fontSize,
                AppTextVariant.label.fontSize,
                AppTextVariant.label.fontSize,
                AppTextVariant.label.fontSize,
              ];
              for (final (index, icons) in [
                [Icons.check, Icons.star],
                [Icons.place],
                [Icons.add, Icons.arrow_forward],
                [Icons.gamepad],
              ].indexed) {
                final textFinder = find.text(labels[index]);
                final appTextFinder = find.ancestor(
                  of: textFinder,
                  matching: find.byType(AppText),
                );
                final expectedShift = AppOpticalTokens.renderedCapCentreOffset(
                  context: tester.element(textFinder),
                  label: labels[index],
                  fontSize: sizes[index],
                  fontWeight: FontWeight.w600,
                );
                for (final icon in icons) {
                  final iconCenter = tester.getCenter(find.byIcon(icon)).dy;
                  expect(
                    tester.getCenter(appTextFinder).dy,
                    closeTo(iconCenter, .001),
                    reason: '${labels[index]} box at $scale',
                  );
                  expect(
                    tester.getCenter(textFinder).dy - iconCenter,
                    closeTo(expectedShift, .001),
                    reason: '${labels[index]} visual shift at $scale',
                  );
                }
              }
              expect(tester.takeException(), isNull);
            }
          },
        );
      }
    }
  }
}
