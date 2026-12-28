import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_component_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../text/app_text.dart';

class AppBottomSheet {
  static Future<T?> show<T>({
    required BuildContext context,
    required Widget child,
    bool isScrollControlled = true,
    Color? backgroundColor,
    bool enableDrag = true,
    bool isDismissible = true,
  }) {
    final colors = AppColorTokens.of(context);
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: isScrollControlled,
      backgroundColor: backgroundColor ?? colors.surface,
      barrierColor: colors.scrim,
      enableDrag: enableDrag,
      isDismissible: isDismissible,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadiusTokens.dialog),
        ),
      ),
      builder: (context) {
        final sheetColors = AppColorTokens.of(context);
        final maxHeight = MediaQuery.sizeOf(context).height * 0.90;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: GestureDetector(
            onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
            behavior: HitTestBehavior.opaque,
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: AppSpacingTokens.s8),
                  Container(
                    width: AppComponentTokens.sheetGrabberWidth,
                    height: AppComponentTokens.sheetGrabberHeight,
                    decoration: BoxDecoration(
                      color: sheetColors.borderStrong,
                      borderRadius: AppRadiusTokens.pillBorderRadius,
                    ),
                  ),
                  const SizedBox(height: AppSpacingTokens.s12),
                  Flexible(child: _SheetFrame(child: child)),
                  const SizedBox(height: AppSpacingTokens.s16),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Marks content that already has a drag handle and outer insets.
class _SheetFrame extends InheritedWidget {
  const _SheetFrame({required super.child});
  @override
  bool updateShouldNotify(_SheetFrame oldWidget) => false;
}

class KazmoSheet extends StatelessWidget {
  final String? eyebrow;
  final String? title;
  final VoidCallback? onClose;
  final Widget child;
  final Widget? actions;

  const KazmoSheet({
    super.key,
    this.eyebrow,
    this.title,
    this.onClose,
    required this.child,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    final framed =
        context.dependOnInheritedWidgetOfExactType<_SheetFrame>() != null;
    return Container(
      padding: EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s16,
        framed ? 0 : AppSpacingTokens.s8,
        AppSpacingTokens.s16,
        framed ? 0 : AppSpacingTokens.s16,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadiusTokens.dialog),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!framed)
            Center(
              child: Container(
                width: AppComponentTokens.sheetGrabberWidth,
                height: AppComponentTokens.sheetGrabberHeight,
                margin: const EdgeInsets.only(bottom: AppSpacingTokens.s12),
                decoration: BoxDecoration(
                  color: colors.borderStrong,
                  borderRadius: AppRadiusTokens.pillBorderRadius,
                ),
              ),
            ),
          if (title != null)
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (eyebrow != null)
                        AppText(
                          text: eyebrow ?? '',
                          variant: AppTextVariant.overline,
                          color: colors.ink2,
                        ),
                      if (eyebrow != null)
                        const SizedBox(height: AppSpacingTokens.s4),
                      AppText(
                        text: title ?? '',
                        variant: AppTextVariant.heading,
                        fontWeight: FontWeight.w700,
                        color: colors.ink,
                      ),
                    ],
                  ),
                ),
                if (onClose != null)
                  IconButton(
                    tooltip: MaterialLocalizations.of(
                      context,
                    ).closeButtonTooltip,
                    onPressed: onClose,
                    icon: Icon(Icons.close_rounded, color: colors.ink2),
                  ),
              ],
            ),
          if (title != null) const SizedBox(height: AppSpacingTokens.s12),
          Flexible(child: child),
          if (actions != null)
            Padding(
              padding: const EdgeInsetsDirectional.only(
                top: AppSpacingTokens.s16,
              ),
              child: actions ?? const SizedBox.shrink(),
            ),
        ],
      ),
    );
  }
}
