import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/action_button.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/messages.dart';
import '../../../core/widgets/stream_view.dart';
import '../data/blood_request.dart';
import '../data/request_repository.dart';

/// Donors who accepted one of the user's own requests.
class RequestDonorsPage extends StatefulWidget {
  const RequestDonorsPage({super.key, required this.request});

  final BloodRequest request;

  @override
  State<RequestDonorsPage> createState() => _RequestDonorsPageState();
}

class _RequestDonorsPageState extends State<RequestDonorsPage> {
  late final _donors =
      context.read<RequestRepository>().watchDonors(widget.request.id);

  Future<void> _confirmDonation(RequestDonor donor) async {
    final repository = context.read<RequestRepository>();
    final confirmed = await confirm(
      context,
      title: 'Blood received?',
      message: 'Confirm that ${donor.name} donated one unit.',
    );
    if (!confirmed) return;
    await repository.confirmDonation(widget.request.id, donor.id);
    if (mounted) showMessage(context, 'Donation recorded');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Donors')),
        body: StreamListView<RequestDonor>(
          stream: _donors,
          emptyMessage: 'No donors yet.',
          itemBuilder: (context, donor) => InfoCard(
            title: donor.name,
            badge: donor.bloodGroup,
            lines: [
              InfoLine(Icons.phone, donor.phone),
              InfoLine(Icons.person, donor.gender),
              if (donor.hasDonated)
                const InfoLine(Icons.check_circle, 'Donated'),
            ],
            actions: [
              if (!donor.hasDonated &&
                  widget.request.status == RequestStatus.open)
                ActionButton(
                  label: 'Blood received',
                  onPressed: () => _confirmDonation(donor),
                ),
            ],
          ),
        ),
      );
}
