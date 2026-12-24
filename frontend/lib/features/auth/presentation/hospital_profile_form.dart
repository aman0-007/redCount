import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/validate_form.dart';
import 'confirm_email.dart';
import '../../legal/consent_field.dart';
import '../../../core/location/geo_location.dart';
import '../../../core/location/location_form_field.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/action_button.dart';
import '../../../core/widgets/form_fields.dart';
import '../../hospitals/data/hospital_repository.dart';

class HospitalProfileForm extends StatefulWidget {
  const HospitalProfileForm({super.key});

  @override
  State<HospitalProfileForm> createState() => _HospitalProfileFormState();
}

class _HospitalProfileFormState extends State<HospitalProfileForm> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _address = TextEditingController();
  GeoLocation? _location;

  @override
  void dispose() {
    _name.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!validateForm(_form)) return;
    final repository = context.read<HospitalRepository>();
    if (!await requireConfirmedEmail(context)) return;
    await repository.register(
      name: _name.text,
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
          decoration: const InputDecoration(
            labelText: 'Hospital or blood bank name',
          ),
        ),
        fieldGap,
        LocationFormField(
          address: _address,
          onChanged: (value) => _location = value,
        ),
        fieldGap,
        Text(
          'We check every hospital before it can run donation camps.',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        fieldGap,
        const ConsentField(),
        fieldGap,
        ActionButton(label: 'Request approval', onPressed: _submit),
      ],
    ),
  );
}
