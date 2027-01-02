import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kazmo/art_core/theme/app_theme.dart';
import 'package:kazmo/art_core/widgets/layout/app_loader.dart';
import 'package:kazmo/art_core/widgets/layout/app_refresh_indicator.dart';

void main() {
  testWidgets(
    'AppRefreshIndicator tracks drag elastically, arms, refreshes, and settles cleanly',
    (tester) async {
      var refreshCalls = 0;
      final refreshCompleter = Completer<void>();

      await tester.pumpWidget(
        ScreenUtilInit(
          designSize: const Size(390, 844),
          builder: (context, _) => MaterialApp(
            theme: AppTheme.lightTheme,
            scrollBehavior: const MaterialScrollBehavior().copyWith(
              overscroll: false,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
            ),
            home: Scaffold(
              body: AppRefreshIndicator(
                onRefresh: () {
                  refreshCalls++;
                  return refreshCompleter.future;
                },
                child: ListView(
                  children: const [
                    SizedBox(height: 200, child: Center(child: Text('Item 1'))),
                  ],
                ),
              ),
            ),
          ),
        ),
      );

      // Drag downward far enough to arm the elastic indicator.
      final gesture = await tester.startGesture(const Offset(195, 160));
      await gesture.moveBy(const Offset(0, 220));
      await tester.pump();

      // Still dragging: arc painter is visible, loader starts after release.
      expect(find.byType(AppLoader), findsNothing);

      // Release to trigger refresh.
      await gesture.up();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(refreshCalls, 1);
      expect(find.byType(AppLoader), findsOneWidget);

      // Complete refresh and let indicator scale/fade out cleanly.
      refreshCompleter.complete();
      await tester.pumpAndSettle();

      expect(find.byType(AppLoader), findsNothing);
      expect(tester.takeException(), isNull);
    },
  );
}
