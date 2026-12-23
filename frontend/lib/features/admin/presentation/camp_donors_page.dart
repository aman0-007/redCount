import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/excel_export.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/export_button.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/load_view.dart';
import '../../../core/widgets/stream_view.dart';
import '../../camps/data/camp.dart';
import '../data/admin_repository.dart';

class CampDonorsPage extends StatefulWidget {
  const CampDonorsPage({super.key, required this.camp});

  final Camp camp;

  @override
  State<CampDonorsPage> createState() => _CampDonorsPageState();
}

class _CampDonorsPageState extends State<CampDonorsPage> {
  late final _donors =
      context.read<AdminRepository>().loadCampDonors(widget.camp);

  static String _result(ApplicantStatus status) => switch (status) {
        ApplicantStatus.pending => 'Not screened yet',
        ApplicantStatus.accepted => 'Donated',
        ApplicantStatus.rejected => 'Could not donate',
      };

  Future<void> _export() async {
    final export = context.read<ExcelExport>();
    final donors = await _donors;
    await export.share(
      fileName: 'Donors ${widget.camp.name}',
      headers: const [
        'Name',
        'Blood Group',
        'DOB',
        'Email',
        'Gender',
        'Phone',
        'Result',
      ],
      rows: [
        for (final donor in donors)
          [
            donor.name,
            donor.bloodGroup,
            formatIsoDate(donor.birthDate),
            donor.email,
            donor.gender,
            donor.phone,
            _result(donor.status),
          ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(widget.camp.name),
          actions: [ExportButton(onExport: _export)],
        ),
        body: LoadView<List<Applicant>>(
          future: _donors,
          builder: (context, donors) => donors.isEmpty
              ? const CenteredMessage('No donors yet.')
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: donors.length,
                  itemBuilder: (context, index) {
                    final donor = donors[index];
                    return InfoCard(
                      title: donor.name,
                      badge: donor.bloodGroup,
                      lines: [
                        InfoLine(Icons.info, _result(donor.status)),
                        InfoLine(
                          Icons.cake,
                          'Born ${formatIsoDate(donor.birthDate)}',
                        ),
                        InfoLine(Icons.person, donor.gender),
                        InfoLine(Icons.mail, donor.email),
                        InfoLine(Icons.phone, donor.phone),
                      ],
                    );
                  },
                ),
        ),
      );
}
