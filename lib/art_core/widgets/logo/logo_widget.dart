import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_component_tokens.dart';
import '../../theme/app_motion_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../../theme/app_typography_tokens.dart';
import '../text/app_text.dart';

enum KazmoLogoSize { small, regular, large }

/// Geometric KAZMO K prism mark + clean sans wordmark.
///
/// Horizontal lockup renders `[K mark] AZMO` (no duplicate K) in fixed LTR
/// order; vertical and `textOnly` render `KAZMO`.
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

    final wordmark = _wordmark(text: 'AZMO', ink: ink, fontSize: typeSize);

    return _wrapPulse(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Leave clearance past the accent square at x=54 on the 64-unit mark.
            Align(widthFactor: .875, heightFactor: 1, child: mark),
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
        (isDark ? const Color(0xFFF8FAFC) : const Color(0xFF11121A));

    return Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        key: const ValueKey('kazmo-logo-mark'),
        width: markSize,
        height: markSize,
        child: CustomPaint(
          painter: _KazmoMarkPainter(
            kColor: kColor,
            squareColor: tokens.accent,
            revealProgress: widget.revealProgress.clamp(0.0, 1.0),
          ),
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
        height: 1.05,
        letterSpacing: fontSize * 0.05,
        fontWeight: FontWeight.w700,
        color: ink,
      ),
    );
  }
}

class _KazmoMarkPainter extends CustomPainter {
  final Color kColor;
  final Color squareColor;
  final double revealProgress;

  const _KazmoMarkPainter({
    required this.kColor,
    required this.squareColor,
    required this.revealProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 64.0;
    final sy = size.height / 64.0;
    canvas.save();
    canvas.scale(sx, sy);

    // Phase 1 (0..0.4): accent cursor square settles from center to (41, 6)
    final squareT = (revealProgress / 0.45).clamp(0.0, 1.0);
    final sqX = 25.5 + (41.0 - 25.5) * squareT;
    final sqY = 25.5 + (6.0 - 25.5) * squareT;
    final sqPaint = Paint()..color = squareColor;
    canvas.drawRect(Rect.fromLTWH(sqX, sqY, 13, 13), sqPaint);

    // Phase 2 (0.25..1.0): geometric split-prism K wipes in cleanly
    final kT = ((revealProgress - 0.2) / 0.8).clamp(0.0, 1.0);
    if (kT > 0) {
      canvas.save();
      canvas.clipRect(Rect.fromLTWH(12, 12, 31 * kT, 42));
      final path = Path()
        ..fillType = PathFillType.evenOdd
        ..moveTo(12, 12)
        ..lineTo(23, 12)
        ..lineTo(23, 23.5)
        ..lineTo(30, 12)
        ..lineTo(43, 12)
        ..lineTo(35, 33)
        ..lineTo(43, 54)
        ..lineTo(30, 54)
        ..lineTo(23, 42.5)
        ..lineTo(23, 54)
        ..lineTo(12, 54)
        ..close()
        ..moveTo(23, 26.5)
        ..lineTo(35, 33)
        ..lineTo(23, 39.5)
        ..close();
      canvas.drawPath(path, Paint()..color = kColor);
      canvas.restore();
    }

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _KazmoMarkPainter oldDelegate) =>
      oldDelegate.kColor != kColor ||
      oldDelegate.squareColor != squareColor ||
      oldDelegate.revealProgress != revealProgress;
}
