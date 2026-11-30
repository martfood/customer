import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;

class RouteDistanceService {
  RouteDistanceService._();

  static const String _googleApiKey =
      'AIzaSyDUSy4tm9GTFNOCZZ5UXjGnEnPnFl1u2hI';

  static final Map<String, double> _distanceCache = {};

  static String _cacheKey(
    double originLat,
    double originLng,
    double destLat,
    double destLng,
  ) {
    return '${originLat.toStringAsFixed(5)},${originLng.toStringAsFixed(5)}'
        '->${destLat.toStringAsFixed(5)},${destLng.toStringAsFixed(5)}';
  }

  static double? getCachedDistanceKm({
    required double originLat,
    required double originLng,
    required double destLat,
    required double destLng,
  }) {
    return _distanceCache[_cacheKey(originLat, originLng, destLat, destLng)];
  }

  static Future<double> getBikeRouteDistanceKm({
    required double originLat,
    required double originLng,
    required double destLat,
    required double destLng,
  }) async {
    final key = _cacheKey(originLat, originLng, destLat, destLng);
    final cached = _distanceCache[key];
    if (cached != null) return cached;

    // 1. Try Google Routes API v2 (TWO_WHEELER)
    try {
      final response = await http
          .post(
            Uri.parse(
              'https://routes.googleapis.com/directions/v2:computeRoutes',
            ),
            headers: const {
              'Content-Type': 'application/json',
              'X-Goog-Api-Key': _googleApiKey,
              'X-Goog-FieldMask': 'routes.distanceMeters,routes.duration',
            },
            body: jsonEncode({
              'origin': {
                'location': {
                  'latLng': {
                    'latitude': originLat,
                    'longitude': originLng,
                  },
                },
              },
              'destination': {
                'location': {
                  'latLng': {
                    'latitude': destLat,
                    'longitude': destLng,
                  },
                },
              },
              'travelMode': 'TWO_WHEELER',
              'routingPreference': 'TRAFFIC_AWARE',
            }),
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final routes = data['routes'] as List<dynamic>?;
        if (routes != null && routes.isNotEmpty) {
          final distanceMeters =
              (routes.first as Map<String, dynamic>)['distanceMeters'];
          if (distanceMeters is num) {
            final km = distanceMeters.toDouble() / 1000.0;
            _distanceCache[key] = km;
            return km;
          }
        }
      }
    } catch (e) {
      debugPrint('RouteDistanceService Routes API v2 failed: $e');
    }

    // 2. Fallback to Google Directions API (driving)
    try {
      final uri = Uri.parse(
        'https://maps.googleapis.com/maps/api/directions/json'
        '?origin=$originLat,$originLng'
        '&destination=$destLat,$destLng'
        '&mode=driving'
        '&key=$_googleApiKey',
      );
      final response = await http.get(uri).timeout(const Duration(seconds: 8));

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final routes = data['routes'] as List<dynamic>?;
        if (routes != null && routes.isNotEmpty) {
          final legs =
              (routes.first as Map<String, dynamic>)['legs'] as List<dynamic>?;
          if (legs != null && legs.isNotEmpty) {
            final distance = (legs.first as Map<String, dynamic>)['distance']
                as Map<String, dynamic>?;
            final value = distance?['value'];
            if (value is num) {
              final km = value.toDouble() / 1000.0;
              _distanceCache[key] = km;
              return km;
            }
          }
        }
      }
    } catch (e) {
      debugPrint('RouteDistanceService Directions API failed: $e');
    }

    // 3. Final fallback to straight-line Geolocator distance (not cached)
    final meters = Geolocator.distanceBetween(
      originLat,
      originLng,
      destLat,
      destLng,
    );
    return meters / 1000.0;
  }
}
