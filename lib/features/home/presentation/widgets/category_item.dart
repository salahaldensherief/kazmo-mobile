import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_elevation_tokens.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/widgets/animations/play_spot_pressable.dart';
import '../../../../art_core/widgets/text/app_text.dart';
import '../../../../art_core/widgets/text/font_manager.dart';

/// Visual Game & Activity Cover Poster Card for Home discovery.
///
/// Renders the Supabase-managed cover [imageUrl] with instant bundled artwork
/// fallback per activity archetype, bottom contrast gradient, and Royal Cobalt
/// active selection ring + check badge.
class CategoryItem extends StatelessWidget {
  const CategoryItem({
    super.key,
    required this.name,
    required this.icon,
    this.imageUrl,
    this.isSelected = false,
    this.onTap,
  });

  final String name;
  final IconData icon;
  final String? imageUrl;
  final bool isSelected;
  final VoidCallback? onTap;

  static const String _catBase = 'assets/images/categories';

  String _resolveFallbackCover(String label) {
    final lower = label.toLowerCase();
    if (lower.contains('fc') ||
        lower.contains('fifa') ||
        lower.contains('football') ||
        lower.contains('فيفا') ||
        lower.contains('كورة')) {
      return '$_catBase/cat_ea_fc.jpg';
    }
    if (lower.contains('tekken') ||
        lower.contains('mortal') ||
        lower.contains('fight') ||
        lower.contains('تيكن')) {
      return '$_catBase/cat_tekken.jpg';
    }
    if (lower.contains('card') ||
        lower.contains('كوتشينة') ||
        lower.contains('استيميشن') ||
        lower.contains('دومينو') ||
        lower.contains('board')) {
      return '$_catBase/cat_cards.jpg';
    }
    if (lower.contains('billiard') ||
        lower.contains('pool') ||
        lower.contains('snooker') ||
        lower.contains('بلياردو')) {
      return '$_catBase/cat_billiards.jpg';
    }
    if (lower.contains('pc') ||
        lower.contains('valorant') ||
        lower.contains('esport') ||
        lower.contains('فالورانت') ||
        lower.contains('كمبيوتر')) {
      return '$_catBase/cat_pc_esports.jpg';
    }
    return '$_catBase/cat_ps5_vip.jpg';
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final remoteUrl = imageUrl?.trim();
    final fallbackAsset = _resolveFallbackCover(name);
    final radius = BorderRadius.circular(AppRadiusTokens.dialog);

    return PlaySpotPressable(
      pressedScale: 0.95,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: radius,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            width: AppComponentTokens.extent104,
            height: AppComponentTokens.extent118,
            decoration: BoxDecoration(
              borderRadius: radius,
              border: Border.all(
                color: isSelected ? colors.accent : colors.border,
                width: isSelected ? 2.2 : 1,
              ),
              boxShadow: isSelected
                  ? AppElevationTokens.shadowCard
                  : AppElevationTokens.shadowCard,
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadiusTokens.card),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // 1. Game / Activity Cover Artwork
                  if (remoteUrl != null && remoteUrl.startsWith('http'))
                    CachedNetworkImage(
                      imageUrl: remoteUrl,
                      fit: BoxFit.cover,
                      memCacheWidth: 260,
                      memCacheHeight: 280,
                      placeholder: (_, _) =>
                          Image.asset(fallbackAsset, fit: BoxFit.cover),
                      errorWidget: (_, _, _) =>
                          Image.asset(fallbackAsset, fit: BoxFit.cover),
                    )
                  else
                    Image.asset(fallbackAsset, fit: BoxFit.cover),

                  // 2. Editorial Bottom Contrast Scrim
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          stops: const [0.25, 0.65, 1.0],
                          colors: [
                            Colors.transparent,
                            AppArtworkColors.midnight.withValues(alpha: 0.35),
                            AppArtworkColors.heroNavy.withValues(alpha: 0.90),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // 3. Selected Checkmark Badge
                  if (isSelected)
                    PositionedDirectional(
                      top: AppComponentTokens.extent7,
                      end: AppComponentTokens.extent7,
                      child: Container(
                        width: AppComponentTokens.extent22,
                        height: AppComponentTokens.extent22,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: colors.accent,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 1.5),
                        ),
                        child: Icon(
                          Icons.check_rounded,
                          size: AppComponentTokens.extent13,
                          color: colors.onAccent,
                        ),
                      ),
                    ),

                  // 4. Clean Bottom Title Label
                  PositionedDirectional(
                    start: AppComponentTokens.extent8,
                    end: AppComponentTokens.extent8,
                    bottom: AppComponentTokens.extent8,
                    child: AppText(
                      text: name,
                      fontFamily: FontsManager.arabicFontFamily,
                      variant: AppTextVariant.caption,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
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
