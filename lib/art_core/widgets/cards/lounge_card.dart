import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../features/home/data/models/lounge_model.dart';
import '../../app_strings.dart';
import '../../theme/app_color_tokens.dart';
import '../../theme/app_optical_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../cards/play_spot_surface_card.dart';
import '../lounge/lounge_favorite_button.dart';
import '../text/app_text.dart';

class KazmoLoungeCard extends StatelessWidget {
  final String name;
  final String? imageUrl;
  final bool isOpen;
  final double rating;
  final String? location;
  final String? distance;
  final double price;
  final bool hasDiscount;
  final String? originalPriceText;
  final String? discountNote;
  final Widget? favoriteButton;
  final String? heroTag;
  final bool compact;
  final VoidCallback? onTap;

  const KazmoLoungeCard({
    super.key,
    required this.name,
    required this.isOpen,
    required this.rating,
    required this.price,
    this.imageUrl,
    this.location,
    this.distance,
    this.hasDiscount = false,
    this.originalPriceText,
    this.discountNote,
    this.favoriteButton,
    this.heroTag,
    this.compact = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final image = _LoungeImage(
      imageUrl: imageUrl,
      heroTag: heroTag,
      fallbackColor: tokens.surfaceSubtle,
    );
    final statusLabel = isOpen
        ? AppStrings.openNow.tr()
        : AppStrings.closed.tr();
    final priceLabel = price <= 0
        ? AppStrings.priceOnRequest.tr()
        : hasDiscount
        ? '${price.toInt()} ${AppStrings.egp.tr()}'
        : '${AppStrings.from.tr()} ${price.toInt()} ${AppStrings.egp.tr()}';

    return RepaintBoundary(
      child: PlaySpotSurfaceCard(
        tone: PlaySpotCardTone.flush,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              height: AppComponentTokens.extent115,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  image,
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.02),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.45),
                        ],
                        stops: const [0.0, 0.55, 1.0],
                      ),
                    ),
                  ),
                  PositionedDirectional(
                    top: 8,
                    start: 8,
                    child: _OpenPill(label: statusLabel, isOpen: isOpen),
                  ),
                  if (favoriteButton != null)
                    PositionedDirectional(
                      top: 4,
                      end: 4,
                      child: favoriteButton ?? const SizedBox.shrink(),
                    ),
                ],
              ),
            ),
            Padding(
              padding: EdgeInsets.symmetric(
                vertical: compact ? AppSpacingTokens.s8 : AppSpacingTokens.s12,
                horizontal: AppSpacingTokens.s12,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                  _MetaRow(
                    rating: rating,
                    location: location,
                    distance: distance,
                  ),
                  const SizedBox(height: AppSpacingTokens.s8),
                  _PricePill(label: priceLabel),
                  if (discountNote != null) ...[
                    const SizedBox(height: AppSpacingTokens.s4),
                    AppText(
                      text: discountNote ?? '',
                      variant: AppTextVariant.overline,
                      fontWeight: FontWeight.w600,
                      color: tokens.ink2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class LoungeCard extends StatelessWidget {
  final LoungeModel lounge;
  final VoidCallback? onTap;
  final String? heroTag;
  final bool compact;

  const LoungeCard({
    super.key,
    required this.lounge,
    this.onTap,
    this.heroTag,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final isArabic = context.locale.languageCode == 'ar';
    final city = lounge.city?.trim() ?? '';
    final location = city.isNotEmpty ? city : (lounge.location ?? '');
    final hasDiscount =
        lounge.isDiscountActive && lounge.discountPercentage > 0;
    final discountedPrice = hasDiscount
        ? lounge.pricePerHour * (1 - lounge.discountPercentage / 100)
        : lounge.pricePerHour;
    final discountNote = hasDiscount
        ? '${AppStrings.saveAmount.tr(args: ['${lounge.discountPercentage}%'])} \u00B7 '
              '${AppStrings.from.tr()} ${lounge.pricePerHour.toInt()} ${AppStrings.egp.tr()}'
        : null;

    return KazmoLoungeCard(
      name: lounge.name,
      imageUrl: lounge.imageUrl,
      isOpen: lounge.isOpen,
      rating: lounge.rating,
      location: location,
      distance: lounge.getFormattedDistance(isArabic: isArabic),
      price: discountedPrice,
      hasDiscount: hasDiscount,
      originalPriceText: hasDiscount ? '${lounge.pricePerHour.toInt()}' : null,
      discountNote: discountNote,
      heroTag: heroTag,
      compact: compact,
      onTap: onTap,
      favoriteButton: LoungeFavoriteButton(loungeId: lounge.id),
    );
  }
}

class _LoungeImage extends StatelessWidget {
  final String? imageUrl;
  final String? heroTag;
  final Color fallbackColor;

  const _LoungeImage({
    required this.imageUrl,
    required this.fallbackColor,
    this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim();
    final image = url == null || url.isEmpty
        ? _fallback(context)
        : CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.cover,
            memCacheWidth: 420,
            fadeInDuration: const Duration(milliseconds: 120),
            placeholder: (context, url) => ColoredBox(color: fallbackColor),
            errorWidget: (context, url, error) => _fallback(context),
          );
    if (heroTag == null) return image;
    return Hero(tag: heroTag ?? '', child: image);
  }

  Widget _fallback(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return ColoredBox(
      color: fallbackColor,
      child: Center(
        child: Icon(
          Icons.sports_esports_outlined,
          size: 32,
          color: tokens.inkMuted,
        ),
      ),
    );
  }
}

class _OpenPill extends StatelessWidget {
  final String label;
  final bool isOpen;

  const _OpenPill({required this.label, required this.isOpen});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final statusColor = isOpen ? tokens.success : tokens.danger;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s8,
        AppSpacingTokens.s4,
        AppSpacingTokens.s8,
        AppSpacingTokens.s4,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.94),
        borderRadius: AppRadiusTokens.pillBorderRadius,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 5,
            height: 5,
            decoration: BoxDecoration(
              color: statusColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s4),
          AppText(
            text: label,
            variant: AppTextVariant.overline,
            fontWeight: FontWeight.w700,
            color: statusColor,
          ),
        ],
      ),
    );
  }
}

class _MetaRow extends StatelessWidget {
  final double rating;
  final String? location;
  final String? distance;

  const _MetaRow({required this.rating, this.location, this.distance});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final locationText = location?.trim();
    final distanceText = distance?.trim();
    final tailParts = [
      if (locationText != null && locationText.isNotEmpty) locationText,
      if (distanceText != null && distanceText.isNotEmpty) distanceText,
    ];
    if (rating <= 0 && tailParts.isEmpty) return const SizedBox.shrink();
    final tailText = tailParts.join(' \u00B7 ');
    final ratingText = rating.toStringAsFixed(1);
    final captionSize = AppTextVariant.caption.fontSize;
    return Row(
      children: [
        if (rating > 0) ...[
          Icon(Icons.star_rounded, size: 12, color: tokens.warning),
          const SizedBox(width: AppSpacingTokens.s4),
          Padding(
            padding: AppOpticalTokens.labelPadding(
              context,
              ratingText,
              captionSize,
            ),
            child: AppText(
              text: ratingText,
              variant: AppTextVariant.caption,
              fontWeight: FontWeight.w700,
              color: tokens.warning,
            ),
          ),
          if (tailParts.isNotEmpty)
            Padding(
              padding: AppOpticalTokens.labelPadding(
                context,
                ' \u00B7 ',
                captionSize,
              ),
              child: AppText(
                text: ' \u00B7 ',
                variant: AppTextVariant.caption,
                color: tokens.ink2,
              ),
            ),
        ],
        if (tailParts.isNotEmpty)
          Expanded(
            child: Padding(
              padding: AppOpticalTokens.labelPadding(
                context,
                tailText,
                captionSize,
              ),
              child: AppText(
                text: tailText,
                variant: AppTextVariant.caption,
                color: tokens.ink2,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
      ],
    );
  }
}

class _PricePill extends StatelessWidget {
  final String label;

  const _PricePill({required this.label});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s8,
        vertical: AppSpacingTokens.s4,
      ),
      decoration: BoxDecoration(
        color: tokens.accentSoft,
        borderRadius: AppRadiusTokens.pillBorderRadius,
      ),
      child: AppText(
        text: label,
        variant: AppTextVariant.label,
        fontWeight: FontWeight.w700,
        color: tokens.accentText,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
