import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_theme.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/bottom_sheets/payment_receipt_picker_card.dart';
import 'package:playspot/art_core/widgets/controls/kazmo_segmented_control.dart';
import 'package:playspot/art_core/widgets/controls/kazmo_stepper.dart';
import 'package:playspot/art_core/widgets/controls/kazmo_tabs.dart';
import 'package:playspot/art_core/widgets/controls/kazmo_toggle.dart';
import 'package:playspot/art_core/widgets/feedback/kazmo_alert.dart';
import 'package:playspot/art_core/widgets/feedback/kazmo_countdown_banner.dart';
import 'package:playspot/art_core/widgets/feedback/kazmo_progress_bar.dart';
import 'package:playspot/art_core/widgets/layout/app_bottom_sheet.dart';
import 'package:playspot/art_core/widgets/layout/app_dialog.dart';
import 'package:playspot/art_core/widgets/layout/app_state_view.dart';
import 'package:playspot/art_core/widgets/layout/sticky_bottom_bar.dart';
import 'package:playspot/art_core/widgets/lists/kazmo_list_row.dart';
import 'package:playspot/art_core/widgets/lists/kazmo_summary_row.dart';
import 'package:playspot/art_core/widgets/lists/kazmo_timeline.dart';
import 'package:playspot/art_core/widgets/navigation/kazmo_app_bar.dart';
import 'package:playspot/art_core/widgets/navigation/kazmo_bottom_navigation.dart';
import 'package:playspot/art_core/widgets/navigation/kazmo_hero_overlay_button.dart';
import 'package:playspot/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:playspot/art_core/widgets/text_field/home_search_bar.dart';

Widget _app(
  Widget child, {
  bool dark = false,
  TextDirection direction = TextDirection.ltr,
}) {
  return MaterialApp(
    theme: dark ? AppTheme.buildDark() : AppTheme.buildLight(),
    home: Directionality(
      textDirection: direction,
      child: Scaffold(body: child),
    ),
  );
}

void _mobileViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(360, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final high = math.max(la, lb);
  final low = math.min(la, lb);
  return (high + 0.05) / (low + 0.05);
}

void main() {
  testWidgets('Block 1B components render in light/dark and AR/EN', (
    tester,
  ) async {
    _mobileViewport(tester);
    for (final dark in [false, true]) {
      for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
        await tester.pumpWidget(
          _app(
            SingleChildScrollView(
              child: Column(
                children: [
                  const KazmoAppBar(title: 'KAZMO', back: false),
                  const KazmoHeroOverlayButton(
                    icon: Icons.favorite_border,
                    semanticLabel: 'Favorite',
                  ),
                  KazmoBottomNavigation(
                    items: const [
                      (Icons.home_rounded, 'Home'),
                      (Icons.calendar_month_rounded, 'Bookings'),
                      (Icons.person_rounded, 'Profile'),
                    ],
                    selectedIndex: 0,
                    onChanged: (_) {},
                  ),
                  KazmoSegmentedControl(
                    labels: const ['All', 'Open'],
                    selectedIndex: 0,
                    onChanged: (_) {},
                  ),
                  KazmoTabs(
                    labels: const ['Upcoming', 'Past'],
                    selectedIndex: 0,
                    counts: const {0: 2},
                    onChanged: (_) {},
                  ),
                  KazmoToggle(
                    kind: KazmoToggleKind.checkbox,
                    value: true,
                    label: 'Remember me',
                    onChanged: (_) {},
                  ),
                  KazmoToggle(
                    kind: KazmoToggleKind.radio,
                    value: true,
                    onChanged: (_) {},
                  ),
                  KazmoToggle(
                    kind: KazmoToggleKind.switchToggle,
                    value: true,
                    onChanged: (_) {},
                  ),
                  KazmoStepper(value: 2, max: 4, onChanged: (_) {}),
                  KazmoListRow(
                    icon: Icons.star_rounded,
                    label: 'Loyalty',
                    subtitle: 'Silver tier',
                    onTap: () {},
                  ),
                  const KazmoSummaryRow(label: 'Subtotal', value: '120.00'),
                  const KazmoSummaryRow(
                    label: 'Total',
                    value: '120.00',
                    variant: KazmoSummaryRowVariant.total,
                  ),
                  const KazmoTimeline(
                    steps: [
                      ('Submitted', 'Today', KazmoTimelineState.done),
                      ('Review', 'Pending', KazmoTimelineState.current),
                      ('Confirmed', 'Locked', KazmoTimelineState.locked),
                    ],
                  ),
                  const KazmoAlert(
                    tone: KazmoAlertTone.warning,
                    icon: Icons.warning_amber_rounded,
                    title: 'Heads up',
                    body: 'Check the slot before paying.',
                  ),
                  const KazmoCountdownBanner(
                    label: 'HOLD EXPIRES',
                    timerText: '09:59',
                    note: 'Complete payment',
                  ),
                  const KazmoProgressBar(value: 0.7),
                  HomeSearchBar(
                    hint: 'Search',
                    onChanged: (_) {},
                    onFilterTap: () {},
                  ),
                  const KazmoEmptyState(title: 'No lounges'),
                  const SizedBox(height: 16),
                  KazmoUploadBox(
                    receiptFile: null,
                    onPickSource: (source) {},
                    onClear: () {},
                    title: 'Upload proof',
                  ),
                ],
              ),
            ),
            dark: dark,
            direction: direction,
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('app bar hides back affordance at roots', (tester) async {
    await tester.pumpWidget(
      _app(const KazmoAppBar(title: 'Home', back: false)),
    );
    expect(find.byIcon(Icons.arrow_back_rounded), findsNothing);
    expect(
      tester.getSize(find.byType(KazmoAppBar)).height,
      greaterThanOrEqualTo(56),
    );

    await tester.pumpWidget(_app(KazmoAppBar(title: 'Details', onBack: () {})));
    expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
  });

  testWidgets('bottom nav uses live in light and accent in dark', (
    tester,
  ) async {
    final items = [(Icons.home_rounded, 'Home')];
    await tester.pumpWidget(
      _app(
        KazmoBottomNavigation(
          items: items,
          selectedIndex: 0,
          onChanged: (_) {},
        ),
      ),
    );
    var box = tester.widget<AnimatedContainer>(
      find.byKey(const ValueKey('bottom-nav-0')),
    );
    expect((box.decoration! as BoxDecoration).color, AppColorTokens.light.live);

    await tester.pumpWidget(
      _app(
        KazmoBottomNavigation(
          items: items,
          selectedIndex: 0,
          onChanged: (_) {},
        ),
        dark: true,
      ),
    );
    await tester.pumpAndSettle();
    box = tester.widget<AnimatedContainer>(
      find.byKey(const ValueKey('bottom-nav-0')),
    );
    expect(
      (box.decoration! as BoxDecoration).color,
      AppColorTokens.dark.accent,
    );
  });

  testWidgets('compact controls expose at least 48 px targets', (tester) async {
    await tester.pumpWidget(
      _app(
        Column(
          children: [
            KazmoSegmentedControl(
              labels: const ['One', 'Two'],
              selectedIndex: 0,
              onChanged: (_) {},
            ),
            KazmoTabs(
              labels: const ['One', 'Two'],
              selectedIndex: 0,
              onChanged: (_) {},
            ),
            KazmoToggle(
              kind: KazmoToggleKind.switchToggle,
              value: false,
              onChanged: (_) {},
            ),
            KazmoStepper(value: 1, onChanged: (_) {}),
            const KazmoHeroOverlayButton(
              icon: Icons.share_rounded,
              semanticLabel: 'Share',
            ),
          ],
        ),
      ),
    );
    expect(
      tester.getSize(find.byType(KazmoSegmentedControl)).height,
      greaterThanOrEqualTo(48),
    );
    expect(
      tester.getSize(find.byType(KazmoTabs)).height,
      greaterThanOrEqualTo(48),
    );
    expect(
      tester.getSize(find.byType(KazmoToggle)).height,
      greaterThanOrEqualTo(48),
    );
    expect(
      tester.getSize(find.byType(KazmoStepper)).height,
      greaterThanOrEqualTo(48),
    );
    expect(tester.getSize(find.byType(KazmoHeroOverlayButton)).height, 48);
    expect(
      tester
          .widget<AnimatedContainer>(find.byKey(const ValueKey('kazmo-switch')))
          .duration,
      Duration.zero,
    );
  });

  testWidgets('dialog is capped at 320 and sheet at 90 percent', (
    tester,
  ) async {
    _mobileViewport(tester);
    await tester.pumpWidget(
      _app(
        const AppDialog(
          type: AppDialogType.confirm,
          title: 'Discard?',
          description: 'This cannot be undone.',
          confirmText: 'Discard',
        ),
      ),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('kazmo-dialog'))).width,
      320,
    );

    await tester.pumpWidget(
      _app(
        Scaffold(
          body: Builder(
            builder: (context) => AppButton(
              content: const ButtonContent(label: 'Open'),
              behavior: ButtonBehavior.tap(
                onTap: () => AppBottomSheet.show<void>(
                  context: context,
                  child: const KazmoSheet(
                    title: 'Payment',
                    child: SizedBox(height: 700),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(AppButton));
    await tester.pumpAndSettle();
    expect(
      tester.getSize(find.byType(KazmoSheet)).height,
      lessThanOrEqualTo(720),
    );
  });

  testWidgets('toast success passes dark contrast', (tester) async {
    await tester.pumpWidget(
      _app(
        GameHudToast(
          message: 'Saved',
          type: ToastType.success,
          duration: const Duration(seconds: 30),
          onDismiss: () {},
        ),
        dark: true,
      ),
    );
    final box = tester.widget<Container>(
      find.byKey(const ValueKey('kazmo-toast')),
    );
    final background = (box.decoration! as BoxDecoration).color!;
    expect(
      _contrast(AppColorTokens.dark.success, background),
      greaterThanOrEqualTo(4.5),
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('footer and list rows respect geometry', (tester) async {
    await tester.pumpWidget(
      _app(
        Stack(
          children: [
            const Positioned.fill(child: SizedBox()),
            KazmoFooterBar(
              stacked: true,
              summary: const KazmoSummaryRow(
                label: 'Total',
                value: '120.00',
                variant: KazmoSummaryRowVariant.total,
              ),
              primaryAction: AppButton(
                block: true,
                content: const ButtonContent(label: 'Continue'),
                behavior: ButtonBehavior.tap(onTap: () {}),
              ),
            ),
          ],
        ),
      ),
    );
    expect(find.byType(KazmoFooterBar), findsOneWidget);
    await tester.pumpWidget(
      _app(const KazmoListRow(label: 'One', onTap: null)),
    );
    expect(
      tester.getSize(find.byType(KazmoListRow)).height,
      greaterThanOrEqualTo(56),
    );
  });
}
