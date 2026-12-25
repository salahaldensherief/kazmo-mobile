import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import 'package:playspot/art_core/app_strings.dart';
import 'package:playspot/art_core/theme/app_color_tokens.dart';
import 'package:playspot/art_core/theme/app_radius_tokens.dart';
import 'package:playspot/art_core/theme/app_spacing_tokens.dart';
import 'package:playspot/art_core/widgets/text/app_text.dart';
import '../../data/models/refund_request_model.dart';

/// Shows the player's refund requests in My Bookings (status, chosen refund
/// method, amount, and rejection reason when rejected).
///
/// Copy always states that the lounge returns the money — never KAZMO.
class RefundRequestsSection extends StatelessWidget {
  final List<RefundRequestModel> requests;

  const RefundRequestsSection({super.key, required this.requests});

  String _statusLabel(String status) {
    switch (status) {
      case 'settled_by_credit':
        return AppStrings.refundStatusSettledByCredit.tr();
      case 'returned':
        return AppStrings.refundStatusReturned.tr();
      case 'rejected':
        return AppStrings.refundStatusRejected.tr();
      default:
        return AppStrings.refundStatusPending.tr();
    }
  }

  String _methodLabel(String method) {
    return method == 'lounge_credit'
        ? AppStrings.refundMethodCreditLabel.tr()
        : AppStrings.refundMethodCashLabel.tr();
  }

  @override
  Widget build(BuildContext context) {
    if (requests.isEmpty) return const SizedBox.shrink();
    final tokens = AppColorTokens.of(context);

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacingTokens.s16,
        AppSpacingTokens.s12,
        AppSpacingTokens.s16,
        AppSpacingTokens.s4,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          AppText(
            text: AppStrings.refundRequestsSectionTitle.tr(),
            variant: AppTextVariant.subheading,
            color: tokens.ink,
          ),
          const SizedBox(height: AppSpacingTokens.s4),
          AppText(
            text: AppStrings.refundRequestsLoungeNotice.tr(),
            variant: AppTextVariant.caption,
            color: tokens.ink2,
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 240),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: requests.length,
              separatorBuilder: (_, _) =>
                  const SizedBox(height: AppSpacingTokens.s8),
              itemBuilder: (context, index) {
                final req = requests[index];
                final rejection = req.rejectionReason?.trim();
                return Container(
                  padding: const EdgeInsets.all(AppSpacingTokens.s12),
                  decoration: BoxDecoration(
                    color: tokens.surface,
                    borderRadius: AppRadiusTokens.cardBorderRadius,
                    border: Border.all(color: tokens.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: AppText(
                              text: _methodLabel(req.refundMethod),
                              variant: AppTextVariant.bodyStrong,
                              color: tokens.ink,
                            ),
                          ),
                          const SizedBox(width: AppSpacingTokens.s8),
                          AppText(
                            text: _statusLabel(req.status),
                            variant: AppTextVariant.label,
                            color: tokens.accent,
                          ),
                        ],
                      ),
                      const SizedBox(height: AppSpacingTokens.s4),
                      AppText(
                        text:
                            '${req.amount.toStringAsFixed(2)} ${AppStrings.egp.tr()}',
                        variant: AppTextVariant.price,
                        color: tokens.ink,
                      ),
                      if (req.status == 'rejected' &&
                          rejection != null &&
                          rejection.isNotEmpty) ...[
                        const SizedBox(height: AppSpacingTokens.s4),
                        AppText(
                          text:
                              '${AppStrings.refundRejectionReasonLabel.tr()}: $rejection',
                          variant: AppTextVariant.caption,
                          color: tokens.danger,
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
