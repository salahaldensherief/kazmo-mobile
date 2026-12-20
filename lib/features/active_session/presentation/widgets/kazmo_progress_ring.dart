import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/text/app_text.dart';

/// `196 × 196` remaining-time ring used by `active-session`.
///
/// The ring only paints the progress and labels supplied by its caller; it never
/// derives, rounds or recalculates the amount or duration shown inside it.
class KazmoProgressRing extends StatelessWidget {
  static const double diameter = 196;
  static const double thickness = 12;

  /// Remaining fraction in the `0.0..1.0` range.
  final double progress;
  final String label;
  final String timeText;
  final String costLabel;
  final Widget cost;
  final Color? arcColor;

  const KazmoProgressRing({
    super.key,
    required this.progress,
    required this.label,
    required this.timeText,
    required this.costLabel,
    required this.cost,
    this.arcColor,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final resolved = progress.isFinite ? progress.clamp(0.0, 1.0) : 0.0;
    final innerDiameter = diameter - (thickness * 2);

    return Semantics(
      label: '$label $timeText',
      child: SizedBox.square(
        dimension: diameter,
        child: CustomPaint(
          painter: _KazmoRingPainter(
            progress: resolved,
            trackColor: tokens.surfaceSubtle,
            arcColor: arcColor ?? tokens.accent,
            thickness: thickness,
          ),
          child: Center(
            child: Container(
              width: innerDiameter,
              height: innerDiameter,
              decoration: BoxDecoration(
                color: tokens.surface,
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Padding(
                  padding: const EdgeInsetsDirectional.symmetric(
                    horizontal: AppSpacingTokens.s16,
                    vertical: AppSpacingTokens.s16,
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: innerDiameter - (AppSpacingTokens.s16 * 2),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          AppText(
                            text: label,
                            variant: AppTextVariant.overline,
                            fontWeight: FontWeight.w700,
                            color: tokens.ink2,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: AppSpacingTokens.s4),
                          Directionality(
                            textDirection: TextDirection.ltr,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: AppText.timer(
                                text: timeText,
                                color: tokens.ink,
                                textAlign: TextAlign.center,
                                maxLines: 1,
                              ),
                            ),
                          ),
                          const SizedBox(height: AppSpacingTokens.s4),
                          Wrap(
                            alignment: WrapAlignment.center,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: AppSpacingTokens.s4,
                            runSpacing: AppSpacingTokens.s4,
                            children: [
                              AppText(
                                text: costLabel,
                                variant: AppTextVariant.caption,
                                color: tokens.ink2,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              cost,
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _KazmoRingPainter extends CustomPainter {
  final double progress;
  final Color trackColor;
  final Color arcColor;
  final double thickness;

  const _KazmoRingPainter({
    required this.progress,
    required this.trackColor,
    required this.arcColor,
    required this.thickness,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.shortestSide - thickness) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress <= 0) return;

    final arcPaint = Paint()
      ..color = arcColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = thickness
      ..strokeCap = StrokeCap.butt;
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progress, false, arcPaint);
  }

  @override
  bool shouldRepaint(covariant _KazmoRingPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.trackColor != trackColor ||
        oldDelegate.arcColor != arcColor ||
        oldDelegate.thickness != thickness;
  }
}
