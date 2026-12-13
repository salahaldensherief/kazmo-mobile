import 'package:flutter/material.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

/// Wrapped amenity pills: 28 px tall, pill radius, `surface` fill and 1 px
/// `border` outline.
class LoungeAmenities extends StatelessWidget {
  final List<String> amenities;

  const LoungeAmenities({super.key, required this.amenities});

  @override
  Widget build(BuildContext context) {
    if (amenities.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: AppSpacingTokens.s8,
      runSpacing: AppSpacingTokens.s8,
      children: [for (final amenity in amenities) _AmenityPill(label: amenity)],
    );
  }
}

class _AmenityPill extends StatelessWidget {
  final String label;

  const _AmenityPill({required this.label});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Container(
      height: 28,
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacingTokens.s12,
      ),
      alignment: AlignmentDirectional.center,
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: AppRadiusTokens.pillBorderRadius,
        border: Border.all(color: tokens.border),
      ),
      child: AppText(
        text: label,
        variant: AppTextVariant.caption,
        color: tokens.ink2,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}
