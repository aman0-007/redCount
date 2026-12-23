import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/shared_view.dart';
import '../../session/session.dart';
import '../data/camp.dart';
import 'camp_applicants_page.dart';
import 'camp_records_page.dart';

/// A hospital's own camps: open ones to work in, or all of them as records.
class HospitalCampsPage extends StatefulWidget {
  const HospitalCampsPage.open({super.key}) : showRecords = false;

  const HospitalCampsPage.records({super.key}) : showRecords = true;

  final bool showRecords;

  @override
  State<HospitalCampsPage> createState() => _HospitalCampsPageState();
}

class _HospitalCampsPageState extends State<HospitalCampsPage> {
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
              child: SharedListView<Camp>(
                value: context.read<Session>().hospitalCamps,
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
