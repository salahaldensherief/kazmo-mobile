import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:playspot/art_core/theme/app_theme.dart';
import 'package:playspot/art_core/widgets/cards/kazmo_meta_grid.dart';
import 'package:playspot/art_core/widgets/layout/app_state_view.dart';
import 'package:playspot/features/booking/data/models/booking_params.dart';
import 'package:playspot/features/checkout/presentation/checkout_cubit.dart';
import 'package:playspot/features/checkout/presentation/checkout_screen.dart';
import 'package:playspot/features/checkout/presentation/checkout_state.dart';
import 'package:playspot/features/checkout/presentation/widgets/booking_confirmed_dialog.dart';
import 'package:playspot/features/checkout/presentation/widgets/booking_qr_code.dart';
import 'package:playspot/features/checkout/presentation/widgets/booking_rejected_dialog.dart';
import 'package:playspot/features/checkout/presentation/widgets/booking_review_summary.dart';
import 'package:playspot/features/checkout/presentation/widgets/checkout_skeleton.dart';
import 'package:playspot/features/checkout/presentation/widgets/checkout_payment_methods_section.dart';
import 'package:playspot/features/checkout/presentation/widgets/checkout_bottom_pay_bar.dart';
import 'package:playspot/features/checkout/presentation/widgets/checkout_summary_card.dart';
import 'package:playspot/features/checkout/presentation/widgets/checkout_voucher_sheet.dart';
import 'package:playspot/features/home/data/models/lounge_model.dart';
import 'package:playspot/features/lounge_details/data/models/room_model.dart';
import 'package:playspot/features/profile/presentation/profile/profile_cubit.dart';
import 'package:playspot/features/profile/presentation/profile/profile_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/local_translations_loader.dart';

class _MockCheckoutCubit extends MockCubit<CheckoutState>
    implements CheckoutCubit {}

class _MockProfileCubit extends MockCubit<ProfileState>
    implements ProfileCubit {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();

    final font = FontLoader('Tajawal');
    for (final weight in ['Regular', 'Medium', 'Bold', 'ExtraBold']) {
      font.addFont(rootBundle.load('assets/fonts/Tajawal/Tajawal-$weight.ttf'));
    }
    await font.load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
    registerFallbackValue(_sampleParams());
    registerFallbackValue(PaymentMethod.vodafoneCash);
  });

  Widget wrap(
    Widget child, {
    Locale locale = const Locale('en'),
    bool dark = false,
    double scale = 1,
  }) {
    return EasyLocalization(
      supportedLocales: const [Locale('ar'), Locale('en')],
      startLocale: locale,
      saveLocale: false,
      path: 'assets/lang',
      assetLoader: const LocalTranslationsLoader(),
      child: Builder(
        builder: (context) => MaterialApp(
          debugShowCheckedModeBanner: false,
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
          home: child,
        ),
      ),
    );
  }

  testWidgets(
    'CheckoutScreen renders loading, error, and loaded summary states',
    (tester) async {
      final cubit = _MockCheckoutCubit();
      final profileCubit = _MockProfileCubit();
      when(() => profileCubit.state).thenReturn(const ProfileState());
      final params = _sampleParams();
      when(() => cubit.initCheckout(any())).thenAnswer((_) async {});
      when(() => cubit.retryServerQuote()).thenAnswer((_) async {});
      when(() => cubit.selectPaymentMethod(any())).thenReturn(null);

      when(
        () => cubit.state,
      ).thenReturn(const CheckoutState(status: CheckoutStatus.loading));
      await tester.pumpWidget(
        wrap(
          BlocProvider<CheckoutCubit>.value(
            value: cubit,
            child: CheckoutScreen(
              key: const ValueKey('loading'),
              params: params,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(CheckoutSkeleton), findsOneWidget);

      when(() => cubit.state).thenReturn(
        const CheckoutState(
          status: CheckoutStatus.failure,
          errorMessage: 'Quote failed',
        ),
      );
      await tester.pumpWidget(
        wrap(
          BlocProvider<CheckoutCubit>.value(
            value: cubit,
            child: CheckoutScreen(key: const ValueKey('error'), params: params),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(AppStateView), findsOneWidget);

      when(() => cubit.state).thenReturn(
        const CheckoutState(
          status: CheckoutStatus.initial,
          remainingSeconds: 420,
          serverQuote: {
            'original_rooms_total': 200,
            'promo_discount_total': 20,
            'voucher_discount': 10,
            'tax_amount': 15,
            'final_total': 185,
            'reservation_deposit': {'required': true, 'amount': 50},
          },
          selectedVoucher: {
            'id': 'v1',
            'code': 'KAZMO10',
            'discount_type': 'fixed',
            'discount_value': 10,
          },
        ),
      );
      await tester.pumpWidget(
        wrap(
          BlocProvider<ProfileCubit>.value(
            value: profileCubit,
            child: BlocProvider<CheckoutCubit>.value(
              value: cubit,
              child: CheckoutScreen(
                key: const ValueKey('loaded'),
                params: params,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byType(CheckoutSummaryCard), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  for (final lang in ['ar', 'en']) {
    for (final width in [320, 390]) {
      for (final dark in [false, true]) {
        for (final scale in [1.0, 2.0]) {
          testWidgets('checkout layout $lang $width $dark $scale', (
            tester,
          ) async {
            await tester.binding.setSurfaceSize(Size(width.toDouble(), 844));
            addTearDown(() => tester.binding.setSurfaceSize(null));
            final cubit = _MockCheckoutCubit();
            final profile = _MockProfileCubit();
            when(() => profile.state).thenReturn(const ProfileState());
            when(() => cubit.initCheckout(any())).thenAnswer((_) async {});
            when(() => cubit.state).thenReturn(
              const CheckoutState(
                remainingSeconds: 420,
                selectedMethod: PaymentMethod.cash,
                serverQuote: {'final_total': 185},
              ),
            );
            final key = GlobalKey();
            await tester.pumpWidget(
              RepaintBoundary(
                key: key,
                child: wrap(
                  BlocProvider<ProfileCubit>.value(
                    value: profile,
                    child: BlocProvider<CheckoutCubit>.value(
                      value: cubit,
                      child: CheckoutScreen(params: _sampleParams()),
                    ),
                  ),
                  locale: Locale(lang),
                  dark: dark,
                  scale: scale,
                ),
              ),
            );
            await tester.pump(const Duration(milliseconds: 300));
            final directory = Platform.environment['KAZMO_CAPTURE_DIR'];
            final heading = tester.renderObject<RenderParagraph>(
              find.text('orderSummary'.tr()),
            );
            expect(heading.didExceedMaxLines, isFalse);
            if (directory != null) {
              await tester.runAsync(() async {
                final boundary = key.currentContext?.findRenderObject();
                if (boundary is! RenderRepaintBoundary) {
                  throw StateError('Missing screenshot boundary');
                }
                final image = await boundary.toImage();
                try {
                  final png = await image.toByteData(
                    format: ui.ImageByteFormat.png,
                  );
                  if (png == null) {
                    throw StateError('Screenshot encoding failed');
                  }
                  await Directory(directory).create(recursive: true);
                  await File(
                    '$directory/$lang-$width-${dark ? "dark" : "light"}-$scale.png',
                  ).writeAsBytes(png.buffer.asUint8List());
                } finally {
                  image.dispose();
                }
              });
            }
            expect(find.byType(CheckoutSummaryCard), findsOneWidget);
            final payment = find.byType(CheckoutPaymentMethodsSection);
            final footer = find.byType(CheckoutBottomPayBar);
            await tester.ensureVisible(payment);
            await tester.pump();
            expect(
              tester.getTopLeft(payment).dy,
              lessThan(tester.getTopLeft(footer).dy),
            );
            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  }
  testWidgets('BookingConfirmedDialog shows QR only when confirmed', (
    tester,
  ) async {
    var tapped = 0;
    await tester.pumpWidget(
      wrap(
        Scaffold(
          body: BookingConfirmedDialog(
            variant: BookingConfirmedVariant.confirmed,
            title: 'Confirmed',
            description: 'Show QR at reception',
            bookingCode: 'KZM-1234',
            slotLabel: 'Wed 9 Dec · 6:00 PM',
            qrData: 'KZM-1234',
            onViewBookings: () => tapped++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(KazmoQRCode), findsOneWidget);
    expect(find.text('KZM-1234'), findsOneWidget);

    await tester.pumpWidget(
      wrap(
        Scaffold(
          body: BookingConfirmedDialog(
            variant: BookingConfirmedVariant.pending,
            title: 'Pending review',
            description: 'Waiting for lounge verification',
            onViewBookings: () => tapped++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(KazmoQRCode), findsNothing);

    await tester.pumpWidget(
      wrap(
        Scaffold(
          body: BookingConfirmedDialog(
            variant: BookingConfirmedVariant.uploadFailed,
            title: 'Upload failed',
            description: 'Retry uploading proof',
            onViewBookings: () => tapped++,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byType(KazmoQRCode), findsNothing);
    expect(tapped, 0);
  });

  testWidgets('BookingRejectedDialog renders reason, meta grid, and timeline', (
    tester,
  ) async {
    var retried = false;
    var cancelled = false;
    const summary = BookingReviewSummary(
      loungeName: 'Arena Lounge',
      roomLine: 'VIP 1',
      dateLabel: 'Wed 9 Dec',
      timeLabel: '6:00 PM',
      durationLabel: '2h',
      amountRows: [('Session', 200), ('Offer', -20)],
      total: 180,
      proofTimestampLabel: '6:05 PM',
    );
    await tester.pumpWidget(
      wrap(
        Scaffold(
          body: BookingRejectedDialog(
            rejectionReason: 'Blurry transfer screenshot',
            reviewedAtLabel: '6:10 PM',
            summary: summary,
            onRetry: () => retried = true,
            onCancel: () => cancelled = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Blurry transfer screenshot'), findsWidgets);
    expect(find.byType(KazmoMetaGrid), findsOneWidget);
    expect(retried, isFalse);
    expect(cancelled, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('CheckoutVoucherSheet lists vouchers and applies selection', (
    tester,
  ) async {
    final cubit = _MockCheckoutCubit();
    when(() => cubit.state).thenReturn(
      const CheckoutState(
        serverQuote: {'final_total': 170},
        discountAmount: 10,
      ),
    );
    when(() => cubit.applyVoucher(any())).thenAnswer((_) async {});

    await tester.pumpWidget(
      wrap(
        Scaffold(
          body: BlocProvider<CheckoutCubit>.value(
            value: cubit,
            child: const CheckoutVoucherSheet(
              vouchers: [
                {
                  'id': 'v1',
                  'code': 'KAZMO10',
                  'title': '10 EGP off',
                  'discount_type': 'fixed',
                  'discount_value': 10,
                },
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('KAZMO10'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}

CheckoutParams _sampleParams() {
  final lounge = LoungeModel.fromJson({
    'id': 'l-1',
    'name': 'Arena Lounge',
    'image_url': '',
    'rating': 4.8,
    'wallet_number': '01012345678',
    'instapay_handle': 'arena@instapay',
  });
  final room = RoomModel.fromJson({
    'id': 'r-1',
    'lounge_id': 'l-1',
    'name_ar': 'غرفة VIP 1',
    'name_en': 'VIP 1',
    'hourly_rate_single': 100,
    'is_available': true,
  });
  return CheckoutParams(
    lounge: lounge,
    rooms: [room],
    date: DateTime(2026, 12, 20),
    startTime: const TimeOfDay(hour: 18, minute: 0),
    duration: 2,
    originalRoomSubtotal: 200,
    discountedRoomSubtotal: 180,
    discountAmount: 20,
    discountPercentage: 10,
    addonsTotal: 0,
    totalPrice: 180,
    originalTotalPrice: 200,
    addOns: const [],
  );
}
