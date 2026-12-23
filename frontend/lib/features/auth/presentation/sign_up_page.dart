import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/validators.dart';
import '../../../core/widgets/action_button.dart';
import '../../../core/widgets/form_fields.dart';
import '../data/auth_repository.dart';
import 'account_type.dart';
import 'auth_layout.dart';
import 'google_button.dart';
import 'login_page.dart';

/// Step one: the sign-in details. Step two is `CompleteProfilePage`, which the
/// auth gate shows to any account without a profile.
class SignUpPage extends StatefulWidget {
  const SignUpPage({super.key});

  @override
  State<SignUpPage> createState() => _SignUpPageState();
}

class _SignUpPageState extends State<SignUpPage> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _confirmPassword.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    if (!_form.currentState!.validate()) return;
    await context.read<AuthRepository>().signUp(_email.text, _password.text);
    if (mounted) closeAuthPages(context);
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: AuthLayout(
          title: 'Create an account',
          subtitle: 'Step 1 of 2',
          children: [
            const AccountTypeSelector(),
            const SizedBox(height: 24),
            TextFormField(
              controller: _email,
              keyboardType: TextInputType.emailAddress,
              validator: validateNewEmail,
              decoration: const InputDecoration(
                labelText: 'Email',
                prefixIcon: Icon(Icons.mail_outline),
              ),
            ),
            fieldGap,
            PasswordField(
              controller: _password,
              validator: validateNewPassword,
            ),
            fieldGap,
            PasswordField(
              controller: _confirmPassword,
              label: 'Confirm password',
              validator: (value) =>
                  value == _password.text ? null : 'Passwords do not match',
            ),
            const SizedBox(height: 24),
            ActionButton(label: 'Create account', onPressed: _signUp),
            fieldGap,
            const GoogleButton(),
            TextButton(
              onPressed: () => Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const LoginPage()),
              ),
              child: const Text('Already have an account? Sign in'),
            ),
          ],
        ),
      );
}
