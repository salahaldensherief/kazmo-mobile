import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kazmo/art_core/widgets/logo/logo_widget.dart';

void main() {
  testWidgets('KAZMO wordmark keeps KO left of KAZMO in Arabic', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: Center(child: LogoWidget())),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final mark = find.byKey(const ValueKey('kazmo-logo-mark'));
    final azmo = find.text('KAZMO');
    expect(mark, findsOneWidget);
    expect(azmo, findsOneWidget);
    expect(tester.getTopLeft(mark).dx, lessThan(tester.getTopLeft(azmo).dx));
    final wordmark = tester.widget<Text>(azmo).style;
    expect(wordmark?.fontWeight, FontWeight.w700);
    expect(wordmark?.fontSize, 23);
  });
}
