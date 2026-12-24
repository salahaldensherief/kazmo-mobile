import 'package:dartz/dartz.dart';
import '../../../../core/error/failures.dart';
import '../../../../core/models/paginated_response.dart';
import '../../data/models/booking_model.dart';
import '../../data/models/refund_request_model.dart';
import '../entities/booking_timeline_item.dart';

abstract class MyBookingsRepository {
  Future<Either<Failure, List<BookingModel>>> getMyBookings({
    bool forceRefresh = false,
  });
  Future<Either<Failure, PaginatedResponse<BookingModel>>>
  getLoungeBookingsPage({
    required String loungeId,
    int page = 1,
    int pageSize = 20,
  });
  Future<Either<Failure, void>> cancelBooking(
    String bookingId,
    String reason, {
    String refundMethod = 'cash_at_lounge',
  });
  Future<Either<Failure, List<BookingTimelineItem>>> getBookingTimeline(
    String bookingId,
  );
  Future<Either<Failure, List<RefundRequestModel>>> getMyRefundRequests();
}
