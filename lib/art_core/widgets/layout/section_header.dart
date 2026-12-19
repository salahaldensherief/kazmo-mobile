import 'package:playspot/art_core/theme/app_typography_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:playspot/art_core/app_strings.dart';

import 'package:playspot/art_core/theme/play_spot_theme.dart';
import '../buttons/app_button.dart';
import '../buttons/res/button_behavior.dart';
import '../buttons/res/button_content.dart';
import '../buttons/res/button_style_config.dart';
import '../text/app_text.dart';

class SectionHeader extends StatelessWidget {
  final String title;
  final VoidCallback? onSeeAllTap;
  final String? seeAllText;
  final bool compact;
  final Widget? action;
  final String? detail;
  final EdgeInsetsGeometry? padding;
  final bool localized;
  const SectionHeader({
    super.key,
    required this.title,
    this.onSeeAllTap,
    this.seeAllText,
    this.compact = false,
    this.action,
    this.detail,
    this.padding,
    this.localized = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = PlaySpotColors.of(context);
    final trailing =
        action ??
        (onSeeAllTap == null
            ? null
            : AppButton(
                content: ButtonContent(
                  label: (seeAllText ?? AppStrings.seeAll).tr(),
                  icon: Icon(
                    Icons.arrow_forward_ios,
                    size: 12,
                    color: colors.accent,
                  ),
                ),
                behavior: ButtonBehavior.tap(onTap: onSeeAllTap),
                buttonConfig: ButtonConfig(
                  width: 112,
                  height: 48 * MediaQuery.textScalerOf(context).scale(1),
                  textStyle: AppTypographyTokens.caption().copyWith(
                    fontWeight: FontWeight.w600,
                    color: colors.accentText,
                  ),
                ),
              ));
    final heading = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          text: localized ? title : title.tr(),
          variant: compact ? AppTextVariant.subheading : AppTextVariant.heading,
          color: colors.ink,
        ),
        if (detail case final value? when value.isNotEmpty)
          AppText(
            text: value,
            variant: AppTextVariant.caption,
            color: colors.inkSecondary,
          ),
      ],
    );
    return Padding(
      padding:
          padding ??
          EdgeInsets.symmetric(
            horizontal: AppSpacingTokens.s16,
            vertical: compact ? AppSpacingTokens.s8 : AppSpacingTokens.s12,
          ),
      child: trailing == null
          ? heading
          : LayoutBuilder(
              builder: (context, c) {
                if (c.maxWidth <
                    MediaQuery.textScalerOf(
                          context,
                        ).scale(AppTypographyTokens.headingSize) *
                        14) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      heading,
                      const SizedBox(height: AppSpacingTokens.s8),
                      trailing,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: heading),
                    const SizedBox(width: AppSpacingTokens.s8),
                    Flexible(child: trailing),
                  ],
                );
              },
            ),
    );
  }
}
