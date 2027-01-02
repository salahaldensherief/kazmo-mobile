import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';

/// Paints the KAZMO -> K.O IMPACT reveal:
/// 1. Holds full KAZMO cleanly.
/// 2. Vacuums A, Z, M inward into a central indigo vortex ("suction implosion").
/// 3. Pulls K and O together around the condensed core.
/// 4. Snaps the indigo diamond into place with a crisp shockwave & impact punch.
class ImpactPainter extends CustomPainter {
  const ImpactPainter({
    required this.ink,
    required this.accent,
    this.progress = 1,
  });

  final Color ink;
  final Color accent;
  final double progress;

  static final _k = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(18, 0)
    ..lineTo(46, 0)
    ..lineTo(39.7, 35)
    ..lineTo(76, 0)
    ..lineTo(112, 0)
    ..lineTo(59, 50)
    ..lineTo(94, 100)
    ..lineTo(58, 100)
    ..lineTo(34.3, 65)
    ..lineTo(28, 100)
    ..lineTo(0, 100)
    ..close();

  static final _a = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(103, 100)
    ..lineTo(152, 0)
    ..lineTo(195, 0)
    ..lineTo(206, 100)
    ..lineTo(177, 100)
    ..lineTo(175.42, 81)
    ..lineTo(140.42, 81)
    ..lineTo(132, 100)
    ..close()
    ..moveTo(150.56, 58)
    ..lineTo(173.56, 58)
    ..lineTo(169.58, 19)
    ..close();

  static final _z = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(230, 0)
    ..lineTo(320, 0)
    ..lineTo(315.86, 23)
    ..lineTo(255.32, 76)
    ..lineTo(306.32, 76)
    ..lineTo(302, 100)
    ..lineTo(211, 100)
    ..lineTo(215.14, 77)
    ..lineTo(275.68, 24)
    ..lineTo(225.68, 24)
    ..close();

  static final _m = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(332, 0)
    ..lineTo(362, 0)
    ..lineTo(378.8, 40)
    ..lineTo(410, 0)
    ..lineTo(440, 0)
    ..lineTo(422, 100)
    ..lineTo(395, 100)
    ..lineTo(405.44, 42)
    ..lineTo(371.06, 83)
    ..lineTo(351.44, 42)
    ..lineTo(341, 100)
    ..lineTo(314, 100)
    ..close();

  static Path _buildO(double carve) {
    final notchX = ui.lerpDouble(95.0, 111.0, carve) ?? 111.0;
    return Path()
      ..fillType = PathFillType.evenOdd
      ..moveTo(122, 0)
      ..lineTo(185, 0)
      ..lineTo(202.04, 22)
      ..lineTo(191.96, 78)
      ..lineTo(167, 100)
      ..lineTo(104, 100)
      ..lineTo(89.6, 80)
      ..lineTo(91.76, 68)
      ..lineTo(notchX, 50)
      ..lineTo(98.24, 32)
      ..lineTo(100.4, 20)
      ..close()
      ..moveTo(135.68, 24)
      ..lineTo(165.68, 24)
      ..lineTo(172.88, 34)
      ..lineTo(167.12, 66)
      ..lineTo(156.32, 76)
      ..lineTo(126.32, 76)
      ..lineTo(119.12, 66)
      ..lineTo(124.88, 34)
      ..close();
  }

  static final _oFinal = _buildO(1.0);

  static final _dot = Path()
    ..fillType = PathFillType.evenOdd
    ..moveTo(87.42, 31)
    ..lineTo(101, 50)
    ..lineTo(80.58, 69)
    ..lineTo(67, 50)
    ..close();

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.clamp(0.0, 1.0);

    // K & O slide inward as the middle is vacuumed into the center core.
    final slide = const Interval(
      0.38,
      0.78,
      curve: Curves.easeInOutCubic,
    ).transform(t);
    final gap = 348.0 * (1.0 - slide);
    final vortexX = 84.0 + gap / 2.0;

    // Crisp impact punch right when K & O lock around the diamond.
    final punchUp = Curves.easeOut.transform(
      ((t - 0.77) / 0.06).clamp(0.0, 1.0),
    );
    final punchDown = Curves.easeOut.transform(
      ((t - 0.83) / 0.14).clamp(0.0, 1.0),
    );
    final punch = 1.0 + 0.045 * (punchUp - punchDown);

    final baseScale = (size.width / 206.0).clamp(0.0, size.height / 100.0);
    final zoom = baseScale * punch;

    canvas.save();
    canvas.translate(
      (size.width - zoom * (206.0 + gap)) / 2.0,
      (size.height - zoom * 100.0) / 2.0,
    );
    canvas.scale(zoom);

    final paint = Paint()..color = ink;

    // 1. Draw outer anchor letters K and O.
    // O stays 100% full/intact until the indigo diamond punches the V-notch in.
    final carve = const Interval(
      0.74,
      0.88,
      curve: Curves.easeOutBack,
    ).transform(t);
    final oPath = carve >= 0.999 ? _oFinal : _buildO(carve);
    canvas.drawPath(_k, paint);
    canvas.drawPath(oPath.shift(Offset(gap, 0)), paint);

    // 2. Draw A, Z, M being vacuumed/sucked into the center vortex (vortexX, 50).
    // Z gets pulled in first, then A and M stretch & accelerate into the center.
    _drawSuckedLetter(
      canvas: canvas,
      path: _z,
      letterCenterX: 265.5,
      gap: gap,
      vortexX: vortexX,
      t: t,
      start: 0.22,
      end: 0.56,
      spinDirection: 1.0,
    );
    _drawSuckedLetter(
      canvas: canvas,
      path: _a,
      letterCenterX: 154.5,
      gap: gap,
      vortexX: vortexX,
      t: t,
      start: 0.27,
      end: 0.63,
      spinDirection: 0.6,
    );
    _drawSuckedLetter(
      canvas: canvas,
      path: _m,
      letterCenterX: 377.0,
      gap: gap,
      vortexX: vortexX,
      t: t,
      start: 0.27,
      end: 0.63,
      spinDirection: -0.6,
    );

    // 3. Central energy core that builds while sucking A, Z, M in, then snaps into _dot.
    if (t > 0.25 && t < 0.78) {
      final suctionPeak = math.sin(
        ((t - 0.25) / 0.53).clamp(0.0, 1.0) * math.pi,
      );
      final coreScale = 0.25 + 0.55 * suctionPeak;
      final glowPaint = Paint()
        ..color = accent.withValues(alpha: 0.35 * suctionPeak)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12);
      canvas.drawCircle(Offset(vortexX, 50), 22 * suctionPeak, glowPaint);

      canvas.save();
      canvas.translate(vortexX, 50);
      canvas.scale(coreScale);
      canvas.translate(-84, -50);
      canvas.drawPath(
        _dot,
        Paint()
          ..color = accent.withValues(
            alpha: (0.85 * suctionPeak).clamp(0.0, 1.0),
          ),
      );
      canvas.restore();
    }

    // 4. Final impact diamond + shockwave ring when K & O lock.
    final hit = const Interval(
      0.73,
      0.95,
      curve: Curves.easeOutBack,
    ).transform(t);
    if (hit > 0) {
      if (t < 0.99) {
        final waveT = const Interval(
          0.75,
          0.98,
          curve: Curves.easeOutCubic,
        ).transform(t);
        if (waveT > 0 && waveT < 1) {
          final waveScale = 1.0 + 1.15 * waveT;
          canvas.save();
          canvas.translate(84, 50);
          canvas.scale(waveScale);
          canvas.translate(-84, -50);
          canvas.drawPath(
            _dot,
            Paint()
              ..color = accent.withValues(alpha: 0.65 * (1.0 - waveT))
              ..style = PaintingStyle.stroke
              ..strokeWidth = ui.lerpDouble(4.0, 0.8, waveT) ?? 1.5,
          );
          canvas.restore();
        }
      }

      canvas.save();
      canvas.translate(84, 50);
      canvas.scale(hit);
      canvas.translate(-84, -50);
      canvas.drawPath(_dot, paint..color = accent);
      canvas.restore();
    }

    canvas.restore();
  }

  void _drawSuckedLetter({
    required Canvas canvas,
    required Path path,
    required double letterCenterX,
    required double gap,
    required double vortexX,
    required double t,
    required double start,
    required double end,
    required double spinDirection,
  }) {
    if (t >= end) return;
    final rawU = ((t - start) / (end - start)).clamp(0.0, 1.0);
    final pull = Curves.easeInCubic.transform(rawU);

    final baseOffsetX = gap / 2.0 - 174.0;
    final origCenterX = letterCenterX + baseOffsetX;
    final currCenterX =
        ui.lerpDouble(origCenterX, vortexX, pull) ?? origCenterX;

    // Stretch horizontally into the suction pull before collapsing into the center.
    final stretchX =
        (1.0 + 0.36 * math.sin(pull * math.pi)) * (1.0 - pull * pull);
    final pinchY = (1.0 - pull).clamp(0.0, 1.0);
    final angle = 0.22 * spinDirection * pull;

    // Keep ink strong during the pull, then dissolve cleanly at the vortex core.
    final alphaFactor = pull < 0.65
        ? 1.0
        : (1.0 - (pull - 0.65) / 0.35).clamp(0.0, 1.0);
    if (alphaFactor <= 0.001 || stretchX <= 0.001 || pinchY <= 0.001) return;

    canvas.save();
    canvas.translate(currCenterX, 50.0);
    canvas.rotate(angle);
    canvas.scale(stretchX, pinchY);
    canvas.translate(-letterCenterX, -50.0);
    canvas.drawPath(
      path,
      Paint()..color = ink.withValues(alpha: ink.a * alphaFactor),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(ImpactPainter oldDelegate) =>
      progress != oldDelegate.progress ||
      ink != oldDelegate.ink ||
      accent != oldDelegate.accent;
}

class ImpactReveal extends StatelessWidget {
  const ImpactReveal({super.key, required this.animation});
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: 'KAZMO',
      image: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: AnimatedBuilder(
            animation: animation,
            builder: (context, child) {
              final t = still ? 1.0 : animation.value.clamp(0.0, 1.0);
              final grow = const Interval(
                0.38,
                0.78,
                curve: Curves.easeInOutCubic,
              ).transform(t);
              // Matches the 172.0dp x 31.05dp native splash KAZMO wordmark on
              // frame 0 (inside Android 12's 192dp circular icon mask) so the
              // native-to-Flutter handoff has zero jump, then expands smoothly
              // into the final K•O hero lockup.
              return CustomPaint(
                size: Size(172.0 + 116.0 * grow, 31.05 + 55.95 * grow),
                painter: ImpactPainter(
                  progress: t,
                  ink: tokens.ink,
                  accent: tokens.accent,
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
