import 'dart:math';

import 'package:app_map/app_map.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class GeoLocation {
  const GeoLocation(this.latitude, this.longitude);

  static GeoLocation? fromFirestore(Object? value) =>
      value is GeoPoint ? GeoLocation(value.latitude, value.longitude) : null;

  final double latitude;
  final double longitude;

  /// Two decimals is about one kilometre: enough to sort by, not to locate.
  GeoLocation get approximate {
    double round(double degrees) => (degrees * 100).round() / 100;
    return GeoLocation(round(latitude), round(longitude));
  }

  GeoPoint toFirestore() => GeoPoint(latitude, longitude);

  MapPoint toMapPoint() => MapPoint(latitude, longitude);

  /// Great-circle distance (haversine).
  double distanceKmTo(GeoLocation other) {
    const earthRadiusKm = 6371;
    double radians(double degrees) => degrees * pi / 180;
    final dLat = radians(other.latitude - latitude);
    final dLon = radians(other.longitude - longitude);
    final a =
        pow(sin(dLat / 2), 2) +
        cos(radians(latitude)) *
            cos(radians(other.latitude)) *
            pow(sin(dLon / 2), 2);
    return earthRadiusKm * 2 * atan2(sqrt(a), sqrt(1 - a));
  }
}

/// "About 3.2 km away", or null when either place is unknown.
String? distanceLabel(GeoLocation? from, GeoLocation? to) =>
    from == null || to == null
    ? null
    : from.distanceKmTo(to) < 1
    ? 'Less than 1 km away'
    : 'About ${from.distanceKmTo(to).toStringAsFixed(1)} km away';
