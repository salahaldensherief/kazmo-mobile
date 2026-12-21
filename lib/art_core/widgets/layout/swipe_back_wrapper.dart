import 'package:flutter/material.dart';

/// Edge-swipe back wrapper that triggers at most once per drag gesture and
/// routes through `Navigator.maybePop` so `PopScope` guards (e.g. Checkout
/// payment hold confirmation) are always respected.
class SwipeBackWrapper extends StatefulWidget {
  final Widget child;

  const SwipeBackWrapper({super.key, required this.child});

  @override
  State<SwipeBackWrapper> createState() => _SwipeBackWrapperState();
}

class _SwipeBackWrapperState extends State<SwipeBackWrapper> {
  bool _edgeDragEligible = false;
  bool _popTriggered = false;

  @override
  Widget build(BuildContext context) {
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final screenWidth = MediaQuery.sizeOf(context).width;
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragStart: (details) {
        final startX = details.globalPosition.dx;
        _edgeDragEligible = isRtl ? startX > screenWidth - 28 : startX < 28;
        _popTriggered = false;
      },
      onHorizontalDragUpdate: (details) {
        if (!_edgeDragEligible || _popTriggered) return;
        final triggered = isRtl
            ? details.delta.dx < -12
            : details.delta.dx > 12;
        if (triggered) {
          _popTriggered = true;
          Navigator.of(context).maybePop();
        }
      },
      onHorizontalDragEnd: (_) {
        _edgeDragEligible = false;
        _popTriggered = false;
      },
      onHorizontalDragCancel: () {
        _edgeDragEligible = false;
        _popTriggered = false;
      },
      child: widget.child,
    );
  }
}
