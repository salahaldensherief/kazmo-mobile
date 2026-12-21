import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../app_strings.dart';
import '../../router/router_keys.dart';
import '../../theme/play_spot_theme.dart';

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
    final colors = PlaySpotColors.of(context);
    return Semantics(
      button: true,
      label: semanticLabel ?? AppStrings.backButtonLabel.tr(),
      child: Center(
        child: SizedBox(
          width: 48,
          height: 48,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap:
                  onPressed ??
                  () {
                    if (Navigator.canPop(context)) {
                      Navigator.of(context).maybePop();
                      return;
                    }
                    final router = GoRouter.maybeOf(context);
                    if (router != null && router.canPop()) {
                      router.pop();
                    } else if (router != null) {
                      router.goNamed(RouterKeys.home, extra: 0);
                    }
                  },
              child: Center(
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: backgroundColor ?? colors.surface,
                    shape: BoxShape.circle,
                    border: Border.all(color: colors.border),
                    boxShadow: colors.isDark ? const [] : colors.cardShadow,
                  ),
                  child: Icon(
                    icon ?? Icons.arrow_back_rounded,
                    color: color ?? colors.ink,
                    size: 19,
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
