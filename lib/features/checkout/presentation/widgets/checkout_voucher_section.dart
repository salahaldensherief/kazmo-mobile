import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:kazmo/art_core/app_strings.dart';
import 'package:kazmo/art_core/theme/app_color_tokens.dart';
import 'package:kazmo/art_core/theme/app_component_tokens.dart';
import 'package:kazmo/art_core/theme/app_spacing_tokens.dart';
import 'package:kazmo/art_core/widgets/buttons/app_button.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:kazmo/art_core/widgets/buttons/res/button_content.dart';
import 'package:kazmo/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:kazmo/art_core/widgets/text/app_text.dart';
import 'package:kazmo/art_core/widgets/text_field/app_text_field.dart';
import 'package:kazmo/features/profile/presentation/profile/profile_cubit.dart';
import 'package:kazmo/features/profile/presentation/profile/profile_state.dart';

import '../checkout_cubit.dart';
import '../checkout_state.dart';
import 'checkout_voucher_sheet.dart';

/// Voucher entry: collapsed by default so payment methods stay above the fold;
/// expands on tap (or automatically when a voucher is applied) to reveal the
/// canonical 56 px field, `Apply` soft action, and saved-coupon sheet.
class CheckoutVoucherSection extends StatefulWidget {
  final TextEditingController voucherController;

  const CheckoutVoucherSection({super.key, required this.voucherController});

  @override
  State<CheckoutVoucherSection> createState() => _CheckoutVoucherSectionState();
}

class _CheckoutVoucherSectionState extends State<CheckoutVoucherSection> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ProfileCubit, ProfileState>(
      buildWhen: (previous, current) =>
          previous.myVouchers != current.myVouchers,
      builder: (context, profileState) {
        final availableVouchers = profileState.myVouchers
            .where((voucher) => voucher['status'] == 'active')
            .toList(growable: false);

        return BlocBuilder<CheckoutCubit, CheckoutState>(
          buildWhen: (previous, current) =>
              previous.selectedVoucher != current.selectedVoucher ||
              previous.discountAmount != current.discountAmount ||
              previous.status != current.status,
          builder: (context, checkoutState) {
            final appliedVoucher = checkoutState.selectedVoucher;
            final isOpen =
                _expanded ||
                appliedVoucher != null ||
                widget.voucherController.text.trim().isNotEmpty;
            return PlaySpotSurfaceCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _VoucherHeader(
                    applied: appliedVoucher != null,
                    expanded: isOpen,
                    onToggle: appliedVoucher == null
                        ? () => setState(() => _expanded = !_expanded)
                        : null,
                  ),
                  if (isOpen) ...[
                    const SizedBox(height: AppSpacingTokens.s8),
                    if (appliedVoucher != null)
                      _AppliedVoucherCard(
                        code: appliedVoucher['code']?.toString() ?? '',
                        discountAmount: checkoutState.discountAmount,
                      )
                    else
                      _VoucherField(
                        controller: widget.voucherController,
                        isBusy: checkoutState.status == CheckoutStatus.loading,
                      ),
                    const SizedBox(height: AppSpacingTokens.s12),
                    _SavedCouponsHint(
                      vouchers: availableVouchers,
                      hasAppliedVoucher: appliedVoucher != null,
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }
}

class _VoucherHeader extends StatelessWidget {
  final bool applied;
  final bool expanded;
  final VoidCallback? onToggle;

  const _VoucherHeader({
    required this.applied,
    required this.expanded,
    this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final removeButton = applied
        ? AppButton(
            variant: AppButtonVariant.ghost,
            size: AppButtonSize.compact,
            content: ButtonContent(label: AppStrings.remove.tr()),
            behavior: ButtonBehavior.tap(
              onTap: () => context.read<CheckoutCubit>().removeVoucher(),
            ),
          )
        : null;

    final row = Row(
      children: [
        Expanded(
          child: AppText(
            text: AppStrings.checkoutExternalCodeTitle.tr(),
            variant: AppTextVariant.bodyStrong,
            color: tokens.ink,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AppSpacingTokens.s8),
        if (removeButton != null)
          removeButton
        else ...[
          AppText(
            text: AppStrings.checkoutOptional.tr(),
            variant: AppTextVariant.caption,
            color: tokens.ink2,
          ),
          const SizedBox(width: AppSpacingTokens.s4),
          Icon(
            expanded
                ? Icons.keyboard_arrow_up_rounded
                : Icons.keyboard_arrow_down_rounded,
            size: 20,
            color: tokens.ink2,
          ),
        ],
      ],
    );

    if (onToggle == null) return row;
    return InkWell(
      onTap: onToggle,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 32),
        child: row,
      ),
    );
  }
}

class _VoucherField extends StatelessWidget {
  final TextEditingController controller;
  final bool isBusy;

  const _VoucherField({required this.controller, required this.isBusy});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: controller,
      builder: (context, value, _) {
        final code = value.text.trim();
        return Row(
          children: [
            Expanded(
              child: AppTextField(
                controller: controller,
                hint: AppStrings.checkoutVoucherCodeHint.tr(),
                textInputType: TextInputType.visiblePassword,
              ),
            ),
            const SizedBox(width: AppSpacingTokens.s8),
            SizedBox(
              width: AppComponentTokens.voucherActionButtonWidth,
              height: AppComponentTokens.fieldHeight,
              child: Center(
                child: AppButton(
                  variant: AppButtonVariant.soft,
                  block: true,
                  content: ButtonContent(label: AppStrings.checkoutApply.tr()),
                  behavior: ButtonBehavior.tap(
                    isEnabled: code.isNotEmpty && !isBusy,
                    onTap: () =>
                        context.read<CheckoutCubit>().applyVoucher(code),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _SavedCouponsHint extends StatelessWidget {
  final List<Map<String, dynamic>> vouchers;
  final bool hasAppliedVoucher;

  const _SavedCouponsHint({
    required this.vouchers,
    required this.hasAppliedVoucher,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    if (vouchers.isEmpty && !hasAppliedVoucher) {
      return AppText(
        text: AppStrings.checkoutReadyCouponHint.tr(),
        variant: AppTextVariant.caption,
        color: tokens.ink2,
      );
    }

    return Row(
      children: [
        Expanded(
          child: AppText(
            text: AppStrings.checkoutReadyCouponHint.tr(),
            variant: AppTextVariant.caption,
            color: tokens.ink2,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AppSpacingTokens.s8),
        AppButton(
          variant: AppButtonVariant.ghost,
          size: AppButtonSize.compact,
          content: ButtonContent(label: AppStrings.checkoutViewCoupons.tr()),
          behavior: ButtonBehavior.tap(
            onTap: () => CheckoutVoucherSheet.show(context, vouchers: vouchers),
          ),
        ),
      ],
    );
  }
}

class _AppliedVoucherCard extends StatelessWidget {
  final String code;
  final double discountAmount;

  const _AppliedVoucherCard({required this.code, required this.discountAmount});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return PlaySpotSurfaceCard(
      backgroundColor: tokens.successSoft,
      borderColor: tokens.success.withValues(alpha: 0.35),
      padding: const EdgeInsets.all(AppSpacingTokens.s12),
      child: Row(
        children: [
          Icon(
            Icons.confirmation_number_outlined,
            color: tokens.success,
            size: 20,
          ),
          const SizedBox(width: AppSpacingTokens.s12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Directionality(
                  textDirection: ui.TextDirection.ltr,
                  child: AppText(
                    text: code,
                    variant: AppTextVariant.bodyStrong,
                    color: tokens.ink,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(height: AppSpacingTokens.s4),
                AppText(
                  text: discountAmount > 0
                      ? AppStrings.youSaved.tr(
                          args: [discountAmount.toStringAsFixed(2)],
                        )
                      : AppStrings.voucherApplied.tr(),
                  variant: AppTextVariant.caption,
                  fontWeight: FontWeight.w700,
                  color: tokens.success,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s8),
          Icon(Icons.check_circle_rounded, color: tokens.success, size: 20),
        ],
      ),
    );
  }
}
