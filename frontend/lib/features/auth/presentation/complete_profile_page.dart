import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/auth_repository.dart';
import 'account_type.dart';
import 'auth_layout.dart';
import 'donor_profile_form.dart';
import 'hospital_profile_form.dart';

/// Step two of registering, for any account without a profile.
class CompleteProfilePage extends StatelessWidget {
  const CompleteProfilePage({super.key});

  @override
  Widget build(BuildContext context) => AuthLayout(
        title: 'Complete your profile',
        subtitle: 'Step 2 of 2',
        actions: [
          IconButton(
            tooltip: 'Sign out',
            icon: const Icon(Icons.logout),
            onPressed: context.read<AuthRepository>().signOut,
          ),
        ],
        children: [
          const AccountTypeSelector(),
          const SizedBox(height: 24),
          switch (context.watch<AccountTypeChoice>().value) {
            AccountType.donor => const DonorProfileForm(),
            AccountType.hospital => const HospitalProfileForm(),
          },
        ],
      );
}
