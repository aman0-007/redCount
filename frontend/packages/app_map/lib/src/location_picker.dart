import 'package:material_ui/material_ui.dart';

import 'app_map_view.dart';
import 'map_controls.dart';
import 'map_point.dart';
import 'pin_image.dart';

class PickedPlace {
  const PickedPlace(this.point, this.address);

  final MapPoint point;

  /// Empty when no address was found.
  final String address;
}

/// Thrown by [LocationPicker.locate]. Shown on the map, with a button.
class LocateProblem implements Exception {
  const LocateProblem({
    required this.title,
    required this.message,
    required this.action,
    required this.onAction,
  });

  final String title;
  final String message;

  /// The button's label.
  final String action;

  /// Tries to solve the problem. The picker then looks for the user again.
  final Future<void> Function(BuildContext context) onAction;
}

/// Full-screen page to choose a place: the map moves under a fixed pin.
///
/// Open it with `Navigator.push<PickedPlace>`. It returns null when the user
/// goes back.
class LocationPicker extends StatefulWidget {
  const LocationPicker({
    super.key,
    this.initial,
    required this.fallback,
    required this.locate,
    required this.addressOf,
    this.search,
  });

  /// Without it, the map starts at the user's position.
  final MapPoint? initial;

  /// Shown until the user's position is known.
  final MapPoint fallback;

  /// Finds the user's position, or throws a [LocateProblem]. Only with `ask`
  /// may it ask the user for something.
  final Future<MapPoint> Function({required bool ask}) locate;

  /// Finds a readable address. Empty when there is none.
  final Future<String> Function(MapPoint point) addressOf;

  /// Finds a place by its name. Null when there is none. Without it, the page
  /// has no search field.
  final Future<MapPoint?> Function(String text)? search;

  @override
  State<LocationPicker> createState() => _LocationPickerState();
}

class _LocationPickerState extends State<LocationPicker> {
  final _map = AppMapController();
  late MapPoint _point = widget.initial ?? widget.fallback;
  MapPoint? _myPosition;
  String _address = '';
  bool _moving = false;
  bool _loading = true;
  bool _locating = false;
  LocateProblem? _problem;

  /// The user has moved the map, so it must not jump away by itself.
  bool _touched = false;
  late final AppLifecycleListener _lifecycle;

  /// Ignores address lookups that finish after the map has moved again.
  int _lookup = 0;

  @override
  void initState() {
    super.initState();
    _findAddress();
    // The user may come back from the settings with location switched on.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (_problem != null && !_locating) _locate(ask: false);
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _goToMyPosition() {
    _touched = false;
    return _locate(ask: true);
  }

  Future<void> _locate({required bool ask}) async {
    if (_locating) return;
    setState(() => _locating = true);
    try {
      final position = await widget.locate(ask: ask);
      if (!mounted) return;
      setState(() {
        _myPosition = position;
        _problem = null;
      });
      if (!_touched) await _map.moveTo(position, zoom: 16);
    } on LocateProblem catch (problem) {
      if (mounted) setState(() => _problem = problem);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _solve(LocateProblem problem) async {
    _touched = false;
    await problem.onAction(context);
    if (mounted) await _locate(ask: false);
  }

  Future<void> _search(String text) async {
    if (text.trim().isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    final found = await widget.search!(text.trim());
    if (!mounted) return;
    if (found == null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Nothing found. Try adding the city.')),
        );
      return;
    }
    _touched = true;
    await _map.moveTo(found, zoom: 16);
  }

  void _onMoveStart() => setState(() {
    _moving = true;
    _loading = true;
    _lookup++;
  });

  void _onMoveEnd(MapPoint point) {
    _moving = false;
    _point = point;
    _findAddress();
  }

  Future<void> _findAddress() async {
    final lookup = ++_lookup;
    setState(() => _loading = true);
    final address = await widget.addressOf(_point);
    if (!mounted || lookup != _lookup) return;
    setState(() {
      _address = address;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(
      children: [
        Expanded(
          child: Stack(
            alignment: Alignment.center,
            children: [
              Listener(
                onPointerDown: (_) => _touched = true,
                child: AppMap(
                  controller: _map,
                  initialCenter: _point,
                  initialZoom: 16,
                  myPosition: _myPosition,
                  onReady: widget.initial == null ? _goToMyPosition : null,
                  onMoveStart: _onMoveStart,
                  onMoveEnd: _onMoveEnd,
                ),
              ),
              _CenterPin(lifted: _moving),
              Positioned(
                top: 0,
                left: 12,
                right: 12,
                child: SafeArea(
                  minimum: const EdgeInsets.only(top: 12),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          MapButton(
                            icon: Icons.arrow_back,
                            tooltip: 'Back',
                            onPressed: () => Navigator.pop(context),
                          ),
                          if (widget.search != null) ...[
                            const SizedBox(width: 10),
                            Expanded(child: MapSearch(onSearch: _search)),
                          ],
                        ],
                      ),
                      if (_problem case final problem?)
                        _ProblemCard(
                          problem: problem,
                          onAction: _locating ? null : () => _solve(problem),
                          onClose: () => setState(() => _problem = null),
                        ),
                    ],
                  ),
                ),
              ),
              Positioned(
                right: 12,
                bottom: 44,
                child: MapButton(
                  icon: Icons.my_location,
                  tooltip: 'Use my location',
                  isBusy: _locating,
                  onPressed: _goToMyPosition,
                ),
              ),
            ],
          ),
        ),
        _AddressPanel(
          address: _loading ? null : _address,
          onConfirm: () =>
              Navigator.pop(context, PickedPlace(_point, _address)),
        ),
      ],
    ),
  );
}

/// Its tip marks the middle of the map. It lifts while the map moves.
class _CenterPin extends StatelessWidget {
  const _CenterPin({required this.lifted});

  final bool lifted;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Stack(
      alignment: Alignment.center,
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 10,
          height: 5,
          decoration: const BoxDecoration(
            color: Colors.black26,
            borderRadius: BorderRadius.all(Radius.elliptical(10, 5)),
          ),
        ),
        AnimatedPadding(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          padding: EdgeInsets.only(
            bottom: PinIcon.size.height - 7 + (lifted ? 28 : 0),
          ),
          child: PinIcon(color: Theme.of(context).colorScheme.primary),
        ),
      ],
    ),
  );
}

class _ProblemCard extends StatelessWidget {
  const _ProblemCard({
    required this.problem,
    required this.onAction,
    required this.onClose,
  });

  final LocateProblem problem;
  final VoidCallback? onAction;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 10),
    child: Material(
      color: Colors.white,
      elevation: 3,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 4, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.location_off,
                  size: 20,
                  color: Theme.of(context).colorScheme.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    problem.title,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(top: 4, right: 12),
              child: Text(problem.message),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(onPressed: onClose, child: const Text('Not now')),
                TextButton(onPressed: onAction, child: Text(problem.action)),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

class _AddressPanel extends StatelessWidget {
  const _AddressPanel({required this.address, required this.onConfirm});

  /// Null while it is being looked up.
  final String? address;
  final VoidCallback onConfirm;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Material(
      color: colors.surface,
      elevation: 12,
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.only(bottom: 16),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Selected location',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(Icons.place, color: colors.primary),
                  const SizedBox(width: 10),
                  Expanded(
                    // Always two lines high, so that the map does not jump.
                    child: SizedBox(
                      height: 44,
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          switch (address) {
                            null => 'Finding address…',
                            '' =>
                              'No address found. You can type it on the '
                                  'next page.',
                            final address => address,
                          },
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(height: 1.4),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: address == null ? null : onConfirm,
                child: const Text('Use this location'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
