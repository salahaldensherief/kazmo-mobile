import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_component_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../text/app_text.dart';

class KazmoStepper extends StatelessWidget {
  final int value;
  final int min;
  final int max;
  final ValueChanged<int>? onChanged;

  const KazmoStepper({
    super.key,
    required this.value,
    this.min = 0,
    this.max = 99,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final enabled = onChanged != null;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepButton(
          icon: Icons.remove_rounded,
          enabled: enabled && value > min,
          filled: false,
          onTap: enabled && value > min
              ? () => onChanged?.call(value - 1)
              : null,
        ),
        const SizedBox(width: AppSpacingTokens.s16),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: 42),
          child: AppText(
            text: '$value',
            textDirection: TextDirection.ltr,
            variant: AppTextVariant.subheading,
            fontWeight: FontWeight.w600,
            color: enabled ? tokens.ink : tokens.inkMuted,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(width: AppSpacingTokens.s16),
        _StepButton(
          icon: Icons.add_rounded,
          enabled: enabled && value < max,
          filled: true,
          onTap: enabled && value < max
              ? () => onChanged?.call(value + 1)
              : null,
        ),
      ],
    );
  }
}

class _StepButton extends StatelessWidget {
  final IconData icon;
  final bool enabled;
  final bool filled;
  final VoidCallback? onTap;

  const _StepButton({
    required this.icon,
    required this.enabled,
    required this.filled,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Semantics(
      button: true,
      enabled: enabled,
      child: InkResponse(
        onTap: enabled ? onTap : null,
        radius: AppComponentTokens.minHitTarget / 2,
        child: SizedBox(
          width: AppComponentTokens.minHitTarget,
          height: AppComponentTokens.minHitTarget,
          child: Center(
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: filled
                    ? (enabled ? tokens.accent : tokens.surfaceSubtle)
                    : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(
                  color: enabled ? tokens.accent : tokens.border,
                  width: 2,
                ),
              ),
              child: Icon(
                icon,
                size: 16,
                color: filled
                    ? (enabled ? tokens.onAccent : tokens.inkMuted)
                    : (enabled ? tokens.accent : tokens.inkMuted),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
