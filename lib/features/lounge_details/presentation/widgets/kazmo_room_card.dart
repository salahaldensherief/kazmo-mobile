import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/art_core/widgets/text/price_widget.dart';

import 'room_visual.dart';

class KazmoRoomCard extends StatelessWidget {
  final RoomVisual visual;
  final String name;
  final String subtitle;
  final String? imageUrl;
  final double price;
  final double? originalPrice;
  final bool selected;
  final bool booked;
  final bool selectable;
  final String statusLabel;
  final String? nextSlotLabel;
  final VoidCallback? onTap;
  final VoidCallback? onSelect;

  const KazmoRoomCard({
    super.key,
    this.visual = RoomVisual.room,
    required this.name,
    required this.subtitle,
    required this.price,
    required this.statusLabel,
    this.imageUrl,
    this.originalPrice,
    this.selected = false,
    this.booked = false,
    this.selectable = true,
    this.nextSlotLabel,
    this.onTap,
    this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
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
                  AppSpacingTokens.s4,
                  AppSpacingTokens.s8,
                  AppSpacingTokens.s4,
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
            Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacingTokens.s16,
                AppSpacingTokens.s4,
                AppSpacingTokens.s8,
                AppSpacingTokens.s4,
              ),
              child: Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: AppSpacingTokens.s8,
                runSpacing: AppSpacingTokens.s4,
                children: [
                  PriceWidget(
                    price: price,
                    originalAmount: originalPrice,
                    variant: originalPrice == null
                        ? KazmoMoneyVariant.amount
                        : KazmoMoneyVariant.discountPair,
                    size: KazmoMoneySize.price,
                    color: tokens.ink,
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
          ],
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
