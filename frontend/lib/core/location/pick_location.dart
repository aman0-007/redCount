import 'package:app_map/app_map.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../features/session/session.dart';
import 'geo_location.dart';
import 'location_prompt.dart';
import 'location_service.dart';

typedef PickedLocation = ({GeoLocation location, String address});

/// Mumbai: only used until a better place is known.
const _fallback = MapPoint(19.0760, 72.8777);

/// Lets the user choose a place on the map. Null when they go back.
Future<PickedLocation?> pickLocation(
  BuildContext context, {
  GeoLocation? initial,
}) async {
  final service = context.read<LocationService>();
  final session = context.read<Session>();

  Future<MapPoint> locate({required bool ask}) async {
    final found = ask ? await session.locate() : await session.position.get();
    final problem = found.problem;
    if (problem == null) return found.location!.toMapPoint();
    throw LocateProblem(
      title: problem.title,
      message: problem == LocationProblem.blocked
          ? problem.hint
          : 'You can also search, or move the map to the place.',
      action: problem.action,
      onAction: (context) => fixLocation(context, problem),
    );
  }

  final picked = await Navigator.push<PickedPlace>(
    context,
    MaterialPageRoute(
      builder: (_) => LocationPicker(
        initial: initial?.toMapPoint(),
        fallback: session.here?.toMapPoint() ?? _fallback,
        locate: locate,
        search: (text) async => (await service.search(text))?.toMapPoint(),
        addressOf: (point) =>
            service.addressOf(GeoLocation(point.latitude, point.longitude)),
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
