import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../../../core/widgets/header_panel.dart';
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
      snapshot.hasError ? '–' : '${value ?? '…'}';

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
          children: [
            const HeaderPanel(
              title: 'Dashboard',
              subtitle: 'Donors, hospitals and camps',
              trailing: HeaderCircle(
                child: Icon(Icons.admin_panel_settings, size: 32),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  FutureBuilder<int>(
                    future: _donors,
                    builder: (context, snapshot) => _StatCard(
                      icon: Icons.volunteer_activism,
                      label: 'Donors',
                      count: _count(snapshot, snapshot.data),
                      hint: 'See and export all donors',
                      onTap: () => _open(const DonorsPage()),
                    ),
                  ),
                  StreamBuilder<List<Hospital>>(
                    stream: _hospitals,
                    builder: (context, snapshot) {
                      final waiting = snapshot.data
                              ?.where(
                                (item) => item.status == HospitalStatus.pending,
                              )
                              .length ??
                          0;
                      return _StatCard(
                        icon: Icons.local_hospital,
                        label: 'Hospitals',
                        count: _count(snapshot, snapshot.data?.length),
                        hint: waiting > 0
                            ? '$waiting waiting for approval'
                            : 'See hospitals, camps and their donors',
                        highlight: waiting > 0,
                        onTap: () => _open(const HospitalsPage()),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      );
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    required this.icon,
    required this.label,
    required this.count,
    required this.hint,
    required this.onTap,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final String count;
  final String hint;
  final VoidCallback onTap;

  /// Something here needs the admin's attention.
  final bool highlight;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 28,
                  backgroundColor: AppColors.tint,
                  foregroundColor: AppColors.primary,
                  child: Icon(icon, size: 30),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        hint,
                        style: TextStyle(
                          color:
                              highlight ? AppColors.warning : AppColors.muted,
                          fontWeight: highlight ? FontWeight.bold : null,
                        ),
                      ),
                    ],
                  ),
                ),
                Text(
                  count,
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.muted),
              ],
            ),
          ),
        ),
      );
}
