import 'package:equatable/equatable.dart';
import 'order_item.dart';

class ActiveSession extends Equatable {
  final String bookingId;
  final String loungeId;
  final String loungeName;
  final String roomName;
  final String deviceName;
  final DateTime startTime;
  final DateTime endTime;
  final double basePrice;
  final double extensionsPrice;
  final List<OrderItem> orders;
  final String status;
  final bool isOpenTime;
  final Map<String, dynamic> openTimePricingSnapshot;
  final String? extensionStatus;
  final int? requestedExtensionMinutes;
  final DateTime? openTimeEndedAt;
  final Duration serverClockOffset;
  final double? openTimeRunningTotal;
  final int? openTimeElapsedMinutes;
  final bool openTimeIsOverdue;

  const ActiveSession({
    required this.bookingId,
    required this.loungeId,
    required this.loungeName,
    required this.roomName,
    required this.deviceName,
    required this.startTime,
    required this.endTime,
    required this.basePrice,
    this.extensionsPrice = 0.0,
    this.orders = const [],
    required this.status,
    this.isOpenTime = false,
    this.openTimePricingSnapshot = const {},
    this.extensionStatus,
    this.requestedExtensionMinutes,
    this.openTimeEndedAt,
    this.serverClockOffset = Duration.zero,
    this.openTimeRunningTotal,
    this.openTimeElapsedMinutes,
    this.openTimeIsOverdue = false,
  });

  @override
  List<Object?> get props => [
    bookingId,
    loungeId,
    loungeName,
    roomName,
    deviceName,
    startTime,
    endTime,
    basePrice,
    extensionsPrice,
    orders,
    status,
    isOpenTime,
    openTimePricingSnapshot,
    extensionStatus,
    requestedExtensionMinutes,
    openTimeEndedAt,
    serverClockOffset,
    openTimeRunningTotal,
    openTimeElapsedMinutes,
    openTimeIsOverdue,
  ];

  ActiveSession copyWith({
    String? bookingId,
    String? loungeId,
    String? loungeName,
    String? roomName,
    String? deviceName,
    DateTime? startTime,
    DateTime? endTime,
    double? basePrice,
    double? extensionsPrice,
    List<OrderItem>? orders,
    String? status,
    bool? isOpenTime,
    Map<String, dynamic>? openTimePricingSnapshot,
    String? extensionStatus,
    int? requestedExtensionMinutes,
    DateTime? openTimeEndedAt,
    Duration? serverClockOffset,
    double? openTimeRunningTotal,
    int? openTimeElapsedMinutes,
    bool? openTimeIsOverdue,
  }) {
    return ActiveSession(
      bookingId: bookingId ?? this.bookingId,
      loungeId: loungeId ?? this.loungeId,
      loungeName: loungeName ?? this.loungeName,
      roomName: roomName ?? this.roomName,
      deviceName: deviceName ?? this.deviceName,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      basePrice: basePrice ?? this.basePrice,
      extensionsPrice: extensionsPrice ?? this.extensionsPrice,
      orders: orders ?? this.orders,
      status: status ?? this.status,
      isOpenTime: isOpenTime ?? this.isOpenTime,
      openTimePricingSnapshot:
          openTimePricingSnapshot ?? this.openTimePricingSnapshot,
      extensionStatus: extensionStatus ?? this.extensionStatus,
      requestedExtensionMinutes:
          requestedExtensionMinutes ?? this.requestedExtensionMinutes,
      openTimeEndedAt: openTimeEndedAt ?? this.openTimeEndedAt,
      serverClockOffset: serverClockOffset ?? this.serverClockOffset,
      openTimeRunningTotal: openTimeRunningTotal ?? this.openTimeRunningTotal,
      openTimeElapsedMinutes:
          openTimeElapsedMinutes ?? this.openTimeElapsedMinutes,
      openTimeIsOverdue: openTimeIsOverdue ?? this.openTimeIsOverdue,
    );
  }

  /// Authoritative guard: an open-time session can only be treated as settled/closed
  /// when a server-computed final amount (> 0) exists.
  bool get hasComputedOpenTimeSettlement =>
      !isOpenTime || (basePrice > 0 && grandTotal > 0);

  double get ordersTotal => orders
      .where((item) => item.isCommittedCharge)
      .fold(0.0, (sum, item) => sum + item.total);
  double get grandTotal => basePrice + extensionsPrice + ordersTotal;

  /// Current server-aligned time (`server_now_utc` + elapsed local time since fetch).
  DateTime serverNowAt(DateTime deviceNow) => deviceNow.add(serverClockOffset);
  DateTime get serverNow => serverNowAt(DateTime.now());

  /// Remaining duration computed against the server clock.
  Duration remainingAt(DateTime deviceNow) =>
      endTime.difference(serverNowAt(deviceNow));
  Duration get remainingTime => remainingAt(DateTime.now());

  bool get hasStarted => !serverNow.isBefore(startTime);
  bool get isUpcoming => serverNow.isBefore(startTime);
  Duration get timeUntilStart => startTime.difference(serverNow);

  bool get isExtensionPending => extensionStatus == 'pending';
  bool get isExtensionRejected => extensionStatus == 'rejected';

  bool get isExpiringSoon {
    if (isOpenTime) return false;
    final remaining = endTime.difference(serverNow);
    return remaining.inMinutes > 0 && remaining.inMinutes <= 15;
  }

  bool get isOvertime {
    if (isOpenTime) return false;
    return serverNow.isAfter(endTime);
  }

  /// Calculates extension cost based on basePrice / duration in hours * additionalMinutes
  double calculateExtensionCost(int additionalMinutes) {
    if (additionalMinutes <= 0) return 0.0;
    final totalBookedMinutes = endTime.difference(startTime).inMinutes;
    double hourlyRate = 50.0;
    if (totalBookedMinutes > 0 && basePrice > 0) {
      hourlyRate = basePrice / (totalBookedMinutes / 60.0);
    }
    final cost = (hourlyRate * (additionalMinutes / 60.0)).roundToDouble();
    return cost > 0 ? cost : (additionalMinutes * 0.83).roundToDouble();
  }

  int get totalPlayDurationMinutes {
    final effectiveEnd = openTimeEndedAt ?? endTime;
    final diff = effectiveEnd.difference(startTime).inMinutes;
    return diff > 0 ? diff : 0;
  }

  String get formattedPlayDuration {
    final totalMins = totalPlayDurationMinutes;
    final hours = totalMins ~/ 60;
    final mins = totalMins % 60;
    if (hours > 0 && mins > 0) {
      return '$hours h $mins m';
    } else if (hours > 0) {
      return '$hours h';
    } else {
      return '$mins m';
    }
  }
}
