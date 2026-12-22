import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:playspot/features/booking/data/datasources/remote/booking_remote_data_source.dart';

void main() {
  for (final (method, reference) in [
    ('cash', null),
    ('manual_transfer', '   '),
    ('manual_transfer', ' REF-42 '),
  ]) {
    test(
      'checkout $method reference $reference matches the RPC contract',
      () async {
        final requests = <http.Request>[];
        final client = SupabaseClient(
          'https://fixture.invalid',
          'fixture-key',
          httpClient: MockClient((r) async {
            requests.add(r);
            return http.Response(
              '{"primary_booking_id":"booking"}',
              200,
              request: r,
              headers: {'content-type': 'application/json'},
            );
          }),
        );
        addTearDown(client.dispose);
        final response = await BookingRemoteDataSourceImpl(client)
            .createBookingCheckout(
              holdToken: 'hold',
              roomRequests: const [
                {'room_id': 'room'},
              ],
              extraItems: const [],
              paymentMethod: method,
              transactionReference: reference,
            );
        expect(response['primary_booking_id'], 'booking');
        expect(
          requests.single.url.path,
          '/rest/v1/rpc/create_my_booking_checkout',
        );
        expect(jsonDecode(requests.single.body), {
          'p_hold_token': 'hold',
          'p_room_requests': [
            {'room_id': 'room'},
          ],
          'p_extra_items': [],
          'p_voucher_code': null,
          'p_payment_method': method,
          'p_sender_wallet_phone': null,
          'p_receipt_url': null,
          if (reference?.trim().isNotEmpty == true)
            'p_transaction_reference': 'REF-42',
        });
      },
    );
  }
  test(
    'missing transfer RPC must not retry by dropping the reference',
    () async {
      final requests = <http.Request>[];
      final client = SupabaseClient(
        'https://fixture.invalid',
        'fixture-key',
        httpClient: MockClient((r) async {
          requests.add(r);
          return http.Response(
            '{"code":"PGRST202","message":"missing signature"}',
            404,
            request: r,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      addTearDown(client.dispose);
      await expectLater(
        BookingRemoteDataSourceImpl(client).createBookingCheckout(
          holdToken: 'hold',
          roomRequests: const [],
          extraItems: const [],
          paymentMethod: 'manual_transfer',
          transactionReference: 'REF-42',
        ),
        throwsA(isA<PostgrestException>()),
      );
      expect(
        jsonDecode(requests.single.body)['p_transaction_reference'],
        'REF-42',
      );
    },
  );
}
