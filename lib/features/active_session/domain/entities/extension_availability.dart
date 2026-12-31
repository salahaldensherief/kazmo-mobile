import 'package:equatable/equatable.dart';

/// Availability result for extending an active fixed session by a given number
/// of minutes without overlapping another booking or active hold on the room.
class ExtensionAvailability extends Equatable {
  final bool available;
  final String? conflictType;
  final String? nextStartTime;
  final int? maxAvailableMinutes;

  const ExtensionAvailability({
    required this.available,
    this.conflictType,
    this.nextStartTime,
    this.maxAvailableMinutes,
  });

  const ExtensionAvailability.available()
    : available = true,
      conflictType = null,
      nextStartTime = null,
      maxAvailableMinutes = null;

  factory ExtensionAvailability.fromRpcJson(Map<String, dynamic> json) {
    return ExtensionAvailability(
      available: json['available'] == true,
      conflictType: json['conflict_type']?.toString(),
      nextStartTime:
          json['next_start_time']?.toString() ??
          json['next_booking_start_time']?.toString(),
      maxAvailableMinutes: (json['max_available_minutes'] as num?)?.toInt(),
    );
  }

  @override
  List<Object?> get props => [
    available,
    conflictType,
    nextStartTime,
    maxAvailableMinutes,
  ];
}
