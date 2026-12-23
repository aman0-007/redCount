import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/info_card.dart';
import '../../auth/data/auth_repository.dart';
import '../../donors/data/donor_repository.dart';
import '../../donors/presentation/donors_page.dart';
import '../../hospitals/data/hospital.dart';
import '../../hospitals/data/hospital_repository.dart';
import '../../hospitals/presentation/hospitals_page.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late final _donors = context.read<DonorRepository>().count();
  late final _hospitals = context.read<HospitalRepository>().watchAll();

  void _open(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  static String _count(AsyncSnapshot<Object?> snapshot, int? value) =>
      snapshot.hasError ? 'Could not load' : '${value ?? '…'}';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Red Count Admin'),
          actions: [
            IconButton(
              tooltip: 'Sign out',
              icon: const Icon(Icons.logout),
              onPressed: context.read<AuthRepository>().signOut,
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FutureBuilder<int>(
              future: _donors,
              builder: (context, snapshot) => InfoCard(
                title: 'Donors',
                badge: _count(snapshot, snapshot.data),
                lines: const ['See and export all donors'],
                onTap: () => _open(const DonorsPage()),
              ),
            ),
            StreamBuilder<List<Hospital>>(
              stream: _hospitals,
              builder: (context, snapshot) {
                final waiting = snapshot.data
                    ?.where((item) => item.status == HospitalStatus.pending)
                    .length;
                return InfoCard(
                  title: 'Hospitals',
                  badge: _count(snapshot, snapshot.data?.length),
                  lines: [
                    if (waiting != null && waiting > 0)
                      '$waiting waiting for approval'
                    else
                      'See hospitals, camps and their donors',
                  ],
                  onTap: () => _open(const HospitalsPage()),
                );
              },
            ),
          ],
        ),
      );
}
