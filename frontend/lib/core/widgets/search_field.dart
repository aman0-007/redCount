import 'package:flutter/material.dart';

/// Calls [onChanged] with lower-case text, ready for a `contains` check.
class SearchField extends StatelessWidget {
  const SearchField({super.key, required this.hint, required this.onChanged});

  final String hint;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: TextField(
          onChanged: (value) => onChanged(value.trim().toLowerCase()),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: const Icon(Icons.search),
          ),
        ),
      );
}
