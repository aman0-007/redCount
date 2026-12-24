import 'package:app_map/app_map.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../features/session/session.dart';
import '../location/geo_location.dart';
import '../location/location_prompt.dart';
import '../state/shared_value.dart';

import 'centered_message.dart';
import 'shared_view.dart';
import 'skeleton_list.dart';

/// Places as a list or on a map. Both show the same cards.
class PlacesView<T> extends StatelessWidget {
  const PlacesView({
    super.key,
    required this.showMap,
    required this.places,
    required this.idOf,
    required this.locationOf,
    required this.icon,
    required this.cardBuilder,
    required this.emptyMessage,
    this.where,
    this.nearestFirst = false,
  });

  final bool showMap;
  final SharedValue<List<T>> places;
  final String Function(T place) idOf;
  final GeoLocation? Function(T place) locationOf;
  final IconData icon;

  /// [distance] is null when it is unknown.
  final Widget Function(BuildContext context, T place, String? distance)
  cardBuilder;
  final String emptyMessage;
  final bool Function(T place)? where;

  /// Otherwise the order stays as it is.
  final bool nearestFirst;

  /// The places to show. Those without a location are last, or not on a map.
  List<T> _select(List<T> all, GeoLocation? here) {
    final shown = [
      for (final place in all)
        if ((where == null || where!(place)) &&
            (!showMap || locationOf(place) != null))
          place,
    ];
    if (!nearestFirst || here == null) return shown;
    double distance(T place) =>
        locationOf(place)?.distanceKmTo(here) ?? double.infinity;
    return shown..sort((a, b) => distance(a).compareTo(distance(b)));
  }

  @override
  Widget build(BuildContext context) {
    final session = context.read<Session>();
    return Column(
      children: [
        const LocationBanner(),
        Expanded(
          child: ValueListenableBuilder(
            valueListenable: session.position,
            builder: (context, position, _) => SharedView<List<T>>(
              value: places,
              loading: const SkeletonList(),
              builder: (context, all) => _places(
                _select(all, session.here),
                here: session.here,
                phone: position.data?.location,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _places(
    List<T> shown, {
    required GeoLocation? here,
    required GeoLocation? phone,
  }) {
    if (shown.isEmpty) return CenteredMessage(emptyMessage);
    Widget card(BuildContext context, T place) =>
        cardBuilder(context, place, distanceLabel(here, locationOf(place)));
    if (showMap) {
      return PlacesMap<T>(
        places: shown,
        idOf: idOf,
        pointOf: (place) => locationOf(place)!.toMapPoint(),
        icon: icon,
        cardBuilder: card,
        myPosition: phone?.toMapPoint(),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      itemCount: shown.length,
      itemBuilder: (context, index) => card(context, shown[index]),
    );
  }
}

/// App bar button that switches a [PlacesView].
class MapSwitch extends StatelessWidget {
  const MapSwitch({super.key, required this.showMap, required this.onChanged});

  final bool showMap;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: showMap ? 'Show list' : 'Show map',
    icon: Icon(showMap ? Icons.list : Icons.map_outlined),
    onPressed: () => onChanged(!showMap),
  );
}
