import 'package:flutter/material.dart';

import '../../theme/app_color_tokens.dart';
import '../../theme/app_component_tokens.dart';
import '../../theme/app_typography_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../text/app_text.dart';

class KazmoStepper extends StatelessWidget {
  /// Optional copy next to the controls. It moves above them on narrow cards.
  final Widget? details;
  final String? incrementLabel;
  final String? decrementLabel;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int>? onChanged;

  const KazmoStepper({
    super.key,
    required this.value,
    this.details,
    this.incrementLabel,
    this.decrementLabel,
    this.min = 0,
    this.max = 99,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final enabled = onChanged != null;
    final controls = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _StepButton(
          icon: Icons.remove_rounded,
          label: decrementLabel,
          enabled: enabled && value > min,
          filled: false,
          onTap: enabled && value > min
              ? () => onChanged?.call(value - 1)
              : null,
        ),
        const SizedBox(width: AppSpacingTokens.s4),
        ConstrainedBox(
          constraints: const BoxConstraints(minWidth: AppSpacingTokens.s32),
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
        const SizedBox(width: AppSpacingTokens.s4),
        _StepButton(
          icon: Icons.add_rounded,
          label: incrementLabel,
          enabled: enabled && value < max,
          filled: true,
          onTap: enabled && value < max
              ? () => onChanged?.call(value + 1)
              : null,
        ),
      ],
    );
    final content = details;
    if (content == null) return controls;
    return LayoutBuilder(
      builder: (context, constraints) {
        // Leave room for the item name and both prices at the current text scale.
        final bodyScale =
            MediaQuery.textScalerOf(
              context,
            ).scale(AppTypographyTokens.bodySize) /
            AppTypographyTokens.bodySize;
        final textWidth = AppComponentTokens.stepperDetailsWidth * bodyScale;
        const controlsWidth =
            2 * AppComponentTokens.minHitTarget +
            AppSpacingTokens.s32 +
            AppSpacingTokens.s8;
        if (constraints.maxWidth <
            controlsWidth + AppSpacingTokens.s12 + textWidth) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              content,
              const SizedBox(height: AppSpacingTokens.s4),
              Align(alignment: AlignmentDirectional.centerEnd, child: controls),
            ],
          );
        }
        return Row(
          children: [
            Expanded(child: content),
            const SizedBox(width: AppSpacingTokens.s12),
            controls,
          ],
        );
      },
    );
  }
}

class _StepButton extends StatelessWidget {
  final String? label;
  final IconData icon;
  final bool enabled;
  final bool filled;
  final VoidCallback? onTap;

  const _StepButton({
    required this.icon,
    this.label,
    required this.enabled,
    required this.filled,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Semantics(
      button: true,
      label: label,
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
                    : (enabled ? tokens.accentText : tokens.inkMuted),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
