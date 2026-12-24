import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/location/pick_location.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/utils/validate_form.dart';
import '../../../core/widgets/action_button.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/header_panel.dart';
import '../../../core/widgets/messages.dart';
import '../../account/presentation/account_page.dart';
import '../../donors/data/donor.dart';
import '../../donors/data/donor_repository.dart';
import '../../session/session.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, required this.donor});

  final Donor donor;

  Future<void> _changeLocation(BuildContext context) async {
    final repository = context.read<DonorRepository>();
    final session = context.read<Session>();
    final picked = await pickLocation(context, initial: donor.location);
    if (picked == null) return;
    await repository.updateLocation(
      donor,
      picked.location,
      picked.address.isEmpty ? 'Location set on map' : picked.address,
    );
    session.onLocationChanged(picked.location);
    if (context.mounted) showMessage(context, 'Location updated');
  }

  Future<void> _changePhone(BuildContext context) async {
    final changed = await showDialog<bool>(
      context: context,
      builder: (_) => _PhoneDialog(donor.phone),
    );
    if ((changed ?? false) && context.mounted) {
      showMessage(context, 'Phone number updated');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Profile'),
      actions: const [AccountButton()],
    ),
    body: ListView(
      children: [
        HeaderPanel(
          title: donor.name,
          subtitle: donor.email,
          trailing: HeaderCircle(
            child: Text(donor.name.characters.first.toUpperCase()),
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      const _LivesSaved(),
                      _Stat(
                        image: 'assets/images/blood_group.png',
                        value: donor.bloodGroup,
                        label: 'Blood group',
                      ),
                    ],
                  ),
                ),
              ),
              Card(
                child: Column(
                  children: [
                    for (final (icon, label, value) in [
                      (Icons.phone, 'Phone', donor.phone),
                      (Icons.person, 'Gender', donor.gender),
                      (
                        Icons.cake,
                        'Date of birth',
                        formatIsoDate(donor.birthDate),
                      ),
                      (
                        Icons.place,
                        'Address',
                        donor.address.isEmpty ? 'Not added yet' : donor.address,
                      ),
                    ])
                      ListTile(
                        leading: Icon(icon, color: AppColors.primary),
                        title: Text(
                          label,
                          style: const TextStyle(
                            color: AppColors.muted,
                            fontSize: 13,
                          ),
                        ),
                        subtitle: Text(
                          value,
                          style: const TextStyle(
                            color: Colors.black87,
                            fontSize: 16,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              ActionButton(
                label: donor.location == null
                    ? 'Add location'
                    : 'Change location',
                outlined: true,
                onPressed: () => _changeLocation(context),
              ),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: () => _changePhone(context),
                child: const Text('Change phone number'),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _PhoneDialog extends StatefulWidget {
  const _PhoneDialog(this.current);

  final String current;

  @override
  State<_PhoneDialog> createState() => _PhoneDialogState();
}

class _PhoneDialogState extends State<_PhoneDialog> {
  final _form = GlobalKey<FormState>();
  late final _phone = TextEditingController(text: widget.current);

  @override
  void dispose() {
    _phone.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!validateForm(_form)) return;
    await context.read<DonorRepository>().updatePhone(_phone.text);
    if (mounted) Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Change phone number'),
    content: Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PhoneField(controller: _phone),
          const SizedBox(height: 12),
          const Text(
            'Requests you accepted and camps you applied to keep the old '
            'number.',
          ),
          const SizedBox(height: 16),
          ActionButton(label: 'Save', onPressed: _save),
        ],
      ),
    ),
  );
}

class _LivesSaved extends StatelessWidget {
  const _LivesSaved();

  @override
  Widget build(BuildContext context) {
    final session = context.read<Session>();
    return ListenableBuilder(
      listenable: Listenable.merge([session.applications, session.responses]),
      builder: (_, _) => _Stat(
        image: 'assets/images/life_saved.png',
        value: '${session.donations?.count ?? '–'}',
        label: 'Lives saved',
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.image, required this.value, required this.label});

  final String image;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Image.asset(image, height: 56),
      const SizedBox(height: 8),
      Text(
        value,
        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      ),
      Text(label),
    ],
  );
}
