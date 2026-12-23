import 'package:flutter/material.dart';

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
  });

  /// Without it, the map starts at the user's position.
  final MapPoint? initial;

  /// Shown until the user's position is known.
  final MapPoint fallback;

  /// Finds the user's position. Null when it is unavailable.
  final Future<MapPoint?> Function() locate;

  /// Finds a readable address. Empty when there is none.
  final Future<String> Function(MapPoint point) addressOf;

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

  /// Ignores address lookups that finish after the map has moved again.
  int _lookup = 0;

  @override
  void initState() {
    super.initState();
    _findAddress();
  }

  Future<void> _goToMyPosition() async {
    final position = await widget.locate();
    if (!mounted) return;
    if (position == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Your location is unavailable. Move the map instead.'),
      ));
      return;
    }
    setState(() => _myPosition = position);
    await _map.moveTo(position, zoom: 16);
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
                  AppMap(
                    controller: _map,
                    initialCenter: _point,
                    initialZoom: 16,
                    myPosition: _myPosition,
                    onReady: widget.initial == null ? _goToMyPosition : null,
                    onMoveStart: _onMoveStart,
                    onMoveEnd: _onMoveEnd,
                  ),
                  _CenterPin(lifted: _moving),
                  Positioned(
                    top: 0,
                    left: 12,
                    child: SafeArea(
                      minimum: const EdgeInsets.only(top: 12),
                      child: MapButton(
                        icon: Icons.arrow_back,
                        tooltip: 'Back',
                        onPressed: () => Navigator.pop(context),
                      ),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    bottom: 44,
                    child: MapButton(
                      icon: Icons.my_location,
                      tooltip: 'Use my location',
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
                            '' => 'No address found. You can type it on the '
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
