import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/location/geo_location.dart';
import '../../../core/location/location_service.dart';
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
  late final _donationIds = context
      .read<CampRepository>()
      .watchDonationIds(context.read<AuthRepository>().userId);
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
            stream: _donationIds,
            builder: (context, donationIds) => StreamListView<Camp>(
              stream: _camps,
              emptyMessage: 'No donation camps right now.',
              itemBuilder: (context, camp) {
                final applied =
                    donationIds.data?.contains(camp.donationId) ?? false;
                return InfoCard(
                  title: camp.name,
                  badge: camp.hasStarted ? 'Live' : null,
                  lines: [
                    camp.hospitalName,
                    camp.address,
                    if (camp.landmark.isNotEmpty) 'Near ${camp.landmark}',
                    'Starts ${formatDateTime(camp.startsAt)}',
                    'Contact: ${camp.contact}',
                    distanceLabel(position.data, camp.location),
                  ],
                  actions: [
                    ActionButton(
                      label: applied ? 'Applied' : 'Apply',
                      onPressed: applied || !donationIds.hasData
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
