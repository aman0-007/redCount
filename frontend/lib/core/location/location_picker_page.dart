import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:provider/provider.dart';

import 'geo_location.dart';
import 'location_service.dart';

class PickedLocation {
  const PickedLocation(this.location, this.address);

  final GeoLocation location;
  final String address;
}

/// The user moves the map under a fixed pin; the pin marks the location.
class LocationPickerPage extends StatefulWidget {
  const LocationPickerPage({super.key, this.initial});

  final GeoLocation? initial;

  @override
  State<LocationPickerPage> createState() => _LocationPickerPageState();
}

class _LocationPickerPageState extends State<LocationPickerPage> {
  /// Mumbai: only used until the device's own position is known.
  static const _fallback = GeoLocation(19.0760, 72.8777);
  static const _zoom = 15.0;

  final _map = MapController();
  late GeoLocation _selected = widget.initial ?? _fallback;
  String _address = '';
  bool _loading = true;

  /// Waits until the map has stopped moving before looking up the address.
  Timer? _settled;

  /// Ignores address lookups that finish after the map has moved again.
  int _lookup = 0;

  @override
  void dispose() {
    _settled?.cancel();
    _map.dispose();
    super.dispose();
  }

  Future<void> _goToCurrentLocation() async {
    final current = await context.read<LocationService>().current();
    if (!mounted) return;
    if (current == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Your location is unavailable. Move the map instead.'),
      ));
      await _updateAddress();
      return;
    }
    _selected = current;
    _map.move(LatLng(current.latitude, current.longitude), _zoom);
    await _updateAddress();
  }

  void _onMoved(MapCamera camera, bool byUser) {
    if (!byUser) return;
    _selected = GeoLocation(camera.center.latitude, camera.center.longitude);
    _settled?.cancel();
    _settled = Timer(const Duration(milliseconds: 600), _updateAddress);
    if (!_loading) setState(() => _loading = true);
  }

  Future<void> _updateAddress() async {
    final lookup = ++_lookup;
    setState(() => _loading = true);
    final address = await context.read<LocationService>().addressOf(_selected);
    if (!mounted || lookup != _lookup) return;
    setState(() {
      _address = address;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Select location'),
        actions: [
          IconButton(
            tooltip: 'Use my location',
            icon: const Icon(Icons.my_location),
            onPressed: _goToCurrentLocation,
          ),
        ],
      ),
      body: Stack(
        alignment: Alignment.center,
        children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: LatLng(_selected.latitude, _selected.longitude),
              initialZoom: _zoom,
              maxZoom: 19,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
              onMapReady: widget.initial == null
                  ? _goToCurrentLocation
                  : _updateAddress,
              onPositionChanged: _onMoved,
            ),
            children: [
              // Free, without an API key. Their usage policy asks for the app
              // id and the credit below, and does not allow heavy use.
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.blood_donor',
              ),
              const SimpleAttributionWidget(
                source: Text('OpenStreetMap contributors'),
              ),
            ],
          ),
          const IgnorePointer(
            child: Padding(
              // Lifts the icon so that its tip, not its middle, is centred.
              padding: EdgeInsets.only(bottom: 44),
              child: Icon(Icons.location_pin, size: 44, color: Colors.red),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _loading
                    ? 'Finding address…'
                    : _address.isEmpty
                        ? 'No address found. You can type it on the next page.'
                        : _address,
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _loading
                    ? null
                    : () => Navigator.pop(
                          context,
                          PickedLocation(_selected, _address),
                        ),
                child: const Text('Use this location'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
