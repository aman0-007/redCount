import 'package:app_map/app_map.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../features/session/session.dart';
import '../location/geo_location.dart';
import '../state/shared_value.dart';

import 'centered_message.dart';
import 'shared_view.dart';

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

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: context.read<Session>().position,
        builder: (context, position, _) {
          Widget card(BuildContext context, T place) => cardBuilder(
                context,
                place,
                distanceLabel(position.data, locationOf(place)),
              );
          if (!showMap) {
            return SharedListView<T>(
              value: places,
              where: where,
              emptyMessage: emptyMessage,
              itemBuilder: card,
            );
          }
          return SharedView<List<T>>(
            value: places,
            builder: (context, all) {
              final shown = [
                for (final place in all)
                  if (locationOf(place) != null &&
                      (where == null || where!(place)))
                    place,
              ];
              if (shown.isEmpty) return CenteredMessage(emptyMessage);
              return PlacesMap<T>(
                places: shown,
                idOf: idOf,
                pointOf: (place) => locationOf(place)!.toMapPoint(),
                icon: icon,
                cardBuilder: card,
                myPosition: position.data?.toMapPoint(),
              );
            },
          );
        },
      );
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
