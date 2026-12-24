import 'package:material_ui/material_ui.dart';

/// Round white button that floats on the map.
class MapButton extends StatelessWidget {
  const MapButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.isBusy = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onPressed;

  /// Shows progress and ignores taps.
  final bool isBusy;

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    elevation: 3,
    shape: const CircleBorder(),
    child: IconButton(
      tooltip: tooltip,
      icon: isBusy
          ? const SizedBox.square(
              dimension: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          : Icon(icon),
      color: const Color(0xFF3C4043),
      onPressed: isBusy ? null : onPressed,
    ),
  );
}

/// Search field that floats on the map.
class MapSearch extends StatefulWidget {
  const MapSearch({super.key, required this.onSearch});

  final Future<void> Function(String text) onSearch;

  @override
  State<MapSearch> createState() => _MapSearchState();
}

class _MapSearchState extends State<MapSearch> {
  bool _busy = false;

  Future<void> _search(String text) async {
    if (_busy) return;
    setState(() => _busy = true);
    await widget.onSearch(text);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    elevation: 3,
    borderRadius: BorderRadius.circular(24),
    child: TextField(
      textInputAction: TextInputAction.search,
      onSubmitted: _search,
      decoration: InputDecoration(
        hintText: 'Search area or address',
        filled: false,
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        contentPadding: const EdgeInsets.symmetric(vertical: 12),
        prefixIcon: _busy
            ? const Padding(
                padding: EdgeInsets.all(14),
                child: SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              )
            : const Icon(Icons.search),
      ),
    ),
  );
}
