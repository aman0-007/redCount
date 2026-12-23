import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/state/shared_value.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/shared_view.dart';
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
  late final _repository = context.read<CampRepository>();
  late final _applicants =
      SharedValue.live(() => _repository.watchApplicants(widget.camp));
  String _query = '';

  @override
  void dispose() {
    _applicants.dispose();
    super.dispose();
  }

  static bool _hasDonated(Applicant applicant) =>
      applicant.status == ApplicantStatus.accepted;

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
              child: SharedListView<Applicant>(
                value: _applicants,
                where: (donor) => _hasDonated(donor) && donor.matches(_query),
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
                child: ValueListenableBuilder(
                  valueListenable: _applicants,
                  builder: (context, snapshot, _) => Text(
                    'Total donors: '
                    '${snapshot.data?.where(_hasDonated).length ?? '–'}',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}
