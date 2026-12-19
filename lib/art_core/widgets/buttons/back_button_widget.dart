import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_elevation_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app_strings.dart';
import '../../theme/app_color_tokens.dart';

class BackButtonWidget extends StatelessWidget {
  final VoidCallback? onPressed;
  final Color? color;
  final Color? backgroundColor;
  final IconData? icon;
  final String? semanticLabel;

  const BackButtonWidget({
    super.key,
    this.onPressed,
    this.color,
    this.backgroundColor,
    this.icon,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppColorTokens.of(context);
    return Semantics(
      button: true,
      label: semanticLabel ?? AppStrings.backButtonLabel.tr(),
      child: Center(
        child: SizedBox(
          width: AppSpacingTokens.s48,
          height: 48,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap:
                  onPressed ??
                  () {
                    if (context.canPop()) {
                      context.pop();
                    } else if (Navigator.canPop(context)) {
                      Navigator.pop(context);
                    }
                  },
              child: Center(
                child: Container(
                  width: AppComponentTokens.extent38,
                  height: AppComponentTokens.extent38,
                  decoration: BoxDecoration(
                    color: backgroundColor ?? colors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.border),
                    boxShadow: colors.isDark
                        ? const []
                        : AppElevationTokens.shadowCard,
                  ),
                  child: Icon(
                    icon ?? Icons.arrow_back_rounded,
                    color: color ?? colors.ink,
                    size: AppComponentTokens.extent19,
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
