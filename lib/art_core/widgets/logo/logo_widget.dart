import 'package:flutter/material.dart';
import 'impact_painter.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_component_tokens.dart';
import '../../theme/app_motion_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../../theme/app_typography_tokens.dart';
import '../text/app_text.dart';

enum KazmoLogoSize { small, regular, large }

/// IMPACT emblem and the full KAZMO wordmark.
class LogoWidget extends StatefulWidget {
  final double? width;
  final double? height;
  final double? fontSize;
  final Color? color;
  final Color? textColor;
  final Color? iconColor;
  final bool animate;
  final bool showWordmark;
  final bool vertical;
  final bool textOnly;
  final KazmoLogoSize size;
  final double revealProgress;
  final double? wordmarkProgress;

  const LogoWidget({
    super.key,
    this.width,
    this.height,
    this.fontSize,
    this.color,
    this.textColor,
    this.iconColor,
    this.animate = false,
    this.showWordmark = true,
    this.vertical = false,
    this.textOnly = false,
    this.size = KazmoLogoSize.regular,
    this.revealProgress = 1.0,
    this.wordmarkProgress,
  });

  @override
  State<LogoWidget> createState() => _LogoWidgetState();
}

class _LogoWidgetState extends State<LogoWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _pulse;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotionTokens.emphasized,
    );
    _pulse = Tween<double>(begin: 1.0, end: 1.02).animate(
      CurvedAnimation(
        parent: _controller,
        curve: AppMotionTokens.standardCurve,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(LogoWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate != oldWidget.animate) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    final shouldAnimate =
        widget.animate && !MediaQuery.disableAnimationsOf(context);
    if (shouldAnimate) {
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
    } else {
      _controller.stop();
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = widget.textColor ?? widget.color ?? tokens.ink;

    if (widget.textOnly) {
      return _wordmark(
        text: 'KAZMO',
        ink: ink,
        fontSize:
            widget.fontSize ??
            (widget.size == KazmoLogoSize.large ? 32.0 : 24.0),
      );
    }

    final typeSize =
        widget.fontSize ?? (widget.size == KazmoLogoSize.large ? 30.0 : 23.0);
    final mark = _mark(tokens, isDark, typeSize);
    if (!widget.showWordmark) return _wrapPulse(mark);

    if (widget.vertical) {
      final wordmark = _wordmark(
        text: 'KAZMO',
        ink: ink,
        fontSize: widget.fontSize ?? 32.0,
      );
      return _wrapPulse(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            mark,
            const SizedBox(height: AppSpacingTokens.s16),
            wordmark,
          ],
        ),
      );
    }

    final wordmark = _wordmark(text: 'KAZMO', ink: ink, fontSize: typeSize);

    return _wrapPulse(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            mark,
            const SizedBox(width: AppSpacingTokens.s8),
            if (widget.wordmarkProgress case final progress?)
              ClipRect(
                child: Align(
                  widthFactor: progress,
                  alignment: Alignment.centerLeft,
                  child: FractionalTranslation(
                    translation: Offset((1 - progress) * .12, 0),
                    child: Opacity(opacity: progress, child: wordmark),
                  ),
                ),
              )
            else
              wordmark,
          ],
        ),
      ),
    );
  }

  Widget _wrapPulse(Widget child) {
    if (!widget.animate) return child;
    return AnimatedBuilder(
      animation: _pulse,
      builder: (context, inner) =>
          Transform.scale(scale: _pulse.value, child: inner),
      child: child,
    );
  }

  Widget _mark(AppColorTokens tokens, bool isDark, double typeSize) {
    final markSize =
        widget.width ??
        (widget.showWordmark && !widget.vertical
            ? typeSize * AppComponentTokens.logoMarkToType
            : switch (widget.size) {
                KazmoLogoSize.small => 32.0,
                KazmoLogoSize.regular => 44.0,
                KazmoLogoSize.large => 68.0,
              });
    final kColor =
        widget.iconColor ??
        (isDark ? AppColorTokens.dark.ink : AppColorTokens.light.ink);

    return Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        key: const ValueKey('kazmo-logo-mark'),
        width: widget.showWordmark && !widget.vertical
            ? markSize * 1.6
            : markSize,
        height: markSize,
        child: CustomPaint(
          painter: ImpactPainter(ink: kColor, accent: tokens.accent),
        ),
      ),
    );
  }

  Widget _wordmark({
    required String text,
    required Color ink,
    required double fontSize,
  }) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: AppText(
        text: text,
        fontFamily: AppTypographyTokens.wordmarkFontFamily,
        fontSize: fontSize,
        letterSpacing: fontSize * 0.05,
        fontWeight: FontWeight.w700,
        color: ink,
      ),
    );
  }
}
