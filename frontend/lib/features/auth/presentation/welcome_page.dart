import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import 'account_type.dart';
import 'brand_header.dart';
import 'login_page.dart';
import 'sign_up_page.dart';

class WelcomePage extends StatelessWidget {
  const WelcomePage({super.key});

  @override
  Widget build(BuildContext context) {
    void open(Widget page) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    void register(AccountType type) {
      context.read<AccountTypeChoice>().value = type;
      open(const SignUpPage());
    }

    return Scaffold(
      backgroundColor: AppColors.primary,
      body: CustomScrollView(
        slivers: [
          SliverFillRemaining(
            hasScrollBody: false,
            child: Column(
              children: [
                const Expanded(
                  child: SafeArea(
                    bottom: false,
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: BrandHeader(),
                      ),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                  decoration: const BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(28),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        FilledButton(
                          onPressed: () => open(const LoginPage()),
                          child: const Text('Login'),
                        ),
                        const SizedBox(height: 24),
                        const Text(
                          'New here? Create an account',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final (type, title) in const [
                          (AccountType.donor, 'Register as a donor'),
                          (AccountType.hospital, 'Register a hospital'),
                        ])
                          Card(
                            clipBehavior: Clip.antiAlias,
                            child: ListTile(
                              leading: CircleAvatar(
                                backgroundColor: AppColors.tint,
                                foregroundColor: AppColors.primary,
                                child: Icon(type.icon),
                              ),
                              title: Text(
                                title,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(type.hint),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => register(type),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
