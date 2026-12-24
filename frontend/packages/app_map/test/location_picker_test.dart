import 'dart:convert';

import 'package:app_map/app_map.dart';
import 'package:app_map/src/map_style.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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
                  locate: ({required ask}) async => home,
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

  testWidgets('offers to solve a location problem', (tester) async {
    var isOn = false;
    final asked = <bool>[];
    await tester.pumpWidget(
      MaterialApp(
        home: LocationPicker(
          fallback: home,
          locate: ({required ask}) async {
            asked.add(ask);
            if (isOn) return moved;
            throw LocateProblem(
              title: 'Location is off',
              message: 'Or move the map.',
              action: 'Turn on',
              onAction: (_) async => isOn = true,
            );
          },
          addressOf: (_) async => '',
        ),
      ),
    );
    map.onReady!();
    await tester.pumpAndSettle();
    expect(find.text('Location is off'), findsOneWidget);
    expect(map.myPosition, isNull);

    await tester.tap(find.text('Turn on'));
    await tester.pumpAndSettle();
    expect(find.text('Location is off'), findsNothing);
    expect(map.myPosition, moved);
    expect(asked, [true, false]);
  });

  testWidgets('searches for a place', (tester) async {
    final searched = <String>[];
    await tester.pumpWidget(
      MaterialApp(
        home: LocationPicker(
          initial: home,
          fallback: home,
          locate: ({required ask}) async => home,
          addressOf: (_) async => '',
          search: (text) async {
            searched.add(text);
            return null;
          },
        ),
      ),
    );
    await tester.enterText(find.byType(TextField), ' Sion ');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(searched, ['Sion']);
    expect(find.textContaining('Nothing found'), findsOneWidget);
  });

  test('every layer of the style has its own id', () {
    final style = jsonDecode(buildMapStyle(const MapPalette())) as Map;
    final ids = [for (final layer in style['layers'] as List) layer['id']];
    expect(ids.toSet(), hasLength(ids.length));
  });
}
