import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:playspot/art_core/router/router_keys.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/animations/play_spot_entrance.dart';
import 'package:playspot/art_core/widgets/cards/lounge_card.dart';
import 'package:playspot/features/home/data/models/lounge_model.dart';

class KazmoHomeLoungeGrid extends StatelessWidget {
  final List<LoungeModel> lounges;

  const KazmoHomeLoungeGrid({super.key, required this.lounges});

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s16,
        AppSpacingTokens.s12,
        AppSpacingTokens.s16,
        0,
      ),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: AppSpacingTokens.s12,
          mainAxisSpacing: AppSpacingTokens.s12,
          mainAxisExtent: 256,
        ),
        delegate: SliverChildBuilderDelegate((context, index) {
          final lounge = lounges[index];
          final id = lounge.id;
          final heroTag = 'lounge_${id}_main';
          final card = LoungeCard(
            key: ValueKey(id),
            lounge: lounge,
            heroTag: heroTag,
            compact: true,
            onTap: () {
              context.pushNamed(
                RouterKeys.loungeDetails,
                extra: {'lounge': lounge, 'heroTag': heroTag},
              );
            },
          );
          // Only animate the leading results when they enter or change places.
          // Pages appended during scrolling remain static.
          if (index >= 6) return card;
          return PlaySpotEntrance(
            key: ValueKey(('home-result', id)),
            offsetY: AppSpacingTokens.s12,
            child: card,
          );
        }, childCount: lounges.length),
      ),
    );
  }
}
