import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:flutter/material.dart';
import 'app_divider.dart';

class SliverAppDivider extends StatelessWidget {
  final double? verticalPadding;
  final Color? color;
  final double horizontalPadding;

  const SliverAppDivider({
    super.key,
    this.verticalPadding,
    this.color,
    this.horizontalPadding = AppSpacingTokens.s16,
  });

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
        child: AppDivider(verticalPadding: verticalPadding, color: color),
      ),
    );
  }
}
