import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/location/geo_location.dart';
import '../../../core/location/location_form_field.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/action_button.dart';
import '../../../core/widgets/form_fields.dart';
import '../../donors/data/donor_repository.dart';

class DonorProfileForm extends StatefulWidget {
  const DonorProfileForm({super.key});

  @override
  State<DonorProfileForm> createState() => _DonorProfileFormState();
}

class _DonorProfileFormState extends State<DonorProfileForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _address = TextEditingController();
  String? _gender;
  String? _bloodGroup;
  DateTime? _birthDate;
  GeoLocation? _location;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    await context.read<DonorRepository>().register(
          name: _name.text,
          phone: _phone.text,
          birthDate: _birthDate!,
          gender: _gender!,
          bloodGroup: _bloodGroup!,
          location: _location!,
          address: _address.text,
        );
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _name,
              validator: requiredText,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Name'),
            ),
            fieldGap,
            PhoneField(controller: _phone),
            fieldGap,
            DateField.birthDate(onChanged: (value) => _birthDate = value),
            fieldGap,
            ChoiceField.gender(onChanged: (value) => _gender = value),
            fieldGap,
            ChoiceField.bloodGroup(onChanged: (value) => _bloodGroup = value),
            fieldGap,
            LocationFormField(
              address: _address,
              onChanged: (value) => _location = value,
            ),
            fieldGap,
            Text(
              'Other users see your name, blood group and approximate '
              'distance. Your phone number is shared only when you accept a '
              'request or apply to a camp.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            fieldGap,
            ActionButton(label: 'Register as donor', onPressed: _submit),
          ],
        ),
      );
}
