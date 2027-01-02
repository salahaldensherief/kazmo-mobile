import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_elevation_tokens.dart';
import 'package:kazmo/art_core/theme/app_motion_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/layout/app_loader.dart';

/// Elastic, rubber-band pull-to-refresh widget paired with [BouncingScrollPhysics].
///
/// - Tracks the user's vertical pull 1:1 with elastic rubber-band resistance.
/// - Progressively fills and rotates the indicator arc while dragging.
/// - Pops with subtle haptic feedback once armed at [_triggerDistance].
/// - Springs into its resting top slot while refreshing, then scales/fades out.
class AppRefreshIndicator extends StatefulWidget {
  final Future<void> Function() onRefresh;
  final Widget child;

  const AppRefreshIndicator({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  @override
  State<AppRefreshIndicator> createState() => _AppRefreshIndicatorState();
}

class _AppRefreshIndicatorState extends State<AppRefreshIndicator> {
  bool _isRefreshing = false;
  bool _isDragging = false;
  bool _armed = false;
  double _pull = 0.0;

  static const double _triggerDistance = 56.0;
  static const double _minScale = 0.55;
  static const double _maxPull = 148.0;

  Future<void> _startRefresh() async {
    if (_isRefreshing) return;
    setState(() {
      _isRefreshing = true;
      _isDragging = false;
      _armed = false;
    });

    try {
      await widget.onRefresh();
    } finally {
      if (mounted) {
        setState(() {
          _isRefreshing = false;
          _pull = 0.0;
        });
      }
    }
  }

  void _onDrag(double pulled) {
    final bool armedNow = pulled >= _triggerDistance;
    if (armedNow && !_armed) {
      HapticFeedback.selectionClick();
    }
    final clamped = pulled.clamp(0.0, _maxPull);
    if (_isDragging && clamped == _pull && armedNow == _armed) return;
    setState(() {
      _isDragging = true;
      _pull = clamped;
      _armed = armedNow;
    });
  }

  void _setPull(double pulled) {
    final double value = pulled.clamp(0.0, _maxPull);
    if (!_isDragging && value == _pull) return;
    setState(() {
      _isDragging = false;
      _pull = value;
    });
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (_isRefreshing) return false;

    if (notification.depth != 0 || notification.metrics.axis != Axis.vertical) {
      return false;
    }

    if (notification is ScrollUpdateNotification) {
      final double pixels = notification.metrics.pixels;
      final double pulled = pixels < 0 ? -pixels : 0.0;

      if (notification.dragDetails != null) {
        _onDrag(pulled);
      } else if (_armed) {
        _startRefresh();
      } else {
        _setPull(pulled);
      }
    } else if (notification is ScrollEndNotification) {
      if (_armed) {
        _startRefresh();
      } else {
        _setPull(0.0);
      }
    }
    return false;
  }

  double _rubberBandTop(double topInset) {
    if (_isRefreshing) {
      return topInset + AppSpacingTokens.s20;
    }
    if (_pull <= 0) {
      return topInset - AppSpacingTokens.s16;
    }
    final normalized = (_pull / _maxPull).clamp(0.0, 1.0);
    final eased = Curves.easeOutCubic.transform(normalized);
    return topInset - AppSpacingTokens.s12 + 64.0 * eased;
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final topInset = MediaQuery.paddingOf(context).top;
    final double progress = _isRefreshing
        ? 1.0
        : (_pull / _triggerDistance).clamp(0.0, 1.0);
    final bool active = _isRefreshing || _pull > 1.0;
    final bool ready = _armed || _isRefreshing;

    final springDuration = AppMotionTokens.resolveDuration(
      context,
      AppMotionTokens.emphasized,
    );
    final positionDuration = _isDragging ? Duration.zero : springDuration;
    final badgeScale = !active
        ? 0.5
        : _armed
        ? 1.12
        : _minScale + (1.0 - _minScale) * Curves.easeOut.transform(progress);
    final badgeOpacity = !active
        ? 0.0
        : _isRefreshing
        ? 1.0
        : (progress * 1.6).clamp(0.0, 1.0);

    return NotificationListener<ScrollNotification>(
      onNotification: _handleScrollNotification,
      child: Stack(
        children: [
          ScrollConfiguration(
            behavior: ScrollConfiguration.of(context).copyWith(
              overscroll: false,
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
            ),
            child: widget.child,
          ),
          AnimatedPositioned(
            top: _rubberBandTop(topInset),
            left: 0,
            right: 0,
            duration: positionDuration,
            curve: _isRefreshing ? Curves.easeOutBack : Curves.easeOutCubic,
            child: IgnorePointer(
              child: Center(
                child: AnimatedOpacity(
                  opacity: badgeOpacity,
                  duration: _isDragging
                      ? Duration.zero
                      : AppMotionTokens.resolveDuration(
                          context,
                          AppMotionTokens.standard,
                        ),
                  curve: Curves.easeOutCubic,
                  child: AnimatedScale(
                    scale: badgeScale,
                    duration: _isDragging && !_armed
                        ? Duration.zero
                        : springDuration,
                    curve: _armed ? Curves.easeOutBack : Curves.easeOutCubic,
                    child: Container(
                      padding: const EdgeInsets.all(AppSpacingTokens.s8),
                      decoration: BoxDecoration(
                        color: tokens.surface,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: tokens.accent.withValues(
                            alpha: ready ? 0.9 : 0.28 + 0.45 * progress,
                          ),
                          width: 1.2,
                        ),
                        boxShadow: AppElevationTokens.glow(
                          tokens.accent.withValues(
                            alpha: ready ? 0.42 : 0.22 * progress,
                          ),
                        ),
                      ),
                      child: _isRefreshing
                          ? const AppLoader(
                              size: AppSpacingTokens.s24,
                              strokeWidth: 2.5,
                            )
                          : SizedBox.square(
                              dimension: AppSpacingTokens.s24,
                              child: CustomPaint(
                                painter: _PullArcPainter(
                                  progress: progress,
                                  color: tokens.accent,
                                ),
                              ),
                            ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _PullArcPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _PullArcPainter({required this.progress, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 2.5;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    if (radius <= 0) return;

    final trackPaint = Paint()
      ..color = color.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    final sweep = (math.pi * 1.55) * progress.clamp(0.0, 1.0);
    if (sweep <= 0.01) return;

    final startAngle = -math.pi / 2 + progress * math.pi * 1.1;
    final arcPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweep,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(_PullArcPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
