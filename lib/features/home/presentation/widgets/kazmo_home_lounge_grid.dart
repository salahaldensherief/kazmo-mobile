import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:playspot/art_core/router/router_keys.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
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
          mainAxisExtent: 246,
        ),
        delegate: SliverChildBuilderDelegate((context, index) {
          final lounge = lounges[index];
          final id = lounge.id;
          final heroTag = 'lounge_${id}_main';
          return LoungeCard(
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
        }, childCount: lounges.length),
      ),
    );
  }
}
