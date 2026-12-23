import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart';

import 'map_point.dart';
import 'map_style.dart';
import 'pin_image.dart';

/// Moves an [AppMap] from outside. Calls before the map is ready are ignored.
class AppMapController {
  MapLibreMapController? _map;

  /// The middle of the map, or null before the map is ready.
  MapPoint? get center => switch (_map?.cameraPosition?.target) {
        null => null,
        final target => MapPoint(target.latitude, target.longitude),
      };

  Future<void> moveTo(MapPoint point, {double zoom = 15}) async =>
      _map?.animateCamera(
        CameraUpdate.newLatLngZoom(_toLatLng(point), zoom),
      );

  /// Shows all [points] at once.
  Future<void> show(List<MapPoint> points) async {
    if (points.isEmpty) return;
    if (points.toSet().length == 1) return moveTo(points.first, zoom: 14);
    final latitudes = points.map((point) => point.latitude);
    final longitudes = points.map((point) => point.longitude);
    await _map?.animateCamera(
      CameraUpdate.newLatLngBounds(
        LatLngBounds(
          southwest: LatLng(latitudes.reduce(min), longitudes.reduce(min)),
          northeast: LatLng(latitudes.reduce(max), longitudes.reduce(max)),
        ),
        left: 48,
        right: 48,
        top: 80,
        bottom: 80,
      ),
    );
  }
}

/// The map itself: a clean style, pins and the user's position.
///
/// It fills the space it gets. For ready-made screens see `LocationPicker` and
/// `PlacesMap`.
class AppMap extends StatefulWidget {
  const AppMap({
    super.key,
    required this.initialCenter,
    this.initialZoom = 15,
    this.controller,
    this.palette = const MapPalette(),
    this.markers = const [],
    this.myPosition,
    this.onReady,
    this.onMoveStart,
    this.onMoveEnd,
    this.onMarkerTap,
    this.onMapTap,
  });

  /// Replaces the map in widget tests, where the real one cannot run.
  @visibleForTesting
  static Widget Function(AppMap map)? testBuilder;

  final MapPoint initialCenter;
  final double initialZoom;
  final AppMapController? controller;
  final MapPalette palette;
  final List<MapMarker> markers;

  /// Shown as a blue dot.
  final MapPoint? myPosition;
  final VoidCallback? onReady;
  final VoidCallback? onMoveStart;

  /// Gets the new middle of the map.
  final ValueChanged<MapPoint>? onMoveEnd;

  /// Gets the id of the marker.
  final ValueChanged<String>? onMarkerTap;
  final VoidCallback? onMapTap;

  @override
  State<AppMap> createState() => _AppMapState();
}

class _AppMapState extends State<AppMap> {
  static const _blue = '#1A73E8';

  late final String _style = buildMapStyle(widget.palette);
  MapLibreMapController? _map;
  bool _styleLoaded = false;
  bool _moving = false;

  /// Pin pictures already sent to the map.
  final Set<String> _pins = {};

  /// Drawing takes several steps, so a change during one starts another round.
  bool _drawing = false;
  bool _drawAgain = false;

  @override
  void didUpdateWidget(AppMap old) {
    super.didUpdateWidget(old);
    if (!listEquals(old.markers, widget.markers) ||
        old.myPosition != widget.myPosition) {
      _draw();
    }
  }

  @override
  void dispose() {
    _map?.removeListener(_onCamera);
    widget.controller?._map = null;
    super.dispose();
  }

  void _onCreated(MapLibreMapController map) {
    _map = map
      ..addListener(_onCamera)
      ..onSymbolTapped.add(
        (symbol) => widget.onMarkerTap?.call(symbol.data!['id'] as String),
      );
  }

  Future<void> _onStyleLoaded() async {
    if (!mounted) return;
    _styleLoaded = true;
    widget.controller?._map = _map;
    await _map!.setSymbolIconAllowOverlap(true);
    await _draw();
    if (mounted) widget.onReady?.call();
  }

  void _onCamera() {
    final moving = _map!.isCameraMoving;
    if (moving == _moving) return;
    _moving = moving;
    if (moving) {
      widget.onMoveStart?.call();
    } else {
      final center = _map!.cameraPosition!.target;
      widget.onMoveEnd?.call(MapPoint(center.latitude, center.longitude));
    }
  }

  Future<void> _draw() async {
    if (!_styleLoaded) return;
    if (_drawing) {
      _drawAgain = true;
      return;
    }
    _drawing = true;
    try {
      do {
        _drawAgain = false;
        await _drawMyPosition();
        await _drawMarkers();
      } while (_drawAgain && mounted);
    } finally {
      _drawing = false;
    }
  }

  Future<void> _drawMyPosition() async {
    final map = _map!;
    final position = widget.myPosition;
    await map.clearCircles();
    if (position == null) return;
    final center = _toLatLng(position);
    await map.addCircles([
      CircleOptions(
        geometry: center,
        circleRadius: 20,
        circleColor: _blue,
        circleOpacity: 0.16,
      ),
      CircleOptions(
        geometry: center,
        circleRadius: 7,
        circleColor: _blue,
        circleStrokeColor: '#FFFFFF',
        circleStrokeWidth: 3,
      ),
    ]);
  }

  Future<void> _drawMarkers() async {
    final map = _map!;
    final markers = widget.markers;
    final scale = MediaQuery.devicePixelRatioOf(context);
    for (final marker in markers) {
      if (!_pins.add(_pinName(marker))) continue;
      // Twice the size, so that a selected pin stays sharp.
      final image = await pinImage(marker.color, marker.icon, scale * 2);
      if (!mounted) return;
      await map.addImage(_pinName(marker), image);
    }
    await map.clearSymbols();
    if (markers.isEmpty) return;
    // Android already takes the screen's density into account.
    final normal = kIsWeb ? 0.5 / scale : 0.5;
    await map.addSymbols(
      [
        for (final marker in markers)
          SymbolOptions(
            geometry: _toLatLng(marker.point),
            iconImage: _pinName(marker),
            iconAnchor: 'bottom',
            iconSize: marker.selected ? normal * 1.35 : normal,
            zIndex: marker.selected ? 1 : 0,
          ),
      ],
      [
        for (final marker in markers) {'id': marker.id},
      ],
    );
  }

  static String _pinName(MapMarker marker) =>
      'pin-${marker.icon.codePoint}-${marker.color.value}';

  @override
  Widget build(BuildContext context) {
    final testBuilder = AppMap.testBuilder;
    if (testBuilder != null) return testBuilder(widget);
    return Stack(
      fit: StackFit.expand,
      children: [
        MapLibreMap(
          styleString: _style,
          initialCameraPosition: CameraPosition(
            target: _toLatLng(widget.initialCenter),
            zoom: widget.initialZoom,
          ),
          minMaxZoomPreference: const MinMaxZoomPreference(3, 19),
          trackCameraPosition: true,
          tiltGesturesEnabled: false,
          rotateGesturesEnabled: false,
          compassEnabled: false,
          // Lets the map move even inside a scrolling page.
          gestureRecognizers: const {
            Factory<OneSequenceGestureRecognizer>(EagerGestureRecognizer.new),
          },
          onMapCreated: _onCreated,
          onStyleLoadedCallback: _onStyleLoaded,
          onMapClick: (_, __) => widget.onMapTap?.call(),
        ),
        const Positioned(left: 6, bottom: 4, child: _Credit()),
      ],
    );
  }
}

/// The licences of the map data require this to stay visible.
class _Credit extends StatelessWidget {
  const _Credit();

  @override
  Widget build(BuildContext context) => const IgnorePointer(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: Color(0xB3FFFFFF),
            borderRadius: BorderRadius.all(Radius.circular(6)),
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            child: Text(
              'OpenFreeMap © OpenMapTiles, data from OpenStreetMap',
              style: TextStyle(fontSize: 9, color: Color(0xFF5F6368)),
            ),
          ),
        ),
      );
}

LatLng _toLatLng(MapPoint point) => LatLng(point.latitude, point.longitude);
