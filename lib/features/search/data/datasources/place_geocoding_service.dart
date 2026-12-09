import 'package:dio/dio.dart';

class PlaceSuggestion {
  final String displayName;
  final String shortName;
  final double latitude;
  final double longitude;

  const PlaceSuggestion({
    required this.displayName,
    required this.shortName,
    required this.latitude,
    required this.longitude,
  });
}

class PlaceGeocodingService {
  final Dio _dio;

  PlaceGeocodingService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                baseUrl: 'https://nominatim.openstreetmap.org',
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 10),
                headers: {
                  'User-Agent': 'VagabondTravelDiary/1.0 (app.vagabond.com)',
                  'Accept': 'application/json',
                },
              ),
            );

  Future<List<PlaceSuggestion>> searchPlaces(String query) async {
    final trimmed = query.trim();
    if (trimmed.length < 2) return const [];

    try {
      final response = await _dio.get<dynamic>(
        '/search',
        queryParameters: {
          'q': trimmed,
          'format': 'json',
          'limit': 5,
          'addressdetails': 1,
        },
      );
      final data = response.data;
      if (data is! List) return const [];
      return data.whereType<Map<String, dynamic>>().map((item) {
        final displayName = (item['display_name'] ?? '').toString();
        final shortName = _formatShortName(item, fallback: displayName);
        return PlaceSuggestion(
          displayName: displayName,
          shortName: shortName,
          latitude: double.tryParse(item['lat']?.toString() ?? '') ?? 0.0,
          longitude: double.tryParse(item['lon']?.toString() ?? '') ?? 0.0,
        );
      }).toList();
    } catch (_) {
      return const [];
    }
  }

  Future<String?> reverseGeocode(double latitude, double longitude) async {
    try {
      final response = await _dio.get<dynamic>(
        '/reverse',
        queryParameters: {
          'lat': latitude,
          'lon': longitude,
          'format': 'json',
          'addressdetails': 1,
        },
      );
      final data = response.data;
      if (data is! Map<String, dynamic>) return null;
      return _formatShortName(data, fallback: (data['display_name'] ?? '').toString());
    } catch (_) {
      return null;
    }
  }

  String _formatShortName(Map<String, dynamic> item, {required String fallback}) {
    final address = item['address'];
    final parts = <String>[];
    final primary = item['name']?.toString().trim() ?? '';
    if (primary.isNotEmpty) {
      parts.add(primary);
    }
    if (address is Map) {
      final locality = (address['city'] ??
              address['town'] ??
              address['village'] ??
              address['state_district'] ??
              address['county'] ??
              '')
          .toString()
          .trim();
      final state = (address['state'] ?? '').toString().trim();
      final country = (address['country'] ?? '').toString().trim();
      for (final part in [locality, state, country]) {
        if (part.isNotEmpty && !parts.contains(part) && parts.length < 3) {
          parts.add(part);
        }
      }
    }
    if (parts.isNotEmpty) return parts.join(', ');
    if (fallback.isNotEmpty) {
      return fallback.split(',').take(2).map((s) => s.trim()).join(', ');
    }
    return '';
  }
}
