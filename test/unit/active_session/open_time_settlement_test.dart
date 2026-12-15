import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/features/active_session/data/models/active_session_model.dart';
import 'package:playspot/features/active_session/domain/entities/active_session.dart';

void main() {
  group('Open-time session settlement guard', () {
    test(
      'fails if an open session reports settled without a computed amount',
      () {
        final uncomputed = ActiveSession(
          bookingId: 'b-open-1',
          loungeId: 'l-1',
          loungeName: 'Arena',
          roomName: 'VIP 1',
          deviceName: 'PS5',
          startTime: DateTime(2026, 12, 15, 18, 0),
          endTime: DateTime(2026, 12, 15, 18, 0),
          basePrice: 0,
          status: 'completed',
          isOpenTime: true,
        );

        expect(uncomputed.hasComputedOpenTimeSettlement, isFalse);

        final computed = uncomputed.copyWith(basePrice: 120.0);
        expect(computed.hasComputedOpenTimeSettlement, isTrue);
      },
    );

    test(
      'parses server-computed open_time_quote without client price math',
      () {
        final model = ActiveSessionModel.fromJson({
          'id': 'b-open-2',
          'lounge_id': 'l-1',
          'room_name': 'Room 2',
          'status': 'in_progress',
          'is_open_time': true,
          'open_time_started_at': '2026-12-15T16:00:00Z',
          'room_price': 0,
          'total_price': 0,
          'open_time_quote': {
            'elapsed_minutes': 75,
            'billable_minutes': 75,
            'hourly_rate': 120,
            'room_total': 150,
            'extras_total': 25,
            'running_total': 175,
            'is_overdue': false,
          },
        });

        expect(model.isOpenTime, isTrue);
        expect(model.openTimeRunningTotal, 175.0);
        expect(model.openTimeElapsedMinutes, 75);
        expect(model.openTimeIsOverdue, isFalse);
      },
    );

    test(
      'SQL migration refuses closing an open session without a computed amount',
      () {
        final migration = File(
          'supabase/migrations/20261215120000_open_time_lounge_rate_and_running_bill.sql',
        );
        expect(migration.existsSync(), isTrue);
        final sql = migration.readAsStringSync();

        expect(
          sql,
          contains(
            'CREATE OR REPLACE FUNCTION public.complete_open_time_session',
          ),
        );
        expect(
          sql,
          contains("RAISE EXCEPTION 'OPEN_TIME_AMOUNT_NOT_COMPUTED'"),
        );
        expect(sql, contains('v_final_total IS NULL'));
        expect(sql, contains('v_final_total <= 0'));
      },
    );
  });
}
