# app_map

A clean, modern map for Flutter. It knows nothing about RedCount, so you can copy
this folder into another app. The map data is from
[OpenFreeMap](https://openfreemap.org): free, no key, but no promised uptime. Keep
the credit at the bottom of the map; the licences require it.

```yaml
dependencies:
  app_map:
    path: packages/app_map
```

| Widget | What it is |
|---|---|
| `LocationPicker` | Full-screen page to choose a place, with its address |
| `PlacesMap` | Pins for a list of places. Tapping one opens your card |
| `AppMap` | Only the map: pins, the user's position, move and tap events |

```dart
final picked = await Navigator.push<PickedPlace>(
  context,
  MaterialPageRoute(
    builder: (_) => LocationPicker(
      fallback: const MapPoint(19.076, 72.877),
      locate: findMyPosition,    // Future<MapPoint> Function({required bool ask})
      addressOf: findAddress,    // Future<String> Function(MapPoint)
      search: findPlace,         // optional: Future<MapPoint?> Function(String)
    ),
  ),
);
```

When the position is unknown, for example because location is off, `locate` throws a
`LocateProblem`. The picker shows it on the map with a button that solves it.

Buttons and pins use the app's theme. To change the colours of the map itself, pass
a `MapPalette` to `AppMap`. What is drawn, and from which zoom level, is in
`lib/src/map_style.dart`.

In widget tests, set `AppMap.testBuilder`, because the real map needs a phone.
