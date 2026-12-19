import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';

/// Perforated ticket-stub tear divider with left/right semicircular notches.
/// Matches Screen 10 (My Vouchers & Rewards) on the PlaySpot Design Board.
class TicketTearDivider extends StatelessWidget {
  final double horizontalBleed;

  const TicketTearDivider({super.key, this.horizontalBleed = 16});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return SizedBox(
      height: AppSpacingTokens.s20,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.center,
        children: [
          LayoutBuilder(
            builder: (context, constraints) {
              final dashCount = (constraints.maxWidth / 10).floor().clamp(
                8,
                60,
              );
              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: List.generate(
                  dashCount,
                  (_) => Container(
                    width: 5,
                    height: AppComponentTokens.hairlineWidth,
                    color: colors.borderStrong,
                  ),
                ),
              );
            },
          ),
          PositionedDirectional(
            start: -horizontalBleed - 8,
            child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: colors.canvas,
                shape: BoxShape.circle,
              ),
            ),
          ),
          PositionedDirectional(
            end: -horizontalBleed - 8,
            child: Container(
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                color: colors.canvas,
                shape: BoxShape.circle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
