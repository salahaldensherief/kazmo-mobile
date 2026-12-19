import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../text/app_text.dart';

enum KazmoTimelineState { done, current, rejected, locked }

class KazmoTimeline extends StatelessWidget {
  final List<(String title, String subtitle, KazmoTimelineState state)> steps;

  const KazmoTimeline({super.key, required this.steps});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Column(
      children: [
        for (var index = 0; index < steps.length; index++)
          Container(
            padding: const EdgeInsets.symmetric(vertical: AppSpacingTokens.s12),
            decoration: index == steps.length - 1
                ? null
                : BoxDecoration(
                    border: Border(bottom: BorderSide(color: tokens.border)),
                  ),
            child: Row(
              children: [
                _TimelineDot(state: steps[index].$3),
                const SizedBox(width: AppSpacingTokens.s12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: steps[index].$1,
                        variant: AppTextVariant.bodyStrong,
                        color: steps[index].$3 == KazmoTimelineState.locked
                            ? tokens.inkMuted
                            : tokens.ink,
                      ),
                      const SizedBox(height: AppSpacingTokens.s4),
                      AppText(
                        text: steps[index].$2,
                        variant: AppTextVariant.caption,
                        color: tokens.ink2,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _TimelineDot extends StatelessWidget {
  final KazmoTimelineState state;

  const _TimelineDot({required this.state});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final (IconData icon, Color soft, Color strong) = switch (state) {
      KazmoTimelineState.done => (
        Icons.check_rounded,
        tokens.successSoft,
        tokens.success,
      ),
      KazmoTimelineState.current => (
        Icons.schedule_rounded,
        tokens.warningSoft,
        tokens.warning,
      ),
      KazmoTimelineState.rejected => (
        Icons.close_rounded,
        tokens.dangerSoft,
        tokens.danger,
      ),
      KazmoTimelineState.locked => (
        Icons.lock_outline_rounded,
        tokens.surfaceSubtle,
        tokens.inkMuted,
      ),
    };
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(color: soft, shape: BoxShape.circle),
      child: Icon(icon, color: strong, size: 14),
    );
  }
}
