import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kazmo/art_core/debug/kazmo_component_gallery.dart';
import 'package:kazmo/art_core/theme/app_theme.dart';
import 'package:kazmo/art_core/widgets/cards/kazmo_stat_tile.dart';
import 'package:kazmo/art_core/widgets/cards/kazmo_tier_card.dart';
import 'package:kazmo/art_core/widgets/cards/lounge_card.dart';
import 'package:kazmo/art_core/widgets/cards/search_lounge_card.dart';
import 'package:kazmo/art_core/widgets/shimmer/base_shimmer.dart';
import 'package:kazmo/art_core/widgets/shimmer/kazmo_skeleton.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/room_media.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/room_visual.dart';

Widget _app(
  Widget child, {
  bool dark = false,
  TextDirection direction = TextDirection.ltr,
  bool disableAnimations = false,
}) {
  return MaterialApp(
    theme: dark ? AppTheme.buildDark() : AppTheme.buildLight(),
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: Directionality(
        textDirection: direction,
        child: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: child,
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('tier, stats and cards render in light/dark AR/EN', (
    tester,
  ) async {
    for (final dark in [false, true]) {
      for (final direction in [TextDirection.ltr, TextDirection.rtl]) {
        await tester.pumpWidget(
          _app(
            Column(
              children: [
                const KazmoTierCard(
                  tier: 'Gold',
                  multiplier: '×1.25',
                  points: '450',
                  pointsLabel: 'points available',
                  nextTierText: '550 points to Platinum',
                  progress: 0.45,
                  progressLabel: '450 / 1000 · 45%',
                ),
                const SizedBox(height: 8),
                const Row(
                  children: [
                    Expanded(
                      child: KazmoStatTile(
                        value: '12',
                        label: 'Sessions',
                        accent: true,
                      ),
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: KazmoStatTile(
                        value: '4.8',
                        label: 'Rating',
                        tone: KazmoStatTileTone.darkTranslucent,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const KazmoLoungeCard(
                  name: 'Neon Arena',
                  isOpen: true,
                  rating: 4.8,
                  location: 'Nasr City',
                  distance: '2.4 km',
                  price: 96,
                ),
                const SizedBox(height: 8),
                const KazmoSearchLoungeCard(
                  name: 'Neon Arena',
                  isOpen: true,
                  rating: 4.8,
                  area: 'Nasr City',
                  distance: '2.4 km',
                  priceText: '96',
                  activityIcons: [Icons.sports_esports_outlined],
                ),
              ],
            ),
            dark: dark,
            direction: direction,
            disableAnimations: true,
          ),
        );
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('lounge card uses fallback and shows ticket discount badge', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const KazmoLoungeCard(
          name: 'Neon Arena',
          isOpen: true,
          rating: 4.8,
          price: 96,
          hasDiscount: true,
          discountPercentage: 20,
          originalPriceText: '120',
          discountNote: 'Save 20% · was 120 EGP',
        ),
      ),
    );
    expect(find.byIcon(Icons.sports_esports_outlined), findsOneWidget);
    expect(find.text('120'), findsOneWidget);
    expect(find.text('-20%'), findsOneWidget);

    await tester.pumpWidget(
      _app(
        const KazmoLoungeCard(
          name: 'Neon Arena',
          isOpen: true,
          rating: 4.8,
          price: 0,
          hasDiscount: true,
          discountPercentage: 20,
        ),
      ),
    );
    expect(find.text('-20%'), findsNothing);

    await tester.pumpWidget(
      _app(
        const KazmoLoungeCard(
          name: 'Neon Arena',
          isOpen: true,
          rating: 4.8,
          price: 96.75,
        ),
      ),
    );
    expect(find.textContaining('96.75'), findsOneWidget);
  });

  testWidgets('all five skeleton variants render', (tester) async {
    for (final variant in KazmoSkeletonVariant.values) {
      await tester.pumpWidget(
        _app(KazmoSkeleton(variant: variant, rows: 2), disableAnimations: true),
      );
      expect(find.byType(KazmoSkeleton), findsOneWidget);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('list skeleton and room media placeholder do not overflow 72px', (
    tester,
  ) async {
    await tester.pumpWidget(
      _app(
        const Column(
          children: [
            SizedBox(
              width: 72,
              child: KazmoSkeleton(variant: KazmoSkeletonVariant.list, rows: 1),
            ),
            SizedBox.square(
              dimension: 72,
              child: RoomMedia(
                imageUrl: 'https://example.invalid/room.jpg',
                visual: RoomVisual.room,
              ),
            ),
          ],
        ),
        disableAnimations: true,
      ),
    );
    await tester.pump();
    expect(find.byType(BaseShimmer), findsAtLeastNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('shimmer is static when animations are disabled', (tester) async {
    await tester.pumpWidget(
      _app(const BaseShimmer(width: 120, height: 24), disableAnimations: true),
    );
    expect(
      find.descendant(
        of: find.byType(BaseShimmer),
        matching: find.byType(AnimatedBuilder),
      ),
      findsNothing,
    );
  });

  testWidgets('shimmer animates when allowed', (tester) async {
    await tester.pumpWidget(_app(const BaseShimmer(width: 120, height: 24)));
    expect(
      find.descendant(
        of: find.byType(BaseShimmer),
        matching: find.byType(AnimatedBuilder),
      ),
      findsOneWidget,
    );
  });

  testWidgets('debug gallery builds', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(const KazmoComponentGallery());
    await tester.pump();
    expect(find.byType(KazmoComponentGallery), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
