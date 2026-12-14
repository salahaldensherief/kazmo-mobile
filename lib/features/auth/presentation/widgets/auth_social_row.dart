import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/assets_manager.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/svg_icon/svg_icon_widget.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

class AuthSocialRow extends StatelessWidget {
  final VoidCallback? googleOnTap;
  final VoidCallback? facebookOnTap;

  const AuthSocialRow({super.key, this.googleOnTap, this.facebookOnTap});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _SocialButton(
            asset: AssetsManager.google,
            label: AppStrings.googleLabel.tr(),
            onTap: googleOnTap,
          ),
        ),
        const SizedBox(width: AppSpacingTokens.s12),
        Expanded(
          child: _SocialButton(
            asset: AssetsManager.facebook,
            label: AppStrings.facebookLabel.tr(),
            color: const Color(0xFF1877F2),
            onTap: facebookOnTap,
          ),
        ),
      ],
    );
  }
}

class _SocialButton extends StatelessWidget {
  final String asset;
  final String label;
  final Color? color;
  final VoidCallback? onTap;

  const _SocialButton({
    required this.asset,
    required this.label,
    this.color,
    this.onTap,
  });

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
          height: 48,
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: AppRadiusTokens.controlBorderRadius,
            border: Border.all(color: tokens.borderControl),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SvgIconWidget(
                path: asset,
                height: 18,
                width: 18,
                matchTextDirection: false,
              ),
              const SizedBox(width: AppSpacingTokens.s8),
              Flexible(
                child: AppText(
                  text: label,
                  variant: AppTextVariant.label,
                  fontWeight: FontWeight.w600,
                  color: color ?? tokens.ink,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
