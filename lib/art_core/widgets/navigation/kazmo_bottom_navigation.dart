import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_component_tokens.dart';
import '../../theme/app_motion_tokens.dart';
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

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(
          AppSpacingTokens.s16,
          0,
          AppSpacingTokens.s16,
          AppComponentTokens.bottomNavBottomOffset,
        ),
        child: Container(
          height: AppComponentTokens.bottomNavHeight,
          padding: const EdgeInsets.symmetric(
            vertical: AppSpacingTokens.s8,
            horizontal: AppSpacingTokens.s12,
          ),
          decoration: BoxDecoration(
            color: tokens.surface,
            borderRadius: AppRadiusTokens.dialogBorderRadius,
            border: Border.all(color: tokens.border),
          ),
          child: Row(
            children: [
              for (var index = 0; index < items.length; index++) ...[
                if (index > 0) const SizedBox(width: AppSpacingTokens.s8),
                Expanded(
                  child: GestureDetector(
                    onTap: () => onChanged(index),
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedContainer(
                      key: ValueKey('bottom-nav-$index'),
                      duration: AppMotionTokens.resolveDuration(
                        context,
                        AppMotionTokens.standard,
                      ),
                      height: 48,
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacingTokens.s12,
                      ),
                      decoration: BoxDecoration(
                        color: index == selectedIndex
                            ? activeBackground
                            : Colors.transparent,
                        borderRadius: AppRadiusTokens.pillBorderRadius,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            items[index].$1,
                            size: 20,
                            color: index == selectedIndex
                                ? tokens.onAccent
                                : tokens.ink2,
                          ),
                          const SizedBox(width: AppSpacingTokens.s8),
                          Flexible(
                            child: AppText(
                              text: items[index].$2,
                              variant: AppTextVariant.caption,
                              fontWeight: index == selectedIndex
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: index == selectedIndex
                                  ? tokens.onAccent
                                  : tokens.ink2,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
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
