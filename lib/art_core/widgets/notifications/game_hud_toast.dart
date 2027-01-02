import 'dart:async';

import 'package:flutter/material.dart';
import 'package:kazmo/art_core/router/app_router.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_component_tokens.dart';
import 'package:kazmo/art_core/theme/app_elevation_tokens.dart';
import 'package:kazmo/art_core/theme/app_radius_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';

typedef KazmoToast = GameHudToast;

enum ToastType { success, error, warning, info, neutral }

class GameHudToast extends StatefulWidget {
  final String message;
  final ToastType type;
  final Duration duration;
  final VoidCallback onDismiss;
  final Widget? action;

  const GameHudToast({
    super.key,
    required this.message,
    this.type = ToastType.info,
    this.duration = const Duration(seconds: 3),
    required this.onDismiss,
    this.action,
  });

  static OverlayEntry? _activeEntry;

  static void dismiss() {
    final current = _activeEntry;
    _activeEntry = null;
    if (current != null && current.mounted) {
      current.remove();
    }
  }

  static void show(
    BuildContext? context,
    String message, {
    ToastType type = ToastType.info,
    Duration duration = const Duration(seconds: 3),
    Widget? action,
  }) {
    if (message.trim().isEmpty) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      OverlayState? overlayState = AppRouter.navigatorKey.currentState?.overlay;
      if (overlayState == null && context != null && context.mounted) {
        overlayState = Overlay.maybeOf(context);
      }
      if (overlayState == null || !overlayState.mounted) return;

      dismiss();

      late OverlayEntry overlayEntry;
      overlayEntry = OverlayEntry(
        builder: (ctx) => PositionedDirectional(
          start: AppSpacingTokens.s16,
          end: AppSpacingTokens.s16,
          bottom: AppComponentTokens.toastBottomOffset,
          child: GameHudToast(
            message: message,
            type: type,
            duration: duration,
            action: action,
            onDismiss: () {
              if (_activeEntry == overlayEntry) {
                _activeEntry = null;
              }
              if (overlayEntry.mounted) overlayEntry.remove();
            },
          ),
        ),
      );
      _activeEntry = overlayEntry;
      overlayState.insert(overlayEntry);
    });
  }

  @override
  State<GameHudToast> createState() => _GameHudToastState();
}

class _GameHudToastState extends State<GameHudToast> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, widget.onDismiss);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final (background, foreground, IconData icon) = switch (widget.type) {
      ToastType.success =>
        isDark
            ? (
                tokens.canvas,
                tokens.success,
                Icons.check_circle_outline_rounded,
              )
            : (
                tokens.success,
                tokens.onAccent,
                Icons.check_circle_outline_rounded,
              ),
      ToastType.warning => (
        tokens.warning,
        tokens.ink,
        Icons.warning_amber_rounded,
      ),
      ToastType.error => (
        tokens.danger,
        tokens.onAccent,
        Icons.error_outline_rounded,
      ),
      ToastType.info || ToastType.neutral =>
        isDark
            ? (tokens.surfaceRaised, tokens.ink, Icons.info_outline_rounded)
            : (tokens.ink, tokens.surface, Icons.info_outline_rounded),
    };

    return Material(
      color: Colors.transparent,
      child: Container(
        key: const ValueKey('kazmo-toast'),
        padding: const EdgeInsets.symmetric(
          vertical: AppSpacingTokens.s12,
          horizontal: AppSpacingTokens.s16,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: AppRadiusTokens.controlBorderRadius,
          boxShadow: AppElevationTokens.shadowDialog(
            Theme.of(context).brightness,
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: foreground, size: 16),
            const SizedBox(width: AppSpacingTokens.s8),
            Expanded(
              child: AppText(
                text: widget.message,
                variant: AppTextVariant.caption,
                color: foreground,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (widget.action != null) ...[
              const SizedBox(width: AppSpacingTokens.s8),
              widget.action ?? const SizedBox.shrink(),
            ],
          ],
        ),
      ),
    );
  }
}
