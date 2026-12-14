import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/art_core/widgets/text/price_widget.dart';

/// Vertical KAZMO room/station card used by the lounge details list.
///
/// Selected cards carry the 2 px accent border, booked cards drop to 55 %
/// opacity, and the trailing slot shows either the Select CTA or a status pill.
class KazmoRoomCard extends StatelessWidget {
  final String name;
  final String subtitle;
  final String? imageUrl;
  final double price;
  final double? originalPrice;
  final bool selected;
  final bool booked;
  final bool selectable;
  final String statusLabel;
  final VoidCallback? onSelect;

  const KazmoRoomCard({
    super.key,
    required this.name,
    required this.subtitle,
    required this.price,
    required this.statusLabel,
    this.imageUrl,
    this.originalPrice,
    this.selected = false,
    this.booked = false,
    this.selectable = true,
    this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Semantics(
      button: selectable,
      selected: selected,
      label: name,
      child: Opacity(
        opacity: booked ? 0.55 : 1,
        child: PlaySpotSurfaceCard(
          borderRadius: AppRadiusTokens.card,
          padding: const EdgeInsets.all(AppSpacingTokens.s12),
          selected: selected,
          child: Row(
            children: [
              _RoomThumb(imageUrl: imageUrl),
              const SizedBox(width: AppSpacingTokens.s12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    AppText(
                      text: name,
                      variant: AppTextVariant.subheading,
                      fontWeight: FontWeight.w600,
                      color: tokens.ink,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacingTokens.s4),
                    AppText(
                      text: subtitle,
                      variant: AppTextVariant.caption,
                      color: tokens.ink2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: AppSpacingTokens.s8),
                    Row(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: AlignmentDirectional.centerStart,
                              child: PriceWidget(
                                price: price,
                                originalAmount: originalPrice,
                                variant: originalPrice == null
                                    ? KazmoMoneyVariant.amount
                                    : KazmoMoneyVariant.discountPair,
                                size: KazmoMoneySize.price,
                                color: tokens.accent,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacingTokens.s8),
                        Flexible(
                          flex: 0,
                          child: booked
                              ? PlaySpotStatusPill(
                                  label: statusLabel,
                                  tone: PlaySpotStatusTone.warning,
                                )
                              : _SelectAction(
                                  onSelect: selectable ? onSelect : null,
                                ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _RoomThumb extends StatelessWidget {
  final String? imageUrl;

  const _RoomThumb({this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final url = imageUrl?.trim();
    return ClipRRect(
      borderRadius: AppRadiusTokens.controlBorderRadius,
      child: SizedBox(
        width: 78,
        height: 78,
        child: url == null || url.isEmpty
            ? _fallback(tokens)
            : CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                memCacheWidth: 240,
                fadeInDuration: const Duration(milliseconds: 120),
                placeholder: (context, value) => _fallback(tokens),
                errorWidget: (context, value, error) => _fallback(tokens),
              ),
      ),
    );
  }

  Widget _fallback(AppColorTokens tokens) {
    return ColoredBox(
      color: tokens.surfaceSubtle,
      child: Center(
        child: Icon(
          Icons.videogame_asset_outlined,
          size: 24,
          color: tokens.inkMuted,
        ),
      ),
    );
  }
}

class _SelectAction extends StatelessWidget {
  final VoidCallback? onSelect;

  const _SelectAction({this.onSelect});

  @override
  Widget build(BuildContext context) {
    final enabled = onSelect != null;
    return AppButton(
      variant: AppButtonVariant.soft,
      size: AppButtonSize.compact,
      content: ButtonContent(label: AppStrings.roomSelect.tr()),
      behavior: ButtonBehavior.tap(isEnabled: enabled, onTap: onSelect),
    );
  }
}
