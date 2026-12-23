import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/action_button.dart';
import '../../../core/widgets/messages.dart';
import '../../auth/data/auth_repository.dart';

class AdminAccessPage extends StatelessWidget {
  const AdminAccessPage({
    super.key,
    required this.message,
    required this.canVerify,
    required this.onRetry,
  });

  final String message;
  final bool canVerify;
  final VoidCallback onRetry;

  Future<void> _sendEmail(BuildContext context) async {
    await context.read<AuthRepository>().sendVerificationEmail();
    if (context.mounted) showMessage(context, 'Email sent');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.lock, size: 56, color: AppColors.primary),
                  const SizedBox(height: 16),
                  Text(message, textAlign: TextAlign.center),
                  const SizedBox(height: 32),
                  if (canVerify) ...[
                    ActionButton(
                      label: 'Send the email',
                      onPressed: () => _sendEmail(context),
                    ),
                    const SizedBox(height: 12),
                  ],
                  OutlinedButton(
                    onPressed: onRetry,
                    child: const Text('Check again'),
                  ),
                  const SizedBox(height: 12),
                  ActionButton(
                    label: 'Sign out',
                    outlined: true,
                    onPressed: context.read<AuthRepository>().signOut,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}
