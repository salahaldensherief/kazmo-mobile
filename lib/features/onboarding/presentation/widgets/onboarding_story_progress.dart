import 'package:flutter/material.dart';
import 'package:kazmo/art_core/theme/app_artwork_palette.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_motion_tokens.dart';
import 'package:kazmo/art_core/theme/app_radius_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';

class OnboardingStoryProgress extends StatelessWidget {
  final int count;
  final int currentIndex;
  final ValueChanged<int> onSelectIndex;

  const OnboardingStoryProgress({
    super.key,
    required this.count,
    required this.currentIndex,
    required this.onSelectIndex,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final duration = AppMotionTokens.resolveDuration(
      context,
      AppMotionTokens.standard,
    );
    final curve = AppMotionTokens.resolveCurve(
      context,
      AppMotionTokens.standardCurve,
    );

    return Row(
      children: [
        for (var i = 0; i < count; i++) ...[
          Expanded(
            child: Semantics(
              button: true,
              selected: i == currentIndex,
              label: '${i + 1} / $count',
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onSelectIndex(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: AppSpacingTokens.s12,
                  ),
                  child: ClipRRect(
                    borderRadius: AppRadiusTokens.pillBorderRadius,
                    child: Container(
                      height: 3.5,
                      color: AppArtworkPalette.onboardingGlassSurface,
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: AnimatedFractionallySizedBox(
                          duration: duration,
                          curve: curve,
                          widthFactor: i <= currentIndex ? 1.0 : 0.0,
                          heightFactor: 1.0,
                          child: SizedBox.expand(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: i == currentIndex
                                    ? tokens.accent
                                    : tokens.onAccent.withValues(alpha: 0.78),
                                borderRadius: AppRadiusTokens.pillBorderRadius,
                                boxShadow: i == currentIndex
                                    ? [
                                        BoxShadow(
                                          color: tokens.accent.withValues(
                                            alpha: 0.75,
                                          ),
                                          blurRadius: 10,
                                        ),
                                      ]
                                    : null,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (i < count - 1) const SizedBox(width: AppSpacingTokens.s8),
        ],
      ],
    );
  }
}
