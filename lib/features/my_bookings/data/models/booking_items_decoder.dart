class BookingItemsDecoder {
  static List<Map<String, dynamic>> decode(Map<String, dynamic> json) {
    final bookingItems = json['items'] ?? json['booking_items'];
    final orders = json['canteen_orders'];
    final itemsList = <Map<String, dynamic>>[];

    if (bookingItems is List) {
      for (final item in bookingItems.whereType<Map>()) {
        itemsList.add(_item(item));
      }
    }

    // Mirror-subtract booking_items against canteen_orders so mirrored rows
    // are never double-counted while legitimate repeated identical orders are preserved.
    final mirrors = <(String, int, double), int>{};
    (String, int, double)? keyOf(Map<String, dynamic> item) {
      final id = item['id'] as String?;
      if (id == null || id.isEmpty) return null;
      return (id, item['quantity'] as int, item['total_price'] as double);
    }

    for (final item in itemsList) {
      final key = keyOf(item);
      if (key != null) mirrors[key] = (mirrors[key] ?? 0) + 1;
    }

    if (orders is List) {
      for (final order in orders.whereType<Map>()) {
        for (final item in _orderItems(order)) {
          if (item['line_kind']?.toString() == 'combo_component') continue;
          final normalized = _item(item);
          final key = keyOf(normalized);
          if (key != null && (mirrors[key] ?? 0) > 0) {
            mirrors[key] = (mirrors[key] ?? 0) - 1;
            continue;
          }
          itemsList.add(normalized);
        }
      }
    }

    return itemsList;
  }

  static Iterable<Map> _orderItems(Map order) {
    final items = order['items'] ?? order['canteen_order_items'];
    return items is List ? items.whereType<Map>() : const [];
  }

  static Map<String, dynamic> _item(Map item) {
    final extra = item['extras'] is Map ? item['extras'] as Map : const {};
    final name =
        item['name_ar'] ??
        item['name_en'] ??
        item['name'] ??
        item['product_name'] ??
        item['extra_name'] ??
        extra['name_ar'] ??
        extra['name_en'] ??
        extra['name'] ??
        item['item_name'] ??
        item['title'];
    final quantity = (item['quantity'] as num?)?.toInt() ?? 1;
    final total = ((item['total_price'] ?? item['total']) as num?)?.toDouble();
    var unitPrice =
        ((item['unit_price'] ?? item['price'] ?? extra['price']) as num?)
            ?.toDouble() ??
        0;
    if (unitPrice == 0 && total != null && total > 0) {
      unitPrice = total / (quantity > 0 ? quantity : 1);
    }
    return {
      'id':
          (item['extra_id'] ??
                  item['id'] ??
                  item['addon_id'] ??
                  item['product_id'] ??
                  extra['id'] ??
                  '')
              .toString(),
      'name': name?.toString().trim() ?? '',
      'quantity': quantity,
      'unit_price': unitPrice,
      'total_price': total ?? unitPrice * quantity,
    };
  }
}
