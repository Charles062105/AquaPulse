import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

class PhilippineLocation {
  final String code;
  final String name;

  const PhilippineLocation({required this.code, required this.name});
}

class LocationDataException implements Exception {
  final String message;

  const LocationDataException(this.message);

  @override
  String toString() => message;
}

abstract interface class PhilippineLocationGateway {
  Future<List<PhilippineLocation>> fetchProvinces();
  Future<List<PhilippineLocation>> fetchCities(String provinceCode);
  Future<List<PhilippineLocation>> fetchBarangays(String cityCode);
  void close();
}

class PsgcLocationService implements PhilippineLocationGateway {
  static const _ncrCode = '130000000';
  static final _baseUri = Uri.https('psgc.gitlab.io', '/api/');

  final http.Client _client;

  PsgcLocationService({http.Client? client}) : _client = client ?? http.Client();

  @override
  Future<List<PhilippineLocation>> fetchProvinces() async {
    final provinces = await _fetchLocations('provinces/');
    provinces.add(
      const PhilippineLocation(code: _ncrCode, name: 'Metro Manila (NCR)'),
    );
    provinces.sort(_compareLocations);
    return provinces;
  }

  @override
  Future<List<PhilippineLocation>> fetchCities(String provinceCode) {
    final parentPath = provinceCode == _ncrCode ? 'regions' : 'provinces';
    return _fetchLocations(
      '$parentPath/${Uri.encodeComponent(provinceCode)}/cities-municipalities/',
    );
  }

  @override
  Future<List<PhilippineLocation>> fetchBarangays(String cityCode) {
    return _fetchLocations(
      'cities-municipalities/${Uri.encodeComponent(cityCode)}/barangays/',
    );
  }

  Future<List<PhilippineLocation>> _fetchLocations(String path) async {
    final uri = _baseUri.resolve(path);
    final http.Response response;
    try {
      response = await _client.get(uri).timeout(const Duration(seconds: 15));
    } on TimeoutException {
      throw const LocationDataException(
        'The location service took too long to respond.',
      );
    } on http.ClientException {
      throw const LocationDataException(
        'The location service could not be reached.',
      );
    }

    if (response.statusCode != 200) {
      throw LocationDataException(
        'Location data is unavailable (HTTP ${response.statusCode}).',
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(response.body);
    } on FormatException {
      throw const LocationDataException(
        'The location service returned invalid data.',
      );
    }
    if (decoded is! List) {
      throw const LocationDataException(
        'The location service returned invalid data.',
      );
    }

    final locations = <PhilippineLocation>[];
    for (final item in decoded) {
      if (item is! Map ||
          item['code'] is! String ||
          item['name'] is! String ||
          (item['code'] as String).isEmpty ||
          (item['name'] as String).isEmpty) {
        throw const LocationDataException(
          'The location service returned invalid data.',
        );
      }
      locations.add(
        PhilippineLocation(
          code: item['code'] as String,
          name: item['name'] as String,
        ),
      );
    }
    locations.sort(_compareLocations);
    return locations;
  }

  static int _compareLocations(
    PhilippineLocation first,
    PhilippineLocation second,
  ) => first.name.toLowerCase().compareTo(second.name.toLowerCase());

  @override
  void close() => _client.close();
}
