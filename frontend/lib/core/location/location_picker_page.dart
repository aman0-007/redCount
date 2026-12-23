import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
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

  GoogleMapController? _map;
  late GeoLocation _selected = widget.initial ?? _fallback;
  String _address = '';
  bool _loading = true;

  /// Ignores address lookups that finish after the map has moved again.
  int _lookup = 0;

  @override
  void dispose() {
    _map?.dispose();
    super.dispose();
  }

  Future<void> _goToCurrentLocation() async {
    final current = await context.read<LocationService>().current();
    if (!mounted) return;
    if (current == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Your location is unavailable. Move the map instead.'),
      ));
      return;
    }
    await _map?.animateCamera(
      CameraUpdate.newLatLng(LatLng(current.latitude, current.longitude)),
    );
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
          GoogleMap(
            initialCameraPosition: CameraPosition(
              target: LatLng(_selected.latitude, _selected.longitude),
              zoom: 15,
            ),
            onMapCreated: (controller) {
              _map = controller;
              if (widget.initial == null) _goToCurrentLocation();
            },
            onCameraMove: (position) => _selected = GeoLocation(
              position.target.latitude,
              position.target.longitude,
            ),
            onCameraIdle: _updateAddress,
            myLocationButtonEnabled: false,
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
