import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/header_panel.dart';
import '../../../core/widgets/shared_view.dart';
import '../../auth/data/auth_repository.dart';
import '../../hospitals/data/hospital.dart';
import '../../session/session.dart';
import 'all_donors_page.dart';
import 'all_hospitals_page.dart';
import 'reports_page.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  static String _count(AsyncSnapshot<Object?> snapshot, int? value) =>
      snapshot.hasError ? '–' : '${value ?? '…'}';

  @override
  Widget build(BuildContext context) {
    final session = context.read<Session>();
    void open(Widget page) =>
        Navigator.push(context, MaterialPageRoute(builder: (_) => page));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Admin'),
        actions: [
          RefreshButton(
            onRefresh: () => Future.wait([
              session.donorCount.refresh(),
              session.reports.refresh(),
            ]),
          ),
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
                ValueListenableBuilder(
                  valueListenable: session.donorCount,
                  builder: (context, snapshot, _) => _StatCard(
                    icon: Icons.volunteer_activism,
                    label: 'Donors',
                    count: _count(snapshot, snapshot.data),
                    hint: 'See and export all donors',
                    onTap: () => open(const AllDonorsPage()),
                  ),
                ),
                ValueListenableBuilder(
                  valueListenable: session.allHospitals,
                  builder: (context, snapshot, _) {
                    final waiting =
                        snapshot.data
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
                      onTap: () => open(const AllHospitalsPage()),
                    );
                  },
                ),
                ValueListenableBuilder(
                  valueListenable: session.reports,
                  builder: (context, snapshot, _) {
                    final waiting = snapshot.data?.isNotEmpty ?? false;
                    return _StatCard(
                      icon: Icons.flag,
                      label: 'Reports',
                      count: _count(snapshot, snapshot.data?.length),
                      hint: waiting
                          ? 'Requests that need a look'
                          : 'Reported requests and blocked users',
                      highlight: waiting,
                      onTap: () => open(const ReportsPage()),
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
                      color: highlight ? AppColors.warning : AppColors.muted,
                      fontWeight: highlight ? FontWeight.bold : null,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              count,
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold),
            ),
            const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    ),
  );
}
