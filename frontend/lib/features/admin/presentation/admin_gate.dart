import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/backend/app_exception.dart';
import '../../auth/data/auth_repository.dart';
import 'admin_access_page.dart';
import 'dashboard_page.dart';

/// Shown to admins. Their email must be verified, as the security rules demand.
class AdminGate extends StatefulWidget {
  const AdminGate({super.key});

  @override
  State<AdminGate> createState() => _AdminGateState();
}

class _AdminGateState extends State<AdminGate> {
  late Future<bool> _verified = _check();

  Future<bool> _check() => context.read<AuthRepository>().checkEmailVerified();

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
        future: _verified,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.data ?? false) return const DashboardPage();
          return AdminAccessPage(
            message: snapshot.hasError
                ? userMessage(snapshot.error!)
                : 'Confirm your email address to use the admin pages. Open '
                    'the link in the email we send you, then check again.',
            canVerify: !snapshot.hasError,
            onRetry: () => setState(() => _verified = _check()),
          );
        },
      );
}
