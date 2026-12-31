import 'package:flutter_test/flutter_test.dart';
import 'package:kazmo/features/my_bookings/data/models/booking_items_decoder.dart';

void main() {
  group('BookingItemsDecoder', () {
    test('does not double-count booking_items mirrored by canteen_orders', () {
      const cola = {
        'extra_id': 'extra-cola',
        'name_ar': 'كولا',
        'quantity': 2,
        'unit_price': 20,
        'total_price': 40,
      };
      final items = BookingItemsDecoder.decode({
        'booking_items': [
          {...cola, 'id': 'bi-1'},
        ],
        'canteen_orders': [
          {
            'id': 'order-1',
            'items': [
              {...cola, 'id': 'coi-1'},
            ],
          },
        ],
      });

      expect(items, hasLength(1));
      expect(items.single['quantity'], 2);
      expect(items.single['total_price'], 40.0);
    });

    test('preserves two legitimate identical canteen orders', () {
      const cola = {
        'extra_id': 'extra-cola',
        'name_ar': 'كولا',
        'quantity': 2,
        'unit_price': 20,
        'total_price': 40,
      };
      final items = BookingItemsDecoder.decode({
        'booking_items': [
          {...cola, 'id': 'bi-1'},
        ],
        'canteen_orders': [
          {
            'id': 'order-1',
            'items': [
              {...cola, 'id': 'coi-1'},
            ],
          },
          {
            'id': 'order-2',
            'items': [
              {...cola, 'id': 'coi-2'},
            ],
          },
        ],
      });

      expect(items, hasLength(2));
      expect(items.map((e) => e['quantity']), [2, 2]);
    });

    test('skips combo_component zero-price child rows', () {
      final items = BookingItemsDecoder.decode({
        'canteen_orders': [
          {
            'id': 'order-combo',
            'items': [
              {
                'id': 'p1',
                'combo_id': 'combo-1',
                'name_ar': 'كومبو السهرة',
                'quantity': 1,
                'unit_price': 60,
                'total_price': 60,
                'line_kind': 'combo_parent',
              },
              {
                'id': 'c1',
                'extra_id': 'extra-cola',
                'name_ar': 'كولا',
                'quantity': 1,
                'unit_price': 0,
                'total_price': 0,
                'line_kind': 'combo_component',
              },
            ],
          },
        ],
      });

      expect(items, hasLength(1));
      expect(items.single['name'], 'كومبو السهرة');
    });
  });
}
