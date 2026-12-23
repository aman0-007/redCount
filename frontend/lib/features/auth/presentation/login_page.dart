import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/validators.dart';
import '../../../core/widgets/action_button.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/messages.dart';
import '../data/auth_repository.dart';
import 'auth_layout.dart';
import 'google_button.dart';
import 'sign_up_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_form.currentState!.validate()) return;
    await context.read<AuthRepository>().signIn(_email.text, _password.text);
    if (mounted) closeAuthPages(context);
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: AuthLayout(
          title: 'Welcome back',
          subtitle: 'One login for donors, hospitals and admins',
          children: [
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              validator: validateEmail,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.mail_outline),
              ),
            ),
            fieldGap,
            PasswordField(controller: _password),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  builder: (_) => _ResetPasswordDialog(email: _email.text),
                ),
                child: const Text('Forgot password?'),
              ),
            ),
            ActionButton(label: 'Login', onPressed: _signIn),
            fieldGap,
            const GoogleButton(),
            TextButton(
              onPressed: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const SignUpPage()),
              ),
              child: const Text("Don't have an account? Sign up"),
            ),
          ],
        ),
      );
}

class _ResetPasswordDialog extends StatefulWidget {
  const _ResetPasswordDialog({required this.email});

  final String email;

  @override
  State<_ResetPasswordDialog> createState() => _ResetPasswordDialogState();
}

class _ResetPasswordDialogState extends State<_ResetPasswordDialog> {
  final _form = GlobalKey<FormState>();
  late final _email = TextEditingController(text: widget.email);

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (!_form.currentState!.validate()) return;
    await context.read<AuthRepository>().sendPasswordReset(_email.text);
    if (!mounted) return;
    showMessage(context, 'If this email is registered, a link is on its way.');
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        title: const Text('Reset password'),
        content: Form(
          key: _form,
          child: TextFormField(
            controller: _email,
            keyboardType: TextInputType.emailAddress,
            validator: validateEmail,
            decoration: const InputDecoration(labelText: 'Email'),
          ),
        ),
        actions: [ActionButton(label: 'Send reset link', onPressed: _send)],
      );
}
