import 'package:equatable/equatable.dart';
import '../data/models/booking_model.dart';
import '../data/models/refund_request_model.dart';

enum MyBookingsStatus { initial, loading, success, failure }

class MyBookingsState extends Equatable {
  final MyBookingsStatus status;
  final List<BookingModel> upcomingBookings;
  final List<BookingModel> pastBookings;
  final List<BookingModel> cancelledBookings;
  final List<RefundRequestModel> refundRequests;
  final String? cancellingBookingId;
  final String? errorMessage;

  const MyBookingsState({
    this.status = MyBookingsStatus.initial,
    this.upcomingBookings = const [],
    this.pastBookings = const [],
    this.cancelledBookings = const [],
    this.refundRequests = const [],
    this.cancellingBookingId,
    this.errorMessage,
  });

  MyBookingsState copyWith({
    MyBookingsStatus? status,
    List<BookingModel>? upcomingBookings,
    List<BookingModel>? pastBookings,
    List<BookingModel>? cancelledBookings,
    List<RefundRequestModel>? refundRequests,
    String? cancellingBookingId,
    bool clearCancelling = false,
    String? errorMessage,
  }) {
    return MyBookingsState(
      status: status ?? this.status,
      upcomingBookings: upcomingBookings ?? this.upcomingBookings,
      pastBookings: pastBookings ?? this.pastBookings,
      cancelledBookings: cancelledBookings ?? this.cancelledBookings,
      refundRequests: refundRequests ?? this.refundRequests,
      cancellingBookingId: clearCancelling
          ? null
          : (cancellingBookingId ?? this.cancellingBookingId),
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }

  @override
  List<Object?> get props => [
    status,
    upcomingBookings,
    pastBookings,
    cancelledBookings,
    refundRequests,
    cancellingBookingId,
    errorMessage,
  ];
}
