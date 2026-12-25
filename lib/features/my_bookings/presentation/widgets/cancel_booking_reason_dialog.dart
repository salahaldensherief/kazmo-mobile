import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_component_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/controls/kazmo_toggle.dart';
import 'package:playspot/art_core/widgets/text_field/app_text_field.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';

class CancelBookingReasonDialog extends StatefulWidget {
  final bool isPrepaid;
  final ValueChanged<String>? onRefundMethodSelected;

  const CancelBookingReasonDialog({
    super.key,
    this.isPrepaid = false,
    this.onRefundMethodSelected,
  });

  @override
  State<CancelBookingReasonDialog> createState() =>
      _CancelBookingReasonDialogState();
}

class _CancelBookingReasonDialogState extends State<CancelBookingReasonDialog> {
  final _detailsController = TextEditingController();
  String? _selectedReason;
  // Never preselect: the player must explicitly choose credit or cash.
  String? _selectedRefundMethod;
  bool _showError = false;
  bool _showRefundError = false;

  static const _reasons = [
    AppStrings.cancelReasonEmergency,
    AppStrings.cancelReasonCannotArrive,
    AppStrings.cancelReasonPlansChanged,
    AppStrings.cancelReasonOther,
  ];

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  void _submit() {
    final details = _detailsController.text.trim();
    final reason = _selectedReason == AppStrings.cancelReasonOther
        ? details
        : _selectedReason?.tr();
    if (reason == null || reason.isEmpty) {
      setState(() => _showError = true);
      return;
    }
    if (widget.isPrepaid) {
      final refundMethod = _selectedRefundMethod;
      if (refundMethod == null) {
        setState(() => _showRefundError = true);
        return;
      }
      widget.onRefundMethodSelected?.call(refundMethod);
    }
    Navigator.of(context).pop(reason);
  }

  @override
  Widget build(BuildContext context) {
    final otherSelected = _selectedReason == AppStrings.cancelReasonOther;
    final tokens = AppColorTokens.of(context);
    return Dialog(
      backgroundColor: tokens.surface,
      insetPadding: const EdgeInsets.symmetric(
        horizontal: AppSpacingTokens.s20,
        vertical: AppSpacingTokens.s12,
      ),
      shape: const RoundedRectangleBorder(
        borderRadius: AppRadiusTokens.dialogBorderRadius,
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: AppComponentTokens.dialogWidth,
        ),
        child: Padding(
          padding: const EdgeInsets.all(AppSpacingTokens.s16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: tokens.warningSoft,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.warning_amber_rounded,
                            color: tokens.warning,
                            size: 22,
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacingTokens.s8),
                      AppText(
                        text: AppStrings.cancelBookingTitle.tr(),
                        variant: AppTextVariant.subheading,
                        fontWeight: FontWeight.w700,
                        color: tokens.ink,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacingTokens.s4),
                      AppText(
                        text: AppStrings.cancelReasonPrompt.tr(),
                        variant: AppTextVariant.caption,
                        color: tokens.ink2,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacingTokens.s12),
                      for (final reason in _reasons) ...[
                        _ReasonOption(
                          reasonKey: reason,
                          selected: _selectedReason == reason,
                          onTap: () => setState(() {
                            _selectedReason = reason;
                            _showError = false;
                          }),
                        ),
                        const SizedBox(height: AppSpacingTokens.s8),
                      ],
                      if (otherSelected) ...[
                        AppTextField(
                          controller: _detailsController,
                          hint: AppStrings.cancelReasonDetailsHint.tr(),
                          maxLines: 2,
                          maxLength: 300,
                          errorText: _showError
                              ? AppStrings.cancelReasonRequired.tr()
                              : null,
                          onChanged: (_) {
                            if (_showError) setState(() => _showError = false);
                          },
                        ),
                        const SizedBox(height: AppSpacingTokens.s8),
                      ] else if (_showError) ...[
                        AppText(
                          text: AppStrings.cancelReasonRequired.tr(),
                          variant: AppTextVariant.caption,
                          color: tokens.danger,
                        ),
                        const SizedBox(height: AppSpacingTokens.s8),
                      ],
                      if (widget.isPrepaid) ...[
                        const SizedBox(height: AppSpacingTokens.s8),
                        AppText(
                          text: AppStrings.cancelRefundMethodQuestion.tr(),
                          variant: AppTextVariant.bodyStrong,
                          color: tokens.ink,
                        ),
                        const SizedBox(height: AppSpacingTokens.s4),
                        AppText(
                          text: AppStrings.cancelRefundLoungeNotice.tr(),
                          variant: AppTextVariant.caption,
                          color: tokens.ink2,
                        ),
                        const SizedBox(height: AppSpacingTokens.s8),
                        _ReasonOption(
                          reasonKey: AppStrings.cancelRefundMethodCredit,
                          selected: _selectedRefundMethod == 'lounge_credit',
                          onTap: () => setState(() {
                            _selectedRefundMethod = 'lounge_credit';
                            _showRefundError = false;
                          }),
                        ),
                        const SizedBox(height: AppSpacingTokens.s8),
                        _ReasonOption(
                          reasonKey: AppStrings.cancelRefundMethodCash,
                          selected: _selectedRefundMethod == 'cash_at_lounge',
                          onTap: () => setState(() {
                            _selectedRefundMethod = 'cash_at_lounge';
                            _showRefundError = false;
                          }),
                        ),
                        if (_showRefundError) ...[
                          const SizedBox(height: AppSpacingTokens.s8),
                          AppText(
                            text: AppStrings.cancelRefundMethodRequired.tr(),
                            variant: AppTextVariant.caption,
                            color: tokens.danger,
                          ),
                        ],
                        const SizedBox(height: AppSpacingTokens.s8),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: AppSpacingTokens.s8),
              AppButton(
                variant: AppButtonVariant.secondary,
                size: AppButtonSize.compact,
                block: true,
                content: ButtonContent(label: AppStrings.keepBooking.tr()),
                behavior: ButtonBehavior.tap(
                  onTap: () => Navigator.of(context).pop(),
                ),
              ),
              const SizedBox(height: AppSpacingTokens.s4),
              AppButton(
                variant: AppButtonVariant.danger,
                size: AppButtonSize.compact,
                block: true,
                content: ButtonContent(label: AppStrings.yesCancel.tr()),
                behavior: ButtonBehavior.tap(onTap: _submit),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReasonOption extends StatelessWidget {
  final String reasonKey;
  final bool selected;
  final VoidCallback onTap;

  const _ReasonOption({
    required this.reasonKey,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Semantics(
      selected: selected,
      button: true,
      child: InkWell(
        key: ValueKey(reasonKey),
        onTap: onTap,
        borderRadius: AppRadiusTokens.controlBorderRadius,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: AppComponentTokens.minHitTarget,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacingTokens.s12,
            vertical: AppSpacingTokens.s8,
          ),
          decoration: BoxDecoration(
            color: selected ? tokens.accentSoft : tokens.surfaceSubtle,
            borderRadius: AppRadiusTokens.controlBorderRadius,
            border: Border.all(
              color: selected ? tokens.accent : tokens.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            children: [
              IgnorePointer(
                child: KazmoToggle(
                  kind: KazmoToggleKind.radio,
                  value: selected,
                  onChanged: (_) {},
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s8),
              Expanded(
                child: AppText(
                  text: reasonKey.tr(),
                  variant: AppTextVariant.body,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: tokens.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
