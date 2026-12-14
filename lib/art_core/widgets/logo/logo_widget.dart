import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_motion_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../../theme/app_typography_tokens.dart';
import '../text/app_text.dart';

enum KazmoLogoSize { small, regular, large }

/// KAZMO K mark and wordmark. Orbitron is used only for the brand text.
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
    final ink = widget.textColor ?? widget.color ?? tokens.ink;

    if (widget.textOnly) {
      return _wordmark(
        text: 'KAZMO',
        ink: ink,
        fontSize:
            widget.fontSize ??
            (widget.size == KazmoLogoSize.large
                ? AppTypographyTokens.wordmarkLargeSize
                : AppTypographyTokens.wordmarkSize),
      );
    }

    final mark = _mark(tokens);
    if (!widget.showWordmark) return _wrapPulse(mark);

    final wordmark = _wordmark(
      text: 'AZMO',
      ink: ink,
      fontSize: widget.fontSize ?? AppTypographyTokens.wordmarkSize,
    );

    if (widget.vertical) {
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

    return _wrapPulse(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            mark,
            const SizedBox(width: AppSpacingTokens.s8),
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

  Widget _mark(AppColorTokens tokens) {
    final markSize =
        widget.width ??
        switch (widget.size) {
          KazmoLogoSize.small => 34.0,
          KazmoLogoSize.regular => 44.0,
          KazmoLogoSize.large => 64.0,
        };
    final radius = widget.size == KazmoLogoSize.large
        ? AppRadiusTokens.dialog
        : AppRadiusTokens.control;
    final kSize = widget.size == KazmoLogoSize.small
        ? 18.0
        : widget.size == KazmoLogoSize.large
        ? 34.0
        : 24.0;
    final dotSize = widget.size == KazmoLogoSize.small
        ? 6.0
        : widget.size == KazmoLogoSize.large
        ? 11.0
        : 8.0;
    final dotInset = widget.size == KazmoLogoSize.small
        ? 7.0
        : widget.size == KazmoLogoSize.large
        ? 13.0
        : 9.0;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        width: markSize,
        height: markSize,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: markSize,
              height: markSize,
              decoration: BoxDecoration(
                color: const Color(0xFF0B0B10),
                borderRadius: BorderRadius.circular(radius),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x2E000000),
                    blurRadius: 20,
                    offset: Offset(0, 8),
                  ),
                ],
              ),
              alignment: Alignment.center,
              child: AppText(
                text: 'K',
                fontFamily: AppTypographyTokens.wordmarkFontFamily,
                fontSize: kSize,
                fontWeight: AppTypographyTokens.wordmarkWeight,
                color: Colors.white,
              ),
            ),
            Positioned(
              top: dotInset,
              right: dotInset,
              child: Container(
                width: dotSize,
                height: dotSize,
                decoration: BoxDecoration(
                  color: tokens.accent,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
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
        height: 1.0,
        fontWeight: AppTypographyTokens.wordmarkWeight,
        color: ink,
      ),
    );
  }
}
