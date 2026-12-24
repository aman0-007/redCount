import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// Data that several screens share, so that it is only loaded once.
///
/// Loading starts when the first widget needs it. The result is kept after
/// that widget is gone, and the next screen shows it at once.
class SharedValue<T> extends ChangeNotifier
    implements ValueListenable<AsyncSnapshot<T>> {
  /// Stays up to date by itself: the server only sends what has changed.
  SharedValue.live(this._open) : _maxAge = null, _keep = null;

  /// Loads once. Loads again after [_maxAge], after [refresh], or when [_keep]
  /// says that the result is not worth keeping.
  SharedValue.cached(
    Future<T> Function() load, {
    required Duration this._maxAge,
    this._keep,
  }) : _open = (() => Stream.fromFuture(load()));

  final Stream<T> Function() _open;
  final Duration? _maxAge;
  final bool Function(T data)? _keep;

  StreamSubscription<T>? _subscription;
  Completer<void>? _loading;
  DateTime? _loadedAt;
  AsyncSnapshot<T> _value = AsyncSnapshot<T>.nothing();

  @override
  AsyncSnapshot<T> get value => _value;

  @override
  void addListener(VoidCallback listener) {
    super.addListener(listener);
    if (_isOutdated) _start();
  }

  /// The data, loaded only if needed.
  Future<T> get() async {
    if (_isOutdated) _start();
    await _loading?.future;
    if (_value.hasError) throw _value.error!;
    return _value.data as T;
  }

  /// Loads again. The old data stays visible until the new data is there.
  Future<void> refresh() {
    _start();
    return _loading!.future;
  }

  /// Replaces the data with something newer that is already known.
  void put(T data) {
    _stop();
    _emit(AsyncSnapshot.withData(ConnectionState.active, data));
  }

  /// Drops data that is wrong now. Widgets that show it get new data at once.
  void invalidate() {
    final isShown = hasListeners;
    reset();
    if (isShown) _start();
  }

  /// Forgets everything, for example when another user signs in.
  void reset() {
    _stop();
    _value = AsyncSnapshot<T>.nothing();
    notifyListeners();
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  bool get _isOutdated {
    if (_loading != null) return false;
    final loadedAt = _loadedAt;
    if (loadedAt == null || _value.hasError) return true;
    if (_keep != null && !_keep(_value.data as T)) return true;
    return _maxAge != null && DateTime.now().difference(loadedAt) > _maxAge;
  }

  void _start() {
    _stop();
    if (_value.hasError) _value = AsyncSnapshot<T>.nothing();
    _loading = Completer<void>();
    _subscription = _open().listen(
      (data) => _emit(AsyncSnapshot.withData(ConnectionState.active, data)),
      onError: (Object error) {
        debugPrint('Could not load $T: $error');
        _emit(AsyncSnapshot.withError(ConnectionState.active, error));
      },
    );
  }

  void _emit(AsyncSnapshot<T> value) {
    _value = value;
    _loadedAt = DateTime.now();
    _finishLoading();
    notifyListeners();
  }

  void _stop() {
    _subscription?.cancel();
    _subscription = null;
    _loadedAt = null;
    _finishLoading();
  }

  void _finishLoading() {
    _loading?.complete();
    _loading = null;
  }
}
