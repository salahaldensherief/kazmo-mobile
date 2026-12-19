import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:flutter/material.dart';
import '../../theme/app_color_tokens.dart';

class AppDivider extends StatelessWidget {
  final double? verticalPadding;
  final Color? color;

  const AppDivider({super.key, this.verticalPadding, this.color});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: verticalPadding ?? AppSpacingTokens.s16,
      ),
      child: Divider(color: color ?? colors.border, thickness: 1),
    );
  }
}
