import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/action_button.dart';
import '../../../core/widgets/header_panel.dart';
import '../../account/presentation/account_page.dart';
import '../../auth/data/auth_repository.dart';
import '../data/hospital.dart';

/// Shown until an admin approves the hospital.
class ApprovalPage extends StatelessWidget {
  const ApprovalPage({super.key, required this.hospital});

  final Hospital hospital;

  @override
  Widget build(BuildContext context) {
    final rejected = hospital.status == HospitalStatus.rejected;
    return Scaffold(
      appBar: AppBar(actions: const [AccountButton()]),
      body: ListView(
        children: [
          HeaderPanel(
            title: rejected ? 'Not approved' : 'Waiting for approval',
            subtitle: hospital.name,
            trailing: HeaderCircle(
              child: Icon(rejected ? Icons.block : Icons.hourglass_top),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Column(
                      children: [
                        const _Step(
                          icon: Icons.check_circle,
                          color: AppColors.success,
                          title: 'Registered',
                          text: 'We have your details.',
                        ),
                        if (rejected)
                          const _Step(
                            icon: Icons.cancel,
                            color: AppColors.primary,
                            title: 'Not approved',
                            text: 'An admin did not approve this hospital.',
                          )
                        else
                          const _Step(
                            icon: Icons.pending,
                            color: AppColors.warning,
                            title: 'Being checked',
                            text:
                                'An admin checks that your hospital is real. '
                                'This page updates by itself.',
                          ),
                        const _Step(
                          icon: Icons.radio_button_unchecked,
                          color: AppColors.muted,
                          title: 'Run donation camps',
                          text: 'Available once you are approved.',
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ActionButton(
                  label: 'Sign out',
                  outlined: true,
                  onPressed: context.read<AuthRepository>().signOut,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step({
    required this.icon,
    required this.color,
    required this.title,
    required this.text,
  });

  final IconData icon;
  final Color color;
  final String title;
  final String text;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon, color: color, size: 30),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
    subtitle: Text(text),
  );
}
