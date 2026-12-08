import 'dart:convert';

import 'package:aquera/core/services/philippine_location_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  test('loads sorted provinces and includes NCR', () async {
    final service = PsgcLocationService(
      client: MockClient((request) async {
        expect(request.url.path, '/api/provinces/');
        return http.Response(
          jsonEncode([
            {'code': '2', 'name': 'Zambales'},
            {'code': '1', 'name': 'Abra'},
          ]),
          200,
        );
      }),
    );
    addTearDown(service.close);

    final provinces = await service.fetchProvinces();

    expect(provinces.map((location) => location.name).toList(), [
      'Abra',
      'Metro Manila (NCR)',
      'Zambales',
    ]);
    expect(provinces[1].code, '130000000');
  });

  test('uses the selected parent path for cities and barangays', () async {
    final paths = <String>[];
    final service = PsgcLocationService(
      client: MockClient((request) async {
        paths.add(request.url.path);
        return http.Response(
          jsonEncode([
            {'code': '1', 'name': 'Sample'},
          ]),
          200,
        );
      }),
    );
    addTearDown(service.close);

    await service.fetchCities('130000000');
    await service.fetchCities('012800000');
    await service.fetchBarangays('137404000');

    expect(paths, [
      '/api/regions/130000000/cities-municipalities/',
      '/api/provinces/012800000/cities-municipalities/',
      '/api/cities-municipalities/137404000/barangays/',
    ]);
  });

  test('reports an unavailable PSGC response', () async {
    final service = PsgcLocationService(
      client: MockClient(
        (_) async => http.Response('unavailable', 503),
      ),
    );
    addTearDown(service.close);

    await expectLater(
      service.fetchProvinces(),
      throwsA(isA<LocationDataException>()),
    );
  });
}
