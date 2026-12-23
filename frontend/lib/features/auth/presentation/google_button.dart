import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/action_button.dart';
import '../data/auth_repository.dart';

class GoogleButton extends StatelessWidget {
  const GoogleButton({super.key});

  @override
  Widget build(BuildContext context) => ActionButton(
        label: 'Continue with Google',
        outlined: true,
        onPressed: () async {
          final signedIn =
              await context.read<AuthRepository>().signInWithGoogle();
          if (signedIn && context.mounted) closeAuthPages(context);
        },
      );
}

/// Uncovers the auth gate, which already shows the right page.
void closeAuthPages(BuildContext context) =>
    Navigator.popUntil(context, (route) => route.isFirst);
