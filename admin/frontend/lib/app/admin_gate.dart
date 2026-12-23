import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_exception.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/presentation/login_page.dart';
import '../features/auth/presentation/no_access_page.dart';
import '../features/dashboard/presentation/dashboard_page.dart';

/// Shows the dashboard to admins only. The security rules enforce the same.
class AdminGate extends StatelessWidget {
  const AdminGate({super.key});

  @override
  Widget build(BuildContext context) => StreamBuilder<String?>(
        stream: context.read<AuthRepository>().userIds,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const _LoadingPage();
          }
          final uid = snapshot.data;
          return uid == null
              ? const LoginPage()
              : _AccessCheck(key: ValueKey(uid));
        },
      );
}

class _AccessCheck extends StatefulWidget {
  const _AccessCheck({super.key});

  @override
  State<_AccessCheck> createState() => _AccessCheckState();
}

class _AccessCheckState extends State<_AccessCheck> {
  late Future<AdminAccess> _access = _check();

  Future<AdminAccess> _check() => context.read<AuthRepository>().checkAccess();

  void _retry() => setState(() => _access = _check());

  @override
  Widget build(BuildContext context) => FutureBuilder<AdminAccess>(
        future: _access,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const _LoadingPage();
          }
          if (snapshot.data == AdminAccess.granted) {
            return const DashboardPage();
          }
          return NoAccessPage(
            message: switch (snapshot.data) {
              AdminAccess.emailNotVerified =>
                'Confirm your email address first. Open the link in the email '
                    'we send you, then check again.',
              null => userMessage(snapshot.error!),
              _ => 'This account does not have admin access. Ask the person '
                  'who manages Red Count to add you.',
            },
            canVerify: snapshot.data == AdminAccess.emailNotVerified,
            onRetry: _retry,
          );
        },
      );
}

class _LoadingPage extends StatelessWidget {
  const _LoadingPage();

  @override
  Widget build(BuildContext context) =>
      const Scaffold(body: Center(child: CircularProgressIndicator()));
}
