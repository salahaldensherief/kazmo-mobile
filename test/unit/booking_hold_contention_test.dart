import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kazmo/features/booking/data/datasources/remote/booking_remote_data_source.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  const busy = 'CASHIER_WRITER_BUSY_RETRY';
  late List<String> requests;

  setUp(() => requests = []);

  Future<Map<String, dynamic>> acquire({
    String code = '55P03',
    String message = busy,
    bool recover = false,
  }) {
    final client = SupabaseClient(
      'http://127.0.0.1:58321',
      'fixture',
      httpClient: MockClient((request) async {
        expect(request.url.path, '/rest/v1/rpc/acquire_booking_hold');
        requests.add(request.body);
        if (recover && requests.length == 2) {
          return http.Response(
            '{"success":true,"hold_token":"fixture"}',
            200,
            request: request,
          );
        }
        return http.Response(
          jsonEncode({'code': code, 'message': message}),
          500,
          request: request,
        );
      }),
    );
    addTearDown(client.dispose);
    return BookingRemoteDataSourceImpl(client).acquireBookingHold(
      roomIds: ['room'],
      startTime: DateTime(2027, 1, 3, 12),
      endTime: DateTime(2027, 1, 3, 13),
    );
  }

  test(
    'a rolled-back writer collision retries the identical hold once',
    () async {
      final result = await acquire(recover: true);
      expect(result['hold_token'], 'fixture');
      expect(requests, hasLength(2));
      expect(requests.last, requests.first);
    },
  );

  test('persistent contention is bounded', () async {
    await expectLater(acquire(), throwsA(isA<PostgrestException>()));
    expect(requests, hasLength(2));
  });

  test('other SQL errors and business refusals are never retried', () async {
    await expectLater(
      acquire(code: '42501'),
      throwsA(isA<PostgrestException>()),
    );
    await expectLater(
      acquire(message: 'LOUNGE_OFFLINE'),
      throwsA(isA<PostgrestException>()),
    );
    expect(requests, hasLength(2));
  });
}
