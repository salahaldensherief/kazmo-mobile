import 'dart:async';
import 'package:kazmo/art_core/theme/app_elevation_tokens.dart';
import 'room_media.dart';
import 'room_visual.dart';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_radius_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/utils/extensions/date_time_extensions.dart';
import 'package:kazmo/art_core/widgets/navigation/kazmo_hero_overlay_button.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/features/favorites/presentation/favorites_cubit.dart';
import 'package:kazmo/features/favorites/presentation/favorites_state.dart';
import 'package:kazmo/features/home/data/models/lounge_model.dart';
import 'package:kazmo/features/lounge_details/presentation/lounge_details/widgets/lounge_gallery_action.dart';
import 'package:kazmo/features/lounge_details/presentation/widgets/lounge_share.dart';

/// Photo hero for the lounge details screen with the back, share and
/// favourite overlay actions plus the name, hours and rating block.
class LoungeDetailsHero extends StatelessWidget {
  static const double height = 256;

  final Widget footer;
  final LoungeModel lounge;
  final VoidCallback? onReviews;
  final String? heroTag;

  const LoungeDetailsHero({
    super.key,
    required this.lounge,
    required this.footer,
    this.onReviews,
    this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    final images = lounge.galleryImages;
    final imageUrl = images.isNotEmpty
        ? images.first
        : (lounge.imageUrl.trim().isEmpty ? null : lounge.imageUrl);
    final localeCode = context.locale.languageCode;
    final opens = lounge.opensAt.toAppTimeString(locale: localeCode).trim();
    final closes = lounge.closesAt.toAppTimeString(locale: localeCode).trim();
    final hasHours = opens.isNotEmpty && closes.isNotEmpty;
    final location = [
      (lounge.location ?? lounge.city ?? '').trim(),
      lounge.getFormattedDistance(isArabic: localeCode == 'ar'),
    ].where((s) => s.isNotEmpty).join(' · ');
    final topInset = MediaQuery.paddingOf(context).top;
    final hasOffer = lounge.isDiscountActive && lounge.discountPercentage > 0;
    final heroHeight =
        height +
        topInset +
        (MediaQuery.textScalerOf(context).scale(1) > 1.3
            ? AppSpacingTokens.s48
            : 0);

    final heroPhotoStack = SizedBox(
      height: heroHeight + AppSpacingTokens.s32,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _HeroPhoto(
            imageUrl: imageUrl,
            lounge: lounge,
            heroTag: heroTag,
            hasGallery: images.isNotEmpty,
          ),
          const _HeroScrim(),
          PositionedDirectional(
            top: topInset + AppSpacingTokens.s12,
            start: AppSpacingTokens.s12,
            end: AppSpacingTokens.s12,
            child: Row(
              children: [
                KazmoHeroOverlayButton(
                  icon: Icons.arrow_back_rounded,
                  semanticLabel: MaterialLocalizations.of(
                    context,
                  ).backButtonTooltip,
                  onTap: () => Navigator.of(context).maybePop(),
                ),
                const Spacer(),
                KazmoHeroOverlayButton(
                  icon: Icons.share_outlined,
                  semanticLabel: AppStrings.shareLink.tr(),
                  onTap: () => unawaited(shareLounge(lounge)),
                ),
                const SizedBox(width: AppSpacingTokens.s8),
                _HeroFavoriteButton(loungeId: lounge.id),
              ],
            ),
          ),
          PositionedDirectional(
            start: AppSpacingTokens.s16,
            end: AppSpacingTokens.s16,
            bottom: AppSpacingTokens.s32 + AppSpacingTokens.s8,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (location.isNotEmpty)
                  AppText(
                    text: location,
                    variant: AppTextVariant.overline,
                    color: Colors.white.withValues(alpha: 0.82),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                const SizedBox(height: AppSpacingTokens.s4),
                AppText(
                  text: lounge.name,
                  variant: AppTextVariant.display,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacingTokens.s8),
                Row(
                  children: [
                    if (hasHours)
                      Flexible(
                        child: AppText(
                          text: '${AppStrings.openHours.tr()} $opens – $closes',
                          variant: AppTextVariant.caption,
                          fontWeight: FontWeight.w600,
                          color: Colors.white.withValues(alpha: 0.9),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    if (hasHours && lounge.rating > 0)
                      Padding(
                        padding: const EdgeInsetsDirectional.symmetric(
                          horizontal: AppSpacingTokens.s8,
                        ),
                        child: AppText(
                          text: '·',
                          variant: AppTextVariant.caption,
                          color: Colors.white.withValues(alpha: 0.9),
                        ),
                      ),
                    if (lounge.rating > 0)
                      InkWell(
                        onTap: onReviews,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(
                            minHeight: AppSpacingTokens.s48,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.star_rounded,
                                size: 15,
                                color: AppColorTokens.dark.warning,
                              ),
                              const SizedBox(width: AppSpacingTokens.s4),
                              AppText(
                                text: lounge.rating.toStringAsFixed(1),
                                variant: AppTextVariant.caption,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                                textDirection: TextDirection.ltr,
                              ),
                              if ((lounge.totalReviews ?? 0) > 0) ...[
                                const SizedBox(width: AppSpacingTokens.s4),
                                AppText(
                                  text: '(${lounge.totalReviews})',
                                  variant: AppTextVariant.caption,
                                  color: Colors.white.withValues(alpha: 0.78),
                                  textDirection: TextDirection.ltr,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final isArabic = localeCode == "ar";
    final colors = AppColorTokens.of(context);
    final discountTitle = lounge.getDiscountTitle(isArabic)?.trim();
    final tint = Color.alphaBlend(
      colors.accent.withValues(alpha: .11),
      colors.canvas,
    );
    return Stack(
      children: [
        heroPhotoStack,
        Padding(
          padding: EdgeInsets.only(top: heroHeight - AppSpacingTokens.s4),
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [tint, colors.canvas],
                stops: const [0, .95],
              ),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(AppRadiusTokens.heroBottom),
              ),
              border: Border(
                top: BorderSide(color: colors.accent.withValues(alpha: .18)),
              ),
              boxShadow: [
                AppElevationTokens.shadowBarLight.first.copyWith(
                  color: colors.scrim.withValues(alpha: .22),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.fromSTEB(
                AppSpacingTokens.s16,
                AppSpacingTokens.s8,
                AppSpacingTokens.s16,
                0,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (hasOffer) ...[
                    const SizedBox(height: AppSpacingTokens.s8),
                    _HeroOfferDock(
                      percentage: lounge.discountPercentage,
                      title: (discountTitle != null && discountTitle.isNotEmpty)
                          ? discountTitle
                          : AppStrings.activeOffer.tr(),
                      subtitle: AppStrings.getDiscountNow.tr(
                        args: ['${lounge.discountPercentage}'],
                      ),
                    ),
                    const SizedBox(height: AppSpacingTokens.s8),
                  ],
                  footer,
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _HeroOfferDock extends StatelessWidget {
  final int percentage;
  final String title;
  final String subtitle;

  const _HeroOfferDock({
    required this.percentage,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s12,
        vertical: AppSpacingTokens.s12,
      ),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: AppRadiusTokens.cardBorderRadius,
        border: Border.all(color: isDark ? tokens.accentBorder : tokens.border),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: tokens.accent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.auto_awesome_rounded,
                  size: 13,
                  color: tokens.onAccent,
                ),
                const SizedBox(width: AppSpacingTokens.s4),
                AppText(
                  text: '-$percentage%',
                  variant: AppTextVariant.caption,
                  fontWeight: FontWeight.w700,
                  color: tokens.onAccent,
                  textDirection: TextDirection.ltr,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: title,
                  variant: AppTextVariant.label,
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: AppSpacingTokens.s4),
                AppText(
                  text: subtitle,
                  variant: AppTextVariant.caption,
                  color: tokens.ink2,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroFavoriteButton extends StatelessWidget {
  final String loungeId;

  const _HeroFavoriteButton({required this.loungeId});

  @override
  Widget build(BuildContext context) {
    final favoritesCubit = context.read<FavoritesCubit?>();
    if (favoritesCubit == null) {
      return KazmoHeroOverlayButton(
        icon: Icons.favorite_border_rounded,
        semanticLabel: AppStrings.favorite.tr(),
        onTap: null,
      );
    }
    return BlocSelector<FavoritesCubit, FavoritesState, bool>(
      bloc: favoritesCubit,
      selector: (state) => state.favoriteIds.contains(loungeId),
      builder: (context, isFavorite) => KazmoHeroOverlayButton(
        icon: isFavorite
            ? Icons.favorite_rounded
            : Icons.favorite_border_rounded,
        semanticLabel: AppStrings.favorite.tr(),
        onTap: () => favoritesCubit.toggleFavorite(loungeId),
      ),
    );
  }
}

class _HeroPhoto extends StatelessWidget {
  final String? imageUrl;
  final LoungeModel lounge;
  final String? heroTag;
  final bool hasGallery;

  const _HeroPhoto({
    required this.lounge,
    required this.hasGallery,
    this.imageUrl,
    this.heroTag,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final url = imageUrl;
    final photo = url == null
        ? _fallback(tokens)
        : CachedNetworkImage(
            imageUrl: url,
            fit: BoxFit.cover,
            memCacheWidth: 960,
            fadeInDuration: const Duration(milliseconds: 120),
            placeholder: (context, value) => _fallback(tokens),
            errorWidget: (context, value, error) => _fallback(tokens),
          );
    final tag = heroTag;
    final content = tag == null ? photo : Hero(tag: tag, child: photo);
    if (!hasGallery) return content;
    return Semantics(
      button: true,
      label: AppStrings.viewPhotos.tr(),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => LoungeGalleryAction.openGallery(context, lounge, heroTag),
        child: content,
      ),
    );
  }

  Widget _fallback(AppColorTokens tokens) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: AlignmentDirectional(.65, -.1),
          radius: .88,
          colors: [
            tokens.accentText,
            tokens.accentPress,
            AppColorTokens.dark.canvas,
          ],
          stops: const [0, .38, 1],
        ),
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            end: -AppSpacingTokens.s8,
            top: AppSpacingTokens.s32,
            bottom: AppSpacingTokens.s48 + AppSpacingTokens.s32,
            child: AspectRatio(
              aspectRatio: 1,
              child: CustomPaint(
                painter: _ControllerLighting(tokens),
                child: Transform.rotate(
                  angle: -.28,
                  child: const RoomMedia(visual: RoomVisual.playstation),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroScrim extends StatelessWidget {
  const _HeroScrim();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.zero,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0, 0.45, 1],
          colors: [
            Colors.black.withValues(alpha: 0.4),
            Colors.black.withValues(alpha: 0.08),
            Colors.black.withValues(alpha: 0.88),
          ],
        ),
      ),
    );
  }
}

/// Decorative lighting is confined to the fallback artwork, never venue photos.
class _ControllerLighting extends CustomPainter {
  const _ControllerLighting(this.colors);
  final AppColorTokens colors;
  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.shortestSide;
    final center = size.center(Offset.zero);
    final shadow = Rect.fromCenter(
      center: center + Offset(0, unit * .42),
      width: unit * .88,
      height: unit * .13,
    );
    canvas.save();
    canvas.translate(shadow.center.dx, shadow.center.dy);
    canvas.scale(1, shadow.height / shadow.width);
    canvas.drawCircle(
      Offset.zero,
      shadow.width / 2,
      Paint()
        ..shader =
            RadialGradient(
              colors: [
                colors.scrim.withValues(alpha: .9),
                colors.scrim.withValues(alpha: 0),
              ],
            ).createShader(
              Rect.fromCircle(center: Offset.zero, radius: shadow.width / 2),
            ),
    );
    canvas.restore();
    canvas.save();
    canvas.translate(center.dx, center.dy);
    canvas.rotate(-.35);
    final stroke = Paint()..style = PaintingStyle.stroke;
    for (final scale in [.56, .69, .82]) {
      final ring = Rect.fromCenter(
        center: Offset.zero,
        width: unit * scale * 2,
        height: unit * scale * 1.35,
      );
      stroke.shader = LinearGradient(
        colors: [
          colors.accent.withValues(alpha: 0),
          colors.onAccent.withValues(alpha: .44),
          colors.accent.withValues(alpha: .08),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ).createShader(ring);
      canvas.drawOval(ring, stroke);
    }
    for (final point in [
      Offset(unit * .49, -unit * .18),
      Offset(-unit * .37, -unit * .39),
      Offset(-unit * .49, unit * .18),
    ]) {
      final halo = Rect.fromCircle(center: point, radius: AppSpacingTokens.s12);
      canvas.drawCircle(
        point,
        halo.width / 2,
        Paint()
          ..shader = RadialGradient(
            colors: [
              colors.onAccent.withValues(alpha: .82),
              colors.accent.withValues(alpha: 0),
            ],
          ).createShader(halo),
      );
      canvas.drawCircle(
        point,
        AppSpacingTokens.s4 / 2,
        Paint()..color = colors.onAccent,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ControllerLighting oldDelegate) =>
      colors != oldDelegate.colors;
}
