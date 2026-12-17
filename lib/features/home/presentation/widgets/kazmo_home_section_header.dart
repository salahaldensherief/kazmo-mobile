import 'package:flutter/material.dart';

import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

class KazmoHomeSectionHeader extends StatelessWidget {
  final String text;
  final String? trailing;
  final Widget? action;

  const KazmoHomeSectionHeader({
    super.key,
    required this.text,
    this.trailing,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final trailingText = trailing?.trim();
    final button = action;
    final title = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AppText(
          text: text,
          variant: AppTextVariant.subheading,
          fontWeight: FontWeight.w700,
          color: tokens.ink,
        ),
        if (trailingText != null && trailingText.isNotEmpty)
          AppText(
            text: trailingText,
            variant: AppTextVariant.caption,
            fontWeight: FontWeight.w600,
            color: tokens.inkMuted,
          ),
      ],
    );
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s16,
        AppSpacingTokens.s16,
        AppSpacingTokens.s16,
        AppSpacingTokens.s12,
      ),
      child: button == null
          ? title
          : MediaQuery.textScalerOf(context).scale(16) > 20
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                title,
                const SizedBox(height: AppSpacingTokens.s8),
                button,
              ],
            )
          : Row(
              children: [
                Expanded(child: title),
                const SizedBox(width: AppSpacingTokens.s8),
                Flexible(child: button),
              ],
            ),
    );
  }
}
