import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/widgets/images/app_images.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_component_tokens.dart';
import 'package:kazmo/art_core/theme/app_radius_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import '../../data/models/promo_model.dart';

class PromoCard extends StatelessWidget {
  final PromoModel promo;
  final VoidCallback? onTap;

  const PromoCard({super.key, required this.promo, this.onTap});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final isArabic = context.locale.languageCode == 'ar';
    final imageUrl = promo.imageUrl?.trim() ?? '';
    final hasImage = imageUrl.isNotEmpty;
    final rawTag = promo.getTag(isArabic).trim();
    final tag =
        (rawTag == 'عرض محدود' ||
            rawTag.toLowerCase() == 'limited offer')
        ? AppStrings.limitedOffer.tr()
        : rawTag;
    final title = promo.getTitle(isArabic);

    final colors = promo.colors;
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: AppRadiusTokens.cardBorderRadius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: colors,
                  begin: AlignmentDirectional.topStart,
                  end: AlignmentDirectional.bottomEnd,
                ),
              ),
            ),
            PositionedDirectional(
              end: -AppSpacingTokens.s16,
              bottom: -AppSpacingTokens.s20,
              child: ExcludeSemantics(
                child: Icon(
                  promo.icon,
                  size: AppComponentTokens.promoBannerHeight,
                  color: tokens.onAccent.withValues(alpha: 0.20),
                ),
              ),
            ),
            if (hasImage)
              AppImage(
                urlImg: imageUrl,
                fit: BoxFit.cover,
                borderRadius: 0,
                placeholderWidget: const SizedBox.shrink(),
                errorWidget: const SizedBox.shrink(),
              ),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: AlignmentDirectional.centerStart,
                  end: AlignmentDirectional.centerEnd,
                  colors: [
                    tokens.scrim.withValues(alpha: 0.68),
                    tokens.scrim.withValues(alpha: 0.22),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppSpacingTokens.s16),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (tag.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpacingTokens.s8,
                        vertical: AppSpacingTokens.s4,
                      ),
                      decoration: BoxDecoration(
                        color: tokens.scrim,
                        borderRadius: AppRadiusTokens.controlBorderRadius,
                      ),
                      child: AppText(
                        text: tag,
                        variant: AppTextVariant.overline,
                        color: tokens.onAccent,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(height: AppSpacingTokens.s8),
                  ],
                  if (title.isNotEmpty)
                    Flexible(
                      child: AppText(
                        text: title,
                        variant: AppTextVariant.heading,
                        fontWeight: FontWeight.w700,
                        color: tokens.onAccent,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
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
