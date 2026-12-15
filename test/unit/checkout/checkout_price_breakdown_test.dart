import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/features/checkout/presentation/widgets/checkout_price_breakdown.dart';

void main() {
  group('CheckoutPriceBreakdown reconciliation', () {
    test(
      'visible rows sum exactly to final total with extras and discounts',
      () {
        final breakdown = CheckoutPriceBreakdown.fromAmounts(
          baseLabel: 'Base',
          baseAmount: 240.0,
          extrasLabel: 'Canteen & extras',
          extrasAmount: 65.5,
          promoLabel: 'Offer discount',
          promoDiscount: 48.0,
          voucherLabel: 'Voucher discount',
          voucherDiscount: 50.0,
          adjustmentLabel: 'Adjustment',
          total: 207.5,
          depositDueNow: 60.0,
        );

        expect(breakdown.rows.length, 4);
        expect(breakdown.rowsSum, closeTo(breakdown.total, 0.001));
        expect(breakdown.depositDueNow, 60.0);
      },
    );

    test(
      'surfaces explicit adjustment row when server total has opaque remainder',
      () {
        final breakdown = CheckoutPriceBreakdown.fromAmounts(
          baseLabel: 'Base',
          baseAmount: 200.0,
          extrasLabel: 'Canteen & extras',
          extrasAmount: 0.0,
          promoLabel: 'Offer discount',
          promoDiscount: 0.0,
          voucherLabel: 'Voucher discount',
          voucherDiscount: 0.0,
          adjustmentLabel: 'Additional charges / adjustment',
          total: 235.0,
        );

        expect(
          breakdown.rows.any(
            (r) => r.label == 'Additional charges / adjustment',
          ),
          isTrue,
        );
        expect(breakdown.rowsSum, closeTo(breakdown.total, 0.001));
      },
    );

    test('omits zero extras, zero discounts, and zero deposit', () {
      final breakdown = CheckoutPriceBreakdown.fromAmounts(
        baseLabel: 'Base',
        baseAmount: 120.0,
        extrasLabel: 'Canteen & extras',
        extrasAmount: 0.0,
        promoLabel: 'Offer discount',
        promoDiscount: 0.0,
        voucherLabel: 'Voucher discount',
        voucherDiscount: 0.0,
        adjustmentLabel: 'Adjustment',
        total: 120.0,
        depositDueNow: 0.0,
      );

      expect(breakdown.rows.length, 1);
      expect(breakdown.rowsSum, closeTo(120.0, 0.001));
      expect(breakdown.depositDueNow, isNull);
    });
  });
}
