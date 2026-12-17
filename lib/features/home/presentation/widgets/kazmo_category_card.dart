import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_radius_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/text/app_text.dart';

/// Compact KAZMO activity category card used by the Home discovery grid.
///
/// The card is a flat, bordered photo tile: a dark scrim keeps the bottom label
/// readable, and a translucent pill on the top-start edge carries the activity
/// glyph (a check when the category filter is active).
class KazmoCategoryCard extends StatelessWidget {
  final String name;
  final IconData icon;
  final String? imageUrl;
  final bool selected;
  final VoidCallback? onTap;

  const KazmoCategoryCard({
    super.key,
    required this.name,
    required this.icon,
    this.imageUrl,
    this.selected = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final radius = AppRadiusTokens.cardBorderRadius;
    final label = name.trim();

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: Container(
            decoration: BoxDecoration(
              color: tokens.surfaceSubtle,
              borderRadius: radius,
              border: Border.all(
                color: selected ? tokens.accent : tokens.border,
                width: selected ? 2 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _CategoryPhoto(
                  imageUrl: imageUrl,
                  icon: icon,
                  fallbackColor: tokens.live,
                  accentColor: tokens.accent,
                ),
                const _Scrim(),
                PositionedDirectional(
                  top: AppSpacingTokens.s8,
                  start: AppSpacingTokens.s8,
                  child: _GlyphPill(
                    icon: selected ? Icons.check_rounded : icon,
                  ),
                ),
                PositionedDirectional(
                  start: AppSpacingTokens.s8,
                  end: AppSpacingTokens.s8,
                  bottom: AppSpacingTokens.s8,
                  child: AppText(
                    text: label,
                    variant: AppTextVariant.label,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryPhoto extends StatelessWidget {
  final String? imageUrl;
  final IconData icon;
  final Color fallbackColor;
  final Color accentColor;

  const _CategoryPhoto({
    required this.imageUrl,
    required this.icon,
    required this.fallbackColor,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim();
    if (url == null || url.isEmpty) return _fallback();
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      memCacheWidth: 420,
      fadeInDuration: const Duration(milliseconds: 120),
      placeholder: (context, value) => _fallback(),
      errorWidget: (context, value, error) => _fallback(),
    );
  }

  Widget _fallback() {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fallbackColor,
        gradient: LinearGradient(
          begin: AlignmentDirectional.topStart,
          end: AlignmentDirectional.bottomEnd,
          colors: [
            Color.lerp(fallbackColor, accentColor, 0.28) ?? fallbackColor,
            fallbackColor,
          ],
        ),
      ),
      child: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Padding(
          padding: const EdgeInsetsDirectional.only(end: AppSpacingTokens.s12),
          child: Icon(
            icon,
            size: 42,
            color: Colors.white.withValues(alpha: 0.14),
          ),
        ),
      ),
    );
  }
}

class _Scrim extends StatelessWidget {
  const _Scrim();

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.35, 1.0],
          colors: [Colors.transparent, Colors.black87],
        ),
      ),
    );
  }
}

class _GlyphPill extends StatelessWidget {
  final IconData icon;

  const _GlyphPill({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.13),
        borderRadius: AppRadiusTokens.pillBorderRadius,
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      child: Icon(icon, size: 12, color: Colors.white),
    );
  }
}
