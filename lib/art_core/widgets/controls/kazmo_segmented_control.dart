import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_elevation_tokens.dart';
import '../../theme/app_motion_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../text/app_text.dart';

class KazmoSegmentedControl extends StatefulWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int>? onChanged;

  const KazmoSegmentedControl({
    super.key,
    required this.labels,
    required this.selectedIndex,
    this.onChanged,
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
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 48),
      child: Center(
        heightFactor: 1,
        child: Container(
          height: 40,
          padding: const EdgeInsets.all(AppSpacingTokens.s4),
          decoration: BoxDecoration(
            color: tokens.surfaceSubtle,
            borderRadius: AppRadiusTokens.pillBorderRadius,
          ),
          child: Row(
            children: [
              for (var index = 0; index < widget.labels.length; index++) ...[
                if (index > 0) const SizedBox(width: AppSpacingTokens.s4),
                Expanded(
                  child: FocusableActionDetector(
                    enabled: widget.onChanged != null,
                    onShowFocusHighlight: (value) =>
                        setState(() => _focusedIndex = value ? index : null),
                    child: GestureDetector(
                      onTap: widget.onChanged == null
                          ? null
                          : () => widget.onChanged?.call(index),
                      behavior: HitTestBehavior.opaque,
                      child: AnimatedContainer(
                        key: ValueKey('segment-$index'),
                        duration: AppMotionTokens.resolveDuration(
                          context,
                          AppMotionTokens.standard,
                        ),
                        height: 32,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: index == widget.selectedIndex
                              ? (isDark ? tokens.accent : tokens.surface)
                              : Colors.transparent,
                          borderRadius: AppRadiusTokens.pillBorderRadius,
                          boxShadow: _focusedIndex == index
                              ? AppElevationTokens.focusRing(tokens)
                              : null,
                        ),
                        child: AppText(
                          text: widget.labels[index],
                          variant: AppTextVariant.label,
                          fontWeight: index == widget.selectedIndex
                              ? FontWeight.w700
                              : FontWeight.w600,
                          color: index == widget.selectedIndex
                              ? (isDark ? tokens.onAccent : tokens.ink)
                              : tokens.ink2,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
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
