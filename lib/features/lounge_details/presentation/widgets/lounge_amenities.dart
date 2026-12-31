import 'package:flutter/material.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_radius_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';

/// Wrapped amenity pills: 28 px tall, pill radius, `surface` fill, 1 px
/// `border` outline, and leading glyph matching `screens-3x`.
class LoungeAmenities extends StatelessWidget {
  final List<String> amenities;
  final bool leadingCheck;

  const LoungeAmenities({
    super.key,
    required this.amenities,
    this.leadingCheck = false,
  });

  @override
  Widget build(BuildContext context) {
    if (amenities.isEmpty) return const SizedBox.shrink();
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: AppSpacingTokens.s8,
      runSpacing: AppSpacingTokens.s8,
      children: [
        for (final amenity in amenities)
          _AmenityPill(label: amenity, leadingCheck: leadingCheck),
      ],
    );
  }
}

class _AmenityPill extends StatelessWidget {
  final String label;
  final bool leadingCheck;

  const _AmenityPill({required this.label, required this.leadingCheck});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Container(
      constraints: const BoxConstraints(minHeight: AppSpacingTokens.s32),
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacingTokens.s12,
      ),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: AppRadiusTokens.pillBorderRadius,
        border: Border.all(color: tokens.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            leadingCheck ? Icons.check_rounded : _iconForAmenity(label),
            size: AppSpacingTokens.s16,
            color: leadingCheck ? tokens.success : tokens.accentText,
          ),
          const SizedBox(width: AppSpacingTokens.s4),
          Flexible(
            child: AppText(
              text: label,
              variant: AppTextVariant.caption,
              fontWeight: FontWeight.w600,
              color: tokens.ink2,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  static IconData _iconForAmenity(String label) {
    final lower = label.toLowerCase();
    if (lower.contains('wifi') || lower.contains('واي')) {
      return Icons.wifi_rounded;
    }
    if (lower.contains('caf') ||
        lower.contains('coffee') ||
        lower.contains('كافي') ||
        lower.contains('مشروب')) {
      return Icons.coffee_outlined;
    }
    if (lower.contains('a/c') ||
        lower == 'ac' ||
        lower.contains('air condition') ||
        lower.contains('تكييف')) {
      return Icons.ac_unit_rounded;
    }
    if (lower.contains('park') || lower.contains('جراج')) {
      return Icons.local_parking_rounded;
    }
    if (lower.contains('sound') || lower.contains('صوت')) {
      return Icons.graphic_eq_rounded;
    }
    if (lower.contains('screen') || lower.contains('شاشة')) {
      return Icons.tv_rounded;
    }
    return Icons.sports_esports_outlined;
  }
}
