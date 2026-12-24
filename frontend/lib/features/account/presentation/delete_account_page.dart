import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/validate_form.dart';
import '../../../core/widgets/action_button.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/messages.dart';
import '../../auth/data/auth_repository.dart';
import '../data/account_repository.dart';

class DeleteAccountPage extends StatefulWidget {
  const DeleteAccountPage({super.key});

  @override
  State<DeleteAccountPage> createState() => _DeleteAccountPageState();
}

class _DeleteAccountPageState extends State<DeleteAccountPage> {
  final _form = GlobalKey<FormState>();
  final _password = TextEditingController();
  late final _hasPassword = context.read<AuthRepository>().hasPassword;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    if (!validateForm(_form)) return;
    final repository = context.read<AccountRepository>();
    final navigator = Navigator.of(context);
    final confirmed = await confirm(
      context,
      title: 'Delete your account?',
      message: 'This cannot be undone.',
      action: 'Delete',
    );
    if (!confirmed) return;
    final deleted = await repository.deleteAccount(
      password: _hasPassword ? _password.text : null,
    );
    if (!deleted || !mounted) return;
    showMessage(context, 'Your account is deleted');
    navigator.popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Delete account')),
    body: Form(
      key: _form,
      child: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          const Text(
            'This removes, at once and for good:',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 12),
          for (final item in const [
            'your profile and your sign-in',
            'your blood requests and the patients\' details',
            'your camp applications and donation history',
            'for hospitals: your camps and walk-in donors',
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text('•  $item'),
            ),
          const SizedBox(height: 8),
          const Text(
            'Donations that other people made stay in their own history.',
          ),
          const SizedBox(height: 24),
          if (_hasPassword)
            PasswordField(controller: _password)
          else
            const Text('Google will ask you to sign in once more.'),
          const SizedBox(height: 24),
          ActionButton(label: 'Delete my account', onPressed: _delete),
        ],
      ),
    ),
  );
}
