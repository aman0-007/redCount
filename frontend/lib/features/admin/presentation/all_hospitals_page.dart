import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/shared_view.dart';
import '../../hospitals/data/hospital.dart';
import '../../session/session.dart';
import 'hospital_status_view.dart';
import 'review_hospital_page.dart';

class AllHospitalsPage extends StatefulWidget {
  const AllHospitalsPage({super.key});

  @override
  State<AllHospitalsPage> createState() => _AllHospitalsPageState();
}

class _AllHospitalsPageState extends State<AllHospitalsPage> {
  String _query = '';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Hospitals')),
        body: Column(
          children: [
            SearchField(
              hint: 'Search by name or email',
              onChanged: (value) => setState(() => _query = value),
            ),
            Expanded(
              child: SharedListView<Hospital>(
                value: context.read<Session>().allHospitals,
                where: (item) =>
                    item.name.toLowerCase().contains(_query) ||
                    item.email.toLowerCase().contains(_query),
                emptyMessage: 'No hospitals found.',
                itemBuilder: (context, hospital) => InfoCard(
                  title: hospital.name,
                  badge: hospital.status == HospitalStatus.pending
                      ? 'Waiting'
                      : hospital.status.label,
                  badgeColor: hospital.status.color,
                  lines: [
                    InfoLine(Icons.mail, hospital.email),
                    InfoLine(Icons.place, hospital.address),
                  ],
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ReviewHospitalPage(hospital: hospital),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}
