import 'package:material_ui/material_ui.dart';

import 'app_map_view.dart';
import 'map_controls.dart';
import 'map_point.dart';

/// A map with pins. Tapping one opens its card at the bottom.
class PlacesMap<T> extends StatefulWidget {
  const PlacesMap({
    super.key,
    required this.places,
    required this.idOf,
    required this.pointOf,
    required this.icon,
    required this.cardBuilder,
    this.myPosition,
  });

  final List<T> places;
  final String Function(T place) idOf;
  final MapPoint Function(T place) pointOf;
  final IconData icon;
  final Widget Function(BuildContext context, T place) cardBuilder;
  final MapPoint? myPosition;

  @override
  State<PlacesMap<T>> createState() => _PlacesMapState<T>();
}

class _PlacesMapState<T> extends State<PlacesMap<T>> {
  final _map = AppMapController();
  String? _selected;

  List<MapPoint> get _allPoints => [
    for (final place in widget.places) widget.pointOf(place),
    if (widget.myPosition != null) widget.myPosition!,
  ];

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.primary;
    final points = _allPoints;
    final selected = widget.places
        .where((place) => widget.idOf(place) == _selected)
        .firstOrNull;
    return Stack(
      fit: StackFit.expand,
      children: [
        AppMap(
          controller: _map,
          initialCenter: points.isEmpty
              ? const MapPoint(20.59, 78.96)
              : points.last,
          initialZoom: points.isEmpty ? 4 : 11,
          myPosition: widget.myPosition,
          markers: [
            for (final place in widget.places)
              MapMarker(
                id: widget.idOf(place),
                point: widget.pointOf(place),
                icon: widget.icon,
                color: color,
                selected: widget.idOf(place) == _selected,
              ),
          ],
          onReady: () => _map.show(_allPoints),
          onMarkerTap: (id) => setState(() => _selected = id),
          onMapTap: () => setState(() => _selected = null),
        ),
        Positioned(
          top: 12,
          right: 12,
          child: MapButton(
            icon: Icons.zoom_out_map,
            tooltip: 'Show all',
            onPressed: () => _map.show(_allPoints),
          ),
        ),
        if (selected != null)
          Positioned(
            left: 12,
            right: 12,
            bottom: 24,
            child: SafeArea(child: widget.cardBuilder(context, selected)),
          ),
      ],
    );
  }
}
