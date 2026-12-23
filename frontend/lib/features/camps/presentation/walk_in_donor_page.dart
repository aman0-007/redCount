import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/validators.dart';
import '../../../core/widgets/action_button.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/messages.dart';
import '../data/camp.dart';
import '../data/camp_repository.dart';

/// Adds a donor who came to the camp without an account in the app.
class WalkInDonorPage extends StatefulWidget {
  const WalkInDonorPage({super.key, required this.camp});

  final Camp camp;

  @override
  State<WalkInDonorPage> createState() => _WalkInDonorPageState();
}

class _WalkInDonorPageState extends State<WalkInDonorPage> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  DateTime? _birthDate;
  String? _gender;
  String? _bloodGroup;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    await context.read<CampRepository>().addWalkInDonor(
          widget.camp,
          name: _name.text,
          phone: _phone.text,
          birthDate: _birthDate!,
          gender: _gender!,
          bloodGroup: _bloodGroup!,
        );
    if (!mounted) return;
    showMessage(context, 'Donor added');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Walk-in donor')),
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
                ChoiceField.bloodGroup(
                  onChanged: (value) => _bloodGroup = value,
                ),
                const SizedBox(height: 24),
                ActionButton(label: 'Add donor', onPressed: _submit),
              ],
            ),
          ),
        ),
      );
}
