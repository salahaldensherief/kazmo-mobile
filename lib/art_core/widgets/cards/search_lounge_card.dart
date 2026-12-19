import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../features/home/data/models/lounge_model.dart';
import '../../app_strings.dart';
import '../../router/router_keys.dart';
import '../../theme/app_color_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../badges/play_spot_status_pill.dart';
import '../cards/play_spot_surface_card.dart';
import '../layout/app_icon_label.dart';
import '../text/app_text.dart';
import '../text/price_widget.dart';

class KazmoSearchLoungeCard extends StatelessWidget {
  final String name;
  final String? imageUrl;
  final bool isOpen;
  final double rating;
  final String? area;
  final String? distance;
  final List<IconData> activityIcons;
  final String priceText;
  final String? originalPriceText;
  final String? discountNote;
  final String? heroTag;
  final VoidCallback? onTap;

  const KazmoSearchLoungeCard({
    super.key,
    required this.name,
    required this.isOpen,
    required this.rating,
    required this.priceText,
    this.imageUrl,
    this.area,
    this.distance,
    this.activityIcons = const [],
    this.originalPriceText,
    this.discountNote,
    this.heroTag,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final status = isOpen ? AppStrings.openNow.tr() : AppStrings.closed.tr();
    final areaText = area?.trim();
    final distanceText = distance?.trim();
    final meta = [
      if (rating > 0) rating.toStringAsFixed(1),
      if (areaText != null && areaText.isNotEmpty) areaText,
      if (distanceText != null && distanceText.isNotEmpty) distanceText,
    ].join(' \u00B7 ');

    return RepaintBoundary(
      child: PlaySpotSurfaceCard(
        tone: PlaySpotCardTone.tight,
        onTap: onTap,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Thumb(imageUrl: imageUrl, heroTag: heroTag),
            const SizedBox(width: AppSpacingTokens.s12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: AppText(
                          text: name,
                          variant: AppTextVariant.subheading,
                          fontWeight: FontWeight.w600,
                          color: tokens.ink,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: AppSpacingTokens.s8),
                      PlaySpotStatusPill(
                        label: status,
                        tone: isOpen
                            ? PlaySpotStatusTone.success
                            : PlaySpotStatusTone.neutral,
                      ),
                    ],
                  ),
                  if (meta.isNotEmpty) ...[
                    const SizedBox(height: AppSpacingTokens.s4),
                    if (rating > 0)
                      AppIconLabel(
                        leading: Icon(
                          Icons.star_rounded,
                          size: 12,
                          color: tokens.warning,
                        ),
                        leadingExtent: 12,
                        gap: AppSpacingTokens.s4,
                        label: meta,
                        variant: AppTextVariant.caption,
                        color: tokens.ink2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        expandLabel: true,
                      )
                    else
                      Expanded(
                        child: AppText(
                          text: meta,
                          variant: AppTextVariant.caption,
                          color: tokens.ink2,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  if (activityIcons.isNotEmpty) ...[
                    const SizedBox(height: AppSpacingTokens.s8),
                    Row(
                      children: [
                        for (final icon in activityIcons.take(4)) ...[
                          Icon(icon, size: 14, color: tokens.ink2),
                          const SizedBox(width: AppSpacingTokens.s4),
                        ],
                        const Spacer(),
                      ],
                    ),
                  ],
                  const SizedBox(height: AppSpacingTokens.s8),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: AlignmentDirectional.centerStart,
                          child: AppBaselineRow(
                            gap: AppSpacingTokens.s4,
                            children: [
                              PriceWidget(
                                amountText: priceText,
                                variant: KazmoMoneyVariant.amount,
                                color: tokens.accentText,
                              ),
                              AppText(
                                text: '/${AppStrings.hourUnit.tr()}',
                                variant: AppTextVariant.caption,
                                color: tokens.inkMuted,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (discountNote != null) ...[
                        const SizedBox(width: AppSpacingTokens.s8),
                        Flexible(
                          child: AppText(
                            text: discountNote ?? '',
                            variant: AppTextVariant.overline,
                            color: tokens.ink2,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.end,
                          ),
                        ),
                      ],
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

class SearchLoungeCard extends StatelessWidget {
  final LoungeModel lounge;

  const SearchLoungeCard({super.key, required this.lounge});

  @override
  Widget build(BuildContext context) {
    final isArabic = context.locale.languageCode == 'ar';
    final hasDiscount =
        lounge.isDiscountActive && lounge.discountPercentage > 0;
    final discountedPrice = hasDiscount
        ? lounge.pricePerHour * (1 - lounge.discountPercentage / 100)
        : lounge.pricePerHour;
    final city = lounge.city?.trim() ?? '';
    final area = city.isNotEmpty ? city : (lounge.location?.trim() ?? '');
    final heroTag = 'lounge_${lounge.id}_search';
    final discountNote = hasDiscount
        ? '${AppStrings.saveAmount.tr(args: ['${lounge.discountPercentage}%'])} \u00B7 '
              '${AppStrings.from.tr()} ${lounge.pricePerHour.toInt()} ${AppStrings.egp.tr()}'
        : null;

    return KazmoSearchLoungeCard(
      name: lounge.name,
      imageUrl: lounge.imageUrl,
      isOpen: lounge.isOpen,
      rating: lounge.rating,
      area: area,
      distance: lounge.getFormattedDistance(isArabic: isArabic),
      priceText: discountedPrice.toInt().toString(),
      originalPriceText: hasDiscount
          ? lounge.pricePerHour.toInt().toString()
          : null,
      discountNote: discountNote,
      heroTag: heroTag,
      activityIcons: [
        for (final key in lounge.categoryIcons.take(4)) _activityIcon(key),
      ],
      onTap: () {
        context.pushNamed(
          RouterKeys.loungeDetails,
          extra: {'lounge': lounge, 'heroTag': heroTag},
        );
      },
    );
  }

  IconData _activityIcon(String key) {
    final value = key.toLowerCase();
    if (value.contains('play') || value.contains('console')) {
      return Icons.sports_esports_outlined;
    }
    if (value.contains('pc') || value.contains('computer')) {
      return Icons.computer_outlined;
    }
    if (value.contains('vr')) {
      return Icons.view_in_ar_outlined;
    }
    return Icons.gamepad_outlined;
  }
}

class _Thumb extends StatelessWidget {
  final String? imageUrl;
  final String? heroTag;

  const _Thumb({this.imageUrl, this.heroTag});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final url = imageUrl?.trim();
    final image = SizedBox(
      width: AppComponentTokens.extent92,
      height: 92,
      child: ClipRRect(
        borderRadius: AppRadiusTokens.controlBorderRadius,
        child: url == null || url.isEmpty
            ? ColoredBox(
                color: tokens.surfaceSubtle,
                child: Icon(
                  Icons.sports_esports_outlined,
                  color: tokens.inkMuted,
                  size: 28,
                ),
              )
            : CachedNetworkImage(
                imageUrl: url,
                fit: BoxFit.cover,
                memCacheWidth: 280,
                fadeInDuration: const Duration(milliseconds: 120),
                placeholder: (context, url) =>
                    ColoredBox(color: tokens.surfaceSubtle),
                errorWidget: (context, url, error) => ColoredBox(
                  color: tokens.surfaceSubtle,
                  child: Icon(
                    Icons.sports_esports_outlined,
                    color: tokens.inkMuted,
                    size: 28,
                  ),
                ),
              ),
      ),
    );
    if (heroTag == null) return image;
    return Hero(tag: heroTag ?? '', child: image);
  }
}
