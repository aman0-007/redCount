import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/excel_export.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/centered_message.dart';
import '../../../core/widgets/export_button.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/shared_view.dart';
import '../../session/session.dart';
import '../data/admin_repository.dart';

class AllDonorsPage extends StatefulWidget {
  const AllDonorsPage({super.key});

  @override
  State<AllDonorsPage> createState() => _AllDonorsPageState();
}

class _AllDonorsPageState extends State<AllDonorsPage> {
  late final _donors = context.read<Session>().allDonors;
  String _query = '';

  static String _dateOrNone(DateTime? date) =>
      date == null ? 'N/A' : formatDate(date);

  Future<void> _export() async {
    final export = context.read<ExcelExport>();
    final today = DateTime.now();
    final donors = await _donors.get();
    await export.share(
      fileName: 'Donors',
      headers: const [
        'Name',
        'Blood Group',
        'Gender',
        'DOB',
        'Age',
        'Phone',
        'Last Donation',
      ],
      rows: [
        for (final DonorRecord(:donor, :lastDonation) in donors.where(
          (item) => item.matches(_query),
        ))
          [
            donor.name,
            donor.bloodGroup,
            donor.gender,
            formatIsoDate(donor.birthDate),
            '${ageOn(donor.birthDate, today) ?? 'N/A'}',
            donor.phone,
            _dateOrNone(lastDonation),
          ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Donors'),
        actions: [
          RefreshButton(onRefresh: _donors.refresh),
          ExportButton(onExport: _export),
        ],
      ),
      body: Column(
        children: [
          SearchField(
            hint: 'Search by name, blood group or phone',
            onChanged: (value) => setState(() => _query = value),
          ),
          Expanded(
            child: SharedView<List<DonorRecord>>(
              value: _donors,
              builder: (context, all) {
                final donors = all
                    .where((donor) => donor.matches(_query))
                    .toList();
                if (donors.isEmpty) {
                  return const CenteredMessage('No donors found.');
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: donors.length,
                  itemBuilder: (context, index) {
                    final DonorRecord(:donor, :lastDonation) = donors[index];
                    final age = ageOn(donor.birthDate, today);
                    return InfoCard(
                      title: donor.name,
                      badge: donor.bloodGroup,
                      lines: [
                        InfoLine(
                          Icons.person,
                          [
                            donor.gender,
                            if (age != null) '$age years',
                          ].join(', '),
                        ),
                        InfoLine.phone(donor.phone),
                        InfoLine(
                          Icons.water_drop,
                          'Last donation: ${_dateOrNone(lastDonation)}',
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
