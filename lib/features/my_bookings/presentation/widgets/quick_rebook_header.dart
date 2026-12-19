import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

class QuickRebookHeader extends StatelessWidget {
  final VoidCallback onClose;

  const QuickRebookHeader({super.key, required this.onClose});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Row(
      children: [
        Container(
          padding: EdgeInsets.all(AppSpacingTokens.s8),
          decoration: BoxDecoration(
            color: colors.accentSoft,
            borderRadius: BorderRadius.circular(AppRadiusTokens.control),
          ),
          child: Icon(
            Icons.bolt_rounded,
            color: colors.accent,
            size: AppComponentTokens.extent24,
          ),
        ),
        const SizedBox(width: AppSpacingTokens.s12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppText(
                text: AppStrings.quickRebookTitle.tr(),
                variant: AppTextVariant.subheading,
                fontWeight: FontWeight.bold,
                color: colors.ink,
              ),
              const SizedBox(height: AppSpacingTokens.s4),
              AppText(
                text: AppStrings.quickRebookSubtitle.tr(),
                variant: AppTextVariant.caption,
                color: colors.ink2,
              ),
            ],
          ),
        ),
        IconButton(
          icon: Icon(
            Icons.close_rounded,
            color: colors.ink2,
            size: AppComponentTokens.extent20,
          ),
          onPressed: onClose,
        ),
      ],
    );
  }
}
