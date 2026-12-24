import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:playspot/core/models/paginated_response.dart';
import '../../models/booking_model.dart';
import '../../models/booking_timeline_item_model.dart';
import '../../models/refund_request_model.dart';

abstract class MyBookingsRemoteDataSource {
  Future<List<BookingModel>> getMyBookings();
  Future<PaginatedResponse<BookingModel>> getLoungeBookingsPage({
    required String loungeId,
    int page = 1,
    int pageSize = 20,
  });
  Future<void> cancelBooking(
    String bookingId,
    String reason, {
    String refundMethod = 'cash_at_lounge',
  });
  Future<List<BookingTimelineItemModel>> getBookingTimeline(String bookingId);
  Future<List<RefundRequestModel>> getMyRefundRequests();
}

class MyBookingsRemoteDataSourceImpl implements MyBookingsRemoteDataSource {
  final SupabaseClient _client;

  MyBookingsRemoteDataSourceImpl(this._client);

  @override
  Future<List<BookingModel>> getMyBookings() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const AuthException("User not logged in");

    final response = await _client
        .from('bookings')
        .select(
          '*, lounges(*), rooms(name, name_en, controllers_count, screen_size, space_types(label, name)), canteen_orders(*, canteen_order_items(*, extras(id, name, name_ar, name_en, price)))',
        )
        .eq('user_id', userId)
        .order('date', ascending: false)
        .range(0, 99);

    return (response as List).map((e) => BookingModel.fromJson(e)).toList();
  }

  @override
  Future<PaginatedResponse<BookingModel>> getLoungeBookingsPage({
    required String loungeId,
    int page = 1,
    int pageSize = 20,
  }) async {
    final response = await _client.rpc(
      'get_lounge_bookings_page',
      params: {
        'p_lounge_id': loungeId,
        'p_page': page,
        'p_page_size': pageSize,
      },
    );

    return PaginatedResponse.fromRpc(
      response: response,
      fromJson: (json) => BookingModel.fromJson(json),
      requestedPage: page,
      requestedPageSize: pageSize,
    );
  }

  @override
  Future<void> cancelBooking(
    String bookingId,
    String reason, {
    String refundMethod = 'cash_at_lounge',
  }) async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const AuthException("User not logged in");

    await _client.rpc(
      'cancel_my_booking',
      params: {
        'p_booking_id': bookingId,
        'p_reason': reason.trim(),
        'p_refund_method': refundMethod,
      },
    );
  }

  @override
  Future<List<RefundRequestModel>> getMyRefundRequests() async {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) throw const AuthException("User not logged in");

    final response = await _client
        .from('customer_refund_requests')
        .select(
          'id, booking_id, amount, refund_method, status, rejection_reason, created_at',
        )
        .eq('user_id', userId)
        .order('created_at', ascending: false)
        .limit(50);

    return (response as List)
        .map(
          (e) =>
              RefundRequestModel.fromJson(Map<String, dynamic>.from(e as Map)),
        )
        .toList();
  }

  @override
  Future<List<BookingTimelineItemModel>> getBookingTimeline(
    String bookingId,
  ) async {
    final response = await _client.rpc(
      'get_booking_timeline_for_customer',
      params: {'p_booking_id': bookingId},
    );

    final rawList = response as List? ?? [];
    final seenIds = <String>{};
    final items = <BookingTimelineItemModel>[];

    for (final raw in rawList) {
      if (raw is Map<String, dynamic>) {
        final model = BookingTimelineItemModel.fromJson(raw);
        if (seenIds.add(model.id)) {
          items.add(model);
        }
      }
    }

    return items;
  }
}
