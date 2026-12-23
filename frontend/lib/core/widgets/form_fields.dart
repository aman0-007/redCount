import 'package:flutter/material.dart';

import '../utils/blood_groups.dart';
import '../utils/dates.dart';
import '../utils/validators.dart';

/// Vertical gap between form fields.
const fieldGap = SizedBox(height: 16);

class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    this.label = 'Password',
    this.validator = requiredText,
  });

  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String> validator;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: widget.controller,
        obscureText: _hidden,
        validator: widget.validator,
        decoration: InputDecoration(
          labelText: widget.label,
          errorMaxLines: 3,
          prefixIcon: const Icon(Icons.lock_outline),
          suffixIcon: IconButton(
            tooltip: _hidden ? 'Show password' : 'Hide password',
            icon: Icon(_hidden ? Icons.visibility : Icons.visibility_off),
            onPressed: () => setState(() => _hidden = !_hidden),
          ),
        ),
      );
}

class PhoneField extends StatelessWidget {
  const PhoneField({
    super.key,
    required this.controller,
    this.label = 'Phone number',
  });

  final TextEditingController controller;
  final String label;

  @override
  Widget build(BuildContext context) => TextFormField(
        controller: controller,
        keyboardType: TextInputType.phone,
        validator: validatePhone,
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: const Icon(Icons.phone_outlined),
        ),
      );
}

class ChoiceField extends StatelessWidget {
  const ChoiceField({
    super.key,
    required this.label,
    required this.options,
    required this.onChanged,
  });

  const ChoiceField.gender({super.key, required this.onChanged})
      : label = 'Gender',
        options = genders;

  const ChoiceField.bloodGroup({super.key, required this.onChanged})
      : label = 'Blood group',
        options = bloodGroups;

  final String label;
  final List<String> options;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) => DropdownButtonFormField<String>(
        decoration: InputDecoration(labelText: label),
        items: [
          for (final option in options)
            DropdownMenuItem(value: option, child: Text(option)),
        ],
        validator: requiredText,
        onChanged: onChanged,
      );
}

class DateField extends StatelessWidget {
  const DateField({
    super.key,
    required this.label,
    required this.firstDate,
    required this.lastDate,
    required this.onChanged,
    this.initialPickerDate,
  });

  /// A birth date. The picker opens on an adult's year of birth.
  DateField.birthDate({super.key, required this.onChanged})
      : label = 'Date of birth',
        firstDate = DateTime(1900),
        lastDate = DateTime.now(),
        initialPickerDate = DateTime(DateTime.now().year - 20);

  final String label;
  final DateTime firstDate;
  final DateTime lastDate;
  final DateTime? initialPickerDate;
  final ValueChanged<DateTime> onChanged;

  @override
  Widget build(BuildContext context) => FormField<DateTime>(
        validator: (value) => value == null ? 'Required' : null,
        builder: (field) => InkWell(
          onTap: () async {
            final picked = await showDatePicker(
              context: context,
              initialDate: field.value ?? initialPickerDate ?? firstDate,
              firstDate: firstDate,
              lastDate: lastDate,
            );
            if (picked == null) return;
            field.didChange(picked);
            onChanged(picked);
          },
          child: InputDecorator(
            isEmpty: field.value == null,
            decoration: InputDecoration(
              labelText: label,
              errorText: field.errorText,
              suffixIcon: const Icon(Icons.calendar_today),
            ),
            child: field.value == null ? null : Text(formatDate(field.value!)),
          ),
        ),
      );
}
