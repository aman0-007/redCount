import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/action_button.dart';
import '../../auth/data/auth_repository.dart';
import '../../legal/legal_page.dart';
import 'delete_account_page.dart';

/// What every kind of account has in common.
class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  Future<void> _signOut(BuildContext context) async {
    final navigator = Navigator.of(context);
    await context.read<AuthRepository>().signOut();
    navigator.popUntil((route) => route.isFirst);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Account')),
    body: ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.mail, color: AppColors.primary),
                title: const Text('Signed in as'),
                subtitle: Text(context.read<AuthRepository>().email),
              ),
              for (final (icon, text) in const [
                (Icons.privacy_tip, LegalText.privacy),
                (Icons.description, LegalText.terms),
              ])
                ListTile(
                  leading: Icon(icon, color: AppColors.primary),
                  title: Text(text.title),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => text.open(context),
                ),
              ListTile(
                leading: const Icon(
                  Icons.delete_forever,
                  color: AppColors.primary,
                ),
                title: const Text('Delete account'),
                subtitle: const Text('Removes your account and your data'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const DeleteAccountPage()),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ActionButton(
          label: 'Sign out',
          outlined: true,
          onPressed: () => _signOut(context),
        ),
      ],
    ),
  );
}

/// App bar button that opens the [AccountPage].
class AccountButton extends StatelessWidget {
  const AccountButton({super.key});

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Account',
    icon: const Icon(Icons.manage_accounts),
    onPressed: () => Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const AccountPage()),
    ),
  );
}
