import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/art_core/widgets/logo/logo_widget.dart';

void main() {
  testWidgets('KAZMO wordmark keeps K left of AZMO in Arabic', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: Center(child: LogoWidget())),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final k = find.text('K');
    final azmo = find.text('AZMO');
    expect(k, findsOneWidget);
    expect(azmo, findsOneWidget);
    expect(tester.getTopLeft(k).dx, lessThan(tester.getTopLeft(azmo).dx));
    final wordmark = tester.widget<Text>(azmo).style;
    expect(wordmark?.fontFamily, 'Orbitron');
    expect(wordmark?.fontWeight, FontWeight.w700);
    expect(wordmark?.fontSize, 30);
  });
}
