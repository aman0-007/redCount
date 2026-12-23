import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/validators.dart';
import '../../../core/widgets/action_button.dart';
import '../../../core/widgets/form_fields.dart';
import '../data/auth_repository.dart';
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
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: Form(
          key: _form,
          child: ListView(
            padding: const EdgeInsets.all(32),
            children: [
              const Text(
                'Hello, Join Us!',
                style: TextStyle(
                  color: AppColors.dark,
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text('For donors, hospitals and blood banks.'),
              const SizedBox(height: 32),
              TextFormField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                validator: validateNewEmail,
                decoration: const InputDecoration(labelText: 'Email'),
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
        ),
      );
}
