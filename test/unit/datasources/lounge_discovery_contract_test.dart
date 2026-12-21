import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:playspot/features/home/data/datasources/remote/home_remote_data_source.dart';
import 'package:playspot/features/home/data/models/home_params.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() {
  test(
    'real Supabase transport keeps RPC names, coordinate order and filters',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final client = SupabaseClient(
        'http://127.0.0.1:${server.port}',
        'fixture-public-key',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      addTearDown(() async {
        await client.dispose();
        await server.close(force: true);
      });
      final received = server.first.then((request) async {
        expect(request.method, 'POST');
        expect(request.uri.path, '/rest/v1/rpc/discover_lounges');
        final body = jsonDecode(await utf8.decoder.bind(request).join());
        request.response.headers.contentType = ContentType.json;
        request.response.write(
          jsonEncode([
            {
              'id': 'l',
              'distance_km': 3.97464437794,
              'location_point': 'SRID=4326;POINT(31.2357 30.0444)',
            },
          ]),
        );
        await request.response.close();
        return body;
      });
      const params = GetLoungesParams(
        lat: 30.0131,
        lng: 31.2156,
        city: 'Cairo',
        categoryIds: ['category-id'],
        sortType: 'nearest',
        isOpenOnly: true,
        limit: 10,
        offset: 20,
      );
      final lounges = await HomeRemoteDataSourceImpl(client).getLounges(params);
      expect(await received, {
        'p_lat': 30.0131,
        'p_lng': 31.2156,
        'p_city': 'Cairo',
        'p_search_query': null,
        'p_category_ids': ['category-id'],
        'p_sort_type': 'nearest',
        'p_is_open_only': true,
        'p_limit': 10,
        'p_offset': 20,
        'p_radius_km': 100,
      });
      expect(lounges.single.lat, 30.0444);
      expect(lounges.single.lng, 31.2357);
      expect(lounges.single.distance, 3.97464437794);
      expect(lounges.single.getFormattedDistance(isArabic: true), '4.0 كم');
    },
  );

  for (final point in <List<double?>>[
    [null, null],
    [null, 31],
    [30, null],
    [91, 31],
    [30, 181],
    [double.nan, 31],
  ]) {
    test(
      'invalid or incomplete user location $point sends no invented position',
      () {
        final json = GetLoungesParams(lat: point[0], lng: point[1]).toJson();
        expect(json['p_lat'], isNull);
        expect(json['p_lng'], isNull);
      },
    );
  }
  test('equator and Greenwich are legitimate coordinates, not missing GPS', () {
    final json = const GetLoungesParams(lat: 0, lng: 0).toJson();
    expect(json['p_lat'], 0);
    expect(json['p_lng'], 0);
  });

  test(
    'discover_lounges falls back to legacy 9-param signature on PGRST202',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final client = SupabaseClient(
        'http://127.0.0.1:${server.port}',
        'fixture-public-key',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      final bodies = <Map<String, dynamic>>[];
      final sub = server.listen((request) async {
        final body = Map<String, dynamic>.from(
          jsonDecode(await utf8.decoder.bind(request).join()) as Map,
        );
        bodies.add(body);
        request.response.headers.contentType = ContentType.json;
        if (body.containsKey('p_radius_km')) {
          request.response.statusCode = 404;
          request.response.write(
            jsonEncode({
              'code': 'PGRST202',
              'message': 'Could not find function discover_lounges',
            }),
          );
        } else {
          request.response.statusCode = 200;
          request.response.write(
            jsonEncode([
              {'id': 'legacy-lounge', 'name': 'Legacy Lounge'},
            ]),
          );
        }
        await request.response.close();
      });
      addTearDown(() async {
        await sub.cancel();
        await client.dispose();
        await server.close(force: true);
      });

      final ds = HomeRemoteDataSourceImpl(client);
      final first = await ds.getLounges(const GetLoungesParams());
      expect(first.single.id, 'legacy-lounge');
      expect(bodies.length, 2);
      expect(bodies[0].containsKey('p_radius_km'), isTrue);
      expect(bodies[1].containsKey('p_radius_km'), isFalse);

      // Subsequent call skips the failing 10-param probe.
      final second = await ds.getLounges(const GetLoungesParams());
      expect(second.single.id, 'legacy-lounge');
      expect(bodies.length, 3);
      expect(bodies[2].containsKey('p_radius_km'), isFalse);
    },
  );

  test(
    'concurrent discover_lounges calls both fall back cleanly on PGRST202',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final client = SupabaseClient(
        'http://127.0.0.1:${server.port}',
        'fixture-public-key',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      final sub = server.listen((request) async {
        final body = Map<String, dynamic>.from(
          jsonDecode(await utf8.decoder.bind(request).join()) as Map,
        );
        request.response.headers.contentType = ContentType.json;
        if (body.containsKey('p_radius_km')) {
          request.response.statusCode = 404;
          request.response.write(
            jsonEncode({
              'code': 'PGRST202',
              'message': 'Could not find function discover_lounges',
            }),
          );
        } else {
          request.response.statusCode = 200;
          request.response.write(
            jsonEncode([
              {'id': 'concurrent-lounge', 'name': 'Concurrent Lounge'},
            ]),
          );
        }
        await request.response.close();
      });
      addTearDown(() async {
        await sub.cancel();
        await client.dispose();
        await server.close(force: true);
      });

      final ds = HomeRemoteDataSourceImpl(client);
      final results = await Future.wait([
        ds.getLounges(const GetLoungesParams()),
        ds.getLounges(const GetLoungesParams()),
      ]);
      expect(results[0].single.id, 'concurrent-lounge');
      expect(results[1].single.id, 'concurrent-lounge');
    },
  );
}
