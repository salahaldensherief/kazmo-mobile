import 'room_media.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/widgets/controls/kazmo_segmented_control.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_component_tokens.dart';
import 'package:kazmo/art_core/theme/app_radius_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:kazmo/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/art_core/widgets/text/price_widget.dart';

import 'room_visual.dart';

class KazmoRoomCard extends StatelessWidget {
  final String? typeLabel;
  final int imageCount;
  final double? singleRate, multiRate;
  final RoomVisual visual;
  final String name;
  final String subtitle;
  final String? imageUrl;
  final double price;
  final bool isStartingPrice;
  final String screenSize;
  final int controllers;
  final double? originalPrice;
  final bool selected;
  final int selectedExtrasCount;
  final bool booked;
  final bool selectable;
  final String statusLabel;
  final String? nextSlotLabel;
  final String? description;
  final String? openTimeLabel;
  final String? playMode;
  final ValueChanged<String>? onPlayModeChanged;
  final VoidCallback? onTap;
  final VoidCallback? onSelect;

  const KazmoRoomCard({
    super.key,
    this.typeLabel,
    this.imageCount = 0,
    this.singleRate,
    this.multiRate,
    this.visual = RoomVisual.room,
    required this.name,
    required this.subtitle,
    required this.price,
    this.isStartingPrice = false,
    this.screenSize = '',
    this.controllers = 0,
    required this.statusLabel,
    this.imageUrl,
    this.originalPrice,
    this.selected = false,
    this.selectedExtrasCount = 0,
    this.booked = false,
    this.selectable = true,
    this.nextSlotLabel,
    this.description,
    this.openTimeLabel,
    this.playMode,
    this.onPlayModeChanged,
    this.onTap,
    this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final mode = playMode;
    final changeMode = onPlayModeChanged;
    final nextSlot = nextSlotLabel?.trim();

    final specs = [
      subtitle,
      if (screenSize.isNotEmpty && screenSize != '0')
        [AppStrings.screen.tr(), screenSize].join(' '),
      if (controllers > 0) [AppStrings.controllers.tr(), controllers].join(' '),
      if (openTimeLabel != null) openTimeLabel,
    ].whereType<String>().where((e) => e.isNotEmpty).join(' · ');
    String label(String title, double? value) => value == null
        ? title
        : [
            title,
            value.toStringAsFixed(value == value.roundToDouble() ? 0 : 2),
            AppStrings.egpSymbol.tr(),
          ].join(' ');
    return Semantics(
      selected: selected,
      child: PlaySpotSurfaceCard(
        borderRadius: AppRadiusTokens.card,
        tone: PlaySpotCardTone.flush,
        padding: EdgeInsets.zero,
        selected: selected,
        onTap: onTap ?? (selectable ? onSelect : null),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(AppSpacingTokens.s12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      ClipRRect(
                        borderRadius: AppRadiusTokens.controlBorderRadius,
                        child: SizedBox.square(
                          dimension: AppComponentTokens.roomCompareThumb,
                          child: ColoredBox(
                            color: tokens.accentSoft,
                            child: RoomMedia(
                              imageUrl: imageUrl,
                              visual: visual,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacingTokens.s12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (booked || !selectable)
                              PlaySpotStatusPill(
                                label: [
                                  statusLabel,
                                  if (nextSlot != null && nextSlot.isNotEmpty)
                                    nextSlot,
                                ].join(' · '),
                                tone: PlaySpotStatusTone.warning,
                              )
                            else if (originalPrice != null)
                              PlaySpotStatusPill(
                                label: AppStrings.activeOffer.tr(),
                                tone: PlaySpotStatusTone.success,
                              )
                            else if (typeLabel case final type?)
                              AppText(
                                text: type,
                                variant: AppTextVariant.overline,
                                color: tokens.accentText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            AppText(
                              text: name,
                              variant: AppTextVariant.subheading,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (specs.isNotEmpty) ...[
                    const SizedBox(height: AppSpacingTokens.s8),
                    AppText(
                      text: specs,
                      variant: AppTextVariant.caption,
                      color: tokens.ink2,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  if (mode != null && changeMode != null) ...[
                    const SizedBox(height: AppSpacingTokens.s8),
                    KazmoSegmentedControl(
                      labels: [
                        label(AppStrings.singlePlay.tr(), singleRate),
                        label(AppStrings.multiPlay.tr(), multiRate),
                      ],
                      selectedIndex: mode == 'multi' ? 1 : 0,
                      onChanged: (i) => changeMode(i == 1 ? 'multi' : 'single'),
                    ),
                  ],
                  Divider(height: AppSpacingTokens.s24, color: tokens.border),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacingTokens.s8,
                    runSpacing: AppSpacingTokens.s8,
                    children: [
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AppText(
                            text:
                                (isStartingPrice
                                        ? AppStrings.roomHourlyFrom
                                        : AppStrings.roomHourlyPrice)
                                    .tr(),
                            variant: AppTextVariant.caption,
                            color: tokens.ink2,
                          ),
                          const SizedBox(height: AppSpacingTokens.s4),
                          PriceWidget(
                            price: price,
                            originalAmount: originalPrice,
                            variant: originalPrice == null
                                ? KazmoMoneyVariant.amount
                                : KazmoMoneyVariant.discountPair,
                            size: KazmoMoneySize.price,
                            color: tokens.ink,
                          ),
                        ],
                      ),

                      if (onSelect != null)
                        IntrinsicWidth(
                          child: AppButton(
                            variant: selected
                                ? AppButtonVariant.primary
                                : AppButtonVariant.soft,
                            block: false,
                            content: ButtonContent(
                              label: booked || !selectable
                                  ? statusLabel
                                  : (selected
                                            ? AppStrings.roomSelected
                                            : AppStrings.roomSelect)
                                        .tr(),
                              icon: Icon(selected ? Icons.check : Icons.add),
                            ),
                            behavior: ButtonBehavior.tap(
                              isEnabled: selectable && !booked,
                              onTap: () => onSelect?.call(),
                            ),
                          ),
                        )
                      else
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (selected)
                              PlaySpotStatusPill(
                                label: selectedExtrasCount > 0
                                    ? '${AppStrings.roomSelected.tr()} · $selectedExtrasCount ${AppStrings.extras.tr()}'
                                    : AppStrings.roomSelected.tr(),
                                tone: PlaySpotStatusTone.accent,
                                icon: Icons.check_rounded,
                              ),
                            if (onTap != null) ...[
                              if (selected)
                                const SizedBox(width: AppSpacingTokens.s4),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 22,
                                color: selected ? tokens.accent : tokens.ink2,
                              ),
                            ],
                          ],
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
