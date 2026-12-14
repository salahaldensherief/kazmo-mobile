import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_motion_tokens.dart';
import 'package:playspot/art_core/theme/app_theme.dart';
import 'package:playspot/art_core/widgets/animations/play_spot_entrance.dart';
import 'package:playspot/art_core/widgets/animations/play_spot_live_pulse.dart';
import 'package:playspot/art_core/widgets/layout/app_loader.dart';
import 'package:playspot/art_core/widgets/lists/kazmo_list_row.dart';
import 'package:playspot/art_core/widgets/logo/logo_widget.dart';
import 'package:playspot/art_core/widgets/navigation/kazmo_app_bar.dart';
import 'package:playspot/art_core/widgets/shimmer/base_shimmer.dart';
import 'package:playspot/features/lounge_details/presentation/lounge_details/widgets/room_card/room_constants.dart';

double _channelLinear(double c) {
  return c <= 0.03928
      ? c / 12.92
      : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
}

double _relativeLuminance(Color color) {
  final r = _channelLinear(color.r);
  final g = _channelLinear(color.g);
  final b = _channelLinear(color.b);
  return 0.2126 * r + 0.7152 * g + 0.0722 * b;
}

Color _compositeOver(Color fg, Color bg) {
  return Color.alphaBlend(fg, bg);
}

double _contrastRatio(Color fg, Color bg) {
  final effectiveFg = fg.a < 1.0 ? _compositeOver(fg, bg) : fg;
  final l1 = _relativeLuminance(effectiveFg);
  final l2 = _relativeLuminance(bg);
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('Final Pass — Dark-mode WCAG contrast audit', () {
    const dark = AppColorTokens.dark;

    test('core ink pairs on dark surfaces meet WCAG AA (>= 4.5:1)', () {
      expect(_contrastRatio(dark.ink, dark.canvas), greaterThanOrEqualTo(4.5));
      expect(_contrastRatio(dark.ink, dark.surface), greaterThanOrEqualTo(4.5));
      expect(
        _contrastRatio(dark.ink, dark.surfaceSubtle),
        greaterThanOrEqualTo(4.5),
      );
      expect(_contrastRatio(dark.ink, dark.live), greaterThanOrEqualTo(15.0));
      expect(_contrastRatio(dark.ink2, dark.canvas), greaterThanOrEqualTo(4.5));
      expect(
        _contrastRatio(dark.ink2, dark.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(dark.ink2, dark.surfaceSubtle),
        greaterThanOrEqualTo(4.5),
      );
    });

    test('semantic status & tinted alert surfaces meet WCAG AA', () {
      expect(
        _contrastRatio(dark.onAccent, dark.accent),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(dark.success, dark.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(
          dark.success,
          _compositeOver(dark.successSoft, dark.surface),
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(dark.warning, dark.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(
          dark.warning,
          _compositeOver(dark.warningSoft, dark.surface),
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(dark.danger, dark.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(
          dark.danger,
          _compositeOver(dark.dangerSoft, dark.surface),
        ),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(dark.accent, dark.surface),
        greaterThanOrEqualTo(3.0),
      );
      expect(
        _contrastRatio(
          dark.accent,
          _compositeOver(dark.accentSoft, dark.surface),
        ),
        greaterThanOrEqualTo(3.0),
      );
    });

    test('hero/live dark surfaces preserve high-contrast white ink', () {
      expect(
        _contrastRatio(Colors.white, dark.live),
        greaterThanOrEqualTo(15.0),
      );
      expect(
        _contrastRatio(Colors.white, AppColorTokens.light.live),
        greaterThanOrEqualTo(15.0),
      );
    });
  });

  group('Final Pass — Motion ceiling & reduced-motion gating', () {
    test('motion tokens and room constants stay <= 200ms', () {
      expect(AppMotionTokens.fast.inMilliseconds, lessThanOrEqualTo(200));
      expect(AppMotionTokens.standard.inMilliseconds, lessThanOrEqualTo(200));
      expect(AppMotionTokens.emphasized.inMilliseconds, lessThanOrEqualTo(200));
      expect(
        RoomConstants.animationDuration.inMilliseconds,
        lessThanOrEqualTo(200),
      );
      expect(
        RoomConstants.toggleDuration.inMilliseconds,
        lessThanOrEqualTo(200),
      );
    });

    testWidgets(
      'looping animations and shimmers freeze cleanly under disableAnimations',
      (tester) async {
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: ScreenUtilInit(
              designSize: const Size(390, 844),
              builder: (_, _) => MaterialApp(
                theme: AppTheme.darkTheme,
                home: const Scaffold(
                  body: Column(
                    children: [
                      PlaySpotLivePulse(color: Colors.green),
                      AppLoader(size: 24),
                      LogoWidget(animate: true),
                      BaseShimmer(width: 120, height: 16),
                      PlaySpotEntrance(child: SizedBox(width: 40, height: 20)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );

        // If any repeating controller kept ticking under reduced motion,
        // pumpAndSettle would time out.
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });

  group('Final Pass — RTL & touch target invariants', () {
    testWidgets(
      'KazmoAppBar and KazmoListRow keep >=48 hit targets and zero manual flips in RTL',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: Directionality(
              textDirection: TextDirection.rtl,
              child: Scaffold(
                body: Column(
                  children: [
                    KazmoAppBar(title: 'العنوان', onBack: () {}),
                    KazmoListRow(
                      icon: Icons.settings_outlined,
                      label: 'الإعدادات',
                      onTap: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.ancestor(
            of: find.byType(Icon),
            matching: find.byType(Transform),
          ),
          findsNothing,
        );
        final backSize = tester.getSize(find.byType(InkResponse).first);
        expect(backSize.width, greaterThanOrEqualTo(48));
        expect(backSize.height, greaterThanOrEqualTo(48));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
