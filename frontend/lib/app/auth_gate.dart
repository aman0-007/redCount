import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/widgets/action_button.dart';
import '../core/widgets/centered_message.dart';
import '../features/admin/presentation/admin_gate.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/presentation/complete_profile_page.dart';
import '../features/auth/presentation/welcome_page.dart';
import '../features/donors/data/donor.dart';
import '../features/home/presentation/donor_shell.dart';
import '../features/hospitals/data/hospital.dart';
import '../features/hospitals/presentation/approval_page.dart';
import '../features/hospitals/presentation/hospital_home_page.dart';
import '../features/session/session.dart';
import 'splash_page.dart';

/// The one place that decides which part of the app a user sees. Signing in,
/// signing out, registering and being approved all update it automatically.
class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<AsyncSnapshot<String?>>(
        valueListenable: context.read<Session>().userId,
        builder: (context, uid, _) {
          if (uid.connectionState == ConnectionState.none) {
            return const SplashPage();
          }
          return uid.data == null
              ? const WelcomePage()
              : _AccountGate(key: ValueKey(uid.data));
        },
      );
}

class _AccountGate extends StatelessWidget {
  const _AccountGate({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.read<Session>();
    return ListenableBuilder(
      listenable: Listenable.merge([
        session.isAdmin,
        session.donor,
        session.hospital,
      ]),
      builder: (_, _) {
        final page = _page(
          session.isAdmin.value,
          session.donor.value,
          session.hospital.value,
        );
        // Fades from the start screen, but not when only the data changes.
        return AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          child: KeyedSubtree(key: ValueKey(page.runtimeType), child: page),
        );
      },
    );
  }

  static Widget _page(
    AsyncSnapshot<bool> isAdmin,
    AsyncSnapshot<Donor?> donor,
    AsyncSnapshot<Hospital?> hospital,
  ) {
    final all = [isAdmin, donor, hospital];
    if (all.any((item) => item.hasError)) return const _LoadFailedPage();
    if (isAdmin.data ?? false) return const AdminGate();
    if (all.any((item) => item.connectionState == ConnectionState.none)) {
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
            const CenteredMessage(
              'Your account could not be loaded. Check your internet and try '
              'again.',
            ),
            ActionButton(
              label: 'Try again',
              onPressed: context.read<Session>().reloadAccount,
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
  );
}
