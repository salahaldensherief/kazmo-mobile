import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:playspot/art_core/presentation/locale_cubit.dart';

import '../../app_strings.dart';
import '../../theme/app_color_tokens.dart';
import '../text/app_text.dart';

class LoungeStatusBadge extends StatefulWidget {
  final bool isOpen;
  const LoungeStatusBadge({super.key, required this.isOpen});

  @override
  State<LoungeStatusBadge> createState() => _LoungeStatusBadgeState();
}

class _LoungeStatusBadgeState extends State<LoungeStatusBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _scaleAnimation = Tween<double>(
      begin: 0.85,
      end: 1.25,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(LoungeStatusBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isOpen != oldWidget.isOpen) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    final shouldAnimate =
        widget.isOpen && !MediaQuery.disableAnimationsOf(context);
    if (shouldAnimate) {
      if (!_controller.isAnimating) _controller.repeat(reverse: true);
    } else {
      _controller.stop();
      _controller.reset();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LocaleCubit>();
    final colors = AppColorTokens.of(context);
    final fg = widget.isOpen ? colors.success : colors.danger;
    final bg = widget.isOpen ? colors.successSoft : colors.dangerSoft;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s8,
        vertical: AppSpacingTokens.s4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppRadiusTokens.pill),
        border: Border.all(color: fg.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          RepaintBoundary(
            child: widget.isOpen
                ? ScaleTransition(
                    scale: _scaleAnimation,
                    child: Container(
                      width: AppComponentTokens.extent6,
                      height: AppComponentTokens.extent6,
                      decoration: BoxDecoration(
                        color: fg,
                        shape: BoxShape.circle,
                      ),
                    ),
                  )
                : Container(
                    width: AppComponentTokens.extent6,
                    height: AppComponentTokens.extent6,
                    decoration: BoxDecoration(
                      color: fg,
                      shape: BoxShape.circle,
                    ),
                  ),
          ),
          const SizedBox(width: AppSpacingTokens.s4),
          AppText(
            text: widget.isOpen
                ? AppStrings.openNow.tr()
                : AppStrings.closed.tr(),
            variant: AppTextVariant.overline,
            color: fg,
            fontWeight: FontWeight.w700,
          ),
        ],
      ),
    );
  }
}
