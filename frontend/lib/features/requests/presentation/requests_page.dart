import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/location/location_prompt.dart';
import 'patient_card.dart';
import '../../../core/theme/app_theme.dart';
import '../../auth/presentation/confirm_email.dart';
import '../../../core/location/geo_location.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/action_button.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/messages.dart';
import '../../../core/widgets/shared_view.dart';
import '../../auth/data/auth_repository.dart';
import '../../session/session.dart';
import '../data/blood_request.dart';
import '../data/request_repository.dart';
import 'request_donors_page.dart';

class RequestsPage extends StatelessWidget {
  const RequestsPage({super.key, this.showMine = false});

  /// Opens the user's own requests first.
  final bool showMine;

  @override
  Widget build(BuildContext context) {
    final session = context.read<Session>();
    final uid = context.read<AuthRepository>().userId;
    return DefaultTabController(
      length: 2,
      initialIndex: showMine ? 1 : 0,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Blood requests'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Received'),
              Tab(text: 'My requests'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            Column(
              children: [
                const LocationBanner(),
                Expanded(
                  child: ListenableBuilder(
                    listenable: Listenable.merge([
                      session.position,
                      session.responses,
                    ]),
                    builder: (context, _) {
                      final donated = {
                        for (final response
                            in session.responses.value.data ?? [])
                          if (response.hasDonated) response.requestId,
                      };
                      return SharedListView<BloodRequest>(
                        value: session.openRequests,
                        where: (request) => request.requesterId != uid,
                        emptyMessage: 'No one near you needs blood right now.',
                        itemBuilder: (_, request) => _ReceivedRequestCard(
                          request: request,
                          accepted: request.acceptedBy.contains(uid),
                          donated: donated.contains(request.id),
                          distance: distanceLabel(
                            session.here,
                            request.location,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
            SharedListView<BloodRequest>(
              value: session.myRequests,
              emptyMessage: 'You have not posted any requests.',
              itemBuilder: (_, request) => _MyRequestCard(request: request),
            ),
          ],
        ),
      ),
    );
  }
}

List<InfoLine> _requestLines(BloodRequest request) => [
  InfoLine(
    Icons.water_drop,
    '${request.unitsReceived} of ${request.units} units received',
  ),
  InfoLine(Icons.event, 'Needed by ${formatIsoDate(request.requiredBy)}'),
];

class _ReceivedRequestCard extends StatelessWidget {
  const _ReceivedRequestCard({
    required this.request,
    required this.accepted,
    required this.donated,
    required this.distance,
  });

  final BloodRequest request;
  final bool accepted;

  /// The requester has confirmed this donor's donation.
  final bool donated;
  final String? distance;

  Future<void> _accept(BuildContext context) async {
    final repository = context.read<RequestRepository>();
    if (!await requireConfirmedEmail(context) || !context.mounted) return;
    final confirmed = await confirm(
      context,
      title: 'Accept this request?',
      message:
          'Your name and phone number will be shared with the requester, and '
          'you will see how to reach them.',
      action: 'Accept',
    );
    if (!confirmed) return;
    await repository.accept(request.id);
    if (context.mounted) showMessage(context, 'Request accepted. Thank you!');
  }

  Future<void> _withdraw(BuildContext context) async {
    final repository = context.read<RequestRepository>();
    final confirmed = await confirm(
      context,
      title: 'Withdraw from this request?',
      message:
          'The requester will no longer see you as a donor. If they expect '
          'you, please call them first.',
      action: 'Withdraw',
    );
    if (!confirmed) return;
    await repository.withdraw(request.id);
    if (context.mounted) showMessage(context, 'You have withdrawn');
  }

  Future<void> _report(BuildContext context) async {
    final repository = context.read<RequestRepository>();
    if (!await requireConfirmedEmail(context) || !context.mounted) return;
    final reason = await showDialog<ReportReason>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('What is wrong with this request?'),
        children: [
          for (final reason in ReportReason.values)
            SimpleDialogOption(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
              onPressed: () => Navigator.pop(context, reason),
              child: Text(reason.label),
            ),
        ],
      ),
    );
    if (reason == null) return;
    await repository.report(request, reason);
    if (context.mounted) {
      showMessage(context, 'Thank you. An admin will look at it.');
    }
  }

  @override
  Widget build(BuildContext context) {
    final actions = [
      if (donated)
        const Text(
          'You donated for this request. Thank you!',
          style: TextStyle(
            color: AppColors.success,
            fontWeight: FontWeight.bold,
          ),
        )
      else if (accepted)
        ActionButton(
          label: 'Withdraw',
          outlined: true,
          onPressed: () => _withdraw(context),
        )
      else
        ActionButton(label: 'Accept', onPressed: () => _accept(context)),
      ActionLink(
        label: 'Report this request',
        onPressed: () => _report(context),
      ),
    ];
    if (!accepted) {
      return InfoCard(
        title: 'Blood needed',
        badge: request.bloodGroup,
        lines: [..._requestLines(request), InfoLine(Icons.near_me, distance)],
        actions: actions,
      );
    }
    return PatientCard(
      request: request,
      showContact: true,
      lines: [..._requestLines(request), InfoLine(Icons.near_me, distance)],
      actions: actions,
    );
  }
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
    return PatientCard(
      request: request,
      lines: [
        ..._requestLines(request),
        InfoLine(Icons.info, switch (request.status) {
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
