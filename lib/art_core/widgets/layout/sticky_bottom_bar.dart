import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_elevation_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../text/app_text.dart';

class StickyBottomBar extends StatelessWidget {
  final Widget child;
  final Color? backgroundColor;
  final Border? border;
  final EdgeInsetsGeometry? padding;

  const StickyBottomBar({
    super.key,
    required this.child,
    this.backgroundColor,
    this.border,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return PositionedDirectional(
      start: 0,
      end: 0,
      bottom: 0,
      child: Container(
        decoration: BoxDecoration(
          color: backgroundColor ?? colors.surface,
          border: border ?? Border(top: BorderSide(color: colors.border)),
          boxShadow: isDark
              ? AppElevationTokens.shadowBarDark
              : AppElevationTokens.shadowBarLight,
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding:
                padding ??
                const EdgeInsetsDirectional.fromSTEB(
                  AppSpacingTokens.s16,
                  AppSpacingTokens.s12,
                  AppSpacingTokens.s16,
                  AppSpacingTokens.s16,
                ),
            child: child,
          ),
        ),
      ),
    );
  }
}

class KazmoFooterBar extends StatelessWidget {
  final Widget? summary;
  final Widget? primaryAction;
  final String? note;
  final bool stacked;

  const KazmoFooterBar({
    super.key,
    this.summary,
    this.primaryAction,
    this.note,
    this.stacked = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final action = primaryAction;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return StickyBottomBar(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final useStacked =
              stacked ||
              (summary != null &&
                  action != null &&
                  (constraints.maxWidth < 340 || textScale > 1.25));
          if (useStacked) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (summary != null) summary ?? const SizedBox.shrink(),
                if (summary != null)
                  const SizedBox(height: AppSpacingTokens.s12),
                if (action != null)
                  SizedBox(width: double.infinity, child: action),
                if (note != null) ...[
                  const SizedBox(height: AppSpacingTokens.s8),
                  Padding(
                    padding: const EdgeInsetsDirectional.only(
                      start: AppSpacingTokens.s4,
                    ),
                    child: AppText(
                      text: note ?? '',
                      variant: AppTextVariant.overline,
                      color: colors.ink2,
                    ),
                  ),
                ],
              ],
            );
          }
          return Row(
            children: [
              if (summary != null)
                Expanded(child: summary ?? const SizedBox.shrink()),
              if (summary != null && action != null)
                const SizedBox(width: AppSpacingTokens.s12),
              if (action != null)
                ConstrainedBox(
                  constraints: const BoxConstraints(
                    minWidth: 140,
                    maxWidth: 220,
                  ),
                  child: action,
                ),
            ],
          );
        },
      ),
    );
  }
}
