import 'package:flutter/material.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import '../onboarding_slide_data.dart';

class OnboardingScene extends StatelessWidget {
  const OnboardingScene({super.key, required this.slide, required this.wide});
  final OnboardingSlideData slide;
  final bool wide;
  @override
  Widget build(BuildContext context) {
    final canvas = AppColorTokens.of(context).canvas;
    final shade = AppColorTokens.dark.canvas;
    final clear = canvas.withValues(alpha: 0);

    final direction = Directionality.of(context);
    final fade = wide
        ? LinearGradient(
            begin: AlignmentDirectional.centerStart,
            end: AlignmentDirectional.centerEnd,
            colors: [canvas, clear],
            stops: const [.74, 1],
          )
        : LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [canvas, clear],
            stops: const [.50, .84],
          );
    return ShaderMask(
      blendMode: BlendMode.dstIn,
      shaderCallback: (rect) =>
          fade.createShader(rect, textDirection: direction),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            slide.image,
            fit: BoxFit.cover,
            alignment: MediaQuery.sizeOf(context).width < 360
                ? const Alignment(0, -.35)
                : Alignment.topCenter,
            excludeFromSemantics: true,
          ),
          if (!wide)
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [shade, shade.withValues(alpha: 0)],
                  stops: const [0, .32],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
