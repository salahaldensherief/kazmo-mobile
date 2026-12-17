import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_motion_tokens.dart';
import '../../theme/app_radius_tokens.dart';

class BaseShimmer extends StatefulWidget {
  final double width;
  final double height;
  final double borderRadius;
  final EdgeInsetsGeometry? margin;

  const BaseShimmer({
    super.key,
    required this.width,
    required this.height,
    this.borderRadius = AppRadiusTokens.control,
    this.margin,
  });

  @override
  State<BaseShimmer> createState() => _BaseShimmerState();
}

class _BaseShimmerState extends State<BaseShimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppMotionTokens.skeletonShimmerPeriod,
    )..repeat();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!AppMotionTokens.shouldAnimateShimmer(context)) {
      _controller.stop();
    } else if (!_controller.isAnimating) {
      _controller.repeat();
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
    final radius = BorderRadius.circular(widget.borderRadius);
    final animate = AppMotionTokens.shouldAnimateShimmer(context);

    return Container(
      width: widget.width,
      height: widget.height,
      margin: widget.margin,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: tokens.surfaceSubtle,
        borderRadius: radius,
      ),
      child: animate
          ? RepaintBoundary(
              child: AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: tokens.skeletonGradient.colors,
                        stops: tokens.skeletonGradient.stops,
                        transform: _SlidingGradientTransform(_controller.value),
                      ),
                      borderRadius: radius,
                    ),
                    child: child,
                  );
                },
                child: const SizedBox.expand(),
              ),
            )
          : null,
    );
  }
}

class _SlidingGradientTransform extends GradientTransform {
  final double progress;

  const _SlidingGradientTransform(this.progress);

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    return Matrix4.translationValues(bounds.width * (progress * 2 - 1), 0, 0);
  }
}
