import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../app_strings.dart';
import '../../theme/app_color_tokens.dart';
import '../../theme/app_component_tokens.dart';
import '../../theme/app_radius_tokens.dart';
import '../../theme/app_spacing_tokens.dart';
import '../text/app_text.dart';

/// Compact 3-step progress indicator for the booking journey:
/// 1. Room -> 2. Time -> 3. Payment.
class BookingFlowStepper extends StatelessWidget {
  final int currentStep;

  const BookingFlowStepper({super.key, required this.currentStep})
    : assert(currentStep >= 1 && currentStep <= 3);

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final steps = [
      (step: 1, label: AppStrings.bookingStepRoom.tr()),
      (step: 2, label: AppStrings.bookingStepTime.tr()),
      (step: 3, label: AppStrings.bookingStepPayment.tr()),
    ];

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s12,
        vertical: AppSpacingTokens.s8,
      ),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: AppRadiusTokens.cardBorderRadius,
        border: Border.all(color: tokens.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final isTight = constraints.maxWidth < 310 * textScale;
          return Row(
            children: [
              for (var i = 0; i < steps.length; i++) ...[
                if (i > 0)
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: isTight
                            ? AppSpacingTokens.s4
                            : AppSpacingTokens.s8,
                      ),
                      child: Container(
                        height: 2,
                        color: steps[i].step <= currentStep
                            ? tokens.success
                            : tokens.border,
                      ),
                    ),
                  ),
                Flexible(
                  flex: isTight ? 2 : 0,
                  child: _StepNode(
                    stepNumber: steps[i].step,
                    label: steps[i].label,
                    isCompleted: steps[i].step < currentStep,
                    isCurrent: steps[i].step == currentStep,
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _StepNode extends StatelessWidget {
  final int stepNumber;
  final String label;
  final bool isCompleted;
  final bool isCurrent;

  const _StepNode({
    required this.stepNumber,
    required this.label,
    required this.isCompleted,
    required this.isCurrent,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final badgeColor = isCompleted
        ? tokens.successSoft
        : isCurrent
        ? tokens.accent
        : tokens.surface2;
    final badgeBorder = isCompleted
        ? tokens.success
        : isCurrent
        ? tokens.accent
        : tokens.border;
    final textColor = isCurrent
        ? tokens.ink
        : isCompleted
        ? tokens.ink2
        : tokens.inkMuted;

    return Container(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s4,
        AppSpacingTokens.s4,
        AppSpacingTokens.s8,
        AppSpacingTokens.s4,
      ),
      decoration: isCurrent
          ? BoxDecoration(
              color: tokens.accentSoft,
              borderRadius: AppRadiusTokens.pillBorderRadius,
              border: Border.all(color: tokens.accentBorder),
            )
          : null,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: AppComponentTokens.stepperBadgeSize,
            height: AppComponentTokens.stepperBadgeSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: badgeColor,
              shape: BoxShape.circle,
              border: Border.all(color: badgeBorder),
            ),
            child: isCompleted
                ? Icon(Icons.check_rounded, size: 13, color: tokens.success)
                : AppText(
                    text: '$stepNumber',
                    variant: AppTextVariant.overline,
                    fontWeight: FontWeight.w700,
                    color: isCurrent ? tokens.onAccent : tokens.inkMuted,
                    maxLines: 1,
                  ),
          ),
          const SizedBox(width: AppSpacingTokens.s4),
          Flexible(
            child: AppText(
              text: label,
              variant: AppTextVariant.caption,
              fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w600,
              color: textColor,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
