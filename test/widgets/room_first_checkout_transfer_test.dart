import 'package:bloc_test/bloc_test.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/features/booking/data/models/booking_params.dart';
import 'package:kazmo/features/checkout/presentation/checkout_cubit.dart';
import 'package:kazmo/features/checkout/presentation/checkout_state.dart';
import 'package:kazmo/features/checkout/presentation/widgets/checkout_bottom_pay_bar.dart';
import 'package:kazmo/features/checkout/presentation/widgets/vodafone_cash_bottom_sheet.dart';
import 'package:kazmo/features/home/data/models/lounge_model.dart';
import '../support/local_translations_loader.dart';

class _Checkout extends MockCubit<CheckoutState> implements CheckoutCubit {}

class _Params extends Mock implements CheckoutParams {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
  });
  for (final language in ['ar', 'en']) {
    testWidgets(
      'room-only100 quote opens20 deposit transfer instructions $language',
      (tester) async {
        tester.view.physicalSize = const Size(400, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final cubit = _Checkout(), params = _Params();
        when(() => params.roomActivityIds).thenReturn({});
        when(() => params.lounge).thenReturn(
          const LoungeModel(
            id: 'local',
            name: 'Synthetic lounge',
            imageUrl: '',
            rating: 0,
            distance: 0,
            pricePerHour: 100,
            isOpen: true,
            openingTime: '00:00',
            closingTime: '23:59',
            walletNumber: 'LOCAL-ONLY',
          ),
        );
        when(() => cubit.state).thenReturn(
          const CheckoutState(
            serverQuote: {
              'final_total': 100,
              'reservation_deposit': {'required': true, 'amount': 20},
            },
          ),
        );
        await tester.pumpWidget(
          EasyLocalization(
            supportedLocales: const [Locale('ar'), Locale('en')],
            startLocale: Locale(language),
            saveLocale: false,
            path: 'assets/lang',
            assetLoader: const LocalTranslationsLoader(),
            child: Builder(
              builder: (context) => ScreenUtilInit(
                designSize: const Size(360, 800),
                builder: (context, _) => MaterialApp(
                  locale: context.locale,
                  supportedLocales: context.supportedLocales,
                  localizationsDelegates: context.localizationDelegates,
                  home: Scaffold(
                    body: BlocProvider<CheckoutCubit>.value(
                      value: cubit,
                      child: CheckoutBottomPayBar(params: params),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('20.00'), findsOneWidget);
        await tester.tap(find.byType(AppButton));
        await tester.pumpAndSettle();
        final sheet = tester.widget<VodafoneCashBottomSheet>(
          find.byType(VodafoneCashBottomSheet),
        );
        expect(sheet.amount, 20);
      },
    );
  }

  testWidgets(
    '20 EGP lounge credit on 100 EGP booking charges 80 EGP in pay bar and transfer sheet',
    (tester) async {
      tester.view.physicalSize = const Size(400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final cubit = _Checkout(), params = _Params();
      when(() => params.roomActivityIds).thenReturn({});
      when(() => params.lounge).thenReturn(
        const LoungeModel(
          id: 'local',
          name: 'Synthetic lounge',
          imageUrl: '',
          rating: 0,
          distance: 0,
          pricePerHour: 100,
          isOpen: true,
          openingTime: '00:00',
          closingTime: '23:59',
          walletNumber: 'LOCAL-ONLY',
        ),
      );
      when(() => cubit.state).thenReturn(
        const CheckoutState(
          serverQuote: {
            'final_total': 100,
            'lounge_credit_balance': 20,
            'credit_applied': 20,
            'payable_after_credit': 80,
            'reservation_deposit': {'required': false, 'amount': 0},
          },
        ),
      );
      await tester.pumpWidget(
        EasyLocalization(
          supportedLocales: const [Locale('ar'), Locale('en')],
          startLocale: const Locale('ar'),
          saveLocale: false,
          path: 'assets/lang',
          assetLoader: const LocalTranslationsLoader(),
          child: Builder(
            builder: (context) => ScreenUtilInit(
              designSize: const Size(360, 800),
              builder: (context, _) => MaterialApp(
                locale: context.locale,
                supportedLocales: context.supportedLocales,
                localizationsDelegates: context.localizationDelegates,
                home: Scaffold(
                  body: BlocProvider<CheckoutCubit>.value(
                    value: cubit,
                    child: CheckoutBottomPayBar(params: params),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('80.00'), findsOneWidget);
      await tester.tap(find.byType(AppButton));
      await tester.pumpAndSettle();
      final sheet = tester.widget<VodafoneCashBottomSheet>(
        find.byType(VodafoneCashBottomSheet),
      );
      expect(sheet.amount, 80);
    },
  );

  test(
    'serverTransferAmount caps required deposit at payable_after_credit',
    () {
      const stateWithSmallRemaining = CheckoutState(
        serverQuote: {
          'final_total': 100,
          'lounge_credit_balance': 90,
          'credit_applied': 90,
          'payable_after_credit': 10,
          'reservation_deposit': {'required': true, 'amount': 20},
        },
      );
      expect(stateWithSmallRemaining.serverTransferAmount, 10);
      expect(stateWithSmallRemaining.remainingAtLounge, 0);

      const stateFullyCoveredByCredit = CheckoutState(
        serverQuote: {
          'final_total': 100,
          'lounge_credit_balance': 100,
          'credit_applied': 100,
          'payable_after_credit': 0,
          'reservation_deposit': {'required': true, 'amount': 20},
        },
      );
      expect(stateFullyCoveredByCredit.serverTransferAmount, 0);
      expect(stateFullyCoveredByCredit.remainingAtLounge, 0);
    },
  );
}
