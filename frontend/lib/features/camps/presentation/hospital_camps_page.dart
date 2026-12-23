import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/stream_view.dart';
import '../data/camp.dart';
import '../data/camp_repository.dart';
import 'camp_applicants_page.dart';
import 'camp_records_page.dart';

/// A hospital's own camps: open ones to work in, or all of them as records.
class HospitalCampsPage extends StatefulWidget {
  const HospitalCampsPage.open({super.key, required this.hospitalId})
      : showRecords = false;

  const HospitalCampsPage.records({super.key, required this.hospitalId})
      : showRecords = true;

  final String hospitalId;
  final bool showRecords;

  @override
  State<HospitalCampsPage> createState() => _HospitalCampsPageState();
}

class _HospitalCampsPageState extends State<HospitalCampsPage> {
  late final _camps =
      context.read<CampRepository>().watchForHospital(widget.hospitalId);
  String _query = '';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text(widget.showRecords ? 'Records' : 'Open camps'),
        ),
        body: Column(
          children: [
            SearchField(
              hint: 'Search by name',
              onChanged: (value) => setState(() => _query = value),
            ),
            Expanded(
              child: StreamListView<Camp>(
                stream: _camps,
                where: (camp) =>
                    (widget.showRecords || camp.isOpen) &&
                    camp.name.toLowerCase().contains(_query),
                emptyMessage: 'No camps found.',
                itemBuilder: (context, camp) => InfoCard(
                  title: camp.name,
                  badge: camp.isOpen ? 'Open' : 'Closed',
                  badgeColor: camp.isOpen ? AppColors.success : AppColors.muted,
                  lines: [
                    InfoLine(Icons.event, formatDateTime(camp.startsAt)),
                    InfoLine(Icons.place, camp.address),
                  ],
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => widget.showRecords
                          ? CampRecordsPage(camp: camp)
                          : CampApplicantsPage(camp: camp),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}
