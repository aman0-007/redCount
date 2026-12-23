import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/backend/app_exception.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/messages.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/stream_view.dart';
import '../data/camp.dart';
import '../data/camp_repository.dart';
import 'donor_screening_page.dart';
import 'walk_in_donor_page.dart';

/// Donors waiting to be screened at an open camp.
class CampApplicantsPage extends StatefulWidget {
  const CampApplicantsPage({super.key, required this.camp});

  final Camp camp;

  @override
  State<CampApplicantsPage> createState() => _CampApplicantsPageState();
}

class _CampApplicantsPageState extends State<CampApplicantsPage> {
  late final _applicants =
      context.read<CampRepository>().watchApplicants(widget.camp);
  String _query = '';

  void _open(Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  Future<void> _close() async {
    final repository = context.read<CampRepository>();
    final confirmed = await confirm(
      context,
      title: 'Close this camp?',
      message: 'Donors can no longer apply or be screened.',
      action: 'Close camp',
    );
    if (!confirmed) return;
    try {
      await repository.close(widget.camp);
      if (mounted) Navigator.pop(context);
    } on Exception catch (error) {
      if (mounted) showMessage(context, userMessage(error), isError: true);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(widget.camp.name),
          actions: [
            TextButton(
              onPressed: _close,
              style: TextButton.styleFrom(foregroundColor: Colors.white),
              child: const Text('Close camp'),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          icon: const Icon(Icons.person_add),
          label: const Text('Walk-in donor'),
          onPressed: () => _open(WalkInDonorPage(camp: widget.camp)),
        ),
        body: Column(
          children: [
            SearchField(
              hint: 'Search by name, email or blood group',
              onChanged: (value) => setState(() => _query = value),
            ),
            Expanded(
              child: StreamListView<Applicant>(
                stream: _applicants,
                where: (item) =>
                    item.status == ApplicantStatus.pending &&
                    item.matches(_query),
                emptyMessage: 'No donors waiting.',
                itemBuilder: (context, applicant) => InfoCard(
                  title: applicant.name,
                  badge: applicant.bloodGroup,
                  lines: [
                    InfoLine(
                      Icons.cake,
                      'Born ${formatIsoDate(applicant.birthDate)}',
                    ),
                    InfoLine(Icons.phone, applicant.phone),
                  ],
                  onTap: () => _open(
                    DonorScreeningPage(
                      camp: widget.camp,
                      applicant: applicant,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}
