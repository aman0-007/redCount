import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/location/geo_location.dart';
import '../../../core/location/location_service.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/action_button.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/messages.dart';
import '../../../core/widgets/stream_view.dart';
import '../../auth/data/auth_repository.dart';
import '../data/camp.dart';
import '../data/camp_repository.dart';

/// Camps a donor can apply to.
class OpenCampsPage extends StatefulWidget {
  const OpenCampsPage({super.key});

  @override
  State<OpenCampsPage> createState() => _OpenCampsPageState();
}

class _OpenCampsPageState extends State<OpenCampsPage> {
  late final _camps = context.read<CampRepository>().watchOpen();
  late final _applied = context
      .read<CampRepository>()
      .watchAppliedCamps(context.read<AuthRepository>().userId);
  late final _position = context.read<LocationService>().current();

  Future<void> _apply(Camp camp) async {
    final repository = context.read<CampRepository>();
    final confirmed = await confirm(
      context,
      title: 'Donate at this camp?',
      message: 'Your details will be shared with ${camp.hospitalName}.',
      action: 'Apply',
    );
    if (!confirmed) return;
    await repository.apply(camp);
    if (mounted) showMessage(context, 'You have applied to ${camp.name}');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Donation camps')),
        body: FutureBuilder<GeoLocation?>(
          future: _position,
          builder: (context, position) => StreamBuilder<Set<String>>(
            stream: _applied,
            builder: (context, appliedCamps) => StreamListView<Camp>(
              stream: _camps,
              emptyMessage: 'No donation camps right now.',
              itemBuilder: (context, camp) {
                final applied = appliedCamps.data?.contains(camp.path) ?? false;
                return InfoCard(
                  title: camp.name,
                  badge: camp.hasStarted ? 'Live' : null,
                  badgeColor: AppColors.success,
                  lines: [
                    InfoLine(Icons.local_hospital, camp.hospitalName),
                    InfoLine(
                      Icons.place,
                      camp.landmark.isEmpty
                          ? camp.address
                          : '${camp.address}, near ${camp.landmark}',
                    ),
                    InfoLine(Icons.event, formatDateTime(camp.startsAt)),
                    InfoLine(Icons.phone, camp.contact),
                    InfoLine(
                      Icons.near_me,
                      distanceLabel(position.data, camp.location),
                    ),
                  ],
                  actions: [
                    ActionButton(
                      label: applied ? 'Applied' : 'Apply',
                      onPressed: applied || !appliedCamps.hasData
                          ? null
                          : () => _apply(camp),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
}
