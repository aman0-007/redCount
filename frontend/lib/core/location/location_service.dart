import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import 'geo_location.dart';

class LocationService {
  /// The device's position, or null if it is off, refused or unavailable.
  Future<GeoLocation?> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      return GeoLocation(position.latitude, position.longitude);
    } on Exception {
      return null;
    }
  }

  /// A readable address, or an empty string when none can be found.
  Future<String> addressOf(GeoLocation location) async {
    try {
      final places = await Geocoding().placemarkFromCoordinates(
        location.latitude,
        location.longitude,
      );
      if (places.isEmpty) return '';
      final place = places.first;
      final parts = <String?>[
        place.name,
        place.thoroughfare,
        place.locality,
        place.administrativeArea,
        place.postalCode,
        place.country,
      ];
      return {
        for (final part in parts)
          if (part != null && part.isNotEmpty) part,
      }.join(', ');
    } on Exception {
      return '';
    }
  }
}
