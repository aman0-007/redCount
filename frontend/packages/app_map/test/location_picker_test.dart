import 'dart:convert';

import 'package:app_map/app_map.dart';
import 'package:app_map/src/map_style.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const home = MapPoint(19, 72);
  const moved = MapPoint(20, 73);
  late AppMap map;

  setUp(
    () => AppMap.testBuilder = (widget) {
      map = widget;
      return const SizedBox.expand();
    },
  );
  tearDown(() => AppMap.testBuilder = null);

  testWidgets('returns the middle of the map and its address', (tester) async {
    PickedPlace? picked;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => TextButton(
            onPressed: () async => picked = await Navigator.push<PickedPlace>(
              context,
              MaterialPageRoute(
                builder: (_) => LocationPicker(
                  initial: home,
                  fallback: home,
                  locate: () async => null,
                  addressOf: (point) async => 'At ${point.latitude}',
                ),
              ),
            ),
            child: const Text('Open'),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('At 19.0'), findsOneWidget);

    map.onMoveStart!();
    await tester.pump();
    final button = tester.widget<FilledButton>(find.byType(FilledButton));
    expect(button.onPressed, isNull, reason: 'the map is still moving');

    map.onMoveEnd!(moved);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Use this location'));
    await tester.pumpAndSettle();
    expect(picked!.point, moved);
    expect(picked!.address, 'At 20.0');
  });

  testWidgets('says when the position is unavailable', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: LocationPicker(
          fallback: home,
          locate: () async => null,
          addressOf: (_) async => '',
        ),
      ),
    );
    await tester.tap(find.byTooltip('Use my location'));
    await tester.pump();
    expect(find.textContaining('location is unavailable'), findsOneWidget);
  });

  test('every layer of the style has its own id', () {
    final style = jsonDecode(buildMapStyle(const MapPalette())) as Map;
    final ids = [for (final layer in style['layers'] as List) layer['id']];
    expect(ids.toSet(), hasLength(ids.length));
  });
}
