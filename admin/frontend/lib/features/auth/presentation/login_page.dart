import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../../../core/widgets/action_button.dart';
import '../../../core/widgets/messages.dart';
import '../data/auth_repository.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (_email.text.trim().isEmpty || _password.text.isEmpty) {
      showMessage(context, 'Enter your email and password.', isError: true);
      return;
    }
    await context.read<AuthRepository>().signIn(_email.text, _password.text);
  }

  Future<void> _resetPassword() async {
    if (_email.text.trim().isEmpty) {
      showMessage(context, 'Enter your email first.', isError: true);
      return;
    }
    await context.read<AuthRepository>().sendPasswordReset(_email.text);
    if (!mounted) return;
    showMessage(context, 'If this email is registered, a link is on its way.');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Red Count Admin',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.dark,
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 32),
                  TextField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: _password,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Password'),
                  ),
                  const SizedBox(height: 24),
                  ActionButton(label: 'Login', onPressed: _signIn),
                  const SizedBox(height: 12),
                  ActionButton(
                    label: 'Forgot password?',
                    outlined: true,
                    onPressed: _resetPassword,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
