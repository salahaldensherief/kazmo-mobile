import 'dart:math' as math;

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:kazmo/art_core/widgets/controls/kazmo_stepper.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/features/lounge_details/data/models/room_model.dart';

/// Players stepper + extra-controller stepper matching `screens-3x/room-details`.
class RoomPlayersCard extends StatefulWidget {
  static const int maxExtraControllers = 4;

  final RoomModel room;
  final int extraControllers;
  final ValueChanged<int> onControllersDelta;

  const RoomPlayersCard({
    super.key,
    required this.room,
    required this.extraControllers,
    required this.onControllersDelta,
  });

  @override
  State<RoomPlayersCard> createState() => _RoomPlayersCardState();
}

class _RoomPlayersCardState extends State<RoomPlayersCard> {
  late int _players;

  @override
  void initState() {
    super.initState();
    final maxCap = math.max(1, widget.room.capacity);
    _players = math.min(2, maxCap);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final maxCap = math.max(1, widget.room.capacity);
    final extraPrice = widget.room.extraControllerPrice;
    final extraPriceText = extraPrice.truncateToDouble() == extraPrice
        ? extraPrice.toInt().toString()
        : extraPrice.toStringAsFixed(0);

    return PlaySpotSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KazmoStepper(
            value: _players,
            min: 1,
            max: maxCap,
            onChanged: (value) => setState(() => _players = value),
            incrementLabel: AppStrings.canteenAddItem.tr(),
            decrementLabel: AppStrings.canteenRemoveItem.tr(),
            details: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: AppStrings.roomPlayers.tr(),
                  variant: AppTextVariant.bodyStrong,
                  color: tokens.ink,
                ),
                const SizedBox(height: AppSpacingTokens.s4),
                AppText(
                  text: AppStrings.roomPriceFixed.tr(),
                  variant: AppTextVariant.caption,
                  color: tokens.inkMuted,
                ),
              ],
            ),
          ),
          if (widget.room.controllersCount > 0 ||
              widget.room.extraControllerPrice > 0 ||
              widget.extraControllers > 0) ...[
            const SizedBox(height: AppSpacingTokens.s12),
            Divider(height: 1, color: tokens.border),
            const SizedBox(height: AppSpacingTokens.s12),
            KazmoStepper(
              value: widget.extraControllers,
              min: 0,
              max: RoomPlayersCard.maxExtraControllers,
              onChanged: (value) =>
                  widget.onControllersDelta(value - widget.extraControllers),
              incrementLabel: AppStrings.canteenAddItem.tr(),
              decrementLabel: AppStrings.canteenRemoveItem.tr(),
              details: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    text: AppStrings.extraControllers.tr(),
                    variant: AppTextVariant.bodyStrong,
                    color: tokens.ink,
                  ),
                  const SizedBox(height: AppSpacingTokens.s4),
                  AppText(
                    text:
                        '+$extraPriceText ${AppStrings.egp.tr()} / ${AppStrings.hourUnit.tr()}',
                    variant: AppTextVariant.caption,
                    color: tokens.inkMuted,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
