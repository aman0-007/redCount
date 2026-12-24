import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

import 'geo_location.dart';

/// Why the phone's position is unknown.
enum LocationProblem {
  /// Location is switched off for the whole phone.
  off,

  /// The user has not allowed it yet. The app can ask.
  denied,

  /// Android no longer lets the app ask. Only its settings can change that.
  blocked,

  /// Allowed and switched on, but nothing was found in time.
  notFound,
}

/// Either a location or a problem.
class DevicePosition {
  const DevicePosition.found(GeoLocation this.location) : problem = null;
  const DevicePosition.failed(LocationProblem this.problem) : location = null;

  final GeoLocation? location;
  final LocationProblem? problem;
}

class LocationService {
  bool _blocked = false;

  /// The phone's position.
  ///
  /// With [ask], Android asks the user for permission, and to switch location
  /// on when it is off. Without it, the user notices nothing.
  Future<DevicePosition> find({required bool ask}) async {
    try {
      final refused = await _checkPermission(ask: ask);
      if (refused != null) return DevicePosition.failed(refused);

      if (!await _isOn()) {
        if (!ask) return const DevicePosition.failed(LocationProblem.off);
        // Includes the time the user needs to answer Android's question.
        return _found(await _askGoogle(const Duration(seconds: 60)));
      }
      final last = await Geolocator.getLastKnownPosition();
      if (last != null && _age(last) < Duration(minutes: ask ? 1 : 10)) {
        return _found(last);
      }
      return _found(await _locate(ask: ask));
    } on LocationServiceDisabledException {
      return const DevicePosition.failed(LocationProblem.off);
    } on Exception {
      return const DevicePosition.failed(LocationProblem.notFound);
    }
  }

  /// Null when allowed.
  Future<LocationProblem?> _checkPermission({required bool ask}) async {
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied && ask) {
      permission = await Geolocator.requestPermission();
      // Android only tells after asking, so it is remembered.
      _blocked = permission == LocationPermission.deniedForever;
    }
    return switch (permission) {
      LocationPermission.deniedForever => LocationProblem.blocked,
      LocationPermission.denied =>
        _blocked ? LocationProblem.blocked : LocationProblem.denied,
      _ => null,
    };
  }

  Future<bool> _isOn() async {
    try {
      return await Geolocator.isLocationServiceEnabled();
    } on LocationServiceDisabledException {
      return false;
    }
  }

  Future<Position> _locate({required bool ask}) async {
    if (ask) {
      try {
        return await _askGoogle(const Duration(seconds: 15));
      } on LocationServiceDisabledException {
        // The user refused to improve the accuracy. Use what there is.
      }
    }
    return Geolocator.getCurrentPosition(
      locationSettings: AndroidSettings(
        forceLocationManager: true, // never shows a dialog
        timeLimit: const Duration(seconds: 15),
      ),
    );
  }

  /// Shows Android's own "turn on location" dialog when something is off.
  Future<Position> _askGoogle(Duration timeLimit) =>
      Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(timeLimit: timeLimit),
      );

  static Duration _age(Position position) =>
      DateTime.now().difference(position.timestamp);

  static DevicePosition _found(Position position) =>
      DevicePosition.found(GeoLocation(position.latitude, position.longitude));

  /// The app's page in Android's settings, to allow location.
  Future<void> openAppSettings() => Geolocator.openAppSettings();

  /// The page to switch location on for the whole phone.
  Future<void> openLocationSettings() => Geolocator.openLocationSettings();

  /// A readable address, or an empty string when none can be found.
  Future<String> addressOf(GeoLocation location) async {
    try {
      final places = await Geocoding()
          .placemarkFromCoordinates(location.latitude, location.longitude)
          .timeout(const Duration(seconds: 8));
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

  /// The place with this name or address, or null.
  Future<GeoLocation?> search(String text) async {
    try {
      final found = await Geocoding()
          .locationFromAddress(text)
          .timeout(const Duration(seconds: 8));
      return found.isEmpty
          ? null
          : GeoLocation(found.first.latitude, found.first.longitude);
    } on Exception {
      return null;
    }
  }
}
