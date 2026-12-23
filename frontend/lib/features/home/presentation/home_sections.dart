import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/location/geo_location.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/info_card.dart';
import '../../camps/data/camp.dart';
import '../../camps/presentation/open_camps_page.dart';
import '../../donors/data/donor.dart';
import '../../requests/data/blood_request.dart';
import '../../requests/data/matching_requests.dart';
import '../../requests/presentation/requests_page.dart';
import '../../session/session.dart';

void _open(BuildContext context, Widget page) =>
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.onSeeAll});

  final String text;
  final VoidCallback? onSeeAll;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 52,
        child: Row(
          children: [
            Expanded(
              child: Text(
                text,
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            if (onSeeAll != null)
              TextButton(onPressed: onSeeAll, child: const Text('See all')),
          ],
        ),
      );
}

/// The user's most urgent open request, if there is one.
class MyRequestSection extends StatelessWidget {
  const MyRequestSection({super.key});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: context.read<Session>().myRequests,
        builder: (context, requests, _) {
          final today = toIsoDate(DateTime.now());
          final open = [
            for (final request in requests.data ?? const <BloodRequest>[])
              if (request.status == RequestStatus.open &&
                  request.requiredBy.compareTo(today) >= 0)
                request,
          ]..sort((a, b) => a.requiredBy.compareTo(b.requiredBy));
          if (open.isEmpty) return const SizedBox();
          final request = open.first;
          final accepted = request.acceptedBy.length;
          void openMine() => _open(context, const RequestsPage(showMine: true));
          return Column(
            children: [
              SectionTitle(
                'Your request',
                onSeeAll: open.length > 1 ? openMine : null,
              ),
              InfoCard(
                title: request.patientName,
                badge: request.bloodGroup,
                lines: [
                  InfoLine(
                    Icons.groups,
                    accepted == 0
                        ? 'Waiting for donors'
                        : 'Accepted by $accepted donor(s)',
                  ),
                  InfoLine(
                    Icons.water_drop,
                    '${request.unitsReceived} of ${request.units} units '
                    'received',
                  ),
                ],
                onTap: openMine,
              ),
            ],
          );
        },
      );
}

/// The most urgent requests this donor can help with.
class PatientsSection extends StatelessWidget {
  const PatientsSection({super.key, required this.donor});

  static const _shown = 2;

  final Donor donor;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: context.read<Session>().openRequests,
        builder: (context, requests, _) {
          final matches = matchingRequests(donor, requests.data ?? const []);
          if (matches.isEmpty) return const SizedBox();
          void openAll() => _open(context, const RequestsPage());
          return Column(
            children: [
              SectionTitle('Patients you can help', onSeeAll: openAll),
              for (final request in matches.take(_shown))
                InfoCard(
                  title: request.patientName,
                  badge: request.bloodGroup,
                  lines: [
                    InfoLine(
                      Icons.event,
                      'Needed by ${formatIsoDate(request.requiredBy)}',
                    ),
                    InfoLine(
                      Icons.near_me,
                      distanceLabel(donor.location, request.location),
                    ),
                  ],
                  onTap: openAll,
                ),
            ],
          );
        },
      );
}

/// The camp the donor has applied to, or else the first one nearby.
class NextCampSection extends StatelessWidget {
  const NextCampSection({super.key, required this.donor});

  final Donor donor;

  @override
  Widget build(BuildContext context) {
    final session = context.read<Session>();
    return ListenableBuilder(
      listenable: Listenable.merge([session.openCamps, session.applications]),
      builder: (context, _) {
        // Hospitals may forget to close a camp, so older ones are left out.
        final today = DateUtils.dateOnly(DateTime.now());
        final camps = [
          for (final camp in session.openCamps.value.data ?? const <Camp>[])
            if (!camp.startsAt.isBefore(today)) camp,
        ];
        final applied = {
          for (final application
              in session.applications.value.data ?? const <CampApplication>[])
            if (application.status == ApplicantStatus.pending)
              application.campPath,
        };
        final mine =
            camps.where((camp) => applied.contains(camp.path)).firstOrNull;
        final camp = mine ??
            camps
                .where((camp) => isNearby(donor.location, camp.location))
                .firstOrNull;
        if (camp == null) return const SizedBox();
        void openAll() => _open(context, const OpenCampsPage());
        return Column(
          children: [
            SectionTitle(
              mine == null ? 'Next camp near you' : 'Your next camp',
              onSeeAll: openAll,
            ),
            InfoCard(
              title: camp.name,
              badge: mine == null ? null : 'Applied',
              badgeColor: AppColors.success,
              lines: [
                InfoLine(Icons.event, formatDateTime(camp.startsAt)),
                InfoLine(Icons.local_hospital, camp.hospitalName),
                InfoLine(
                  Icons.near_me,
                  distanceLabel(donor.location, camp.location),
                ),
              ],
              onTap: openAll,
            ),
          ],
        );
      },
    );
  }
}
