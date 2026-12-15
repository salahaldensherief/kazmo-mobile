import 'package:flutter/foundation.dart';

/// A single visible line item on the checkout / booking review summary.
@immutable
class CheckoutBreakdownRow {
  final String label;
  final double amount;
  final bool isDiscount;

  const CheckoutBreakdownRow({
    required this.label,
    required this.amount,
    this.isDiscount = false,
  });
}
