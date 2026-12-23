import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/auth_repository.dart';
import 'donor_profile_form.dart';
import 'hospital_profile_form.dart';

enum _AccountType { donor, hospital }

class CompleteProfilePage extends StatefulWidget {
  const CompleteProfilePage({super.key});

  @override
  State<CompleteProfilePage> createState() => _CompleteProfilePageState();
}

class _CompleteProfilePageState extends State<CompleteProfilePage> {
  _AccountType _type = _AccountType.donor;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Complete your profile'),
          actions: [
            IconButton(
              tooltip: 'Sign out',
              icon: const Icon(Icons.logout),
              onPressed: context.read<AuthRepository>().signOut,
            ),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SegmentedButton<_AccountType>(
                segments: const [
                  ButtonSegment(
                    value: _AccountType.donor,
                    label: Text('Donor'),
                  ),
                  ButtonSegment(
                    value: _AccountType.hospital,
                    label: Text('Hospital or blood bank'),
                  ),
                ],
                selected: {_type},
                onSelectionChanged: (value) =>
                    setState(() => _type = value.first),
              ),
              const SizedBox(height: 24),
              switch (_type) {
                _AccountType.donor => const DonorProfileForm(),
                _AccountType.hospital => const HospitalProfileForm(),
              },
            ],
          ),
        ),
      );
}
