import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/art_core/widgets/layout/phone_top_inset.dart';
import 'package:playspot/art_core/widgets/navigation/kazmo_app_bar.dart';

void main() {
  for (final (platform, size, inset, expected) in [
    (TargetPlatform.android, const Size(390, 844), 24.0, 40.0),
    (TargetPlatform.android, const Size(320, 640), 0.0, 40.0),
    (TargetPlatform.android, const Size(390, 844), 56.0, 56.0),
    (TargetPlatform.android, const Size(844, 390), 24.0, 24.0),
    (TargetPlatform.android, const Size(768, 1024), 24.0, 24.0),
    (TargetPlatform.iOS, const Size(390, 844), 24.0, 24.0),
  ]) {
    testWidgets('Safe header $platform $size inset $inset', (tester) async {
      final padding = EdgeInsets.only(top: inset, bottom: 24);
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(platform: platform),
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              padding: padding,
              viewPadding: padding,
            ),
            child: const PhoneTopInset(
              child: Scaffold(
                body: SafeArea(
                  child: SafeArea(
                    child: Column(
                      children: [KazmoAppBar(title: 'KAZMO', back: false)],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      final bar = find.byType(KazmoAppBar);
      expect(tester.getTopLeft(bar).dy, expected);
      expect(MediaQuery.paddingOf(tester.element(bar)).top, 0);
      expect(MediaQuery.viewPaddingOf(tester.element(bar)).top, 0);
      expect(tester.takeException(), isNull);
    });
  }
}
