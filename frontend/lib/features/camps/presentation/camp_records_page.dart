import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/utils/dates.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/stream_view.dart';
import '../data/camp.dart';
import '../data/camp_repository.dart';

/// Donors who gave blood at a camp.
class CampRecordsPage extends StatefulWidget {
  const CampRecordsPage({super.key, required this.camp});

  final Camp camp;

  @override
  State<CampRecordsPage> createState() => _CampRecordsPageState();
}

class _CampRecordsPageState extends State<CampRecordsPage> {
  late final Stream<List<Applicant>> _donors = context
      .read<CampRepository>()
      .watchApplicants(widget.camp)
      .map(
        (applicants) => applicants
            .where((item) => item.status == ApplicantStatus.accepted)
            .toList(),
      )
      .asBroadcastStream();
  String _query = '';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.camp.name)),
        body: Column(
          children: [
            SearchField(
              hint: 'Search by name, email or blood group',
              onChanged: (value) => setState(() => _query = value),
            ),
            Expanded(
              child: StreamListView<Applicant>(
                stream: _donors,
                where: (donor) => donor.matches(_query),
                emptyMessage: 'No donors recorded.',
                itemBuilder: (context, donor) => InfoCard(
                  title: donor.name,
                  badge: donor.bloodGroup,
                  lines: [
                    InfoLine(Icons.mail, donor.email),
                    InfoLine(Icons.phone, donor.phone),
                    InfoLine(Icons.person, donor.gender),
                    InfoLine(
                      Icons.cake,
                      'Born ${formatIsoDate(donor.birthDate)}',
                    ),
                  ],
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: StreamBuilder<List<Applicant>>(
                  stream: _donors,
                  builder: (context, snapshot) => Text(
                    'Total donors: ${snapshot.data?.length ?? '–'}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}
