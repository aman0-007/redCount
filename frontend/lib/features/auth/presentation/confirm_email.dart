import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/action_button.dart';
import '../../../core/widgets/messages.dart';
import '../data/auth_repository.dart';

/// Whether the user's email is confirmed. If not, asks them to do it now.
///
/// Call this before anything that shares contact details. The security rules
/// refuse it otherwise.
Future<bool> requireConfirmedEmail(BuildContext context) async {
  if (context.read<AuthRepository>().isEmailVerified) return true;
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (_) => const _ConfirmEmailDialog(),
  );
  return confirmed ?? false;
}

class _ConfirmEmailDialog extends StatefulWidget {
  const _ConfirmEmailDialog();

  @override
  State<_ConfirmEmailDialog> createState() => _ConfirmEmailDialogState();
}

class _ConfirmEmailDialogState extends State<_ConfirmEmailDialog> {
  late final _auth = context.read<AuthRepository>();
  String? _status;

  Future<void> _send() async {
    await _auth.sendVerificationEmail();
    if (!mounted) return;
    setState(() => _status = 'Sent. Look in your spam folder too.');
  }

  Future<void> _check() async {
    final confirmed = await _auth.checkEmailVerified();
    if (!mounted) return;
    if (!confirmed) {
      setState(() => _status = 'Not confirmed yet. Open the link first.');
      return;
    }
    showMessage(context, 'Email confirmed. Thank you!');
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Confirm your email'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'This protects patients and donors from fake accounts. We send a '
          'link to ${_auth.email}. Open it, then come back here.',
        ),
        if (_status != null) ...[
          const SizedBox(height: 12),
          Text(_status!, style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
        const SizedBox(height: 20),
        ActionButton(label: 'Send the link', onPressed: _send),
        const SizedBox(height: 8),
        ActionButton(
          label: 'I have opened it',
          outlined: true,
          onPressed: _check,
        ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context, false),
        child: const Text('Not now'),
      ),
    ],
  );
}
