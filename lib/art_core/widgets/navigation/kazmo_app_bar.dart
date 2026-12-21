import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../router/router_keys.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_component_tokens.dart';
import '../../theme/app_elevation_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../text/app_text.dart';

class KazmoAppBar extends StatelessWidget {
  final String title;
  final String? subline;
  final bool back;
  final VoidCallback? onBack;
  final Widget? end;

  const KazmoAppBar({
    super.key,
    required this.title,
    this.subline,
    this.back = true,
    this.onBack,
    this.end,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Container(
      constraints: const BoxConstraints(
        minHeight: AppComponentTokens.appBarHeight,
      ),
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s12,
        AppSpacingTokens.s4,
        AppSpacingTokens.s12,
        AppSpacingTokens.s4,
      ),
      child: Row(
        children: [
          SizedBox(
            width: AppComponentTokens.minHitTarget,
            child: back ? _BackButton(onTap: onBack) : const SizedBox.shrink(),
          ),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppText(
                  text: title,
                  variant: AppTextVariant.heading,
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                if (subline != null) ...[
                  const SizedBox(height: AppSpacingTokens.s4),
                  AppText(
                    text: subline ?? '',
                    variant: AppTextVariant.overline,
                    fontWeight: FontWeight.w600,
                    color: tokens.ink2,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ],
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: AppComponentTokens.minHitTarget,
            ),
            child: Align(
              alignment: AlignmentDirectional.centerEnd,
              widthFactor: 1.0,
              child: end ?? const SizedBox.shrink(),
            ),
          ),
        ],
      ),
    );
  }
}

class _BackButton extends StatefulWidget {
  final VoidCallback? onTap;

  const _BackButton({this.onTap});

  @override
  State<_BackButton> createState() => _BackButtonState();
}

class _BackButtonState extends State<_BackButton> {
  bool _focused = false;

  void _handleBack(BuildContext context) {
    final custom = widget.onTap;
    if (custom != null) {
      custom();
      return;
    }
    if (Navigator.canPop(context)) {
      Navigator.of(context).maybePop();
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null && router.canPop()) {
      router.pop();
      return;
    }
    if (router != null) {
      router.goNamed(RouterKeys.home, extra: 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return FocusableActionDetector(
      onShowFocusHighlight: (value) => setState(() => _focused = value),
      child: Semantics(
        button: true,
        label: MaterialLocalizations.of(context).backButtonTooltip,
        child: InkResponse(
          onTap: () => _handleBack(context),
          radius: AppComponentTokens.minHitTarget / 2,
          child: SizedBox(
            width: AppComponentTokens.minHitTarget,
            height: AppComponentTokens.minHitTarget,
            child: Center(
              child: Container(
                width: AppComponentTokens.iconButtonLarge,
                height: AppComponentTokens.iconButtonLarge,
                decoration: BoxDecoration(
                  color: tokens.surface,
                  shape: BoxShape.circle,
                  border: Border.all(color: tokens.border),
                  boxShadow: _focused
                      ? AppElevationTokens.focusRing(tokens)
                      : null,
                ),
                child: Icon(
                  Icons.arrow_back_rounded,
                  size: 18,
                  color: tokens.ink,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
