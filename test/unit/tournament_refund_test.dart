import 'package:flutter_test/flutter_test.dart';
import 'package:kazmo/features/tournaments/data/models/tournament_model.dart';
import 'package:kazmo/features/tournaments/domain/entities/tournament_entity.dart';

void main() {
  test('cancelled entrant awaiting refund is not unpaid or refunded', () {
    final player = TournamentParticipantModel.fromJson({
      'registration_status': 'cancelled',
      'payment_status': 'refund_pending',
    });
    expect(player.paymentStatus, PaymentStatus.refundPending);
    expect(player.paymentStatus.toDbString(), 'refund_pending');
    expect(PaymentStatus.fromString('refunded'), PaymentStatus.refunded);
  });
}
