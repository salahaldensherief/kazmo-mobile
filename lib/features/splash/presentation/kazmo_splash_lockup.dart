import 'package:flutter/material.dart';
import 'package:kazmo/art_core/widgets/logo/impact_painter.dart';

class KazmoSplashLockup extends StatelessWidget {
  const KazmoSplashLockup({super.key, required this.animation});
  final Animation<double> animation;

  @override
  Widget build(BuildContext context) => ImpactReveal(animation: animation);
}
