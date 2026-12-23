import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/location/geo_location.dart';
import '../../../core/location/location_form_field.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/action_button.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/messages.dart';
import '../../hospitals/data/hospital.dart';
import '../data/camp_repository.dart';

class CreateCampPage extends StatefulWidget {
  const CreateCampPage({super.key, required this.hospital});

  final Hospital hospital;

  @override
  State<CreateCampPage> createState() => _CreateCampPageState();
}

class _CreateCampPageState extends State<CreateCampPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  late final _email = TextEditingController(text: widget.hospital.email);
  final _contact = TextEditingController();
  final _address = TextEditingController();
  final _landmark = TextEditingController();
  GeoLocation? _location;
  DateTime? _date;
  TimeOfDay? _time;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _contact.dispose();
    _address.dispose();
    _landmark.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final date = _date!;
    final time = _time!;
    await context.read<CampRepository>().create(
          widget.hospital,
          name: _name.text,
          email: _email.text.trim(),
          contact: _contact.text,
          location: _location!,
          address: _address.text,
          landmark: _landmark.text,
          startsAt: DateTime(
            date.year,
            date.month,
            date.day,
            time.hour,
            time.minute,
          ),
        );
    if (!mounted) return;
    showMessage(context, 'Camp created');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    return Scaffold(
      appBar: AppBar(title: const Text('New camp')),
      body: Form(
        key: _form,
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextFormField(
                controller: _name,
                validator: requiredText,
                decoration: const InputDecoration(labelText: 'Camp name'),
              ),
              fieldGap,
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                validator: validateEmail,
                decoration: const InputDecoration(labelText: 'Contact email'),
              ),
              fieldGap,
              PhoneField(controller: _contact, label: 'Contact number'),
              fieldGap,
              LocationFormField(
                address: _address,
                onChanged: (value) => _location = value,
              ),
              fieldGap,
              TextFormField(
                controller: _landmark,
                decoration:
                    const InputDecoration(labelText: 'Landmark (optional)'),
              ),
              fieldGap,
              DateField(
                label: 'Date',
                firstDate: today,
                lastDate: today.add(const Duration(days: 365)),
                onChanged: (value) => _date = value,
              ),
              fieldGap,
              _TimeField(onChanged: (value) => _time = value),
              const SizedBox(height: 24),
              ActionButton(label: 'Create camp', onPressed: _submit),
            ],
          ),
        ),
      ),
    );
  }
}

class _TimeField extends StatelessWidget {
  const _TimeField({required this.onChanged});

  final ValueChanged<TimeOfDay> onChanged;

  @override
  Widget build(BuildContext context) => FormField<TimeOfDay>(
        validator: (value) => value == null ? 'Required' : null,
        builder: (field) => InkWell(
          onTap: () async {
            final picked = await showTimePicker(
              context: context,
              initialTime: field.value ?? const TimeOfDay(hour: 9, minute: 0),
            );
            if (picked == null) return;
            field.didChange(picked);
            onChanged(picked);
          },
          child: InputDecorator(
            isEmpty: field.value == null,
            decoration: InputDecoration(
              labelText: 'Start time',
              errorText: field.errorText,
              suffixIcon: const Icon(Icons.schedule),
            ),
            child:
                field.value == null ? null : Text(field.value!.format(context)),
          ),
        ),
      );
}
