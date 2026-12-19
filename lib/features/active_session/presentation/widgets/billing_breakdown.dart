import 'package:easy_localization/easy_localization.dart';
import 'package:flutter/material.dart';

import '../../../../art_core/app_strings.dart';
import '../../../../art_core/theme/app_color_tokens.dart';
import '../../../../art_core/theme/app_radius_tokens.dart';
import '../../../../art_core/theme/app_spacing_tokens.dart';
import '../../../../art_core/widgets/badges/play_spot_status_pill.dart';
import '../../../../art_core/widgets/cards/play_spot_surface_card.dart';
import '../../../../art_core/widgets/feedback/kazmo_alert.dart';
import '../../../../art_core/widgets/lists/kazmo_summary_row.dart';
import '../../../../art_core/widgets/text/app_text.dart';
import '../../../../art_core/widgets/text/price_widget.dart';
import '../../domain/entities/active_session.dart';
import '../../domain/entities/order_item.dart';

/// `Billing breakdown` card: server-supplied figures only, plus an open-time
/// policy panel that never claims the bill is final.
class BillingBreakdownWidget extends StatelessWidget {
  final ActiveSession session;

  const BillingBreakdownWidget({super.key, required this.session});

  @override
  Widget build(BuildContext context) {
    final isOpenTimeActive =
        session.isOpenTime &&
        (session.status == 'active' || session.status == 'in_progress');
    return isOpenTimeActive
        ? _OpenTimeBilling(session: session)
        : _FixedSessionBilling(session: session);
  }
}

class _FixedSessionBilling extends StatelessWidget {
  final ActiveSession session;

  const _FixedSessionBilling({required this.session});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final orders = session.orders;
    final isCompleted = session.status == 'completed';
    return PlaySpotSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _BillingHeader(isCompleted: isCompleted),
          const SizedBox(height: AppSpacingTokens.s8),
          Divider(color: tokens.border, height: 1),
          const SizedBox(height: AppSpacingTokens.s4),
          KazmoSummaryRow(
            label: AppStrings.baseCost.tr(),
            valueWidget: PriceWidget(
              price: session.basePrice,
              size: KazmoMoneySize.compact,
            ),
          ),
          if (session.extensionsPrice > 0)
            KazmoSummaryRow(
              label: AppStrings.extensions.tr(),
              valueWidget: PriceWidget(
                price: session.extensionsPrice,
                size: KazmoMoneySize.compact,
              ),
            ),
          if (orders.isNotEmpty)
            KazmoSummaryRow(
              label: AppStrings.canteen.tr(),
              valueWidget: PriceWidget(
                price: session.ordersTotal,
                size: KazmoMoneySize.compact,
              ),
            ),
          if (orders.isNotEmpty) _OrderLines(orders: orders),
          KazmoSummaryRow(
            label: isCompleted
                ? AppStrings.total.tr()
                : AppStrings.currentTotal.tr(),
            variant: KazmoSummaryRowVariant.total,
            valueWidget: PriceWidget(
              price: session.grandTotal,
              size: KazmoMoneySize.price,
              color: tokens.accentText,
            ),
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          AppText(
            text: AppStrings.cashierFinalBillNote.tr(),
            variant: AppTextVariant.caption,
            color: tokens.ink2,
          ),
        ],
      ),
    );
  }
}

class _OpenTimeBilling extends StatelessWidget {
  final ActiveSession session;

  const _OpenTimeBilling({required this.session});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final policy = session.openTimePricingSnapshot;
    final rate = policy['hourly_rate'] ?? policy['effective_hourly_rate'];
    final minimum = policy['minimum_minutes'];
    final rounding = policy['rounding_minutes'];
    final runningTotal = session.openTimeRunningTotal;
    final chargeableOrders = session.orders
        .where((order) => !order.isCancelled)
        .toList(growable: false);

    return PlaySpotSurfaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: AppText(
                  text: AppStrings.openTimeElapsed.tr(),
                  variant: AppTextVariant.heading,
                  fontWeight: FontWeight.w700,
                  color: tokens.ink,
                ),
              ),
              PlaySpotStatusPill(
                label: AppStrings.openTimeDuration.tr(),
                tone: session.openTimeIsOverdue
                    ? PlaySpotStatusTone.warning
                    : PlaySpotStatusTone.accent,
              ),
            ],
          ),
          if (runningTotal != null && runningTotal > 0) ...[
            const SizedBox(height: AppSpacingTokens.s12),
            KazmoSummaryRow(
              label: AppStrings.openTimeRunningAmount.tr(),
              variant: KazmoSummaryRowVariant.total,
              valueWidget: PriceWidget(
                price: runningTotal,
                size: KazmoMoneySize.price,
                color: tokens.accentText,
              ),
            ),
          ],
          const SizedBox(height: AppSpacingTokens.s12),
          if (rate is num)
            AppText(
              text: AppStrings.openTimePolicy.tr(
                namedArgs: {'rate': rate.toStringAsFixed(2)},
              ),
              variant: AppTextVariant.caption,
              color: tokens.ink2,
            ),
          if (minimum is num)
            AppText(
              text: AppStrings.openTimeMinimum.tr(
                namedArgs: {'minutes': minimum.toString()},
              ),
              variant: AppTextVariant.caption,
              color: tokens.ink2,
            ),
          if (rounding is num)
            AppText(
              text: AppStrings.openTimeRounding.tr(
                namedArgs: {'minutes': rounding.toString()},
              ),
              variant: AppTextVariant.caption,
              color: tokens.ink2,
            ),
          const SizedBox(height: AppSpacingTokens.s12),
          KazmoAlert(
            tone: KazmoAlertTone.warning,
            icon: Icons.schedule_rounded,
            title: AppStrings.openTimeBillPending.tr(),
            body: AppStrings.openTimeAmountDuePending.tr(),
          ),
          const SizedBox(height: AppSpacingTokens.s8),
          AppText(
            text: AppStrings.openTimeCollectionUnconfirmed.tr(),
            variant: AppTextVariant.caption,
            color: tokens.ink2,
          ),
          if (chargeableOrders.isNotEmpty) ...[
            const SizedBox(height: AppSpacingTokens.s12),
            Divider(color: tokens.border, height: 1),
            const SizedBox(height: AppSpacingTokens.s8),
            AppText(
              text: AppStrings.canteenMenu.tr(),
              variant: AppTextVariant.label,
              fontWeight: FontWeight.w700,
              color: tokens.ink,
            ),
            _OrderLines(orders: chargeableOrders),
            const SizedBox(height: AppSpacingTokens.s8),
            AppText(
              text: AppStrings.openTimeCanteenCharges.tr(
                namedArgs: {'amount': session.ordersTotal.toStringAsFixed(2)},
              ),
              variant: AppTextVariant.bodyStrong,
              color: tokens.accentText,
            ),
          ],
        ],
      ),
    );
  }
}

class _BillingHeader extends StatelessWidget {
  final bool isCompleted;

  const _BillingHeader({this.isCompleted = false});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    return Row(
      children: [
        Expanded(
          child: AppText(
            text: AppStrings.billingBreakdown.tr(),
            variant: AppTextVariant.heading,
            fontWeight: FontWeight.w700,
            color: tokens.ink,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: AppSpacingTokens.s8),
        if (isCompleted)
          PlaySpotStatusPill(
            label: AppStrings.completed.tr(),
            tone: PlaySpotStatusTone.success,
          )
        else
          AppText(
            text: AppStrings.billingEstimate.tr(),
            variant: AppTextVariant.caption,
            color: tokens.ink2,
          ),
      ],
    );
  }
}

class _OrderLines extends StatelessWidget {
  final List<OrderItem> orders;

  const _OrderLines({required this.orders});

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        top: AppSpacingTokens.s4,
        bottom: AppSpacingTokens.s4,
      ),
      child: Column(
        children: [
          for (final order in orders)
            _OrderLine(
              order: order,
              displayName: _displayName(order, isArabic),
            ),
        ],
      ),
    );
  }

  String _displayName(OrderItem order, bool isArabic) {
    final localized = isArabic ? order.nameAr : order.nameEn;
    final trimmed = localized?.trim() ?? '';
    return trimmed.isNotEmpty ? trimmed : order.name;
  }
}

class _OrderLine extends StatelessWidget {
  final OrderItem order;
  final String displayName;

  const _OrderLine({required this.order, required this.displayName});

  @override
  Widget build(BuildContext context) {
    final tokens = AppColorTokens.of(context);
    final cancelled = order.isCancelled;
    final status = order.status?.trim() ?? '';
    final tone = _toneFor(status);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 36),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacingTokens.s8,
              vertical: AppSpacingTokens.s4,
            ),
            decoration: BoxDecoration(
              color: tokens.accentSoft,
              borderRadius: AppRadiusTokens.badgeBorderRadius,
            ),
            child: AppText(
              text: '${order.quantity}\u00d7',
              variant: AppTextVariant.overline,
              fontWeight: FontWeight.w700,
              color: tokens.accentText,
            ),
          ),
          const SizedBox(width: AppSpacingTokens.s8),
          Expanded(
            child: AppText(
              text: displayName,
              variant: AppTextVariant.caption,
              color: cancelled ? tokens.inkMuted : tokens.ink,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (status.isNotEmpty) ...[
            const SizedBox(width: AppSpacingTokens.s4),
            PlaySpotStatusPill(label: _labelFor(status), tone: tone),
          ],
          const SizedBox(width: AppSpacingTokens.s8),
          PriceWidget(
            price: order.total,
            size: KazmoMoneySize.compact,
            color: cancelled ? tokens.inkMuted : tokens.ink,
          ),
        ],
      ),
    );
  }

  PlaySpotStatusTone _toneFor(String status) {
    return switch (status.toLowerCase()) {
      'delivered' || 'completed' || 'paid' => PlaySpotStatusTone.success,
      'preparing' || 'queued' => PlaySpotStatusTone.accent,
      'cancelled' || 'canceled' => PlaySpotStatusTone.danger,
      'unpaid' || 'pending' => PlaySpotStatusTone.warning,
      _ => PlaySpotStatusTone.neutral,
    };
  }

  String _labelFor(String status) {
    return switch (status.toLowerCase()) {
      'preparing' => AppStrings.orderStatusPreparing.tr(),
      'delivered' => AppStrings.orderStatusDelivered.tr(),
      'completed' => AppStrings.orderStatusCompleted.tr(),
      'paid' => AppStrings.paid.tr(),
      'unpaid' => AppStrings.unpaid.tr(),
      'queued' => AppStrings.orderStatusQueued.tr(),
      'cancelled' || 'canceled' => AppStrings.orderStatusCancelled.tr(),
      'pending' => AppStrings.orderStatusPending.tr(),
      _ => status,
    };
  }
}
