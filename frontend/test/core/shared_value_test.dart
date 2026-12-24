import 'dart:async';

import 'package:blood_donor/core/state/shared_value.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  void listener() {}

  test(
    'live: one subscription for all listeners, kept after they leave',
    () async {
      var opened = 0;
      final source = StreamController<int>.broadcast();
      final value = SharedValue.live(() {
        opened++;
        return source.stream;
      });
      expect(opened, 0);
      value
        ..addListener(listener)
        ..addListener(listener);
      source.add(1);
      await pumpEventQueue();
      value
        ..removeListener(listener)
        ..removeListener(listener);
      source.add(2);
      await pumpEventQueue();
      value.addListener(listener);
      expect(value.value.data, 2);
      expect(opened, 1);
    },
  );

  test('live: tries again after an error', () async {
    var opened = 0;
    final value = SharedValue.live(
      () => opened++ == 0 ? Stream<int>.error('offline') : Stream.value(7),
    )..addListener(listener);
    await pumpEventQueue();
    expect(value.value.hasError, isTrue);
    value.addListener(listener);
    await pumpEventQueue();
    expect(value.value.data, 7);
  });

  test('cached: loads once until it is too old or refreshed', () async {
    var loads = 0;
    final value = SharedValue.cached(
      () async => ++loads,
      maxAge: const Duration(milliseconds: 50),
    );
    expect(await Future.wait([value.get(), value.get()]), [1, 1]);
    expect(await value.get(), 1);
    final refreshing = value.refresh();
    expect(value.value.data, 1, reason: 'shows the old data meanwhile');
    await refreshing;
    expect(await value.get(), 2);
    await Future<void>.delayed(const Duration(milliseconds: 80));
    expect(await value.get(), 3);
  });

  test('cached: does not keep results that are not worth keeping', () async {
    final results = [null, 5];
    final value = SharedValue.cached(
      () async => results.removeAt(0),
      maxAge: const Duration(minutes: 1),
      keep: (data) => data != null,
    );
    expect(await value.get(), isNull);
    expect(await value.get(), 5);
    expect(await value.get(), 5);
  });

  test('reset forgets the data and ignores late results', () async {
    final source = StreamController<int>.broadcast();
    final value = SharedValue.live(() => source.stream)..addListener(listener);
    source.add(1);
    await pumpEventQueue();
    value.reset();
    source.add(2);
    await pumpEventQueue();
    expect(value.value.hasData, isFalse);
  });

  test('invalidate loads again only when a widget shows it', () async {
    var loads = 0;
    final value = SharedValue.cached(
      () async => ++loads,
      maxAge: const Duration(minutes: 1),
    );
    await value.get();
    value.invalidate();
    await pumpEventQueue();
    expect(loads, 1);
    value.addListener(listener);
    await pumpEventQueue();
    value.invalidate();
    expect(value.value.hasData, isFalse);
    await pumpEventQueue();
    expect(value.value.data, 3);
  });
}
