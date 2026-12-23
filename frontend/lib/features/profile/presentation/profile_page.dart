import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/location/pick_location.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/action_button.dart';
import '../../../core/widgets/header_panel.dart';
import '../../../core/widgets/messages.dart';
import '../../auth/data/auth_repository.dart';
import '../../donors/data/donor.dart';
import '../../donors/data/donor_repository.dart';
import '../../session/session.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key, required this.donor});

  final Donor donor;

  Future<void> _changeLocation(BuildContext context) async {
    final repository = context.read<DonorRepository>();
    final session = context.read<Session>();
    final picked = await pickLocation(context, initial: donor.location);
    if (picked == null) return;
    await repository.updateLocation(
      donor,
      picked.location,
      picked.address.isEmpty ? 'Location set on map' : picked.address,
    );
    session.forgetNearbyDonors();
    if (context.mounted) showMessage(context, 'Location updated');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: ListView(
          children: [
            HeaderPanel(
              title: donor.name,
              subtitle: donor.email,
              trailing: HeaderCircle(
                child: Text(donor.name.characters.first.toUpperCase()),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          const _LivesSaved(),
                          _Stat(
                            image: 'assets/blood_group.png',
                            value: donor.bloodGroup,
                            label: 'Blood group',
                          ),
                        ],
                      ),
                    ),
                  ),
                  Card(
                    child: Column(
                      children: [
                        for (final (icon, label, value) in [
                          (Icons.phone, 'Phone', donor.phone),
                          (Icons.person, 'Gender', donor.gender),
                          (
                            Icons.cake,
                            'Date of birth',
                            formatIsoDate(donor.birthDate),
                          ),
                          (
                            Icons.place,
                            'Address',
                            donor.address.isEmpty
                                ? 'Not added yet'
                                : donor.address,
                          ),
                        ])
                          ListTile(
                            leading: Icon(icon, color: AppColors.primary),
                            title: Text(
                              label,
                              style: const TextStyle(
                                color: AppColors.muted,
                                fontSize: 13,
                              ),
                            ),
                            subtitle: Text(
                              value,
                              style: const TextStyle(
                                color: Colors.black87,
                                fontSize: 16,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  ActionButton(
                    label: donor.location == null
                        ? 'Add location'
                        : 'Change location',
                    outlined: true,
                    onPressed: () => _changeLocation(context),
                  ),
                  const SizedBox(height: 12),
                  ActionButton(
                    label: 'Sign out',
                    onPressed: context.read<AuthRepository>().signOut,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _LivesSaved extends StatelessWidget {
  const _LivesSaved();

  @override
  Widget build(BuildContext context) {
    final session = context.read<Session>();
    return ListenableBuilder(
      listenable: Listenable.merge([session.applications, session.responses]),
      builder: (_, __) => _Stat(
        image: 'assets/life_saved.png',
        value: '${session.donations?.count ?? '–'}',
        label: 'Lives saved',
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.image, required this.value, required this.label});

  final String image;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Column(
        children: [
          Image.asset(image, height: 56),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          Text(label),
        ],
      );
}
