import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/controls/kazmo_stepper.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/art_core/widgets/text/price_widget.dart';
import 'package:playspot/features/lounge_details/data/models/room_model.dart';

/// Players capacity and the extra-controller stepper.
class RoomPlayersCard extends StatelessWidget {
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
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return PlaySpotSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: AppStrings.roomPlayers.tr(),
                      variant: AppTextVariant.bodyStrong,
                      color: tokens.ink,
                    ),
                    const SizedBox(height: 2),
                    AppText(
                      text: AppStrings.roomCapacity.tr(
                        namedArgs: {'count': '${room.capacity}'},
                      ),
                      variant: AppTextVariant.caption,
                      color: tokens.ink2,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s12),
              Directionality(
                textDirection: TextDirection.ltr,
                child: AppText(
                  text: '${room.capacity}',
                  variant: AppTextVariant.subheading,
                  fontWeight: FontWeight.w600,
                  color: tokens.ink,
                  style: const TextStyle(
                    fontFeatures: [FontFeature.tabularFigures()],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacingTokens.s12),
          Divider(height: 1, color: tokens.border),
          const SizedBox(height: AppSpacingTokens.s12),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppText(
                      text: AppStrings.extraControllers.tr(),
                      variant: AppTextVariant.bodyStrong,
                      color: tokens.ink,
                    ),
                    const SizedBox(height: 2),
                    PriceWidget(
                      price: room.extraControllerPrice,
                      size: KazmoMoneySize.compact,
                      color: tokens.ink2,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s12),
              KazmoStepper(
                value: extraControllers,
                min: 0,
                max: maxExtraControllers,
                onChanged: (value) =>
                    onControllersDelta(value - extraControllers),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
