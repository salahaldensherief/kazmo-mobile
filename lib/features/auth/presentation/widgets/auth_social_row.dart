import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/assets_manager.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:playspot/art_core/widgets/layout/app_icon_label.dart';
import 'package:playspot/art_core/widgets/svg_icon/svg_icon_widget.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

class AuthSocialRow extends StatelessWidget {
  final VoidCallback? googleOnTap;
  final VoidCallback? facebookOnTap;

  const AuthSocialRow({super.key, this.googleOnTap, this.facebookOnTap});

  @override
  Widget build(BuildContext context) {
    final google = _SocialButton(
      asset: AssetsManager.google,
      label: AppStrings.googleLabel.tr(),
      onTap: googleOnTap,
    );
    final facebook = _SocialButton(
      asset: AssetsManager.facebook,
      label: AppStrings.facebookLabel.tr(),
      onTap: facebookOnTap,
    );
    return LayoutBuilder(
      builder: (context, c) {
        final labelWidth =
            MediaQuery.textScalerOf(
              context,
            ).scale(AppTypographyTokens.labelSize) *
            5;
        if (c.maxWidth <
            2 * (labelWidth + AppComponentTokens.minHitTarget) +
                AppSpacingTokens.s12) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              google,
              const SizedBox(height: AppSpacingTokens.s8),
              facebook,
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: google),
            const SizedBox(width: AppSpacingTokens.s12),
            Expanded(child: facebook),
          ],
        );
      },
    );
  }
}

class _SocialButton extends StatelessWidget {
  final String asset;
  final String label;
  final VoidCallback? onTap;

  const _SocialButton({required this.asset, required this.label, this.onTap});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadiusTokens.controlBorderRadius,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppComponentTokens.minHitTarget,
          ),
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: AppRadiusTokens.controlBorderRadius,
            border: Border.all(color: tokens.borderControl),
          ),
          child: AppIconLabel(
            leading: SvgIconWidget(
              path: asset,
              height: 18,
              width: 18,
              matchTextDirection: false,
            ),
            leadingExtent: 18,
            label: label,
            variant: AppTextVariant.label,
            fontWeight: FontWeight.w600,
            color: tokens.ink,
            gap: AppSpacingTokens.s8,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            expandLabel: true,
            mainAxisAlignment: MainAxisAlignment.center,
          ),
        ),
      ),
    );
  }
}
