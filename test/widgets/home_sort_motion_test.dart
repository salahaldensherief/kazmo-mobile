import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_theme.dart';
import 'package:kazmo/art_core/widgets/controls/kazmo_segmented_control.dart';

void main() {
  for (final direction in TextDirection.values) {
    testWidgets(
      'Sort follows selection, uses white surface pill in light mode and respects reduced motion $direction',
      (tester) async {
        var selected = 0;
        var reduce = false;
        Widget screen() => MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(disableAnimations: reduce),
              child: Directionality(
                textDirection: direction,
                child: SizedBox(
                  width: 288,
                  child: KazmoSegmentedControl(
                    labels: const ['Nearest', 'Top Rated'],
                    selectedIndex: selected,
                    onChanged: (value) => selected = value,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpWidget(screen());
        final indicator = find.byKey(const ValueKey('segment-indicator'));
        final indicatorBox = tester.widget<DecoratedBox>(indicator);
        expect(
          (indicatorBox.decoration as BoxDecoration).color,
          AppColorTokens.light.surface,
        );
        final second = find.byKey(const ValueKey('segment-1'));
        final start = tester.getCenter(indicator).dx;
        final end = tester.getCenter(second).dx;
        expect(tester.getSize(second).height, greaterThanOrEqualTo(48));
        await tester.tap(second);
        expect(selected, 1);
        await tester.pumpWidget(screen());
        await tester.pump(const Duration(milliseconds: 60));
        final during = tester.getCenter(indicator).dx;
        expect((during - start) / (end - start), inExclusiveRange(0, 1));
        await tester.pumpAndSettle();
        expect(tester.getCenter(indicator).dx, closeTo(end, .01));
        reduce = true;
        selected = 0;
        await tester.pumpWidget(screen());
        await tester.pump();
        expect(tester.getCenter(indicator).dx, closeTo(start, .01));
      },
    );
  }
}
