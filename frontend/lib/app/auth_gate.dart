import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/widgets/action_button.dart';
import '../features/admin/data/admin_repository.dart';
import '../features/admin/presentation/admin_gate.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/presentation/complete_profile_page.dart';
import '../features/auth/presentation/welcome_page.dart';
import '../features/donors/data/donor.dart';
import '../features/donors/data/donor_repository.dart';
import '../features/home/presentation/donor_shell.dart';
import '../features/hospitals/data/hospital.dart';
import '../features/hospitals/data/hospital_repository.dart';
import '../features/hospitals/presentation/approval_page.dart';
import '../features/hospitals/presentation/hospital_home_page.dart';
import 'splash_page.dart';

/// The one place that decides which part of the app a user sees. Signing in,
/// signing out, registering and being approved all update it automatically.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<String?>(
        stream: context.read<AuthRepository>().userIds,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SplashPage();
          }
          final uid = snapshot.data;
          return uid == null
              ? const WelcomePage()
              : _AccountGate(key: ValueKey(uid), uid: uid);
        },
      );
}

class _AccountGate extends StatefulWidget {
  const _AccountGate({super.key, required this.uid});

  final String uid;

  @override
  State<_AccountGate> createState() => _AccountGateState();
}

class _AccountGateState extends State<_AccountGate> {
  late final Stream<bool> _isAdmin =
      context.read<AdminRepository>().watchIsAdmin(widget.uid);
  late final Stream<Donor?> _donor =
      context.read<DonorRepository>().watch(widget.uid);
  late final Stream<Hospital?> _hospital =
      context.read<HospitalRepository>().watch(widget.uid);

  @override
  Widget build(BuildContext context) => StreamBuilder<bool>(
        stream: _isAdmin,
        builder: (context, isAdmin) => StreamBuilder<Donor?>(
          stream: _donor,
          builder: (context, donor) => StreamBuilder<Hospital?>(
            stream: _hospital,
            builder: (context, hospital) => _page(isAdmin, donor, hospital),
          ),
        ),
      );

  static Widget _page(
    AsyncSnapshot<bool> isAdmin,
    AsyncSnapshot<Donor?> donor,
    AsyncSnapshot<Hospital?> hospital,
  ) {
    final all = [isAdmin, donor, hospital];
    if (all.any((item) => item.hasError)) return const _LoadFailedPage();
    if (isAdmin.data ?? false) return const AdminGate();
    if (all.any((item) => item.connectionState == ConnectionState.waiting)) {
      return const SplashPage();
    }
    if (donor.data != null) return DonorShell(donor: donor.data!);
    if (hospital.data != null) {
      return hospital.data!.status == HospitalStatus.approved
          ? HospitalHomePage(hospital: hospital.data!)
          : ApprovalPage(hospital: hospital.data!);
    }
    return const CompleteProfilePage();
  }
}

/// Never guess the account type when it cannot be loaded.
class _LoadFailedPage extends StatelessWidget {
  const _LoadFailedPage();

  @override
  Widget build(BuildContext context) => Scaffold(
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Your account could not be loaded.'),
                const SizedBox(height: 16),
                ActionButton(
                  label: 'Sign out',
                  onPressed: context.read<AuthRepository>().signOut,
                ),
              ],
            ),
          ),
        ),
      );
}
