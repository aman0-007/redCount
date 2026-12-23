import 'package:app_map/app_map.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/session/session.dart';
import 'geo_location.dart';
import 'location_service.dart';

typedef PickedLocation = ({GeoLocation location, String address});

/// Mumbai: only used until the phone's own position is known.
const _fallback = MapPoint(19.0760, 72.8777);

/// Lets the user choose a place on the map. Null when they go back.
Future<PickedLocation?> pickLocation(
  BuildContext context, {
  GeoLocation? initial,
}) async {
  final service = context.read<LocationService>();
  final position = context.read<Session>().position;
  final picked = await Navigator.push<PickedPlace>(
    context,
    MaterialPageRoute(
      builder: (_) => LocationPicker(
        initial: initial?.toMapPoint(),
        fallback: _fallback,
        locate: () async {
          await position.refresh();
          return position.value.data?.toMapPoint();
        },
        addressOf: (point) => service.addressOf(
          GeoLocation(point.latitude, point.longitude),
        ),
      ),
    ),
  );
  if (picked == null) return null;
  final PickedPlace(:point, :address) = picked;
  return (
    location: GeoLocation(point.latitude, point.longitude),
    address: address,
  );
}
