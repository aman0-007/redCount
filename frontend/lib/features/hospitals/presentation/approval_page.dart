import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/action_button.dart';
import '../../auth/data/auth_repository.dart';
import '../data/hospital.dart';

class ApprovalPage extends StatelessWidget {
  const ApprovalPage({super.key, required this.hospital});

  final Hospital hospital;

  @override
  Widget build(BuildContext context) {
    final rejected = hospital.status == HospitalStatus.rejected;
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                rejected ? Icons.block : Icons.hourglass_top,
                size: 56,
                color: Colors.redAccent,
              ),
              const SizedBox(height: 16),
              Text(
                rejected ? 'Not approved' : 'Waiting for approval',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 8),
              Text(
                rejected
                    ? '${hospital.name} was not approved.'
                    : '${hospital.name} is being checked. This page updates '
                        'by itself once you are approved.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 32),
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
}
