import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_elevation_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../text/app_text.dart';

class KazmoTabs extends StatefulWidget {
  final List<String> labels;
  final int selectedIndex;
  final ValueChanged<int>? onChanged;
  final Map<int, int> counts;

  const KazmoTabs({
    super.key,
    required this.labels,
    required this.selectedIndex,
    this.onChanged,
    this.counts = const {},
  });

  @override
  State<KazmoTabs> createState() => _KazmoTabsState();
}

class _KazmoTabsState extends State<KazmoTabs> {
  int? _focusedIndex;

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: tokens.border)),
      ),
      child: Row(
        children: [
          for (var index = 0; index < widget.labels.length; index++) ...[
            if (index > 0) const SizedBox(width: AppSpacingTokens.s16),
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
                  child: Container(
                    height: 48,
                    decoration: BoxDecoration(
                      boxShadow: _focusedIndex == index
                          ? AppElevationTokens.focusRing(tokens)
                          : null,
                    ),
                    child: Stack(
                      alignment: Alignment.bottomCenter,
                      children: [
                        Center(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.baseline,
                            textBaseline: TextBaseline.alphabetic,
                            children: [
                              Flexible(
                                child: AppText(
                                  text: widget.labels[index],
                                  variant: AppTextVariant.label,
                                  fontWeight: index == widget.selectedIndex
                                      ? FontWeight.w700
                                      : FontWeight.w600,
                                  color: index == widget.selectedIndex
                                      ? tokens.accent
                                      : tokens.ink2,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (widget.counts[index] != null) ...[
                                const SizedBox(width: AppSpacingTokens.s4),
                                AppText(
                                  text: '${widget.counts[index]}',
                                  variant: AppTextVariant.caption,
                                  color: tokens.inkMuted,
                                ),
                              ],
                            ],
                          ),
                        ),
                        PositionedDirectional(
                          start: 0,
                          end: 0,
                          bottom: 0,
                          child: Container(
                            height: 2,
                            color: index == widget.selectedIndex
                                ? tokens.accent
                                : Colors.transparent,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
