import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../helper/screens_size_handler.dart';
import '../../theme/app_component_tokens.dart';

/// Some Android phone skins draw a camera without reporting a display cutout.
/// Supply one inset for SafeArea, app bars and edge-to-edge hero controls.
class PhoneTopInset extends StatelessWidget {
  const PhoneTopInset({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (Theme.of(context).platform != TargetPlatform.android ||
        media.orientation != Orientation.portrait ||
        media.size.shortestSide >= DeviceTypeHelper.tabletBreakpoint ||
        media.padding.top >= AppComponentTokens.phoneTopInset) {
      return child;
    }

    final top = math.max(
      media.viewPadding.top,
      AppComponentTokens.phoneTopInset,
    );
    return MediaQuery(
      data: media.copyWith(
        padding: media.padding.copyWith(top: top),
        viewPadding: media.viewPadding.copyWith(top: top),
      ),
      child: child,
    );
  }
}
