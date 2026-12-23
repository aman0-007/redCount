import 'dart:convert';

import 'package:flutter/widgets.dart';

/// The colours of the map. Pass your own to `AppMap` to match another design.
class MapPalette {
  const MapPalette({
    this.land = const Color(0xFFF7F6F3),
    this.residential = const Color(0xFFF1F0EC),
    this.green = const Color(0xFFD2EFD3),
    this.wood = const Color(0xFFC4E7C8),
    this.sand = const Color(0xFFF7EED3),
    this.water = const Color(0xFF9DDCF0),
    this.health = const Color(0xFFFBE7E8),
    this.building = const Color(0xFFE8E9ED),
    this.road = const Color(0xFFFFFFFF),
    this.roadEdge = const Color(0xFFDCE0E5),
    this.highway = const Color(0xFFFDE08D),
    this.highwayEdge = const Color(0xFFEFC25A),
    this.rail = const Color(0xFFC9CDD3),
    this.border = const Color(0xFFA9AFB8),
    this.label = const Color(0xFF3C4043),
    this.minorLabel = const Color(0xFF6B7279),
    this.waterLabel = const Color(0xFF3B86A3),
    this.greenLabel = const Color(0xFF3F8250),
    this.healthLabel = const Color(0xFFC8233B),
    this.halo = const Color(0xFFFFFFFF),
  });

  final Color land;
  final Color residential;
  final Color green;
  final Color wood;
  final Color sand;
  final Color water;
  final Color health;
  final Color building;
  final Color road;
  final Color roadEdge;
  final Color highway;
  final Color highwayEdge;
  final Color rail;
  final Color border;
  final Color label;
  final Color minorLabel;
  final Color waterLabel;
  final Color greenLabel;
  final Color healthLabel;
  final Color halo;
}

/// Free map data and fonts, without a key: https://openfreemap.org
const _dataUrl = 'https://tiles.openfreemap.org/planet';
const _fontsUrl = 'https://tiles.openfreemap.org/fonts/{fontstack}/{range}.pbf';

/// Builds the map's look in the MapLibre style format
/// (https://maplibre.org/maplibre-style-spec). The layer names, such as
/// "transportation", come from https://openmaptiles.org/schema.
///
/// Layers are drawn in order, so later ones are on top.
String buildMapStyle(MapPalette colors) => jsonEncode({
      'version': 8,
      'sources': {
        'map': {'type': 'vector', 'url': _dataUrl},
      },
      'glyphs': _fontsUrl,
      'layers': [
        {
          'id': 'land',
          'type': 'background',
          'paint': {'background-color': _css(colors.land)},
        },
        ..._areas(colors),
        ..._roads(colors),
        ..._labels(colors),
      ],
    });

const _regular = ['Noto Sans Regular'];
const _bold = ['Noto Sans Bold'];

const _name = [
  'coalesce',
  ['get', 'name:en'],
  ['get', 'name_en'],
  ['get', 'name:latin'],
  ['get', 'name'],
];

const _highways = ['motorway', 'trunk'];
const _mainRoads = ['primary', 'secondary'];
const _streets = ['tertiary', 'minor', 'service'];

String _css(Color color) =>
    '#${(color.value & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

List<Object> _classIn(List<String> classes) => [
      'match',
      ['get', 'class'],
      classes,
      true,
      false,
    ];

/// A value that grows with the zoom level: {zoom: value}.
List<Object> _byZoom(Map<num, num> stops, {double curve = 1.4}) => [
      'interpolate',
      ['exponential', curve],
      ['zoom'],
      for (final stop in stops.entries) ...[stop.key, stop.value],
    ];

Map<String, Object> _layer(
  String id,
  String type,
  String data, {
  Object? filter,
  double? minZoom,
  double? maxZoom,
  Map<String, Object> layout = const {},
  required Map<String, Object> paint,
}) =>
    {
      'id': id,
      'type': type,
      'source': 'map',
      'source-layer': data,
      if (filter != null) 'filter': filter,
      if (minZoom != null) 'minzoom': minZoom,
      if (maxZoom != null) 'maxzoom': maxZoom,
      'layout': layout,
      'paint': paint,
    };

List<Map<String, Object>> _areas(MapPalette colors) {
  Map<String, Object> area(
    String id,
    String data,
    Color color, {
    Object? filter,
    double? minZoom,
    double? maxZoom,
    Object opacity = 1,
  }) =>
      _layer(
        id,
        'fill',
        data,
        filter: filter,
        minZoom: minZoom,
        maxZoom: maxZoom,
        paint: {'fill-color': _css(color), 'fill-opacity': opacity},
      );

  return [
    area(
      'residential',
      'landuse',
      colors.residential,
      filter: _classIn(['residential', 'suburb', 'neighbourhood']),
      maxZoom: 15,
    ),
    area(
      'grass',
      'landcover',
      colors.green,
      filter: _classIn(['grass', 'wetland']),
      opacity: 0.7,
    ),
    area(
      'wood',
      'landcover',
      colors.wood,
      filter: _classIn(['wood']),
      opacity: 0.8,
    ),
    area('sand', 'landcover', colors.sand, filter: _classIn(['sand'])),
    area('park', 'park', colors.green, opacity: 0.7),
    area(
      'sports',
      'landuse',
      colors.green,
      filter: _classIn(['pitch', 'playground', 'stadium', 'cemetery']),
    ),
    area('hospital', 'landuse', colors.health, filter: _classIn(['hospital'])),
    area('water', 'water', colors.water),
    _layer(
      'river',
      'line',
      'waterway',
      minZoom: 9,
      layout: {'line-cap': 'round'},
      paint: {
        'line-color': _css(colors.water),
        'line-width': _byZoom({9: 0.6, 14: 2, 18: 8}),
      },
    ),
    area(
      'runway',
      'aeroway',
      colors.roadEdge,
      filter: [
        '==',
        ['geometry-type'],
        'Polygon',
      ],
      minZoom: 11,
      opacity: 0.6,
    ),
    area(
      'building',
      'building',
      colors.building,
      minZoom: 14.5,
      opacity: _byZoom({14.5: 0, 15.5: 1}, curve: 1),
    ),
  ];
}

List<Map<String, Object>> _roads(MapPalette colors) {
  const round = {'line-cap': 'round', 'line-join': 'round'};

  /// First the edge of the road, then the road itself on top.
  Map<String, Object> road(
    String id,
    List<String> classes,
    Color color,
    Map<num, num> width, {
    double? minZoom,
  }) =>
      _layer(
        id,
        'line',
        'transportation',
        filter: _classIn(classes),
        minZoom: minZoom,
        layout: round,
        paint: {'line-color': _css(color), 'line-width': _byZoom(width)},
      );

  return [
    _layer(
      'path',
      'line',
      'transportation',
      filter: _classIn(['path', 'track']),
      minZoom: 15,
      layout: round,
      paint: {
        'line-color': _css(colors.roadEdge),
        'line-width': 1.5,
        'line-dasharray': [2, 2],
      },
    ),
    road('street-edge', _streets, colors.roadEdge, {13: 1, 16: 8, 19: 30},
        minZoom: 13),
    road('main-edge', _mainRoads, colors.roadEdge, {9: 1, 13: 4.5, 19: 40},
        minZoom: 9),
    road('highway-edge', _highways, colors.highwayEdge, {6: 1, 13: 6.5, 19: 48},
        minZoom: 6),
    road('street', _streets, colors.road, {13: 0.5, 16: 6.5, 19: 28},
        minZoom: 13),
    road('main', _mainRoads, colors.road, {9: 0.6, 13: 3.2, 19: 37},
        minZoom: 9),
    road('highway', _highways, colors.highway, {6: 0.6, 13: 5, 19: 45},
        minZoom: 6),
    _layer(
      'rail',
      'line',
      'transportation',
      filter: _classIn(['rail', 'transit']),
      minZoom: 11,
      paint: {
        'line-color': _css(colors.rail),
        'line-width': _byZoom({11: 0.8, 16: 2.5}),
      },
    ),
    _layer(
      'border',
      'line',
      'boundary',
      // Countries and states, but not lines across the sea or disputed ones.
      filter: [
        'all',
        [
          '<=',
          ['get', 'admin_level'],
          4,
        ],
        for (final kind in ['maritime', 'disputed'])
          [
            '!=',
            ['get', kind],
            1,
          ],
      ],
      paint: {
        'line-color': _css(colors.border),
        'line-width': 1,
        'line-dasharray': [4, 3],
      },
    ),
  ];
}

List<Map<String, Object>> _labels(MapPalette colors) {
  Map<String, Object> label(
    String id,
    String data,
    Color color, {
    Object? filter,
    double? minZoom,
    double? maxZoom,
    List<String> font = _regular,
    required Object size,
    Map<String, Object> layout = const {},
  }) =>
      _layer(
        id,
        'symbol',
        data,
        filter: filter,
        minZoom: minZoom,
        maxZoom: maxZoom,
        layout: {
          'text-field': _name,
          'text-font': font,
          'text-size': size,
          'text-max-width': 8,
          ...layout,
        },
        paint: {
          'text-color': _css(color),
          'text-halo-color': _css(colors.halo),
          'text-halo-width': 1.4,
        },
      );

  Map<String, Object> place(
    String id,
    List<String> classes,
    Color color, {
    double? minZoom,
    double? maxZoom,
    List<String> font = _regular,
    required Object size,
  }) =>
      label(
        id,
        'place',
        color,
        filter: _classIn(classes),
        minZoom: minZoom,
        maxZoom: maxZoom,
        font: font,
        size: size,
        layout: {
          'symbol-sort-key': [
            'coalesce',
            ['get', 'rank'],
            99,
          ],
        },
      );

  /// A dot with a name, for places such as schools and hospitals.
  List<Map<String, Object>> pointsOfInterest(
    String id,
    Color color,
    Object filter, {
    required double minZoom,
  }) =>
      [
        _layer(
          '$id-dot',
          'circle',
          'poi',
          filter: filter,
          minZoom: minZoom,
          paint: {
            'circle-color': _css(color),
            'circle-radius': 3.5,
            'circle-stroke-color': _css(colors.halo),
            'circle-stroke-width': 1.5,
          },
        ),
        label(
          '$id-name',
          'poi',
          color,
          filter: filter,
          minZoom: minZoom,
          size: 11.5,
          layout: {
            'text-anchor': 'top',
            'text-offset': [0, 0.6],
          },
        ),
      ];

  const nature = ['park', 'golf', 'cemetery'];
  const health = ['hospital'];
  const otherPlaces = [
    'railway',
    'school',
    'college',
    'library',
    'place_of_worship',
    'town_hall',
    'stadium',
    'police',
    'post',
  ];
  List<Object> important(List<String> classes, int rank) => [
        'all',
        _classIn(classes),
        [
          '<=',
          [
            'coalesce',
            ['get', 'rank'],
            99,
          ],
          rank,
        ],
      ];

  return [
    label('water-name', 'water_name', colors.waterLabel, size: 13),
    for (final (id, classes, minZoom) in [
      ('main-name', [..._highways, ..._mainRoads], 12.0),
      ('street-name', _streets, 15.0),
    ])
      label(
        id,
        'transportation_name',
        colors.minorLabel,
        filter: _classIn(classes),
        minZoom: minZoom,
        size: _byZoom({12: 10.5, 18: 14}, curve: 1),
        layout: {'symbol-placement': 'line'},
      ),
    ...pointsOfInterest(
      'other',
      colors.minorLabel,
      important(otherPlaces, 20),
      minZoom: 16,
    ),
    ...pointsOfInterest(
      'nature',
      colors.greenLabel,
      important(nature, 30),
      minZoom: 14.5,
    ),
    ...pointsOfInterest(
      'health',
      colors.healthLabel,
      _classIn(health),
      minZoom: 14,
    ),
    place(
      'area-name',
      ['suburb', 'quarter', 'neighbourhood', 'village', 'hamlet'],
      colors.minorLabel,
      minZoom: 11,
      maxZoom: 16,
      size: _byZoom({11: 11, 15: 15}, curve: 1),
    ),
    place(
      'town-name',
      ['town'],
      colors.label,
      minZoom: 8,
      maxZoom: 15,
      size: _byZoom({8: 11, 14: 17}, curve: 1),
    ),
    place(
      'state-name',
      ['state'],
      colors.minorLabel,
      minZoom: 4,
      maxZoom: 7,
      size: 12,
    ),
    place(
      'city-name',
      ['city'],
      colors.label,
      minZoom: 4,
      maxZoom: 14,
      font: _bold,
      size: _byZoom({4: 11, 10: 17, 13: 21}, curve: 1),
    ),
    place(
      'country-name',
      ['country'],
      colors.label,
      maxZoom: 6,
      font: _bold,
      size: _byZoom({2: 11, 5: 16}, curve: 1),
    ),
  ];
}
