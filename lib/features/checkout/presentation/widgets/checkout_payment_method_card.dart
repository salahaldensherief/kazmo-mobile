import 'package:flutter/material.dart';

import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/controls/kazmo_toggle.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

/// Brand mark shown inside the 38 x 38 payment badge.
enum CheckoutMethodBadge { vodafoneCash, instaPay, cash }

/// Selectable KAZMO payment method card: 12 px padding, 38 x 38 logo badge,
/// title/subtitle pair and a radio control. Selected uses a 2 px accent border
/// with an `accentSoft` fill.
class CheckoutPaymentMethodCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final CheckoutMethodBadge badge;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  const CheckoutPaymentMethodCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.selected,
    required this.onTap,
    this.enabled = true,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return PlaySpotSurfaceCard(
      padding: const EdgeInsets.all(AppSpacingTokens.s12),
      selected: selected,
      backgroundColor: selected ? tokens.accentSoft : tokens.surface,
      onTap: onTap,
      child: Opacity(
        opacity: enabled ? 1 : 0.55,
        child: Row(
          children: [
            _MethodBadge(kind: badge),
            const SizedBox(width: AppSpacingTokens.s12),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AppText(
                    text: title,
                    variant: AppTextVariant.bodyStrong,
                    color: tokens.ink,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: AppSpacingTokens.s4),
                  AppText(
                    text: subtitle,
                    variant: AppTextVariant.caption,
                    color: enabled ? tokens.ink2 : tokens.warning,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: AppSpacingTokens.s12),
            KazmoToggle(
              kind: KazmoToggleKind.radio,
              value: selected,
              onChanged: enabled ? (_) => onTap() : null,
            ),
          ],
        ),
      ),
    );
  }
}

class _MethodBadge extends StatelessWidget {
  final CheckoutMethodBadge kind;

  const _MethodBadge({required this.kind});

  /// Documented Vodafone Cash brand constant.
  static const Color _vodafoneRed = AppArtworkColors.vodafone;

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final (Color background, Color foreground, String label) = switch (kind) {
      CheckoutMethodBadge.vodafoneCash => (_vodafoneRed, Colors.white, 'VF'),
      CheckoutMethodBadge.instaPay => (tokens.accentSoft, tokens.accent, 'IP'),
      CheckoutMethodBadge.cash => (tokens.successSoft, tokens.success, ''),
    };

    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadiusTokens.control),
      ),
      child: kind == CheckoutMethodBadge.cash
          ? Icon(Icons.payments_outlined, size: 18, color: foreground)
          : AppText(
              text: label,
              variant: AppTextVariant.overline,
              fontWeight: FontWeight.w700,
              color: foreground,
            ),
    );
  }
}
