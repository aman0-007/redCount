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
import '../data/blood_request.dart';
import '../data/request_repository.dart';
import 'request_donors_page.dart';

class RequestsPage extends StatefulWidget {
  const RequestsPage({super.key});

  @override
  State<RequestsPage> createState() => _RequestsPageState();
}

class _RequestsPageState extends State<RequestsPage> {
  late final String _uid = context.read<AuthRepository>().userId;
  late final _open = context.read<RequestRepository>().watchOpen();
  late final _mine = context.read<RequestRepository>().watchMine(_uid);
  late final _position = context.read<LocationService>().current();

  @override
  Widget build(BuildContext context) => DefaultTabController(
        length: 2,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Blood requests'),
            bottom: const TabBar(
              tabs: [Tab(text: 'Received'), Tab(text: 'My requests')],
            ),
          ),
          body: TabBarView(
            children: [
              FutureBuilder<GeoLocation?>(
                future: _position,
                builder: (context, position) => StreamListView<BloodRequest>(
                  stream: _open,
                  where: (request) => request.requesterId != _uid,
                  emptyMessage: 'No one needs blood right now.',
                  itemBuilder: (_, request) => _ReceivedRequestCard(
                    request: request,
                    accepted: request.acceptedBy.contains(_uid),
                    distance: distanceLabel(position.data, request.location),
                  ),
                ),
              ),
              StreamListView<BloodRequest>(
                stream: _mine,
                emptyMessage: 'You have not posted any requests.',
                itemBuilder: (_, request) => _MyRequestCard(request: request),
              ),
            ],
          ),
        ),
      );
}

List<InfoLine> _requestLines(BloodRequest request) => [
      InfoLine(Icons.person, request.gender),
      InfoLine(Icons.place, request.address),
      InfoLine(
        Icons.water_drop,
        '${request.unitsReceived} of ${request.units} units received',
      ),
      InfoLine(
        Icons.event,
        'Needed by ${formatIsoDate(request.requiredBy)}',
      ),
    ];

class _ReceivedRequestCard extends StatelessWidget {
  const _ReceivedRequestCard({
    required this.request,
    required this.accepted,
    required this.distance,
  });

  final BloodRequest request;
  final bool accepted;
  final String? distance;

  Future<void> _accept(BuildContext context) async {
    final repository = context.read<RequestRepository>();
    final confirmed = await confirm(
      context,
      title: 'Accept this request?',
      message: 'Your name and phone number will be shared with the requester.',
      action: 'Accept',
    );
    if (!confirmed) return;
    await repository.accept(request.id);
    if (context.mounted) showMessage(context, 'Request accepted. Thank you!');
  }

  Future<void> _showContact(BuildContext context) async {
    final number =
        await context.read<RequestRepository>().contactNumber(request.id);
    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(request.patientName),
        content: SelectableText('Phone: $number\n\n${request.address}'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => InfoCard(
        title: request.patientName,
        badge: request.bloodGroup,
        lines: [
          ..._requestLines(request),
          InfoLine(Icons.near_me, distance),
        ],
        actions: [
          if (accepted)
            ActionButton(
              label: 'Accepted: show contact',
              outlined: true,
              onPressed: () => _showContact(context),
            )
          else
            ActionButton(label: 'Accept', onPressed: () => _accept(context)),
        ],
      );
}

class _MyRequestCard extends StatelessWidget {
  const _MyRequestCard({required this.request});

  final BloodRequest request;

  Future<void> _cancel(BuildContext context) async {
    final repository = context.read<RequestRepository>();
    final confirmed = await confirm(
      context,
      title: 'Cancel this request?',
      message: 'Donors will no longer see it.',
      action: 'Cancel request',
    );
    if (confirmed) await repository.cancel(request.id);
  }

  @override
  Widget build(BuildContext context) {
    final accepted = request.acceptedBy.length;
    return InfoCard(
      title: request.patientName,
      badge: request.bloodGroup,
      lines: [
        ..._requestLines(request),
        InfoLine(
            Icons.info,
            switch (request.status) {
              RequestStatus.fulfilled => 'Fulfilled',
              RequestStatus.cancelled => 'Cancelled',
              RequestStatus.open when accepted == 0 => 'Waiting for donors',
              RequestStatus.open => 'Accepted by $accepted donor(s)',
            }),
      ],
      actions: [
        if (accepted > 0)
          FilledButton(
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => RequestDonorsPage(request: request),
              ),
            ),
            child: const Text('Show donors'),
          ),
        if (request.status == RequestStatus.open)
          ActionButton(
            label: 'Cancel request',
            outlined: true,
            onPressed: () => _cancel(context),
          ),
      ],
    );
  }
}
