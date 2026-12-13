import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_theme.dart';
import 'package:playspot/art_core/widgets/bottom_sheets/payment_receipt_picker_card.dart';
import 'package:playspot/art_core/widgets/layout/kazmo_dashed_border.dart';
import 'package:playspot/art_core/widgets/lists/kazmo_list_row.dart';
import 'package:playspot/art_core/widgets/navigation/kazmo_app_bar.dart';
import 'package:playspot/art_core/widgets/rating/rating_display_widget.dart';

/// Walks every rendered [Icon] whose [IconData.matchTextDirection] is true
/// and asserts that no ancestor [Transform] flips it horizontally a second time.
void expectNoDoubleMirroredIcons(WidgetTester tester) {
  final iconFinder = find.byType(Icon);
  for (final element in iconFinder.evaluate()) {
    final iconWidget = element.widget as Icon;
    final iconData = iconWidget.icon;
    if (iconData == null || !iconData.matchTextDirection) continue;

    element.visitAncestorElements((ancestor) {
      final widget = ancestor.widget;
      if (widget is Transform) {
        final scaleX = widget.transform.storage[0];
        expect(
          scaleX,
          greaterThanOrEqualTo(0),
          reason:
              'Icon $iconData already sets matchTextDirection=true and must '
              'not be wrapped in a horizontal-flip Transform.',
        );
      }
      return true;
    });
  }
}

Widget _wrapRtl(Widget child, {ThemeMode mode = ThemeMode.light}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    darkTheme: AppTheme.darkTheme,
    themeMode: mode,
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  group('RTL icon mirroring (no double-flip)', () {
    testWidgets('KazmoAppBar back icon mirrors via matchTextDirection only', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapRtl(KazmoAppBar(title: 'التفاصيل', onBack: () {})),
      );

      final icon = tester.widget<Icon>(find.byIcon(Icons.arrow_back_rounded));
      expect(icon.icon?.matchTextDirection, isTrue);
      expectNoDoubleMirroredIcons(tester);
    });

    testWidgets('KazmoListRow chevron mirrors via matchTextDirection only', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapRtl(
          KazmoListRow(
            label: 'الإعدادات',
            icon: Icons.settings_outlined,
            onTap: () {},
          ),
        ),
      );

      final icon = tester.widget<Icon>(find.byIcon(Icons.chevron_right));
      expect(icon.icon?.matchTextDirection, isTrue);
      expectNoDoubleMirroredIcons(tester);
    });

    testWidgets(
      'RatingDisplayWidget half-star mirrors via matchTextDirection only',
      (tester) async {
        await tester.pumpWidget(
          _wrapRtl(const RatingDisplayWidget(rating: 3.5)),
        );

        final icon = tester.widget<Icon>(find.byIcon(Icons.star_half_rounded));
        expect(icon.icon?.matchTextDirection, isTrue);
        expectNoDoubleMirroredIcons(tester);
      },
    );
  });

  group('KazmoUploadBox dashed border', () {
    testWidgets('renders 2 px dashed border with r12 radius and state colors', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrapRtl(
          KazmoUploadBox(
            receiptFile: null,
            title: 'ارفع الإيصال',
            showSourceButtons: false,
            onPickSource: (_) {},
            onClear: () {},
          ),
        ),
      );

      final dashed = tester.widget<KazmoDashedBorder>(
        find.byKey(const ValueKey('kazmo-upload-box-border')),
      );
      expect(dashed.strokeWidth, 2);
      expect(dashed.radius, AppRadiusTokens.control);
      expect(dashed.color, AppColorTokens.light.borderStrong);
      expect(
        find.descendant(
          of: find.byType(KazmoDashedBorder),
          matching: find.byType(CustomPaint),
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(
        _wrapRtl(
          KazmoUploadBox(
            receiptFile: null,
            title: 'ارفع الإيصال',
            errorText: 'الملف غير صالح',
            showSourceButtons: false,
            onPickSource: (_) {},
            onClear: () {},
          ),
        ),
      );

      final errorDashed = tester.widget<KazmoDashedBorder>(
        find.byKey(const ValueKey('kazmo-upload-box-border')),
      );
      expect(errorDashed.color, AppColorTokens.light.danger);
    });
  });
}
