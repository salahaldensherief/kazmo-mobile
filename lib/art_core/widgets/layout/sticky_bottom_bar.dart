import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_elevation_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../text/app_text.dart';

class StickyBottomBar extends StatelessWidget {
  final Widget child;
  final bool overlay;
  final Color? backgroundColor;
  final Border? border;
  final EdgeInsetsGeometry? padding;

  const StickyBottomBar({
    super.key,
    required this.child,
    this.overlay = true,
    this.backgroundColor,
    this.border,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bar = Container(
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
          padding: padding ?? const EdgeInsets.all(AppSpacingTokens.s16),
          child: child,
        ),
      ),
    );
    return overlay
        ? PositionedDirectional(start: 0, end: 0, bottom: 0, child: bar)
        : bar;
  }
}

class KazmoFooterBar extends StatelessWidget {
  final Widget? header;
  final Widget? summary;
  final Widget? primaryAction;
  final String? note;
  final bool stacked;
  final bool overlay;

  const KazmoFooterBar({
    super.key,
    this.header,
    this.summary,
    this.primaryAction,
    this.note,
    this.stacked = false,
    this.overlay = true,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final action = primaryAction;
    final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
    return StickyBottomBar(
      overlay: overlay,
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
                if (header case final headerWidget?) ...[
                  headerWidget,
                  const SizedBox(height: AppSpacingTokens.s12),
                ],
                if (summary != null) summary ?? const SizedBox.shrink(),
                if (summary != null && action != null)
                  const SizedBox(height: AppSpacingTokens.s16),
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
          final mainRow = Row(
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
          if (header == null) return mainRow;
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header ?? const SizedBox.shrink(),
              const SizedBox(height: AppSpacingTokens.s12),
              mainRow,
            ],
          );
        },
      ),
    );
  }
}
