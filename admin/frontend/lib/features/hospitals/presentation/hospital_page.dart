import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/action_button.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/load_view.dart';
import '../../../core/widgets/messages.dart';
import '../data/hospital.dart';
import '../data/hospital_repository.dart';
import 'camp_donors_page.dart';

/// One hospital: approve or reject it, and see its camps.
class HospitalPage extends StatefulWidget {
  const HospitalPage({super.key, required this.hospital});

  final Hospital hospital;

  @override
  State<HospitalPage> createState() => _HospitalPageState();
}

class _HospitalPageState extends State<HospitalPage> {
  late final _camps =
      context.read<HospitalRepository>().loadCamps(widget.hospital.id);
  late HospitalStatus _status = widget.hospital.status;

  Future<void> _change(HospitalStatus status) async {
    final repository = context.read<HospitalRepository>();
    final approving = status == HospitalStatus.approved;
    final confirmed = await confirm(
      context,
      title: approving ? 'Approve this hospital?' : 'Reject this hospital?',
      message: approving
          ? '${widget.hospital.name} will be able to run camps and see the '
              'details of donors who apply. Check first that it is real.'
          : '${widget.hospital.name} will not be able to create camps or '
              'screen donors.',
      action: approving ? 'Approve' : 'Reject',
    );
    if (!confirmed) return;
    await repository.setStatus(widget.hospital.id, status);
    if (!mounted) return;
    setState(() => _status = status);
    showMessage(context, '${widget.hospital.name}: ${status.label}');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.hospital.name)),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            InfoCard(
              title: 'Status',
              badge: _status.label,
              badgeColor: _status.color,
              lines: [
                InfoLine(Icons.mail, widget.hospital.email),
                InfoLine(Icons.place, widget.hospital.address),
              ],
              actions: [
                if (_status != HospitalStatus.approved)
                  ActionButton(
                    label: 'Approve',
                    onPressed: () => _change(HospitalStatus.approved),
                  ),
                if (_status != HospitalStatus.rejected)
                  ActionButton(
                    label: 'Reject',
                    outlined: true,
                    onPressed: () => _change(HospitalStatus.rejected),
                  ),
              ],
            ),
            LoadView<List<Camp>>(
              future: _camps,
              builder: (context, camps) {
                final donors =
                    camps.fold(0, (total, camp) => total + camp.donorCount);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        'Camps: ${camps.length}   Donors: $donors',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                    for (final camp in camps)
                      InfoCard(
                        title: camp.name,
                        badge: camp.isOpen ? 'Open' : null,
                        badgeColor: AppColors.success,
                        lines: [
                          InfoLine(Icons.event, formatDate(camp.startsAt)),
                          InfoLine(Icons.groups, 'Donors: ${camp.donorCount}'),
                        ],
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => CampDonorsPage(camp: camp),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
        ),
      );
}
