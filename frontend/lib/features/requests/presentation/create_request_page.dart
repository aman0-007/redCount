import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'requests_page.dart';
import '../../../core/utils/validate_form.dart';
import '../../auth/presentation/confirm_email.dart';
import '../../../core/location/geo_location.dart';
import '../../../core/location/location_form_field.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/action_button.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/messages.dart';
import '../data/request_repository.dart';

/// A new key after each submission gives an empty form.
class CreateRequestPage extends StatefulWidget {
  const CreateRequestPage({super.key});

  @override
  State<CreateRequestPage> createState() => _CreateRequestPageState();
}

class _CreateRequestPageState extends State<CreateRequestPage> {
  Key _formKey = UniqueKey();

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Post a request')),
    body: _RequestForm(
      key: _formKey,
      onCreated: () {
        showMessage(
          context,
          'Request posted',
          action: SnackBarAction(
            label: 'View',
            textColor: Colors.white,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => const RequestsPage(showMine: true),
              ),
            ),
          ),
        );
        setState(() => _formKey = UniqueKey());
      },
    ),
  );
}

class _RequestForm extends StatefulWidget {
  const _RequestForm({super.key, required this.onCreated});

  final VoidCallback onCreated;

  @override
  State<_RequestForm> createState() => _RequestFormState();
}

class _RequestFormState extends State<_RequestForm> {
  static const _maxUnits = 7;

  final _form = GlobalKey<FormState>();
  final _patientName = TextEditingController();
  final _mobile = TextEditingController();
  final _address = TextEditingController();
  String? _gender;
  String? _bloodGroup;
  DateTime? _requiredBy;
  GeoLocation? _location;
  int _units = 1;

  @override
  void dispose() {
    _patientName.dispose();
    _mobile.dispose();
    _address.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!validateForm(_form)) return;
    final repository = context.read<RequestRepository>();
    if (!await requireConfirmedEmail(context)) return;
    await repository.create(
      patientName: _patientName.text,
      mobile: _mobile.text,
      gender: _gender!,
      bloodGroup: _bloodGroup!,
      units: _units,
      location: _location!,
      address: _address.text,
      requiredBy: _requiredBy!,
    );
    if (mounted) widget.onCreated();
  }

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    return Form(
      key: _form,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextFormField(
              controller: _patientName,
              validator: requiredText,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Patient name'),
            ),
            fieldGap,
            ChoiceField.gender(onChanged: (value) => _gender = value),
            fieldGap,
            ChoiceField.bloodGroup(onChanged: (value) => _bloodGroup = value),
            fieldGap,
            Text('Units needed: $_units'),
            Slider(
              value: _units.toDouble(),
              min: 1,
              max: _maxUnits.toDouble(),
              divisions: _maxUnits - 1,
              label: '$_units',
              onChanged: (value) => setState(() => _units = value.round()),
            ),
            DateField(
              label: 'Needed by',
              firstDate: today,
              lastDate: today.add(const Duration(days: 90)),
              onChanged: (value) => _requiredBy = value,
            ),
            fieldGap,
            PhoneField(controller: _mobile, label: 'Contact number'),
            fieldGap,
            LocationFormField(
              address: _address,
              onChanged: (value) => _location = value,
            ),
            const SizedBox(height: 24),
            Text(
              'Other users see the blood group, units, date and approximate '
              'place. Only donors who accept see the patient\'s details.',
              style: Theme.of(context).textTheme.bodySmall,
            ),
            fieldGap,
            ActionButton(label: 'Submit', onPressed: _submit),
          ],
        ),
      ),
    );
  }
}
