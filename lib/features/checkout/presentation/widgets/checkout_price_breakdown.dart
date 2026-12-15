import 'package:flutter/foundation.dart';

import 'checkout_breakdown_row.dart';

/// Reconciled checkout breakdown whose visible [rows] always sum to [total]
/// within 0.01 EGP. Deposit is tracked separately as [depositDueNow] and is
/// never subtracted from or struck through against [total].
@immutable
class CheckoutPriceBreakdown {
  final List<CheckoutBreakdownRow> rows;
  final double total;
  final double? depositDueNow;

  const CheckoutPriceBreakdown({
    required this.rows,
    required this.total,
    this.depositDueNow,
  });

  double get rowsSum => rows.fold<double>(0.0, (sum, row) => sum + row.amount);

  factory CheckoutPriceBreakdown.fromAmounts({
    required String baseLabel,
    required double baseAmount,
    required String extrasLabel,
    required double extrasAmount,
    required String promoLabel,
    required double promoDiscount,
    required String voucherLabel,
    required double voucherDiscount,
    required String adjustmentLabel,
    required double total,
    double? depositDueNow,
  }) {
    final rows = <CheckoutBreakdownRow>[
      CheckoutBreakdownRow(label: baseLabel, amount: baseAmount),
      if (extrasAmount > 0.004)
        CheckoutBreakdownRow(label: extrasLabel, amount: extrasAmount),
      if (promoDiscount > 0.004)
        CheckoutBreakdownRow(
          label: promoLabel,
          amount: -promoDiscount,
          isDiscount: true,
        ),
      if (voucherDiscount > 0.004)
        CheckoutBreakdownRow(
          label: voucherLabel,
          amount: -voucherDiscount,
          isDiscount: true,
        ),
    ];

    final sum = rows.fold<double>(0.0, (acc, row) => acc + row.amount);
    final remainder = double.parse((total - sum).toStringAsFixed(2));
    if (remainder.abs() >= 0.01) {
      rows.add(
        CheckoutBreakdownRow(
          label: adjustmentLabel,
          amount: remainder,
          isDiscount: remainder < 0,
        ),
      );
    }

    return CheckoutPriceBreakdown(
      rows: List<CheckoutBreakdownRow>.unmodifiable(rows),
      total: total,
      depositDueNow: (depositDueNow != null && depositDueNow > 0.004)
          ? depositDueNow
          : null,
    );
  }
}
