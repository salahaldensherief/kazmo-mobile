import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_component_tokens.dart';
import '../../theme/app_motion_tokens.dart';
import '../../theme/app_optical_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../text/app_text.dart';

class KazmoBottomNavigation extends StatelessWidget {
  final List<(IconData, String)> items;
  final int selectedIndex;
  final ValueChanged<int> onChanged;

  const KazmoBottomNavigation({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeBackground = isDark ? tokens.accent : tokens.live;

    final scale = MediaQuery.textScalerOf(context).scale(1);
    final stacked = MediaQuery.sizeOf(context).width < 360 || scale > 1.15;
    final outerInset = scale > 1.5 ? AppSpacingTokens.s4 : AppSpacingTokens.s16;
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          outerInset,
          0,
          outerInset,
          AppComponentTokens.bottomNavBottomOffset,
        ),
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppComponentTokens.bottomNavHeight,
          ),
          padding: EdgeInsets.symmetric(
            vertical: AppSpacingTokens.s4,
            horizontal: stacked ? AppSpacingTokens.s4 : AppSpacingTokens.s12,
          ),
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: AppRadiusTokens.dialogBorderRadius,
            border: Border.all(color: tokens.border),
          ),
          child: Row(
            children: [
              for (var index = 0; index < items.length; index++) ...[
                if (index > 0)
                  SizedBox(
                    width: stacked ? AppSpacingTokens.s4 : AppSpacingTokens.s8,
                  ),
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: index == selectedIndex,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: AppRadiusTokens.pillBorderRadius,
                        onTap: () => onChanged(index),
                        child: AnimatedContainer(
                          key: ValueKey('bottom-nav-$index'),
                          duration: AppMotionTokens.resolveDuration(
                            context,
                            AppMotionTokens.standard,
                          ),
                          constraints: const BoxConstraints(
                            minHeight: AppComponentTokens.minHitTarget,
                          ),
                          padding: EdgeInsets.symmetric(
                            horizontal: stacked ? 0 : AppSpacingTokens.s4,
                            vertical: AppSpacingTokens.s4,
                          ),
                          decoration: BoxDecoration(
                            color: index == selectedIndex
                                ? activeBackground
                                : Colors.transparent,
                            borderRadius: AppRadiusTokens.pillBorderRadius,
                          ),
                          child: Flex(
                            direction: stacked
                                ? Axis.vertical
                                : Axis.horizontal,
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                items[index].$1,
                                size: AppSpacingTokens.s20,
                                color: index == selectedIndex
                                    ? tokens.onAccent
                                    : tokens.ink2,
                              ),
                              if (!stacked)
                                const SizedBox(width: AppSpacingTokens.s4),
                              Flexible(
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    top:
                                        2 *
                                        AppOpticalTokens.capCentreOffset(
                                          items[index].$2,
                                          AppTextVariant.caption.fontSize,
                                        ),
                                  ),
                                  child: AppText(
                                    text: items[index].$2,
                                    variant: AppTextVariant.caption,
                                    fontWeight: index == selectedIndex
                                        ? FontWeight.w600
                                        : FontWeight.w400,
                                    color: index == selectedIndex
                                        ? tokens.onAccent
                                        : tokens.ink2,
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
