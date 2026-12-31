import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_radius_tokens.dart';
import 'package:kazmo/art_core/theme/app_theme.dart';
import 'package:kazmo/art_core/theme/app_typography_tokens.dart';
import 'package:kazmo/art_core/theme/play_spot_theme.dart';
import 'package:kazmo/art_core/widgets/avatar/kazmo_avatar.dart';
import 'package:kazmo/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:kazmo/art_core/widgets/chips/play_spot_filter_pill.dart';
import 'package:kazmo/art_core/widgets/logo/logo_widget.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/art_core/widgets/text/price_widget.dart';
import 'package:kazmo/art_core/widgets/text_field/app_text_field.dart';

Widget _app(
  Widget child, {
  Brightness brightness = Brightness.light,
  TextDirection direction = TextDirection.ltr,
}) {
  return MaterialApp(
    theme: brightness == Brightness.dark
        ? AppTheme.buildDark()
        : AppTheme.buildLight(),
    home: Directionality(
      textDirection: direction,
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

BoxDecoration _decoration(WidgetTester tester, Key key) {
  final widget = tester.widget<Widget>(find.byKey(key));
  final dynamic dynamicWidget = widget;
  return dynamicWidget.decoration! as BoxDecoration;
}

void main() {
  test('theme cutover registers zero-shadow target tokens', () {
    final light = AppTheme.lightTheme;
    final dark = AppTheme.darkTheme;
    expect(light.cardTheme.elevation, 0);
    expect(dark.cardTheme.elevation, 0);
    expect(light.scaffoldBackgroundColor, AppColorTokens.light.canvas);
    expect(dark.scaffoldBackgroundColor, AppColorTokens.dark.canvas);
    expect(PlaySpotColors.light.cardShadow, isEmpty);
    expect(PlaySpotColors.dark.cardShadow, isEmpty);
    expect(PlaySpotColors.light.accentButtonShadow, isEmpty);
    expect(PlaySpotColors.dark.accentButtonShadow, isEmpty);
    expect(light.cardTheme.shape, isA<RoundedRectangleBorder>());
    expect(
      (light.cardTheme.shape! as RoundedRectangleBorder).borderRadius,
      AppRadiusTokens.cardBorderRadius,
    );
  });

  testWidgets('button variants, heights, loading and disabled states', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(
        AppButton(
          variant: AppButtonVariant.primary,
          content: const ButtonContent(label: 'Book'),
          behavior: ButtonBehavior.tap(onTap: () => taps++),
        ),
      ),
    );
    expect(tester.getSize(find.byType(AppButton)).height, 48);
    expect(
      tester.getSize(find.byKey(const ValueKey('kazmo-button-visual'))).height,
      48,
    );
    await tester.tap(find.byType(AppButton));
    expect(taps, 1);

    await tester.pumpWidget(
      _app(
        AppButton(
          variant: AppButtonVariant.secondary,
          size: AppButtonSize.compact,
          content: const ButtonContent(label: 'Compact'),
          behavior: ButtonBehavior.tap(onTap: () {}),
        ),
      ),
    );
    expect(tester.getSize(find.byType(AppButton)).height, 48);
    expect(
      tester.getSize(find.byKey(const ValueKey('kazmo-button-visual'))).height,
      40,
    );

    var loadingTaps = 0;
    await tester.pumpWidget(
      _app(
        AppButton(
          variant: AppButtonVariant.primary,
          content: const ButtonContent(label: 'Loading'),
          loading: true,
          behavior: ButtonBehavior.tap(onTap: () => loadingTaps++),
        ),
      ),
    );
    await tester.tap(find.byType(AppButton));
    expect(loadingTaps, 0);
    expect(find.byKey(const ValueKey('loading')), findsOneWidget);

    await tester.pumpWidget(
      _app(
        AppButton(
          variant: AppButtonVariant.primary,
          content: const ButtonContent(label: 'Disabled'),
          behavior: const TapBehavior(isEnabled: false),
        ),
      ),
    );
    final disabled = _decoration(tester, const ValueKey('kazmo-button-visual'));
    expect(disabled.color, AppColorTokens.light.surfaceSubtle);
    expect(disabled.boxShadow, isEmpty);
  });

  testWidgets('field geometry, label, multiline and error colours', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const SizedBox(
          width: 320,
          child: AppTextField(label: 'Name', hint: 'Enter a name'),
        ),
      ),
    );
    expect(tester.getSize(find.byType(TextFormField)).height, 56);
    expect(find.text('Name'), findsOneWidget);

    await tester.pumpWidget(
      _app(
        const SizedBox(
          width: 320,
          child: AppTextField(label: 'Notes', maxLines: 3),
        ),
      ),
    );
    expect(
      tester.getSize(find.byType(TextFormField)).height,
      greaterThanOrEqualTo(88),
    );

    await tester.pumpWidget(
      _app(
        const SizedBox(
          width: 320,
          child: AppTextField(label: 'Phone', errorText: 'Required'),
        ),
      ),
    );
    expect(find.text('Required'), findsOneWidget);
    final decorator = tester.widget<InputDecorator>(
      find.descendant(
        of: find.byType(TextFormField),
        matching: find.byType(InputDecorator),
      ),
    );
    expect(decorator.decoration.fillColor, AppColorTokens.light.dangerSoft);
    expect(
      decorator.decoration.enabledBorder?.borderSide.color,
      AppColorTokens.light.danger,
    );
  });

  testWidgets('swapping caller FocusNodes does not dispose them', (
    tester,
  ) async {
    final first = FocusNode();
    final second = FocusNode();
    addTearDown(first.dispose);
    addTearDown(second.dispose);

    await tester.pumpWidget(
      _app(const SizedBox(width: 320, child: AppTextField(label: 'Focus'))),
    );
    await tester.pumpWidget(
      _app(
        SizedBox(
          width: 320,
          child: AppTextField(label: 'Focus', focusNode: first),
        ),
      ),
    );
    await tester.pumpWidget(
      _app(
        SizedBox(
          width: 320,
          child: AppTextField(label: 'Focus', focusNode: second),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(() => first.addListener(() {}), returnsNormally);
    expect(() => second.addListener(() {}), returnsNormally);
  });

  testWidgets('card is flat, bordered and 16 radius', (tester) async {
    await tester.pumpWidget(
      _app(
        const SizedBox(
          width: 300,
          child: PlaySpotSurfaceCard(child: Text('Card')),
        ),
      ),
    );
    final decoration = _decoration(
      tester,
      const ValueKey('kazmo-card-surface'),
    );
    expect(decoration.borderRadius, AppRadiusTokens.cardBorderRadius);
    expect(decoration.boxShadow, isEmpty);
    expect((decoration.border! as Border).top.width, 1);
    expect(
      (decoration.border! as Border).top.color,
      AppColorTokens.light.border,
    );
  });

  testWidgets('money displays LTR tabular amounts, discounts and unknown', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(const PriceWidget(amountText: '192.00', showCurrency: false)),
    );
    final direction = tester.widget<Directionality>(
      find
          .ancestor(
            of: find.text('192.00'),
            matching: find.byType(Directionality),
          )
          .first,
    );
    expect(direction.textDirection, TextDirection.ltr);
    final amountText = tester.widget<Text>(find.text('192.00'));
    expect(
      amountText.style?.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );

    await tester.pumpWidget(
      _app(
        const PriceWidget(
          amountText: '192.00',
          originalAmountText: '240.00',
          variant: KazmoMoneyVariant.discountPair,
          showCurrency: false,
        ),
      ),
    );
    expect(find.text('192.00'), findsOneWidget);
    final originalText = tester.widget<Text>(find.text('240.00'));
    expect(originalText.style?.decoration, TextDecoration.lineThrough);
    expect(
      originalText.style?.fontFeatures,
      contains(const FontFeature.tabularFigures()),
    );

    await tester.pumpWidget(
      _app(
        const PriceWidget(
          variant: KazmoMoneyVariant.unknown,
          unknownNote: 'Not supplied',
          showCurrency: false,
        ),
      ),
    );
    expect(find.text('\u2014'), findsOneWidget);
    expect(find.text('Not supplied'), findsOneWidget);
  });

  testWidgets('status pill covers all seven tones at 24 min height', (
    tester,
  ) async {
    for (final tone in PlaySpotStatusTone.values) {
      await tester.pumpWidget(
        _app(PlaySpotStatusPill(label: tone.name, tone: tone)),
      );
      expect(
        tester.getSize(find.byKey(const ValueKey('kazmo-status-pill'))).height,
        greaterThanOrEqualTo(24),
      );
    }
    await tester.pumpWidget(
      _app(
        const PlaySpotStatusPill(
          label: 'Live',
          tone: PlaySpotStatusTone.live,
          showDot: true,
        ),
      ),
    );
    expect(
      tester.getSize(find.byKey(const ValueKey('kazmo-status-pill'))).height,
      24,
    );
  });

  testWidgets('chip visual 36, hit target 48, selected and disabled', (
    tester,
  ) async {
    var taps = 0;
    await tester.pumpWidget(
      _app(PlaySpotFilterPill(label: 'All', onTap: () => taps++)),
    );
    expect(tester.getSize(find.byType(PlaySpotFilterPill)).height, 48);
    expect(
      tester.getSize(find.byKey(const ValueKey('kazmo-chip-visual'))).height,
      36,
    );
    await tester.tap(find.byType(PlaySpotFilterPill));
    expect(taps, 1);

    await tester.pumpWidget(
      _app(
        PlaySpotFilterPill(
          label: 'Selected',
          variant: PlaySpotFilterPillVariant.selected,
          onTap: () {},
        ),
      ),
    );
    expect(
      _decoration(tester, const ValueKey('kazmo-chip-visual')).color,
      AppColorTokens.light.accent,
    );

    await tester.pumpWidget(
      _app(
        PlaySpotFilterPill(
          label: 'Disabled',
          variant: PlaySpotFilterPillVariant.disabled,
          onTap: () => taps++,
        ),
      ),
    );
    await tester.tap(find.byType(PlaySpotFilterPill));
    expect(taps, 1);
  });

  testWidgets('brand keeps KO left of KAZMO under RTL', (tester) async {
    await tester.pumpWidget(
      _app(const LogoWidget(), direction: TextDirection.rtl),
    );
    final k = find.byKey(const ValueKey('kazmo-logo-mark'));
    final azmo = find.text('KAZMO');
    expect(k, findsOneWidget);
    expect(azmo, findsOneWidget);
    expect(tester.getTopLeft(k).dx, lessThan(tester.getTopLeft(azmo).dx));
    expect(tester.widget<Text>(azmo).style?.fontFamily, 'Orbitron');
  });

  testWidgets('avatar supports all five sizes and photo fallback', (
    tester,
  ) async {
    for (final size in const [32.0, 36.0, 44.0, 58.0, 62.0]) {
      await tester.pumpWidget(
        _app(
          KazmoAvatar(size: size, initials: 'AB', tone: KazmoAvatarTone.soft),
        ),
      );
      expect(tester.getSize(find.byType(KazmoAvatar)).width, size);
      expect(find.text('AB'), findsOneWidget);
    }
    await tester.pumpWidget(
      _app(
        KazmoAvatar(
          size: 44,
          initials: 'AB',
          tone: KazmoAvatarTone.photo,
          imageProvider: MemoryImage(Uint8List.fromList(const [0])),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('AB'), findsOneWidget);
  });

  testWidgets('AppText uses Tajawal and Arabic +2 line height', (tester) async {
    await tester.pumpWidget(
      _app(const AppText.body(text: 'English'), direction: TextDirection.ltr),
    );
    final latin = tester.widget<Text>(find.text('English')).style!;
    expect(latin.fontFamily, 'Tajawal');
    expect(
      latin.height,
      closeTo(
        AppTypographyTokens.lineHeightMultiplier(
          AppTypographyTokens.bodySize,
          AppTypographyTokens.bodyLineHeight,
          isArabic: false,
        ),
        0.0001,
      ),
    );

    await tester.pumpWidget(
      _app(
        const AppText.body(
          text:
              'ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â¹ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â±ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â¨ÃƒÆ’Ã¢â€žÂ¢Ãƒâ€¦Ã‚Â ',
        ),
        direction: TextDirection.rtl,
      ),
    );
    final arabic = tester
        .widget<Text>(
          find.text(
            'ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â¹ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â±ÃƒÆ’Ã‹Å“Ãƒâ€šÃ‚Â¨ÃƒÆ’Ã¢â€žÂ¢Ãƒâ€¦Ã‚Â ',
          ),
        )
        .style!;
    expect(arabic.fontFamily, 'Tajawal');
    expect(arabic.fontSize, latin.fontSize);
    expect(arabic.fontWeight, latin.fontWeight);
    expect(
      arabic.height,
      closeTo(
        AppTypographyTokens.lineHeightMultiplier(
          AppTypographyTokens.bodySize,
          AppTypographyTokens.bodyLineHeight,
          isArabic: true,
        ),
        0.0001,
      ),
    );
    expect(arabic.letterSpacing, 0.0);
  });
}
