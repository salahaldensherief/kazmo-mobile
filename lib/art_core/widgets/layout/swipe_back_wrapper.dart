import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class SwipeBackWrapper extends StatelessWidget {
  final Widget child;

  const SwipeBackWrapper({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final screenWidth = MediaQuery.sizeOf(context).width;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragUpdate: (details) {
        final startX = details.globalPosition.dx - details.delta.dx;
        final triggered = isRtl
            ? details.delta.dx < -12 && startX > screenWidth - 28
            : details.delta.dx > 12 && startX < 28;
        if (triggered && context.canPop()) {
          context.pop();
        }
      },
      child: child,
    );
  }
}
