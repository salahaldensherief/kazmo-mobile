import 'package:cached_network_image/cached_network_image.dart';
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
    return Semantics(
      button: onTap != null || selectable,
      selected: selected,
      label: name,
      child: PlaySpotSurfaceCard(
        borderRadius: AppRadiusTokens.card,
        tone: PlaySpotCardTone.flush,
        padding: EdgeInsets.zero,
        selected: selected,
        onTap: onTap ?? (selectable ? onSelect : null),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.centerStart,
                  end: AlignmentDirectional.centerEnd,
                  colors: [
                    visual.tint(tokens).withValues(alpha: 0),
                    visual.tint(tokens).withValues(alpha: .05),
                    visual.tint(tokens).withValues(alpha: .24),
                  ],
                ),
              ),
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacingTokens.s16,
                  AppSpacingTokens.s8,
                  AppSpacingTokens.s16,
                  AppSpacingTokens.s8,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          AppText(
                            text: name,
                            variant: AppTextVariant.subheading,
                            fontWeight: FontWeight.w700,
                            color: tokens.ink,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (subtitle.isNotEmpty) ...[
                            const SizedBox(height: AppSpacingTokens.s4),
                            AppText(
                              text: subtitle,
                              variant: AppTextVariant.caption,
                              color: tokens.ink2,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                          if (description != null &&
                              description!.trim().isNotEmpty) ...[
                            const SizedBox(height: AppSpacingTokens.s4),
                            AppText(
                              text: description!.trim(),
                              variant: AppTextVariant.caption,
                              color: tokens.inkMuted,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                          if (openTimeLabel != null &&
                              openTimeLabel!.trim().isNotEmpty) ...[
                            const SizedBox(height: AppSpacingTokens.s4),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.timer_outlined,
                                  size: 13,
                                  color: tokens.accentText,
                                ),
                                const SizedBox(width: AppSpacingTokens.s4),
                                Flexible(
                                  child: AppText(
                                    text: openTimeLabel!.trim(),
                                    variant: AppTextVariant.caption,
                                    color: tokens.accentText,
                                    fontWeight: FontWeight.w600,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          ],
                          if (booked &&
                              nextSlot != null &&
                              nextSlot.isNotEmpty) ...[
                            const SizedBox(height: AppSpacingTokens.s4),
                            AppText(
                              text: '${AppStrings.roomNextSlot.tr()} $nextSlot',
                              variant: AppTextVariant.caption,
                              color: tokens.inkMuted,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacingTokens.s8),
                    _RoomThumb(imageUrl: imageUrl, visual: visual),
                  ],
                ),
              ),
            ),
            if (controllers > 0 || screenSize.isNotEmpty)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacingTokens.s16,
                  AppSpacingTokens.s12,
                  AppSpacingTokens.s16,
                  AppSpacingTokens.s4,
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: AppSpacingTokens.s16,
                  runSpacing: AppSpacingTokens.s8,
                  children: [
                    if (controllers > 0)
                      _EquipmentFact(
                        icon: Icons.sports_esports_outlined,
                        label: AppStrings.controllers.tr(),
                        value: controllers.toString(),
                      ),
                    if (screenSize.isNotEmpty)
                      _EquipmentFact(
                        icon: Icons.tv_rounded,
                        label: AppStrings.screen.tr(),
                        value: screenSize,
                      ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacingTokens.s16,
                AppSpacingTokens.s8,
                AppSpacingTokens.s16,
                AppSpacingTokens.s8,
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacingTokens.s8,
                runSpacing: AppSpacingTokens.s12,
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
                  _TrailingAction(
                    selected: selected,
                    booked: booked || !selectable,
                    statusLabel: statusLabel,
                    onSelect: selectable ? onSelect : null,
                  ),
                ],
              ),
            ),
            if (mode != null && changeMode != null)
              Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(
                  AppSpacingTokens.s16,
                  0,
                  AppSpacingTokens.s16,
                  AppSpacingTokens.s8,
                ),
                child: _InlinePlayModeToggle(mode: mode, onChanged: changeMode),
              ),
          ],
        ),
      ),
    );
  }
}

class _InlinePlayModeToggle extends StatelessWidget {
  final String mode;
  final ValueChanged<String> onChanged;

  const _InlinePlayModeToggle({required this.mode, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacingTokens.s8,
      runSpacing: AppSpacingTokens.s4,
      children: [
        AppText(
          text: AppStrings.playMode.tr(),
          variant: AppTextVariant.caption,
          color: tokens.ink2,
          fontWeight: FontWeight.w600,
        ),
        _modeChip(
          tokens: tokens,
          value: 'single',
          label: AppStrings.singlePlay.tr(),
        ),
        _modeChip(
          tokens: tokens,
          value: 'multi',
          label: AppStrings.multiPlay.tr(),
        ),
      ],
    );
  }

  Widget _modeChip({
    required AppColorTokens tokens,
    required String value,
    required String label,
  }) {
    final isSelected = mode == value;
    return InkWell(
      onTap: () => onChanged(value),
      borderRadius: AppRadiusTokens.pillBorderRadius,
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacingTokens.s12,
          vertical: AppSpacingTokens.s4,
        ),
        decoration: BoxDecoration(
          color: isSelected ? tokens.accent : tokens.surface2,
          borderRadius: AppRadiusTokens.pillBorderRadius,
          border: Border.all(color: isSelected ? tokens.accent : tokens.border),
        ),
        child: AppText(
          text: label,
          variant: AppTextVariant.caption,
          fontWeight: FontWeight.w700,
          color: isSelected ? tokens.onAccent : tokens.ink2,
        ),
      ),
    );
  }
}

class _TrailingAction extends StatelessWidget {
  final bool selected;
  final bool booked;
  final String statusLabel;
  final VoidCallback? onSelect;

  const _TrailingAction({
    required this.selected,
    required this.booked,
    required this.statusLabel,
    this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    if (booked) {
      return PlaySpotStatusPill(
        label: statusLabel,
        tone: PlaySpotStatusTone.neutral,
      );
    }
    if (selected) {
      return InkWell(
        onTap: onSelect,
        borderRadius: AppRadiusTokens.pillBorderRadius,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppComponentTokens.minHitTarget,
          ),
          child: Center(
            widthFactor: 1,
            child: PlaySpotStatusPill(
              label: AppStrings.roomSelected.tr(),
              tone: PlaySpotStatusTone.accent,
            ),
          ),
        ),
      );
    }
    return InkWell(
      onTap: onSelect,
      borderRadius: AppRadiusTokens.controlBorderRadius,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: AppComponentTokens.minHitTarget,
          minWidth: AppComponentTokens.minHitTarget,
        ),
        child: Center(
          widthFactor: 1,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: tokens.accent,
              borderRadius: AppRadiusTokens.controlBorderRadius,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacingTokens.s16,
                vertical: AppSpacingTokens.s8,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.add_rounded,
                    size: AppSpacingTokens.s16,
                    color: tokens.onAccent,
                  ),
                  const SizedBox(width: AppSpacingTokens.s4),
                  Flexible(
                    child: AppText(
                      text: AppStrings.roomSelect.tr(),
                      variant: AppTextVariant.label,
                      fontWeight: FontWeight.w700,
                      color: tokens.onAccent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RoomThumb extends StatelessWidget {
  final String? imageUrl;

  final RoomVisual visual;
  const _RoomThumb({this.imageUrl, required this.visual});

  @override
  Widget build(BuildContext context) {
    // A room photo belongs in the gallery. Keep the selected equipment
    // recognizable even after a cached photo finishes loading.
    final url = switch (visual) {
      RoomVisual.room ||
      RoomVisual.open ||
      RoomVisual.vip ||
      RoomVisual.mixed => imageUrl?.trim(),
      _ => null,
    };
    final art = FittedBox(
      fit:
          visual == RoomVisual.vr ||
              visual == RoomVisual.pc ||
              visual == RoomVisual.playstation
          ? BoxFit.cover
          : BoxFit.contain,
      child: ClipRect(
        child: Align(
          widthFactor: .25,
          heightFactor: .25,
          alignment: Alignment(
            (visual.cell % 4) * 2 / 3 - 1,
            (visual.cell ~/ 4) * 2 / 3 - 1,
          ),
          child: Image.asset(
            'assets/images/kazmo_room_atlas.png',
            width: AppComponentTokens.roomArtworkWidth * 4,
            height: AppComponentTokens.roomArtworkWidth * 4,
            excludeFromSemantics: true,
          ),
        ),
      ),
    );
    return SizedBox(
      width: AppComponentTokens.roomArtworkWidth,
      height: AppComponentTokens.roomArtworkHeight,
      child: ClipRRect(
        borderRadius: AppRadiusTokens.controlBorderRadius,
        child: url == null || url.isEmpty
            ? art
            : CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                memCacheWidth: 336,
                placeholder: (_, url) => art,
                errorWidget: (_, url, error) => art,
              ),
      ),
    );
  }
}

class _EquipmentFact extends StatelessWidget {
  const _EquipmentFact({
    required this.icon,
    required this.label,
    required this.value,
  });
  final String value;
  final IconData icon;
  final String label;
  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: AppSpacingTokens.s16, color: tokens.accentText),
        const SizedBox(width: AppSpacingTokens.s8),
        Flexible(
          child: Wrap(
            spacing: AppSpacingTokens.s8,
            runSpacing: AppSpacingTokens.s4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              AppText(
                text: label,
                variant: AppTextVariant.caption,
                color: tokens.ink2,
              ),
              Directionality(
                textDirection: TextDirection.ltr,
                child: AppText(
                  text: value,
                  variant: AppTextVariant.label,
                  color: tokens.ink,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
