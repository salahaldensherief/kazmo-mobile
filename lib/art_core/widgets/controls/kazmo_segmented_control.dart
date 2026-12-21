import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_component_tokens.dart';
import '../../theme/app_elevation_tokens.dart';
import '../../theme/app_motion_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../text/app_text.dart';

class KazmoSegmentedControl extends StatefulWidget {
  final List<String> labels;
  final int selectedIndex;
  final bool fixedPrimary;
  final ValueChanged<int>? onChanged;

  const KazmoSegmentedControl({
    super.key,
    required this.labels,
    required this.selectedIndex,
    this.onChanged,
    this.fixedPrimary = false,
  });

  @override
  State<KazmoSegmentedControl> createState() => _KazmoSegmentedControlState();
}

class _KazmoSegmentedControlState extends State<KazmoSegmentedControl> {
  int? _focusedIndex;

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final count = widget.labels.length;
    if (count == 0) return const SizedBox.shrink();
    final selected = widget.selectedIndex;
    final filled = widget.fixedPrimary || isDark;
    final palette = widget.fixedPrimary ? AppColorTokens.light : tokens;
    final duration = AppMotionTokens.resolveDuration(
      context,
      AppMotionTokens.emphasized,
    );
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: selected.toDouble()),
      duration: duration,
      curve: AppMotionTokens.easeInOutCurve,
      builder: (context, position, _) => Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: AppSpacingTokens.s4,
              ),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: tokens.surfaceSubtle,
                  borderRadius: AppRadiusTokens.pillBorderRadius,
                ),
                child: selected < 0 || selected >= count
                    ? null
                    : Align(
                        alignment: AlignmentDirectional(
                          count == 1
                              ? 0
                              : 2 * position.clamp(0, count - 1) / (count - 1) -
                                    1,
                          0,
                        ),
                        child: FractionallySizedBox(
                          widthFactor: 1 / count,
                          heightFactor: 1,
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacingTokens.s4),
                            child: DecoratedBox(
                              key: const ValueKey('segment-indicator'),
                              decoration: BoxDecoration(
                                color: filled ? palette.accent : tokens.surface,
                                borderRadius: AppRadiusTokens.pillBorderRadius,
                              ),
                            ),
                          ),
                        ),
                      ),
              ),
            ),
          ),
          Row(
            children: [
              for (var index = 0; index < count; index++)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: index == selected,
                    child: FocusableActionDetector(
                      enabled: widget.onChanged != null,
                      onShowFocusHighlight: (value) =>
                          setState(() => _focusedIndex = value ? index : null),
                      child: GestureDetector(
                        key: ValueKey('segment-$index'),
                        onTap: widget.onChanged == null
                            ? null
                            : () => widget.onChanged?.call(index),
                        behavior: HitTestBehavior.opaque,
                        child: Container(
                          constraints: const BoxConstraints(
                            minHeight: AppComponentTokens.minHitTarget,
                          ),
                          alignment: Alignment.center,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacingTokens.s8,
                            vertical: AppSpacingTokens.s12,
                          ),
                          decoration: BoxDecoration(
                            borderRadius: AppRadiusTokens.pillBorderRadius,
                            boxShadow: _focusedIndex == index
                                ? AppElevationTokens.focusRing(tokens)
                                : null,
                          ),
                          child: AppText(
                            text: widget.labels[index],
                            variant: AppTextVariant.label,
                            fontWeight: index == selected
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: (position - index).abs() < .5
                                ? (filled ? palette.onAccent : tokens.ink)
                                : tokens.ink2,
                            textAlign: TextAlign.center,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
