import 'package:flutter/material.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_animator.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_style_config.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_component_tokens.dart';
import '../../theme/app_elevation_tokens.dart';
import '../../theme/app_motion_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../../theme/app_typography_tokens.dart';
import '../../theme/play_spot_theme.dart';
import '../text/app_text.dart';

enum AppButtonVariant {
  primary,
  secondary,
  soft,
  ghost,
  success,
  danger,
  dangerOutline,
  white,
  iconOnly,
}

enum AppButtonSize { regular, compact }

class AppButton extends StatefulWidget {
  final ButtonConfig buttonConfig;
  final ButtonBehavior behavior;
  final ButtonContent content;
  final AppButtonVariant? variant;
  final AppButtonSize size;
  final bool block;
  final bool fixedPrimary;
  final String? semanticLabel;
  final bool? loading;
  final FocusNode? focusNode;

  AppButton({
    super.key,
    ButtonConfig? buttonConfig,
    this.behavior = const TapBehavior(isEnabled: false),
    this.content = const ButtonContent(label: 'Button'),
    AppButtonVariant? variant,
    this.size = AppButtonSize.regular,
    this.block = false,
    this.fixedPrimary = false,
    this.semanticLabel,
    this.loading,
    this.focusNode,
  }) : variant =
           variant ?? (buttonConfig == null ? AppButtonVariant.primary : null),
       buttonConfig = buttonConfig ?? ButtonConfig(),
       assert(
         variant != AppButtonVariant.iconOnly || semanticLabel != null,
         'iconOnly buttons require a semanticLabel',
       );

  @override
  State<AppButton> createState() => _AppButtonState();
}

class _AppButtonState extends State<AppButton>
    with SingleTickerProviderStateMixin {
  late ButtonAnimator _animator;
  bool _focused = false;
  bool _pressed = false;

  bool get _isLoading => widget.loading ?? widget.behavior.isLoading;
  bool get _canActivate => widget.behavior.isEnabled && !_isLoading;

  @override
  void initState() {
    super.initState();
    _animator = ButtonAnimator(
      this,
      _resolveMotionDuration(widget.buttonConfig.animationDuration),
    );
  }

  @override
  void didUpdateWidget(AppButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.buttonConfig.animationDuration !=
        widget.buttonConfig.animationDuration) {
      _animator.dispose();
      _animator = ButtonAnimator(
        this,
        _resolveMotionDuration(widget.buttonConfig.animationDuration),
      );
    }
  }

  Duration _resolveMotionDuration(Duration duration) {
    return duration > AppMotionTokens.maxDuration
        ? AppMotionTokens.maxDuration
        : duration;
  }

  @override
  void dispose() {
    _animator.dispose();
    super.dispose();
  }

  bool get _isVariant => widget.variant != null;
  bool get _isCompact => widget.size == AppButtonSize.compact;
  bool get _isIconOnly => widget.variant == AppButtonVariant.iconOnly;

  double get _visualHeight {
    if (_isVariant) {
      return _isCompact
          ? AppComponentTokens.buttonCompactHeight
          : AppComponentTokens.buttonHeight;
    }
    return widget.buttonConfig.height;
  }

  double get _radius =>
      _isVariant ? AppRadiusTokens.control : widget.buttonConfig.borderRadius;

  EdgeInsetsGeometry get _padding {
    if (_isIconOnly) return EdgeInsets.zero;
    if (_isVariant) {
      return EdgeInsets.symmetric(
        horizontal: _isCompact ? AppSpacingTokens.s12 : AppSpacingTokens.s16,
      );
    }
    return widget.buttonConfig.padding;
  }

  @override
  Widget build(BuildContext context) {
    final colors = PlaySpotColors.of(context);
    final tokenColors = AppColorTokens.of(context);
    final style = _resolveStyle(context, colors, tokenColors);
    final content = _buildContent(context, style.foreground);
    final semanticsLabel =
        widget.semanticLabel ?? widget.content.label ?? 'Button';
    final width = _isIconOnly
        ? AppComponentTokens.buttonHeight
        : widget.block
        ? double.infinity
        : widget.buttonConfig.width;

    return Semantics(
      container: true,
      button: true,
      enabled: _canActivate,
      label: semanticsLabel,
      onTap: _canActivate ? () => widget.behavior.handleTap(context) : null,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: AppComponentTokens.buttonHeight,
          minHeight: AppComponentTokens.buttonHeight,
        ),
        child: FocusableActionDetector(
          focusNode: widget.focusNode,
          enabled: _canActivate,
          onShowFocusHighlight: (value) => setState(() => _focused = value),
          child: GestureDetector(
            excludeFromSemantics: true,
            onTapDown: (_) => setState(() => _pressed = true),
            onTapUp: (_) => setState(() => _pressed = false),
            onTapCancel: () => setState(() => _pressed = false),
            onTap: _canActivate
                ? () => widget.behavior.handleTap(context)
                : null,
            child: Center(
              heightFactor: 1,
              widthFactor: widget.block || _isIconOnly ? null : 1,
              child: AnimatedBuilder(
                animation: _animator.controller,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _canActivate ? _animator.scaleAnimation.value : 1.0,
                    child: Container(
                      key: const ValueKey('kazmo-button-visual'),
                      width: width,
                      height: _visualHeight,
                      padding: _padding,
                      decoration: BoxDecoration(
                        color: style.background,
                        gradient: style.gradient,
                        borderRadius: BorderRadius.circular(_radius),
                        border: style.border,
                        boxShadow: _focused
                            ? AppElevationTokens.focusRing(tokenColors)
                            : AppElevationTokens.shadowCard,
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(_radius),
                          splashColor: style.pressed.withValues(alpha: 0.18),
                          highlightColor: Colors.transparent,
                          onTap: _canActivate
                              ? () => widget.behavior.handleTap(context)
                              : null,
                          child: Center(heightFactor: 1, child: content),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, Color foreground) {
    if (_isLoading) {
      return SizedBox(
        width: 16,
        height: 16,
        child: CircularProgressIndicator(
          key: const ValueKey('loading'),
          strokeWidth: 2,
          color: foreground,
        ),
      );
    }

    if (_isVariant) {
      final textStyle = AppTypographyTokens.label(color: foreground).copyWith(
        fontWeight: _isIconOnly
            ? FontWeight.w600
            : AppTypographyTokens.labelWeight,
      );
      final icon = widget.content.icon;
      if (_isIconOnly) {
        return IconTheme(
          data: IconThemeData(color: foreground, size: 18),
          child: icon ?? const SizedBox.shrink(),
        );
      }
      final trailingIcon = widget.content.trailingIcon;
      return Row(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            IconTheme(
              data: IconThemeData(color: foreground, size: 18),
              child: icon,
            ),
            const SizedBox(width: AppSpacingTokens.s8),
          ],
          Flexible(
            child: AppText(
              text: widget.content.label ?? '',
              maxLines: widget.content.maxLines ?? 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: textStyle,
            ),
          ),
          if (trailingIcon != null) ...[
            const SizedBox(width: AppSpacingTokens.s8),
            IconTheme(
              data: IconThemeData(color: foreground, size: 18),
              child: trailingIcon,
            ),
          ],
        ],
      );
    }

    return ButtonContentWidget(
      content: widget.content,
      textStyle: widget.buttonConfig.textStyle.copyWith(color: foreground),
    );
  }

  _ButtonStyle _resolveStyle(
    BuildContext context,
    PlaySpotColors colors,
    AppColorTokens tokenColors,
  ) {
    final variant = widget.variant;
    if (variant == null) {
      return _legacyStyle(context, colors);
    }

    final enabled = _canActivate;
    if (!enabled) {
      return _ButtonStyle(
        background: tokenColors.surfaceSubtle,
        foreground: tokenColors.inkMuted,
        pressed: tokenColors.surfaceSubtle,
        border: Border.all(color: Colors.transparent),
      );
    }

    final isPressed = _pressed;
    final primary = widget.fixedPrimary ? AppColorTokens.light : tokenColors;
    return switch (variant) {
      AppButtonVariant.primary => _ButtonStyle(
        background: isPressed ? primary.accentPress : primary.accent,
        foreground: primary.onAccent,
        pressed: primary.accentPress,
      ),
      AppButtonVariant.secondary => _ButtonStyle(
        background: tokenColors.surface,
        foreground: tokenColors.ink,
        pressed: tokenColors.surfaceSubtle,
        border: Border.all(color: tokenColors.borderControl),
      ),
      AppButtonVariant.soft => _ButtonStyle(
        background: tokenColors.accentSoft,
        foreground: tokenColors.accentText,
        pressed: tokenColors.accentSoft,
      ),
      AppButtonVariant.ghost => _ButtonStyle(
        background: Colors.transparent,
        foreground: tokenColors.accentText,
        pressed: tokenColors.accentSoft,
      ),
      AppButtonVariant.success => _ButtonStyle(
        background: tokenColors.success,
        foreground: tokenColors.onAccent,
        pressed: tokenColors.success,
      ),
      AppButtonVariant.danger => _ButtonStyle(
        background: tokenColors.danger,
        foreground: tokenColors.onAccent,
        pressed: tokenColors.danger,
      ),
      AppButtonVariant.dangerOutline => _ButtonStyle(
        background: Colors.transparent,
        foreground: tokenColors.danger,
        pressed: tokenColors.dangerSoft,
        border: Border.all(color: tokenColors.danger.withValues(alpha: 0.45)),
      ),
      AppButtonVariant.white => _ButtonStyle(
        background: AppColorTokens.light.surface,
        foreground: AppColorTokens.light.ink,
        pressed: AppColorTokens.light.surfaceSubtle,
      ),
      AppButtonVariant.iconOnly => _ButtonStyle(
        background: tokenColors.surface,
        foreground: tokenColors.ink,
        pressed: tokenColors.surfaceSubtle,
        border: Border.all(color: tokenColors.borderControl),
      ),
    };
  }

  _ButtonStyle _legacyStyle(BuildContext context, PlaySpotColors colors) {
    final enabled = _canActivate;
    if (!enabled) {
      return _ButtonStyle(
        background: colors.surfaceSubtle,
        foreground: colors.inkMuted,
        pressed: colors.surfaceSubtle,
        border: Border.all(color: Colors.transparent),
      );
    }
    final gradient = widget.buttonConfig.gradient;
    final borderColor = widget.buttonConfig.isOutlined
        ? (widget.buttonConfig.borderColor ?? colors.accent)
        : widget.buttonConfig.borderColor;
    return _ButtonStyle(
      background: widget.buttonConfig.isOutlined
          ? Colors.transparent
          : (widget.buttonConfig.backgroundColor ?? Colors.transparent),
      foreground: widget.buttonConfig.textStyle.color ?? colors.ink,
      pressed: colors.accentPress,
      gradient: widget.buttonConfig.isOutlined ? null : gradient,
      border: borderColor == null ? null : Border.all(color: borderColor),
    );
  }
}

class _ButtonStyle {
  final Color background;
  final Color foreground;
  final Color pressed;
  final Gradient? gradient;
  final BoxBorder? border;

  const _ButtonStyle({
    required this.background,
    required this.foreground,
    required this.pressed,
    this.gradient,
    this.border,
  });
}
