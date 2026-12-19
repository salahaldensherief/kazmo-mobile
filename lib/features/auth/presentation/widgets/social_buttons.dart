import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/assets_manager.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/widgets/svg_icon/svg_icon_widget.dart';
import '../../../../art_core/widgets/text/app_text.dart';

class SocialButtons extends StatelessWidget {
  final void Function()? googleOnTap;
  final void Function()? facebookOnTap;

  const SocialButtons({super.key, this.googleOnTap, this.facebookOnTap});

  @override
  Widget build(BuildContext context) {
    EasyLocalization.of(context);
    final colors = AppColorTokens.of(context);
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _socialMediaContainer(
                colors: colors,
                image: AssetsManager.google,
                label: AppStrings.googleLabel.tr(),
                onTap: googleOnTap,
              ),
            ),
            const SizedBox(width: AppSpacingTokens.s8),
            Expanded(
              child: _socialMediaContainer(
                colors: colors,
                image: AssetsManager.facebook,
                label: AppStrings.facebookLabel.tr(),
                onTap: facebookOnTap,
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacingTokens.s16),
        Row(
          children: [
            Expanded(child: Container(height: 1, color: colors.border)),
            const SizedBox(width: AppSpacingTokens.s8),
            AppText(
              text: AppStrings.or.tr(),
              color: colors.inkMuted,
              variant: AppTextVariant.overline,
              fontWeight: FontWeight.w600,
            ),
            const SizedBox(width: AppSpacingTokens.s8),
            Expanded(child: Container(height: 1, color: colors.border)),
          ],
        ),
      ],
    );
  }

  Widget _socialMediaContainer({
    required AppColorTokens colors,
    required String label,
    String? image,
    void Function()? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadiusTokens.card),
        child: Container(
          height: AppComponentTokens.extent46,
          padding: EdgeInsets.symmetric(horizontal: AppSpacingTokens.s12),
          decoration: BoxDecoration(
            color: colors.accentSoft,
            borderRadius: BorderRadius.circular(AppRadiusTokens.card),
            border: Border.all(color: colors.border),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SvgIconWidget(
                path: image ?? '',
                height: AppComponentTokens.extent18,
                width: AppComponentTokens.extent18,
                matchTextDirection: false,
              ),
              if (label.isNotEmpty) ...[
                const SizedBox(width: AppSpacingTokens.s8),
                Flexible(
                  child: AppText(
                    text: label,
                    color: colors.isDark
                        ? colors.secondaryAccent
                        : colors.accent,
                    variant: AppTextVariant.caption,
                    fontWeight: FontWeight.w700,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
