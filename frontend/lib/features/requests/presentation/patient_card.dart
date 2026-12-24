import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/info_card.dart';
import '../../session/session.dart';
import '../data/blood_request.dart';

/// A request with the patient's name. Only for the requester and for donors
/// who accepted: the security rules hide the name from everyone else.
class PatientCard extends StatelessWidget {
  const PatientCard({
    super.key,
    required this.request,
    this.lines = const [],
    this.actions = const [],
    this.showContact = false,
    this.onTap,
  });

  final BloodRequest request;
  final List<InfoLine> lines;
  final List<Widget> actions;

  /// Also shows how to reach the requester.
  final bool showContact;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: context.read<Session>().patientOf(request.id),
    builder: (context, snapshot, _) {
      final patient = snapshot.data;
      return InfoCard(
        title: patient?.name ?? (snapshot.hasError ? 'Patient' : '…'),
        badge: request.bloodGroup,
        lines: [
          if (showContact) InfoLine.phone(patient?.mobile),
          InfoLine(Icons.person, patient?.gender),
          InfoLine.address(patient?.address, patient?.location),
          ...lines,
        ],
        actions: actions,
        onTap: onTap,
      );
    },
  );
}
