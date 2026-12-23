import 'package:flutter/widgets.dart';

/// A position on the map.
@immutable
class MapPoint {
  const MapPoint(this.latitude, this.longitude);

  final double latitude;
  final double longitude;

  @override
  bool operator ==(Object other) =>
      other is MapPoint &&
      other.latitude == latitude &&
      other.longitude == longitude;

  @override
  int get hashCode => Object.hash(latitude, longitude);
}

/// A pin with a white [icon].
@immutable
class MapMarker {
  const MapMarker({
    required this.id,
    required this.point,
    required this.icon,
    required this.color,
    this.selected = false,
  });

  final String id;
  final MapPoint point;
  final IconData icon;
  final Color color;

  /// Selected pins are larger.
  final bool selected;

  @override
  bool operator ==(Object other) =>
      other is MapMarker &&
      other.id == id &&
      other.point == point &&
      other.icon == icon &&
      other.color == color &&
      other.selected == selected;

  @override
  int get hashCode => Object.hash(id, point, icon, color, selected);
}
