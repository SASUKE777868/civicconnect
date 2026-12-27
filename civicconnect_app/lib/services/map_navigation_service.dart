import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

/// Supported travel modes for Google Maps turn-by-turn directions.
enum MapTravelMode {
  driving,
  walking,
  bicycling,
  transit;

  String get queryParam {
    switch (this) {
      case MapTravelMode.driving:
        return 'driving';
      case MapTravelMode.walking:
        return 'walking';
      case MapTravelMode.bicycling:
        return 'bicycling';
      case MapTravelMode.transit:
        return 'transit';
    }
  }

  String get androidNavMode {
    switch (this) {
      case MapTravelMode.driving:
      case MapTravelMode.transit:
        return 'd';
      case MapTravelMode.walking:
        return 'w';
      case MapTravelMode.bicycling:
        return 'b';
    }
  }

  String get label {
    switch (this) {
      case MapTravelMode.driving:
        return 'Drive';
      case MapTravelMode.walking:
        return 'Walk';
      case MapTravelMode.bicycling:
        return 'Cycle';
      case MapTravelMode.transit:
        return 'Transit';
    }
  }

  IconData get icon {
    switch (this) {
      case MapTravelMode.driving:
        return Icons.directions_car_rounded;
      case MapTravelMode.walking:
        return Icons.directions_walk_rounded;
      case MapTravelMode.bicycling:
        return Icons.directions_bike_rounded;
      case MapTravelMode.transit:
        return Icons.directions_transit_rounded;
    }
  }
}

/// Service for launching Google Maps turn-by-turn directions, location pins, and phone dialer actions.
class MapNavigationService {
  MapNavigationService._();

  /// Builds the official Google Maps Directions URI from optional [originLat]/[originLon]
  /// to either [destinationQuery] (for unverified/directory offices) or exact [destinationLat]/[destinationLon].
  static Uri buildGoogleMapsDirectionsUri({
    required double destinationLat,
    required double destinationLon,
    double? originLat,
    double? originLon,
    String? destinationQuery,
    MapTravelMode travelMode = MapTravelMode.driving,
  }) {
    final hasQuery = destinationQuery != null && destinationQuery.trim().isNotEmpty;
    final params = <String, String>{
      'api': '1',
      'destination': hasQuery
          ? destinationQuery.trim()
          : '${destinationLat.toStringAsFixed(6)},${destinationLon.toStringAsFixed(6)}',
      'travelmode': travelMode.queryParam,
    };
    if (originLat != null && originLon != null) {
      params['origin'] = '${originLat.toStringAsFixed(6)},${originLon.toStringAsFixed(6)}';
    }
    return Uri.https('www.google.com', '/maps/dir/', params);
  }

  /// Builds the official Google Maps Search/Pin URI to preview an exact coordinate or query on the map.
  static Uri buildGoogleMapsPinUri({
    required double latitude,
    required double longitude,
    String? query,
  }) {
    final hasQuery = query != null && query.trim().isNotEmpty;
    return Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': hasQuery
          ? query.trim()
          : '${latitude.toStringAsFixed(6)},${longitude.toStringAsFixed(6)}',
    });
  }

  /// Opens a specific location pin on Google Maps so the citizen can inspect the area.
  static Future<bool> openGoogleMapsPin({
    required double latitude,
    required double longitude,
    String? label,
    String? query,
  }) async {
    final pinUri = buildGoogleMapsPinUri(
      latitude: latitude,
      longitude: longitude,
      query: query,
    );
    try {
      if (await launchUrl(pinUri, mode: LaunchMode.externalApplication)) {
        return true;
      }
    } catch (e) {
      debugPrint('Google Maps pin launch note: $e');
    }
    try {
      final geoUri = Uri.parse(
        'geo:$latitude,$longitude?q=$latitude,$longitude${label != null && label.trim().isNotEmpty ? '(${Uri.encodeComponent(label.trim())})' : ''}',
      );
      if (await launchUrl(geoUri, mode: LaunchMode.externalApplication)) {
        return true;
      }
    } catch (_) {}
    try {
      return await launchUrl(pinUri, mode: LaunchMode.platformDefault);
    } catch (_) {
      return false;
    }
  }

  /// Opens Google Maps directions from [originLat]/[originLon] (if available)
  /// to [destinationQuery] or exact [destinationLat]/[destinationLon].
  static Future<bool> openGoogleMapsDirections({
    required double destinationLat,
    required double destinationLon,
    double? originLat,
    double? originLon,
    String? destinationLabel,
    String? destinationQuery,
    MapTravelMode travelMode = MapTravelMode.driving,
  }) async {
    final hasQuery = destinationQuery != null && destinationQuery.trim().isNotEmpty;

    // 1. Official universal Google Maps Directions URL
    final googleMapsUri = buildGoogleMapsDirectionsUri(
      destinationLat: destinationLat,
      destinationLon: destinationLon,
      originLat: originLat,
      originLon: originLon,
      destinationQuery: destinationQuery,
      travelMode: travelMode,
    );

    try {
      if (await launchUrl(googleMapsUri, mode: LaunchMode.externalApplication)) {
        return true;
      }
    } catch (e) {
      debugPrint('Google Maps URL launch note: $e');
    }

    // 2. Try native Google Maps navigation intent on Android
    if (defaultTargetPlatform == TargetPlatform.android) {
      try {
        final target = hasQuery
            ? Uri.encodeComponent(destinationQuery.trim())
            : '$destinationLat,$destinationLon';
        final navUri = Uri.parse(
          'google.navigation:q=$target&mode=${travelMode.androidNavMode}',
        );
        if (await launchUrl(navUri, mode: LaunchMode.externalApplication)) {
          return true;
        }
      } catch (e) {
        debugPrint('Google Navigation intent note: $e');
      }
    }

    // 3. Fallback to native geo: intent
    try {
      final geoUri = hasQuery
          ? Uri.parse('geo:0,0?q=${Uri.encodeComponent(destinationQuery.trim())}')
          : Uri.parse(
              'geo:$destinationLat,$destinationLon?q=$destinationLat,$destinationLon${destinationLabel != null && destinationLabel.trim().isNotEmpty ? '(${Uri.encodeComponent(destinationLabel.trim())})' : ''}',
            );
      if (await launchUrl(geoUri, mode: LaunchMode.externalApplication)) {
        return true;
      }
    } catch (e) {
      debugPrint('Geo intent launch note: $e');
    }

    // 4. Final fallback: platformDefault browser view
    try {
      return await launchUrl(googleMapsUri, mode: LaunchMode.platformDefault);
    } catch (_) {
      return false;
    }
  }

  /// Opens the device phone dialer for the first valid number in [rawPhone].
  static Future<bool> dialPhone(String rawPhone) async {
    final firstNumber = rawPhone.split('/').first.replaceAll(RegExp(r'[^0-9+]'), '');
    if (firstNumber.isEmpty) return false;

    final telUri = Uri(scheme: 'tel', path: firstNumber);
    try {
      return await launchUrl(telUri);
    } catch (e) {
      debugPrint('Dialer launch note: $e');
      return false;
    }
  }
}
