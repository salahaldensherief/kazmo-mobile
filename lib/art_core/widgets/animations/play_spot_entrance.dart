import 'package:flutter/material.dart';

import '../../theme/app_motion_tokens.dart';

/// Lightweight one-shot fade + gentle vertical slide-in entrance animation.
///
/// Uses [TweenAnimationBuilder] (no [AnimationController] allocation) so lists
/// and cards stay silky 60fps on mid-range mobile devices and web.
class PlaySpotEntrance extends StatelessWidget {
  final Widget child;
  final Duration duration;
  final double offsetY;
  final int index;

  const PlaySpotEntrance({
    super.key,
    required this.child,
    this.duration = AppMotionTokens.emphasized,
    this.offsetY = 14,
    this.index = 0,
  });

  @override
  Widget build(BuildContext context) {
    final clampedMs = (duration.inMilliseconds + (index.clamp(0, 4) * 15))
        .clamp(0, AppMotionTokens.emphasized.inMilliseconds);
    final resolved = AppMotionTokens.resolveDuration(
      context,
      Duration(milliseconds: clampedMs),
    );
    if (resolved == Duration.zero) return child;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: resolved,
      curve: AppMotionTokens.standardCurve,
      child: child,
      builder: (context, value, builtChild) {
        return Opacity(
          opacity: value.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, (1.0 - value) * offsetY),
            child: builtChild,
          ),
        );
      },
    );
  }
}
