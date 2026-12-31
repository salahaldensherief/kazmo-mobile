import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_inline_extras_carousel.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/room_details_dialog.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/room_extras_tray.dart';
import 'package:kazmo/art_core/widgets/controls/kazmo_segmented_control.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:kazmo/features/lounge_details/data/models/review_model.dart';
import 'dart:ui' as ui;

import 'package:bloc_test/bloc_test.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:kazmo/art_core/presentation/locale_cubit.dart';
import 'package:kazmo/art_core/theme/app_theme.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/helper/screens_size_handler.dart';
import 'package:kazmo/features/home/data/models/lounge_model.dart';
import 'package:kazmo/features/lounge_details/data/models/room_model.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/lounge_details_cubit.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/lounge_details_screen.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/lounge_details_state.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/widgets/lounge_details_content.dart';
import 'package:kazmo/features/lounge_details/domain/entities/lounge_operating_status.dart';
import 'package:kazmo/art_core/widgets/feedback/kazmo_alert.dart';
import 'package:kazmo/art_core/widgets/navigation/kazmo_hero_overlay_button.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/widgets/lounge_technical_issue_banner.dart';

import '../support/local_translations_loader.dart';

import '../support/mock_locale_cubit.dart';
import '../support/mock_lounge_details_cubit.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final room = RoomModel.fromJson({
    'id': 'r',
    'lounge_id': 'l',
    'name_ar': 'غرفة PlayStation 5',
    'name_en': 'PlayStation 5 room',
    'activity_names': ['PS5'],
    'space_type_slug': 'standard_room',
    'max_capacity': 4,
    'hourly_rate_single': 100,
    'hourly_rate_multi': 150,
    'controllers_count': 2,
    'screen_size': '50"',
    'features_ar': ['تكييف', 'عزل صوتي'],
    'features_en': ['Air conditioning', 'Sound insulation'],
  });
  final busy = RoomModel.fromJson({
    'id': 'busy',
    'lounge_id': 'l',
    'name_ar': 'غرفة VR',
    'name_en': 'VR room',
    'activity_names': ['VR'],
    'space_type_slug': 'vip_room',
    'is_available': false,
    'status': 'occupied',
    'hourly_rate_single': 180,
  });
  final lounge = LoungeModel.fromJson({
    'id': 'l',
    'name': 'PlaySpot · Cairo',
    'image_url': '',
    'rating': 4.6,
    'total_reviews': 126,
    'distance_km': 3.974644,
    'latitude': 30.0444,
    'longitude': 31.2357,
    'location': 'القاهرة',
    'address': 'شارع التجمع الخامس، بجوار مركز الألعاب',
    'city': 'Cairo',
    'description_ar':
        'اختار الغرفة المناسبة لك، وقارن التجهيزات والسعر قبل ما تحجز.',
    'description_en':
        'Choose your room and compare its equipment and price before booking.',
    'opening_time': '10:00:00',
    'closing_time': '02:00:00',
    'wallet_number': 'fixture-wallet',
    'instapay_handle': 'fixture-handle',
    'require_prepaid_first_time': true,
  });
  final initial = LoungeDetailsState(
    status: LoungeDetailsStatus.success,
    lounge: lounge,
    rooms: [room, busy],
    selectedDate: DateTime.now(),
    operatingStatus: const LoungeOperatingStatus(
      status: 'open',
      canBookOnline: true,
    ),
  );
  late MockLoungeDetailsCubit cubit;
  late MockLocaleCubit localeCubit;
  late StreamController<LoungeDetailsState> states;
  final capture = GlobalKey();

  setUpAll(() async {
    SharedPreferences.setMockInitialValues({});
    await EasyLocalization.ensureInitialized();
    for (final pair in [
      ['Tajawal', 'assets/fonts/Tajawal/Tajawal-Regular.ttf'],
      ['Orbitron', 'assets/fonts/Orbitron/Orbitron-Regular.ttf'],
      ['MaterialIcons', 'fonts/MaterialIcons-Regular.otf'],
    ]) {
      await (FontLoader(pair[0])..addFont(rootBundle.load(pair[1]))).load();
    }
  });
  setUp(() {
    cubit = MockLoungeDetailsCubit();
    localeCubit = MockLocaleCubit();
    states = StreamController<LoungeDetailsState>.broadcast();
    whenListen(cubit, states.stream, initialState: initial);
    when(() => localeCubit.state).thenReturn(const Locale('ar'));
    when(() => cubit.init(lounge)).thenAnswer((_) {});
    when(() => cubit.getLoungeDetails(any())).thenAnswer((_) async {});
  });
  tearDown(() async {
    await states.close();
  });

  Future<void> mount(
    WidgetTester tester,
    double width,
    String locale,
    double scale,
  ) async {
    tester.view.physicalSize = Size(width, 1000);
    tester.view.devicePixelRatio = 1;
    when(() => localeCubit.state).thenReturn(Locale(locale));
    await tester.pumpWidget(
      EasyLocalization(
        key: ValueKey('$width-$locale-$scale'),
        supportedLocales: const [Locale('ar'), Locale('en')],
        startLocale: Locale(locale),
        fallbackLocale: const Locale('en'),
        saveLocale: false,
        path: 'assets/lang',
        assetLoader: const LocalTranslationsLoader(),
        child: MediaQuery(
          data: MediaQueryData.fromView(tester.view),
          child: Builder(
            builder: (context) => ScreenUtilInit(
              designSize: DeviceTypeHelper.getSize(context),
              minTextAdapt: true,
              splitScreenMode: true,
              builder: (context, child) => MaterialApp(
                locale: context.locale,
                supportedLocales: context.supportedLocales,
                localizationsDelegates: context.localizationDelegates,
                theme: Platform.environment['KAZMO_ROOM_THEME'] == 'light'
                    ? AppTheme.lightTheme
                    : AppTheme.darkTheme,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(scale)),
                  child: RepaintBoundary(
                    key: capture,
                    child: child ?? const SizedBox.shrink(),
                  ),
                ),
                home: BlocProvider<LocaleCubit>.value(
                  value: localeCubit,
                  child: BlocProvider<LoungeDetailsCubit>.value(
                    value: cubit,
                    child: LoungeDetailsScreen(lounge: lounge),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 30));
    });
    await tester.pumpAndSettle();
  }

  void expectClean(WidgetTester tester) {
    final exception = tester.takeException();
    expect(exception, isNull, reason: exception?.toString());
  }

  testWidgets('resuming lounge details refreshes server operating status', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await mount(tester, 360, 'en', 1);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    verify(() => cubit.getLoungeDetails(lounge.id)).called(1);
    await tester.pumpWidget(const SizedBox.shrink());
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    verifyNever(() => cubit.getLoungeDetails(lounge.id));
  });

  testWidgets(
    'covered lounge defers and coalesces resume until the user returns',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await mount(tester, 360, 'en', 1);
      final nav = Navigator.of(
        tester.element(find.byType(LoungeDetailsContent)),
      );
      unawaited(
        nav.push(MaterialPageRoute<void>(builder: (_) => const Scaffold())),
      );
      await tester.pumpAndSettle();
      for (var i = 0; i < 2; i++) {
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
      }
      verifyNever(() => cubit.getLoungeDetails(lounge.id));
      nav.pop();
      await tester.pumpAndSettle();
      verify(() => cubit.getLoungeDetails(lounge.id)).called(1);
    },
  );

  Future<void> screenshot(WidgetTester tester, String name) async {
    final directory = Platform.environment['PLAYSPOT_SCREENSHOT_DIR'];
    if (directory == null) return;
    final boundary = capture.currentContext?.findRenderObject();
    if (boundary is! RenderRepaintBoundary) {
      throw StateError('Missing capture boundary');
    }
    await tester.runAsync(() async {
      final picture = await boundary.toImage(pixelRatio: 1);
      final bytes = await picture.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) throw StateError('Missing PNG bytes');
      await Directory(directory).create(recursive: true);
      await File(
        '$directory/$name.png',
      ).writeAsBytes(bytes.buffer.asUint8List());
      picture.dispose();
    });
  }

  testWidgets('selected room can be removed from the sheet at 320dp', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await mount(tester, 320, 'ar', 1.6);
    states.add(initial.copyWith(selectedRoomIds: {room.id}));
    await tester.pumpAndSettle();
    final card = find.byKey(ValueKey(room.id));
    await Scrollable.ensureVisible(tester.element(card), alignment: .5);
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(of: card, matching: find.text(room.getName(true))),
    );
    await tester.pumpAndSettle();
    final remove = find.text(AppStrings.removeBookingRoom.tr());
    expect(remove, findsOneWidget);
    await tester.tap(remove);
    await tester.pumpAndSettle();
    verify(() => cubit.toggleRoomSelection(room.id)).called(1);
    expect(find.byType(RoomDetailsDialog), findsNothing);
    expectClean(tester);
  });
  for (final lang in ['ar', 'en']) {
    testWidgets('venue guide $lang', (tester) async {
      final previousShadows = debugDisableShadows;
      debugDisableShadows = false;
      try {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await mount(tester, 390, lang, 1);
        await tester.runAsync(
          () => precacheImage(
            const AssetImage('assets/images/kazmo_room_atlas.png'),
            tester.element(find.byType(LoungeDetailsContent)),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.textContaining('{count}'), findsNothing);
        await screenshot(tester, 'guide-$lang');
        final tab = find.text(AppStrings.reviews.tr());

        await tester.tap(tab.first);
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.noReviewsYet.tr()), findsOneWidget);
        states.add(initial.copyWith(reviewsFailed: true));
        await tester.pumpAndSettle();
        expect(find.text(AppStrings.retry.tr()), findsWidgets);
        states.add(
          initial.copyWith(
            reviews: [
              ReviewModel(
                id: 'test',
                userName: 'Youssef',
                rating: 5,
                createdAt: DateTime(2026),
                comment: lang == 'ar'
                    ? 'المكان هادي والشاشة ممتازة'
                    : 'Quiet room with a great screen',
              ),
            ],
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Youssef'), findsOneWidget);
        expectClean(tester);
        await screenshot(tester, 'reviews-$lang');
      } finally {
        debugDisableShadows = previousShadows;
      }
    });
  }
  for (final width in [320.0, 390.0, 360.0, 600.0, 768.0, 1024.0, 1440.0]) {
    for (final locale in ['ar', 'en']) {
      for (final scale in [1.0, 1.6]) {
        testWidgets('lounge page $width $locale scale=$scale', (tester) async {
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await mount(tester, width, locale, scale);
          expectClean(tester);
          expect(find.textContaining('50"'), findsOneWidget);
          expect(find.text(AppStrings.roomHourlyPrice.tr()), findsWidgets);
          expect(
            Directionality.of(
              tester.element(find.byType(LoungeDetailsContent)),
            ),
            locale == 'ar' ? ui.TextDirection.rtl : ui.TextDirection.ltr,
          );
          expect(
            find.byType(KazmoHeroOverlayButton).hitTestable(),
            findsAtLeastNWidgets(1),
          );
          await screenshot(
            tester,
            'lounge-${width.toInt()}-$locale-$scale-overview',
          );
          final controller = tester
              .widget<LoungeDetailsContent>(find.byType(LoungeDetailsContent))
              .controller;
          controller.jumpTo(controller.position.maxScrollExtent);
          await tester.pumpAndSettle();
          expectClean(tester);
          await screenshot(
            tester,
            'lounge-${width.toInt()}-$locale-$scale-rooms',
          );
          final console = find.byKey(const ValueKey('r'));
          expect(
            find.descendant(
              of: console,
              matching: find.byType(CachedNetworkImage),
            ),
            findsNothing,
          );
          expect(
            find.descendant(
              of: console,
              matching: find.image(
                const AssetImage('assets/images/kazmo_room_atlas.png'),
              ),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: console,
              matching: find.byType(KazmoSegmentedControl),
            ),
            findsNothing,
          );
          expect(find.byType(LoungeInlineExtrasCarousel), findsNothing);
          expect(find.byType(RoomExtrasTray), findsNothing);
          final card = find.byKey(const ValueKey('busy'));
          expect(
            find.descendant(
              of: card,
              matching: find.byType(KazmoSegmentedControl),
            ),
            findsNothing,
          );
          await tester.ensureVisible(card);
          await tester.pumpAndSettle();
          await tester.tap(
            find.descendant(
              of: card,
              matching: find.text(locale == 'ar' ? 'غرفة VR' : 'VR room'),
            ),
          );
          await tester.pumpAndSettle();
          expectClean(tester);
          await screenshot(
            tester,
            'lounge-${width.toInt()}-$locale-$scale-busy-expanded',
          );
          expect(find.byType(RoomDetailsDialog), findsOneWidget);
          expect(find.byType(BottomSheet), findsOneWidget);
          verifyNever(() => cubit.toggleRoomSelection('busy'));
          await tester.pumpWidget(const SizedBox.shrink());
        });
      }
    }
  }

  for (final width in [360.0, 600.0, 768.0, 1024.0, 1440.0]) {
    for (final locale in ['ar', 'en']) {
      for (final scale in [1.0, 1.6]) {
        testWidgets(
          'closed lounge retains room comparison $width $locale scale=$scale',
          (tester) async {
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            await mount(tester, width, locale, scale);
            final closed = LoungeModel.fromJson({
              ...lounge.toJson(),
              'is_open': false,
            });
            states.add(
              initial.copyWith(
                lounge: closed,
                operatingStatus: const LoungeOperatingStatus(
                  status: 'closed',
                  canBookOnline: false,
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(find.byType(KazmoAlert), findsOneWidget);
            expectClean(tester);
            await screenshot(
              tester,
              'lounge-closed-${width.toInt()}-$locale-$scale-overview',
            );
            final controller = tester
                .widget<LoungeDetailsContent>(find.byType(LoungeDetailsContent))
                .controller;
            controller.jumpTo(controller.position.maxScrollExtent);
            await tester.pumpAndSettle();
            expect(find.byKey(const ValueKey('busy')), findsOneWidget);
            expect(find.byKey(const ValueKey('r')), findsOneWidget);
            expectClean(tester);
            await screenshot(
              tester,
              'lounge-closed-${width.toInt()}-$locale-$scale-rooms',
            );
            await tester.pumpWidget(const SizedBox.shrink());
          },
        );
      }
    }
  }

  for (final width in [360.0, 600.0, 768.0, 1024.0, 1440.0]) {
    for (final locale in ['ar', 'en']) {
      for (final scale in [1.0, 1.6]) {
        testWidgets(
          'technical issue lounge displays warning and dialer $width $locale scale=$scale',
          (tester) async {
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            await mount(tester, width, locale, scale);
            final techState = initial.copyWith(
              operatingStatus: const LoungeOperatingStatus(
                status: 'technical_issue',
                canBookOnline: false,
                contactPhone: '01012345678',
              ),
            );
            states.add(techState);
            await tester.pumpAndSettle();
            expectClean(tester);
            expect(find.byType(LoungeTechnicalIssueBanner), findsOneWidget);
            await screenshot(
              tester,
              'lounge-technical-issue-${width.toInt()}-$locale-$scale-overview',
            );
            await tester.pumpWidget(const SizedBox.shrink());
          },
        );
      }
    }
  }

  testWidgets('technical issue lounge without phone hides call button', (
    tester,
  ) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await mount(tester, 360, 'ar', 1.0);
    final techNoPhone = initial.copyWith(
      operatingStatus: const LoungeOperatingStatus(
        status: 'technical_issue',
        canBookOnline: false,
        contactPhone: null,
      ),
    );
    states.add(techNoPhone);
    await tester.pumpAndSettle();
    expectClean(tester);
    expect(find.byType(LoungeTechnicalIssueBanner), findsOneWidget);
    expect(find.text('lounge_technical_issue'.tr()), findsOneWidget);
    expect(find.text('technical_issue'.tr()), findsAtLeastNWidgets(1));
    expect(
      find.descendant(
        of: find.byType(LoungeTechnicalIssueBanner),
        matching: find.text(AppStrings.callLounge.tr()),
      ),
      findsNothing,
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
    'room selection changes do not rebuild the lounge page or its overview',
    (tester) async {
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await mount(tester, 360, 'ar', 1);
      final controller = tester
          .widget<LoungeDetailsContent>(find.byType(LoungeDetailsContent))
          .controller;
      controller.jumpTo(controller.position.maxScrollExtent);
      await tester.pumpAndSettle();
      final counts = <String, int>{};
      final previous = debugOnRebuildDirtyWidget;
      debugOnRebuildDirtyWidget = (element, builtOnce) {
        counts.update(
          element.widget.runtimeType.toString(),
          (n) => n + 1,
          ifAbsent: () => 1,
        );
      };
      final watch = Stopwatch()..start();
      try {
        for (var i = 0; i < 20; i++) {
          states.add(initial.copyWith(selectedRoomIds: i.isEven ? {'r'} : {}));
          await tester.pumpAndSettle();
        }
      } finally {
        debugOnRebuildDirtyWidget = previous;
        watch.stop();
      }
      expect(counts['LoungeDetailsScreen'] ?? 0, 0);
      expect(counts['LoungeDetailsContent'] ?? 0, 0);
      expect(counts['LoungeFactsCard'] ?? 0, 0);
      final directory = Platform.environment['PLAYSPOT_SCREENSHOT_DIR'];
      if (directory != null) {
        File('$directory/rebuild-measurement.json').writeAsStringSync(
          jsonEncode({
            'mode':
                'Flutter widget test/debug on Windows; synthetic data; not phone GPU timings',
            'selectionChanges': 20,
            'hostElapsedMicroseconds': watch.elapsedMicroseconds,
            'builds': counts,
          }),
        );
      }
      await tester.pumpWidget(const SizedBox.shrink());
    },
  );
  for (final locale in ['ar', 'en']) {
    testWidgets(
      'unknown online availability shows actual venue phone and retry $locale',
      (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await mount(tester, 360, locale, 1.6);
        final contact = LoungeModel.fromJson({
          ...lounge.toJson(),
          'contact_phone': '01012345678',
        });
        states.add(
          initial.copyWith(
            lounge: contact,
            operatingStatus: const LoungeOperatingStatus(
              status: 'unavailable',
              canBookOnline: false,
            ),
          ),
        );
        await tester.pumpAndSettle();
        final banner = find.byType(LoungeTechnicalIssueBanner);
        expect(banner, findsOneWidget);
        expect(
          find.descendant(
            of: banner,
            matching: find.textContaining('01012345678'),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: banner,
            matching: find.text(AppStrings.callLounge.tr()),
          ),
          findsOneWidget,
        );
        final retry = find.descendant(
          of: banner,
          matching: find.text('retry'.tr()),
        );
        await tester.ensureVisible(retry);
        await tester.tap(retry);
        verify(() => cubit.getLoungeDetails(lounge.id)).called(1);
        expectClean(tester);
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );

    testWidgets(
      'room offer retains the current directional end edge and selects inside room details $locale',
      (tester) async {
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await mount(tester, 360, locale, 1.6);
        final offer = LoungeModel.fromJson({
          ...lounge.toJson(),
          'has_discount': true,
          'discount_percentage': 20,
        });
        states.add(initial.copyWith(lounge: offer));
        await tester.pumpAndSettle();
        final offerText = find.textContaining('20');
        expect(offerText, findsWidgets);
        expectClean(tester);
        await screenshot(tester, 'lounge-offer-banner-$locale');
        final controller = tester
            .widget<LoungeDetailsContent>(find.byType(LoungeDetailsContent))
            .controller;
        controller.jumpTo(controller.position.maxScrollExtent);
        await tester.pumpAndSettle();
        final card = find.byKey(const ValueKey('r'));
        expect(card, findsOneWidget);
        expect(
          find.descendant(
            of: card,
            matching: find.text(AppStrings.roomSelect.tr()),
          ),
          findsNothing,
        );
        await tester.ensureVisible(card);
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(
            of: card,
            matching: find.text(room.getName(locale == 'ar')),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(RoomDetailsDialog), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(RoomDetailsDialog),
            matching: find.byType(KazmoSegmentedControl),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: find.byType(RoomDetailsDialog),
            matching: find.byType(RoomExtrasTray),
          ),
          findsOneWidget,
        );
        final selectInside = find.descendant(
          of: find.byType(RoomDetailsDialog),
          matching: find.text(AppStrings.roomSelectRoom.tr()),
        );
        expect(selectInside, findsOneWidget);
        await tester.tap(selectInside);
        await tester.pumpAndSettle();
        verify(() => cubit.toggleRoomSelection('r')).called(1);
        expect(find.byType(RoomDetailsDialog), findsNothing);
        expectClean(tester);
        await screenshot(tester, 'lounge-compact-offer-$locale');
        await tester.pumpWidget(const SizedBox.shrink());
      },
    );
  }
}
