import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

class GeoLocation {
  const GeoLocation(this.latitude, this.longitude);

  static GeoLocation? fromFirestore(Object? value) =>
      value is GeoPoint ? GeoLocation(value.latitude, value.longitude) : null;

  final double latitude;
  final double longitude;

  Map<String, dynamic> toJson() =>
      {'latitude': latitude, 'longitude': longitude};

  /// Great-circle distance (haversine).
  double distanceKmTo(GeoLocation other) {
    const earthRadiusKm = 6371;
    double radians(double degrees) => degrees * pi / 180;
    final dLat = radians(other.latitude - latitude);
    final dLon = radians(other.longitude - longitude);
    final a = pow(sin(dLat / 2), 2) +
        cos(radians(latitude)) *
            cos(radians(other.latitude)) *
            pow(sin(dLon / 2), 2);
    return earthRadiusKm * 2 * atan2(sqrt(a), sqrt(1 - a));
  }
}

/// "Distance: 3.2 km away", or null when either place is unknown.
String? distanceLabel(GeoLocation? from, GeoLocation? to) =>
    from == null || to == null
        ? null
        : '${from.distanceKmTo(to).toStringAsFixed(1)} km away';
