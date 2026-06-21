import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class PlaceSuggestion {
  const PlaceSuggestion({
    required this.placeId,
    required this.displayName,
    required this.placeName,
    required this.address,
    required this.latitude,
    required this.longitude,
    this.category,
  });

  final String placeId;
  final String displayName;
  final String placeName;
  final String address;
  final double latitude;
  final double longitude;
  final String? category;
}

typedef PlaceDetails = PlaceSuggestion;

class LocationService {
  LocationService._();

  static final _client = http.Client();

  static Future<List<PlaceSuggestion>> search(String input) async {
    final query = input.trim();
    if (query.isEmpty) return [];

    final uri = Uri.https(
      'nominatim.openstreetmap.org',
      '/search',
      {
        'q': query,
        'format': 'json',
        'addressdetails': '1',
        'limit': '5',
      },
    );

    try {
      final response = await _client.get(
        uri,
        headers: const {
          'User-Agent': 'WantToGoApp/1.0',
          'Accept': 'application/json',
        },
      );

      debugPrint(
        'Nominatim search status=${response.statusCode} body=${response.body}',
      );

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw Exception('Location search failed (${response.statusCode})');
      }

      final data = jsonDecode(response.body) as List<dynamic>;
      return data.map((item) {
        final map = item as Map<String, dynamic>;
        final displayName = map['display_name']?.toString() ?? '';
        final type = map['type']?.toString();
        final category = map['class']?.toString();
        final label = _firstNonEmpty([
          map['name']?.toString(),
          _addressName(map['address'] as Map<String, dynamic>?),
          displayName.split(',').first,
        ]);

        return PlaceSuggestion(
          placeId: map['place_id']?.toString() ?? '',
          displayName: displayName,
          placeName: label,
          address: displayName,
          latitude: double.parse(map['lat'].toString()),
          longitude: double.parse(map['lon'].toString()),
          category: [category, type]
              .where((value) => value != null && value.trim().isNotEmpty)
              .join(' / '),
        );
      }).toList();
    } catch (error, stackTrace) {
      debugPrint('Nominatim search failed: $error');
      debugPrintStack(stackTrace: stackTrace);
      rethrow;
    }
  }

  static String _firstNonEmpty(List<String?> values) {
    for (final value in values) {
      if (value != null && value.trim().isNotEmpty) return value.trim();
    }
    return 'Selected place';
  }

  static String? _addressName(Map<String, dynamic>? address) {
    if (address == null) return null;
    const keys = [
      'attraction',
      'tourism',
      'building',
      'amenity',
      'road',
      'suburb',
      'city',
      'town',
      'village',
      'state',
      'country',
    ];
    for (final key in keys) {
      final value = address[key]?.toString();
      if (value != null && value.trim().isNotEmpty) return value;
    }
    return null;
  }
}
