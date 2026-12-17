import 'dart:ui' as ui;

import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/badges/play_spot_status_pill.dart';
import 'package:playspot/art_core/widgets/buttons/app_button.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_behavior.dart';
import 'package:playspot/art_core/widgets/buttons/res/button_content.dart';
import 'package:playspot/art_core/widgets/cards/play_spot_surface_card.dart';
import 'package:playspot/art_core/widgets/layout/app_bottom_sheet.dart';
import 'package:playspot/art_core/widgets/lists/kazmo_summary_row.dart';
import 'package:playspot/art_core/widgets/notifications/game_hud_toast.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import 'package:playspot/art_core/widgets/text/price_widget.dart';

import '../checkout_cubit.dart';
import '../checkout_state.dart';

/// Saved-coupon sheet: voucher preview, LTR code, the server-supplied total
/// after the coupon and the `Apply coupon` action.
class CheckoutVoucherSheet extends StatelessWidget {
  final List<Map<String, dynamic>> vouchers;

  const CheckoutVoucherSheet({super.key, required this.vouchers});

  static Future<void> show(
    BuildContext context, {
    required List<Map<String, dynamic>> vouchers,
  }) {
    final cubit = context.read<CheckoutCubit>();
    return AppBottomSheet.show<void>(
      context: context,
      child: BlocProvider<CheckoutCubit>.value(
        value: cubit,
        child: CheckoutVoucherSheet(vouchers: vouchers),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CheckoutCubit, CheckoutState>(
      buildWhen: (previous, current) =>
          previous.selectedVoucher != current.selectedVoucher ||
          previous.serverQuote != current.serverQuote ||
          previous.discountAmount != current.discountAmount,
      builder: (context, state) {
        final previewVoucher = _resolvePreview(state);
        final appliedCode = state.selectedVoucher?['code']?.toString() ?? '';
        final total = state.serverFinalTotal;

        return KazmoSheet(
          title: AppStrings.checkoutCouponSheetTitle.tr(),
          onClose: () => Navigator.of(context).pop(),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (previewVoucher != null)
                  _VoucherTicket(voucher: previewVoucher)
                else
                  AppText(
                    text: AppStrings.checkoutReadyCouponHint.tr(),
                    variant: AppTextVariant.caption,
                    color: AppColorTokens.of(context).ink2,
                  ),
                if (previewVoucher != null) ...[
                  const SizedBox(height: AppSpacingTokens.s12),
                  _VoucherCodeCard(
                    code: appliedCode.isNotEmpty
                        ? appliedCode
                        : (previewVoucher['code']?.toString() ?? ''),
                    total: appliedCode.isNotEmpty ? total : null,
                  ),
                ],
                if (vouchers.length > 1) ...[
                  const SizedBox(height: AppSpacingTokens.s12),
                  _VoucherList(vouchers: vouchers),
                ],
                const SizedBox(height: AppSpacingTokens.s16),
                if (previewVoucher != null)
                  AppButton(
                    block: true,
                    variant: AppButtonVariant.primary,
                    content: ButtonContent(
                      label: AppStrings.checkoutApplyCoupon.tr(),
                    ),
                    behavior: ButtonBehavior.tap(
                      onTap: () {
                        context.read<CheckoutCubit>().selectVoucher(
                          previewVoucher,
                        );
                        Navigator.of(context).pop();
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Map<String, dynamic>? _resolvePreview(CheckoutState state) {
    final appliedCode = state.selectedVoucher?['code']?.toString();
    if (appliedCode != null && appliedCode.isNotEmpty) {
      for (final voucher in vouchers) {
        if (voucher['code']?.toString() == appliedCode) return voucher;
      }
      return {'code': appliedCode};
    }
    return vouchers.isEmpty ? null : vouchers.first;
  }
}

class _VoucherTicket extends StatelessWidget {
  final Map<String, dynamic> voucher;

  const _VoucherTicket({required this.voucher});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return ClipRRect(
      borderRadius: AppRadiusTokens.cardBorderRadius,
      child: Container(
        decoration: BoxDecoration(
          color: tokens.surface,
          border: Border.all(color: tokens.border),
        ),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                width: 78,
                padding: const EdgeInsets.symmetric(
                  vertical: AppSpacingTokens.s12,
                ),
                color: tokens.accentSoft,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.confirmation_number_outlined,
                      color: tokens.accent,
                      size: 22,
                    ),
                    const SizedBox(height: AppSpacingTokens.s4),
                    AppText(
                      text: 'KAZMO',
                      variant: AppTextVariant.overline,
                      fontWeight: FontWeight.w700,
                      color: tokens.accentText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacingTokens.s12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      AppText(
                        text: _rewardTitle(voucher),
                        variant: AppTextVariant.bodyStrong,
                        color: tokens.ink,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: AppSpacingTokens.s4),
                      PlaySpotStatusPill(
                        label: AppStrings.checkoutVoucherAvailable.tr(),
                        tone: PlaySpotStatusTone.success,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _VoucherCodeCard extends StatelessWidget {
  final String code;
  final double? total;

  const _VoucherCodeCard({required this.code, this.total});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final totalValue = total;
    return PlaySpotSurfaceCard(
      padding: const EdgeInsets.all(AppSpacingTokens.s12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              AppText(
                text: AppStrings.checkoutVoucherCodeLabel.tr(),
                variant: AppTextVariant.caption,
                color: tokens.ink2,
              ),
              const Spacer(),
              Flexible(
                child: Directionality(
                  textDirection: ui.TextDirection.ltr,
                  child: AppText(
                    text: code,
                    variant: AppTextVariant.bodyStrong,
                    color: tokens.accentText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacingTokens.s8),
              IconButton(
                onPressed: code.isEmpty
                    ? null
                    : () {
                        Clipboard.setData(ClipboardData(text: code));
                        GameHudToast.show(
                          context,
                          AppStrings.codeCopied.tr(),
                          type: ToastType.success,
                        );
                      },
                tooltip: AppStrings.copyNumber.tr(),
                constraints: const BoxConstraints(
                  minWidth: AppSpacingTokens.s48,
                  minHeight: AppSpacingTokens.s48,
                ),
                icon: Icon(Icons.copy_rounded, size: 16, color: tokens.accent),
              ),
            ],
          ),
          if (totalValue != null) ...[
            const SizedBox(height: AppSpacingTokens.s8),
            Container(height: 1, color: tokens.border),
            KazmoSummaryRow(
              label: AppStrings.checkoutTotalAfterCoupon.tr(),
              variant: KazmoSummaryRowVariant.total,
              valueWidget: PriceWidget(
                price: totalValue,
                size: KazmoMoneySize.price,
                color: tokens.accentText,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _VoucherList extends StatelessWidget {
  final List<Map<String, dynamic>> vouchers;

  const _VoucherList({required this.vouchers});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppText(
          text: AppStrings.availableVouchers.tr(),
          variant: AppTextVariant.label,
          color: tokens.ink2,
        ),
        for (final voucher in vouchers) ...[
          const SizedBox(height: AppSpacingTokens.s8),
          PlaySpotSurfaceCard(
            tone: PlaySpotCardTone.subtle,
            onTap: () {
              context.read<CheckoutCubit>().selectVoucher(voucher);
              Navigator.of(context).pop();
            },
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Directionality(
                        textDirection: ui.TextDirection.ltr,
                        child: AppText(
                          text: voucher['code']?.toString() ?? '',
                          variant: AppTextVariant.bodyStrong,
                          color: tokens.accentText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(height: AppSpacingTokens.s4),
                      AppText(
                        text: _rewardTitle(voucher),
                        variant: AppTextVariant.caption,
                        color: tokens.ink2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
                Icon(
                  Icons.chevron_right_rounded,
                  color: tokens.inkMuted,
                  size: 18,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

String _rewardTitle(Map<String, dynamic> voucher) {
  if (voucher['reward_type'] == 'free_hour') {
    return AppStrings.freeHourReward.tr();
  }
  final value = voucher['reward_value']?.toString() ?? '0';
  return AppStrings.discountAmountReward.tr(args: [value]);
}
