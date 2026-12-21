import 'package:flutter/material.dart';
import 'package:playspot/art_core/theme/app_motion_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/logo/logo_widget.dart';

class KazmoSplashLockup extends StatelessWidget {
  const KazmoSplashLockup({super.key, required this.animation});
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: 'KAZMO',
      excludeSemantics: true,
      child: AnimatedBuilder(
        animation: animation,
        builder: (context, _) {
          final t = still ? 1.0 : animation.value;
          final start = Theme.of(context).platform == TargetPlatform.android
              ? AppComponentTokens.splashMarkStart
              : AppComponentTokens.splashMarkCompactStart;
          final fade = const Interval(
            .24,
            .96,
            curve: AppMotionTokens.easeInOutCurve,
          ).transform(t);
          return Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacingTokens.s16,
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: MediaQuery.withNoTextScaling(
                child: LogoWidget(
                  width:
                      start + (AppComponentTokens.splashMarkEnd - start) * fade,
                  fontSize: AppComponentTokens.splashWordmarkSize,
                  wordmarkProgress: fade,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
