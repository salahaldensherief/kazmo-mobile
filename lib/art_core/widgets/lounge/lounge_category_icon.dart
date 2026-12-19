import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:flutter/material.dart';
import '../../theme/app_sizes.dart';
import '../../theme/app_color_tokens.dart';

class LoungeCategoryIcon extends StatelessWidget {
  final IconData icon;

  const LoungeCategoryIcon({super.key, required this.icon});

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Padding(
      padding: EdgeInsetsDirectional.only(end: AppSizes.w4),
      child: Container(
        padding: EdgeInsets.all(
          AppSizes.w4 / 1.3,
        ), // Approx AppComponentTokens.extent3
        decoration: BoxDecoration(
          color: colors.isDark ? colors.surfaceSubtle : colors.surfaceSubtle,
          borderRadius: BorderRadius.circular(AppSizes.r4),
        ),
        child: Icon(
          icon,
          size: AppComponentTokens.extent12,
          color: colors.ink2,
        ),
      ),
    );
  }
}
