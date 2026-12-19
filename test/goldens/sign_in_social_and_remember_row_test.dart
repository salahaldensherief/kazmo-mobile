import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../support/optical_fixture.dart';

void main() {
  setupOpticalFonts();
  // FreeType and DirectWrite rasterize bundled Tajawal differently.
  final suffix = Platform.isLinux ? '_linux' : '';
  for (final lang in ['en', 'ar']) {
    testWidgets('Sign in controls at 360 light $lang', (tester) async {
      await pumpAuthSurface(tester, lang, rowsOnly: true);
      final rows = find.byKey(const Key('sign-in-rows'));
      expect(tester.getSize(rows).width, 360);
      await expectLater(
        rows,
        matchesGoldenFile('sign_in_rows_$lang$suffix.png'),
      );
    });
  }
}
