import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../text/app_text.dart';

enum KazmoListRowTone { neutral, accent, success, warning, danger }

class KazmoListRow extends StatelessWidget {
  final IconData? icon;
  final KazmoListRowTone tone;
  final String label;
  final String? subtitle;
  final Widget? trailing;
  final bool chevron;
  final bool isLast;
  final VoidCallback? onTap;

  const KazmoListRow({
    super.key,
    required this.label,
    this.icon,
    this.tone = KazmoListRowTone.neutral,
    this.subtitle,
    this.trailing,
    this.chevron = true,
    this.isLast = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final (soft, strong) = switch (tone) {
      KazmoListRowTone.neutral => (tokens.surfaceSubtle, tokens.ink2),
      KazmoListRowTone.accent => (tokens.accentSoft, tokens.accent),
      KazmoListRowTone.success => (tokens.successSoft, tokens.success),
      KazmoListRowTone.warning => (tokens.warningSoft, tokens.warning),
      KazmoListRowTone.danger => (tokens.dangerSoft, tokens.danger),
    };
    final rtl = Directionality.of(context).name == 'rtl';
    final trailingWidget = trailing;
    final content = Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(vertical: AppSpacingTokens.s12),
      decoration: isLast
          ? null
          : BoxDecoration(
              border: Border(bottom: BorderSide(color: tokens.border)),
            ),
      child: Row(
        children: [
          if (icon != null) ...[
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: soft,
                borderRadius: AppRadiusTokens.controlBorderRadius,
              ),
              alignment: Alignment.center,
              child: Icon(icon, color: strong, size: 18),
            ),
            const SizedBox(width: AppSpacingTokens.s12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppText(
                  text: label,
                  variant: AppTextVariant.bodyStrong,
                  color: tokens.ink,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  AppText(
                    text: subtitle ?? '',
                    variant: AppTextVariant.caption,
                    color: tokens.ink2,
                  ),
                ],
              ],
            ),
          ),
          if (trailingWidget != null) ...[
            const SizedBox(width: AppSpacingTokens.s8),
            trailingWidget,
          ],
          if (chevron && onTap != null) ...[
            const SizedBox(width: AppSpacingTokens.s8),
            Transform.flip(
              flipX: rtl,
              child: Icon(
                Icons.chevron_right,
                color: tokens.inkMuted,
                size: 16,
              ),
            ),
          ],
        ],
      ),
    );

    if (onTap == null) return content;
    return InkWell(onTap: onTap, child: content);
  }
}
