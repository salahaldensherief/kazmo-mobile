import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playspot/features/active_session/domain/entities/active_session.dart';
import 'package:playspot/features/active_session/domain/entities/canteen_combo.dart';
import 'package:playspot/features/active_session/domain/entities/order_item.dart';
import 'package:playspot/features/active_session/domain/entities/out_of_stock_item.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/theme/app_theme.dart';
import 'package:playspot/art_core/widgets/controls/kazmo_stepper.dart';
import 'package:playspot/features/active_session/presentation/active_session_state.dart';
import 'package:playspot/features/active_session/presentation/widgets/menu_bottom_sheet.dart';
import 'package:playspot/features/lounge_details/data/models/extra_model.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/local_translations_loader.dart';
import '../support/mock_visual_session_cubit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });

  for (final width in [320.0, 390.0]) {
    for (final language in ['ar', 'en']) {
      for (final dark in [false, true]) {
        for (final scale in [1.0, 2.0]) {
          testWidgets(
            'opening canteen refreshes stock and disables unavailable items $width $language dark=$dark scale=$scale',
            (tester) async {
              tester.view.physicalSize = Size(width, 844);
              tester.view.devicePixelRatio = 1;
              addTearDown(tester.view.resetPhysicalSize);
              addTearDown(tester.view.resetDevicePixelRatio);
              final cubit = MockVisualSessionCubit();
              final now = DateTime.now();
              final state = ActiveSessionState(
                status: ActiveSessionStatus.loaded,
                session: ActiveSession(
                  bookingId: 'booking',
                  loungeId: 'lounge',
                  loungeName: 'Lounge',
                  roomName: 'Room',
                  deviceName: 'Device',
                  startTime: now,
                  endTime: now.add(const Duration(hours: 1)),
                  basePrice: 100,
                  status: 'in_progress',
                ),
                menuStatus: ActionStatus.success,
                menu: const [
                  ExtraModel(
                    id: 'extra',
                    name: 'Extra',
                    price: 20,
                    category: 'food',
                    isAvailable: false,
                  ),
                ],
                combos: const [
                  CanteenCombo(
                    id: 'combo',
                    nameAr: 'Combo',
                    price: 30,
                    isAvailable: false,
                  ),
                ],
              );
              var currentState = state;
              final states = StreamController<ActiveSessionState>.broadcast();
              addTearDown(states.close);
              when(() => cubit.state).thenAnswer((_) => currentState);
              when(() => cubit.stream).thenAnswer((_) => states.stream);
              when(
                () => cubit.loadMenu('lounge', forceRefresh: true),
              ).thenAnswer((_) async {});
              when(() => cubit.placeOrder(any())).thenAnswer((_) async {});

              await tester.pumpWidget(
                EasyLocalization(
                  supportedLocales: const [Locale('ar'), Locale('en')],
                  startLocale: Locale(language),
                  saveLocale: false,
                  path: 'assets/lang',
                  assetLoader: const LocalTranslationsLoader(),
                  child: Builder(
                    builder: (context) => ScreenUtilInit(
                      designSize: const Size(390, 844),
                      builder: (_, _) => MaterialApp(
                        theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
                        builder: (context, child) => MediaQuery(
                          data: MediaQuery.of(
                            context,
                          ).copyWith(textScaler: TextScaler.linear(scale)),
                          child: child ?? const SizedBox.shrink(),
                        ),
                        locale: context.locale,
                        supportedLocales: context.supportedLocales,
                        localizationsDelegates: context.localizationDelegates,
                        home: Scaffold(body: MenuBottomSheet(cubit: cubit)),
                      ),
                    ),
                  ),
                ),
              );
              await tester.pumpAndSettle();

              verify(
                () => cubit.loadMenu('lounge', forceRefresh: true),
              ).called(1);
              final extraStepper = tester.widget<KazmoStepper>(
                find.byKey(const ValueKey('canteen-extra-extra')),
              );
              final comboStepper = tester.widget<KazmoStepper>(
                find.byKey(const ValueKey('canteen-combo-combo')),
              );
              expect(extraStepper.onChanged, isNull);
              expect(comboStepper.onChanged, isNull);

              currentState = state.copyWith(
                menu: const [
                  ExtraModel(
                    id: 'extra',
                    name: 'Extra',
                    price: 20,
                    category: 'food',
                  ),
                ],
              );
              states.add(currentState);
              await tester.pumpAndSettle();
              final availableStepper = tester.widget<KazmoStepper>(
                find.byKey(const ValueKey('canteen-extra-extra')),
              );
              expect(availableStepper.onChanged, isNotNull);
              final row = find.byKey(const ValueKey('canteen-extra-extra'));
              final plus = find.descendant(
                of: row,
                matching: find.byIcon(Icons.add_rounded),
              );
              final minus = find.descendant(
                of: row,
                matching: find.byIcon(Icons.remove_rounded),
              );
              await tester.ensureVisible(plus);
              await tester.pumpAndSettle();
              expect(
                tester.getCenter(plus).dx,
                language == 'ar'
                    ? lessThan(tester.getCenter(minus).dx)
                    : greaterThan(tester.getCenter(minus).dx),
              );
              await tester.tap(plus);
              await tester.pump();
              expect(
                tester
                    .widget<AppButton>(
                      find.byKey(const ValueKey('canteen-order-button')),
                    )
                    .behavior
                    .isEnabled,
                isTrue,
              );

              currentState = state;
              states.add(currentState);
              await tester.pumpAndSettle();
              expect(
                tester
                    .widget<AppButton>(
                      find.byKey(const ValueKey('canteen-order-button')),
                    )
                    .behavior
                    .isEnabled,
                isFalse,
              );

              // A server stock rejection overrides a still-available menu preview.
              currentState = state.copyWith(
                menu: const [
                  ExtraModel(
                    id: 'extra',
                    name: 'Extra',
                    price: 20,
                    category: 'food',
                  ),
                  ExtraModel(
                    id: 'other',
                    name: 'Other',
                    price: 10,
                    category: 'food',
                  ),
                ],
                combos: const [
                  CanteenCombo(
                    id: 'combo',
                    nameAr: 'Combo',
                    price: 30,
                    items: [
                      CanteenComboComponent(
                        extraId: 'extra',
                        nameAr: 'Extra',
                        quantity: 1,
                      ),
                    ],
                  ),
                ],
              );
              states.add(currentState);
              await tester.pumpAndSettle();
              Future<KazmoStepper> stepper(String key) async {
                final item = find.byKey(ValueKey(key));
                final list = find
                    .descendant(
                      of: find.byWidgetPredicate(
                        (w) =>
                            w is ListView && w.scrollDirection == Axis.vertical,
                      ),
                      matching: find.byType(Scrollable),
                    )
                    .first;
                final pos = tester.state<ScrollableState>(list).position;
                pos.jumpTo(0);
                await tester.pumpAndSettle();
                for (
                  var i = 0;
                  i < 15 && item.evaluate().isEmpty && pos.extentAfter > 0;
                  i++
                ) {
                  pos.jumpTo(
                    (pos.pixels + 100).clamp(0.0, pos.maxScrollExtent),
                  );
                  await tester.pumpAndSettle();
                }
                expect(item, findsOneWidget);
                return tester.widget<KazmoStepper>(item);
              }

              final extraStepperAvail = (await stepper('canteen-extra-extra'));
              final otherStepperAvail = (await stepper('canteen-extra-other'));
              final comboStepperAvail = (await stepper('canteen-combo-combo'));
              extraStepperAvail.onChanged!(2);
              otherStepperAvail.onChanged!(1);
              comboStepperAvail.onChanged!(1);
              await tester.pump();

              currentState = currentState.copyWith(
                unavailableItems: const [
                  OutOfStockItem(
                    id: 'extra',
                    name: 'Extra',
                    available: 1,
                    requested: 3,
                  ),
                ],
              );
              states.add(currentState);
              await tester.pumpAndSettle();
              expect((await stepper('canteen-extra-extra')).value, 1);
              expect((await stepper('canteen-extra-other')).value, 1);
              expect((await stepper('canteen-combo-combo')).value, 0);

              currentState = currentState.copyWith(
                unavailableItems: const [
                  OutOfStockItem(
                    id: 'extra',
                    name: 'Extra',
                    available: 0,
                    requested: 3,
                  ),
                ],
              );
              states.add(currentState);
              await tester.pumpAndSettle();
              expect((await stepper('canteen-extra-extra')).value, 0);
              expect((await stepper('canteen-extra-other')).value, 1);
              final orderButton = tester.widget<AppButton>(
                find.byKey(const ValueKey('canteen-order-button')),
              );
              expect(orderButton.behavior.isEnabled, isTrue);
              await tester.tap(
                find.byKey(const ValueKey('canteen-order-button')),
              );
              await tester.pump();
              final orders = verify(
                () => cubit.placeOrder(captureAny()),
              ).captured;
              final items = orders.single as List<OrderItem>;
              expect(items.map((item) => item.id).toList(), ['other']);
            },
          );
        }
      }
    }
  }
}
