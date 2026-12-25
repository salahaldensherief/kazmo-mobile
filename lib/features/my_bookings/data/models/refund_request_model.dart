import 'package:equatable/equatable.dart';

/// A player-facing refund request row from `public.customer_refund_requests`.
///
/// The money is always returned by the lounge (never sent by KAZMO); the
/// status only records where the confirmation stands.
class RefundRequestModel extends Equatable {
  final String id;
  final String bookingId;
  final double amount;
  final String refundMethod; // lounge_credit | cash_at_lounge
  final String
  status; // pending_cashier_confirmation | settled_by_credit | returned | rejected
  final String? rejectionReason;
  final DateTime? createdAt;

  const RefundRequestModel({
    required this.id,
    required this.bookingId,
    required this.amount,
    required this.refundMethod,
    required this.status,
    this.rejectionReason,
    this.createdAt,
  });

  factory RefundRequestModel.fromJson(Map<String, dynamic> json) {
    return RefundRequestModel(
      id: json['id']?.toString() ?? '',
      bookingId: json['booking_id']?.toString() ?? '',
      amount: (json['amount'] as num?)?.toDouble() ?? 0,
      refundMethod: json['refund_method']?.toString() ?? 'cash_at_lounge',
      status: json['status']?.toString() ?? 'pending_cashier_confirmation',
      rejectionReason: json['rejection_reason']?.toString(),
      createdAt: DateTime.tryParse(json['created_at']?.toString() ?? ''),
    );
  }

  @override
  List<Object?> get props => [
    id,
    bookingId,
    amount,
    refundMethod,
    status,
    rejectionReason,
    createdAt,
  ];
}
