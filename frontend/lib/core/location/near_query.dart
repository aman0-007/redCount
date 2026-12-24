import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'geo_location.dart';

const _kmPerDegree = 111.0;

/// Only documents whose `latitude` and `longitude` fields lie in a square
/// around [center]. Its corners are further away than [radiusKm].
Query<Map<String, dynamic>> whereNear(
  Query<Map<String, dynamic>> query,
  GeoLocation center,
  double radiusKm,
) {
  final latitudes = radiusKm / _kmPerDegree;
  // Degrees of longitude get narrower towards the poles.
  final longitudes = latitudes / max(cos(center.latitude * pi / 180), 0.01);
  return query
      .where(
        'latitude',
        isGreaterThanOrEqualTo: center.latitude - latitudes,
        isLessThanOrEqualTo: center.latitude + latitudes,
      )
      .where(
        'longitude',
        isGreaterThanOrEqualTo: center.longitude - longitudes,
        isLessThanOrEqualTo: center.longitude + longitudes,
      );
}
