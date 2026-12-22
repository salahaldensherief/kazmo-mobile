import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:playspot/features/notifications/data/datasources/remote/notifications_remote_data_source.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test(
    'Missing unread RPC counts all unread rows for the current user without downloading IDs',
    () async {
      final requests = <http.Request>[];
      final client = SupabaseClient(
        'https://fixture.invalid',
        'fixture',
        httpClient: MockClient((r) async {
          final path = r.url.path;
          http.Response json(Map<String, dynamic> data, int status) =>
              http.Response(
                jsonEncode(data),
                status,
                headers: {'content-type': 'application/json'},
                request: r,
              );
          if (path == '/auth/v1/token') {
            return json({
              'access_token': 'fixture',
              'refresh_token': 'unused',
              'expires_in': 3600,
              'token_type': 'bearer',
              'user': {
                'id': 'fixture-user',
                'aud': 'authenticated',
                'created_at': '2026-01-01T00:00:00Z',
                'app_metadata': {},
                'user_metadata': {},
              },
            }, 200);
          }
          requests.add(r);
          if (path.endsWith('/rpc/get_unread_notification_count')) {
            return json({'code': 'PGRST202', 'message': 'not installed'}, 404);
          }
          return http.Response(
            '',
            200,
            headers: {'content-range': '*/137'},
            request: r,
          );
        }),
      );
      addTearDown(client.dispose);
      await client.auth.signInWithPassword(
        email: 'fixture@example.invalid',
        password: 'fixture',
      );
      final source = NotificationsRemoteDataSourceImpl(client);
      expect(await source.getUnreadCount(), 137);
      expect(await source.getUnreadCount(), 137);
      expect(requests.length, 3);
      for (final r in requests.skip(1)) {
        expect(r.method, 'HEAD');
        expect(r.headers['prefer'], contains('count=exact'));
        expect(r.url.queryParameters['user_id'], 'eq.fixture-user');
        expect(r.url.queryParameters['is_read'], 'eq.false');
      }
    },
  );
}
