import 'package:flutter/material.dart';

import '../utils/validators.dart';
import 'geo_location.dart';
import 'location_picker_page.dart';

/// Map button plus an editable address. Both are required.
class LocationFormField extends StatelessWidget {
  const LocationFormField({
    super.key,
    required this.address,
    required this.onChanged,
  });

  final TextEditingController address;
  final ValueChanged<GeoLocation> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FormField<GeoLocation>(
          validator: (value) => value == null ? 'Select a location' : null,
          builder: (field) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              OutlinedButton.icon(
                icon: Icon(
                  field.value == null ? Icons.location_on : Icons.check_circle,
                ),
                label: Text(
                  field.value == null ? 'Select location' : 'Change location',
                ),
                onPressed: () async {
                  final picked = await Navigator.push<PickedLocation>(
                    context,
                    MaterialPageRoute(
                      builder: (_) => LocationPickerPage(initial: field.value),
                    ),
                  );
                  if (picked == null) return;
                  field.didChange(picked.location);
                  onChanged(picked.location);
                  if (picked.address.isNotEmpty) address.text = picked.address;
                },
              ),
              if (field.hasError)
                Padding(
                  padding: const EdgeInsets.only(top: 4, left: 12),
                  child: Text(
                    field.errorText!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                      fontSize: 12,
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: address,
          decoration: const InputDecoration(labelText: 'Address'),
          maxLines: null,
          validator: requiredText,
        ),
      ],
    );
  }
}
