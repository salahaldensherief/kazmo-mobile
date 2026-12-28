import 'dart:ui' as ui;

import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../features/home/data/models/lounge_model.dart';
import '../../app_strings.dart';
import '../../theme/app_color_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../lounge/lounge_favorite_button.dart';
import '../text/app_text.dart';

/// Gaming-ticket lounge card matching the approved KAZMO ticket blueprint.
///
/// Geometry: top price stub (`44 px`), semicircular side notches + dashed tear
/// line at `y = 44`, angled-bottom lounge photo, circular favorite button over
/// the lower-end slope, chamfered bottom-end corner, and a two-row footer
/// (name + rating, location + distance).
class KazmoLoungeCard extends StatelessWidget {
  final String name;
  final String? imageUrl;
  final bool isOpen;
  final double rating;
  final String? location;
  final String? distance;
  final double price;
  final bool hasDiscount;
  final int? discountPercentage;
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
    this.discountPercentage,
    this.originalPriceText,
    this.discountNote,
    this.favoriteButton,
    this.heroTag,
    this.compact = false,
    this.onTap,
  });

  static const double _stubHeight = 44.0;
  static const double _notchRadius = 8.0;
  static const double _chamfer = 20.0;

  static String _formatPrice(double value) =>
      NumberFormat('#,##0.##', 'en').format(value);

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isRtl = Directionality.of(context) == ui.TextDirection.rtl;
    final statusLabel = isOpen
        ? AppStrings.openNow.tr()
        : AppStrings.closed.tr();
    final priceLabel = price <= 0
        ? AppStrings.priceOnRequest.tr()
        : '${AppStrings.from.tr()} ${_formatPrice(price)} ${AppStrings.egp.tr()}';
    final badgePercent = _resolveDiscountPercent();

    return RepaintBoundary(
      child: CustomPaint(
        foregroundPainter: _TicketBorderPainter(
          borderColor: isDark ? tokens.border : tokens.borderStrong,
          tearColor: isOpen
              ? tokens.accent.withValues(alpha: 0.6)
              : tokens.borderStrong,
          stubY: _stubHeight,
          notchRadius: _notchRadius,
          cornerRadius: AppRadiusTokens.card,
          chamfer: _chamfer,
          isRtl: isRtl,
        ),
        child: ClipPath(
          clipper: _TicketClipper(
            stubY: _stubHeight,
            notchRadius: _notchRadius,
            cornerRadius: AppRadiusTokens.card,
            chamfer: _chamfer,
            isRtl: isRtl,
          ),
          child: Material(
            color: tokens.surface,
            child: InkWell(
              onTap: onTap,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final photoSection = Stack(
                    clipBehavior: Clip.none,
                    fit: StackFit.expand,
                    children: [
                      ClipPath(
                        clipper: _SlantedPhotoClipper(isRtl: isRtl),
                        child: _LoungeImage(
                          imageUrl: imageUrl,
                          heroTag: heroTag,
                          isOpen: isOpen,
                          fallbackColor: isDark
                              ? tokens.canvas
                              : tokens.surfaceSubtle,
                        ),
                      ),
                      PositionedDirectional(
                        top: 0,
                        start: 0,
                        child: _TicketStatusTag(
                          label: statusLabel,
                          isOpen: isOpen,
                        ),
                      ),
                      if (favoriteButton != null)
                        PositionedDirectional(
                          bottom: -8,
                          end: 4,
                          child: favoriteButton ?? const SizedBox.shrink(),
                        ),
                    ],
                  );
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: constraints.hasBoundedHeight
                        ? MainAxisSize.max
                        : MainAxisSize.min,
                    children: [
                      _TicketPriceStub(
                        height: _stubHeight,
                        priceLabel: priceLabel,
                        isOpen: isOpen,
                        hasDiscount: hasDiscount && price > 0,
                        originalPriceText: originalPriceText,
                        discountPercent: badgePercent,
                      ),
                      const SizedBox(height: AppSpacingTokens.s4),
                      if (constraints.hasBoundedHeight)
                        Expanded(child: photoSection)
                      else
                        SizedBox(
                          height: compact ? 132 : 148,
                          child: photoSection,
                        ),
                      Padding(
                        padding: const EdgeInsetsDirectional.fromSTEB(
                          AppSpacingTokens.s12,
                          AppSpacingTokens.s8,
                          AppSpacingTokens.s12,
                          AppSpacingTokens.s12,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            _TitleRatingRow(
                              name: name,
                              rating: rating,
                              compact: compact,
                            ),
                            const SizedBox(height: AppSpacingTokens.s8),
                            _LocationDistanceRow(
                              location: location,
                              distance: distance,
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  String? _resolveDiscountPercent() {
    if (!hasDiscount) return null;
    if (discountPercentage != null && (discountPercentage ?? 0) > 0) {
      return '${discountPercentage ?? 0}%';
    }
    final note = discountNote;
    if (note == null) return null;
    final match = RegExp(r'(\d+%)').firstMatch(note);
    return match?.group(1);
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
              '${AppStrings.from.tr()} ${KazmoLoungeCard._formatPrice(lounge.pricePerHour)} ${AppStrings.egp.tr()}'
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
      discountPercentage: hasDiscount ? lounge.discountPercentage : null,
      originalPriceText: hasDiscount
          ? KazmoLoungeCard._formatPrice(lounge.pricePerHour)
          : null,
      discountNote: discountNote,
      heroTag: heroTag,
      compact: compact,
      onTap: onTap,
      favoriteButton: LoungeFavoriteButton(loungeId: lounge.id),
    );
  }
}

class _TicketPriceStub extends StatelessWidget {
  final double height;
  final String priceLabel;
  final bool isOpen;
  final bool hasDiscount;
  final String? originalPriceText;
  final String? discountPercent;

  const _TicketPriceStub({
    required this.height,
    required this.priceLabel,
    required this.isOpen,
    required this.hasDiscount,
    this.originalPriceText,
    this.discountPercent,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final showOriginal =
        hasDiscount &&
        originalPriceText != null &&
        (originalPriceText ?? '').isNotEmpty;
    final showBadge = hasDiscount && discountPercent != null;
    return Container(
      height: height,
      color: isOpen ? tokens.accentSoft : tokens.surfaceSubtle,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacingTokens.s8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 4,
            height: 18,
            decoration: BoxDecoration(
              color: isOpen ? tokens.accent : tokens.inkMuted,
              borderRadius: AppRadiusTokens.badgeBorderRadius,
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s4),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: AlignmentDirectional.centerStart,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  AppText(
                    text: priceLabel,
                    variant: AppTextVariant.label,
                    fontWeight: FontWeight.w700,
                    color: isOpen ? tokens.ink : tokens.ink2,
                    maxLines: 1,
                  ),
                  if (showOriginal) ...[
                    const SizedBox(width: AppSpacingTokens.s4),
                    AppText(
                      text: originalPriceText ?? '',
                      variant: AppTextVariant.overline,
                      fontWeight: FontWeight.w600,
                      color: tokens.ink2,
                      textDecoration: TextDecoration.lineThrough,
                      maxLines: 1,
                    ),
                  ],
                ],
              ),
            ),
          ),
          if (showBadge) ...[
            const SizedBox(width: AppSpacingTokens.s4),
            Container(
              height: 20,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacingTokens.s8,
              ),
              decoration: BoxDecoration(
                color: tokens.successSoft,
                borderRadius: AppRadiusTokens.pillBorderRadius,
                border: Border.all(
                  color: tokens.success.withValues(alpha: isDark ? 0.35 : 0.25),
                ),
              ),
              child: Directionality(
                textDirection: ui.TextDirection.ltr,
                child: AppText(
                  text: '-${discountPercent ?? ''}',
                  variant: AppTextVariant.overline,
                  fontWeight: FontWeight.w700,
                  color: tokens.success,
                  maxLines: 1,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TicketStatusTag extends StatelessWidget {
  final String label;
  final bool isOpen;

  const _TicketStatusTag({required this.label, required this.isOpen});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final foreground = isOpen ? tokens.success : tokens.ink2;
    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s8,
        AppSpacingTokens.s4,
        AppSpacingTokens.s12,
        AppSpacingTokens.s4,
      ),
      decoration: BoxDecoration(
        color: isDark
            ? tokens.canvas.withValues(alpha: 0.92)
            : tokens.surface.withValues(alpha: 0.94),
        borderRadius: const BorderRadiusDirectional.only(
          bottomEnd: Radius.circular(AppRadiusTokens.control),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: foreground,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s4),
          AppText(
            text: label,
            variant: AppTextVariant.overline,
            fontWeight: FontWeight.w700,
            color: foreground,
            maxLines: 1,
          ),
        ],
      ),
    );
  }
}

class _TitleRatingRow extends StatelessWidget {
  final String name;
  final double rating;
  final bool compact;

  const _TitleRatingRow({
    required this.name,
    required this.rating,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: AppText(
            text: name,
            variant: compact
                ? AppTextVariant.bodyStrong
                : AppTextVariant.subheading,
            fontWeight: FontWeight.w700,
            color: tokens.ink,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (rating > 0) ...[
          const SizedBox(width: AppSpacingTokens.s4),
          Directionality(
            textDirection: ui.TextDirection.ltr,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(Icons.star_rounded, size: 15, color: tokens.warning),
                const SizedBox(width: AppSpacingTokens.s4),
                AppText(
                  text: rating.toStringAsFixed(1),
                  variant: AppTextVariant.caption,
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                  maxLines: 1,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _LocationDistanceRow extends StatelessWidget {
  final String? location;
  final String? distance;

  const _LocationDistanceRow({this.location, this.distance});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final locationText = location?.trim() ?? '';
    final distanceText = distance?.trim() ?? '';
    if (locationText.isEmpty && distanceText.isEmpty) {
      return const SizedBox.shrink();
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (locationText.isNotEmpty)
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(Icons.location_on_outlined, size: 14, color: tokens.ink2),
                const SizedBox(width: AppSpacingTokens.s4),
                Expanded(
                  child: AppText(
                    text: locationText,
                    variant: AppTextVariant.caption,
                    color: tokens.ink2,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        if (locationText.isNotEmpty && distanceText.isNotEmpty)
          const SizedBox(width: AppSpacingTokens.s4),
        if (distanceText.isNotEmpty)
          Row(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(Icons.near_me_outlined, size: 14, color: tokens.ink2),
              const SizedBox(width: AppSpacingTokens.s4),
              AppText(
                text: distanceText,
                variant: AppTextVariant.caption,
                color: tokens.ink2,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
      ],
    );
  }
}

class _LoungeImage extends StatelessWidget {
  final String? imageUrl;
  final String? heroTag;
  final bool isOpen;
  final Color fallbackColor;

  const _LoungeImage({
    required this.imageUrl,
    required this.isOpen,
    required this.fallbackColor,
    this.heroTag,
  });

  static const _grayscaleMatrix = <double>[
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0.2126,
    0.7152,
    0.0722,
    0,
    0,
    0,
    0,
    0,
    1,
    0,
  ];

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim();
    Widget image = url == null || url.isEmpty
        ? _fallback(context)
        : CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.cover,
            memCacheWidth: 420,
            fadeInDuration: const Duration(milliseconds: 120),
            placeholder: (context, url) => ColoredBox(color: fallbackColor),
            errorWidget: (context, url, error) => _fallback(context),
          );
    if (!isOpen) {
      image = Opacity(
        opacity: 0.45,
        child: ColorFiltered(
          colorFilter: const ColorFilter.matrix(_grayscaleMatrix),
          child: image,
        ),
      );
    }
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
          size: 36,
          color: tokens.inkMuted,
        ),
      ),
    );
  }
}

Path _buildTicketPath(
  Size size, {
  required double stubY,
  required double notchRadius,
  required double cornerRadius,
  required double chamfer,
  required bool isRtl,
}) {
  final w = size.width;
  final h = size.height;
  final r = cornerRadius;
  final nr = notchRadius;
  final c = chamfer;

  final path = Path()
    ..moveTo(r, 0)
    ..lineTo(w - r, 0)
    ..quadraticBezierTo(w, 0, w, r)
    ..lineTo(w, stubY - nr)
    ..arcToPoint(
      Offset(w, stubY + nr),
      radius: Radius.circular(nr),
      clockwise: false,
    );

  if (!isRtl) {
    // Bottom-right chamfer in LTR
    path
      ..lineTo(w, h - c)
      ..lineTo(w - c, h)
      ..lineTo(r, h)
      ..quadraticBezierTo(0, h, 0, h - r);
  } else {
    // Bottom-left chamfer in RTL (matches kazmo.html)
    path
      ..lineTo(w, h - r)
      ..quadraticBezierTo(w, h, w - r, h)
      ..lineTo(c, h)
      ..lineTo(0, h - c);
  }

  path
    ..lineTo(0, stubY + nr)
    ..arcToPoint(
      Offset(0, stubY - nr),
      radius: Radius.circular(nr),
      clockwise: false,
    )
    ..lineTo(0, r)
    ..quadraticBezierTo(0, 0, r, 0)
    ..close();
  return path;
}

class _TicketClipper extends CustomClipper<Path> {
  final double stubY;
  final double notchRadius;
  final double cornerRadius;
  final double chamfer;
  final bool isRtl;

  const _TicketClipper({
    required this.stubY,
    required this.notchRadius,
    required this.cornerRadius,
    required this.chamfer,
    required this.isRtl,
  });

  @override
  Path getClip(Size size) => _buildTicketPath(
    size,
    stubY: stubY,
    notchRadius: notchRadius,
    cornerRadius: cornerRadius,
    chamfer: chamfer,
    isRtl: isRtl,
  );

  @override
  bool shouldReclip(covariant _TicketClipper oldClipper) =>
      stubY != oldClipper.stubY ||
      notchRadius != oldClipper.notchRadius ||
      cornerRadius != oldClipper.cornerRadius ||
      chamfer != oldClipper.chamfer ||
      isRtl != oldClipper.isRtl;
}

class _TicketBorderPainter extends CustomPainter {
  final Color borderColor;
  final Color tearColor;
  final double stubY;
  final double notchRadius;
  final double cornerRadius;
  final double chamfer;
  final bool isRtl;

  const _TicketBorderPainter({
    required this.borderColor,
    required this.tearColor,
    required this.stubY,
    required this.notchRadius,
    required this.cornerRadius,
    required this.chamfer,
    required this.isRtl,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final outline = _buildTicketPath(
      size,
      stubY: stubY,
      notchRadius: notchRadius,
      cornerRadius: cornerRadius,
      chamfer: chamfer,
      isRtl: isRtl,
    );
    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawPath(outline, borderPaint);

    // Dashed perforation between the two semicircular notches
    final tearPaint = Paint()
      ..color = tearColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    const dash = 4.0;
    const gap = 4.0;
    var x = notchRadius + 4.0;
    final maxX = size.width - notchRadius - 4.0;
    while (x < maxX) {
      final endX = (x + dash).clamp(x, maxX);
      canvas.drawLine(Offset(x, stubY), Offset(endX, stubY), tearPaint);
      x += dash + gap;
    }
  }

  @override
  bool shouldRepaint(covariant _TicketBorderPainter oldDelegate) =>
      borderColor != oldDelegate.borderColor ||
      tearColor != oldDelegate.tearColor ||
      stubY != oldDelegate.stubY ||
      isRtl != oldDelegate.isRtl;
}

class _SlantedPhotoClipper extends CustomClipper<Path> {
  final bool isRtl;

  const _SlantedPhotoClipper({required this.isRtl});

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0);
    if (isRtl) {
      // Matches kazmo.html polygon(0 0, 100% 0, 100% 100%, 0 84%)
      path
        ..lineTo(w, h)
        ..lineTo(0, h * 0.84);
    } else {
      // Mirrored in LTR so the slope sits under the bottom-right heart button
      path
        ..lineTo(w, h * 0.84)
        ..lineTo(0, h);
    }
    return path..close();
  }

  @override
  bool shouldReclip(covariant _SlantedPhotoClipper oldClipper) =>
      isRtl != oldClipper.isRtl;
}
