import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../auth/presentation/confirm_email.dart';
import '../../auth/data/auth_repository.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../../core/widgets/action_button.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/messages.dart';
import '../../../core/widgets/places_view.dart';
import '../../session/session.dart';
import '../data/camp.dart';
import '../data/camp_repository.dart';

/// Camps a donor can apply to.
class OpenCampsPage extends StatefulWidget {
  const OpenCampsPage({super.key});

  @override
  State<OpenCampsPage> createState() => _OpenCampsPageState();
}

class _OpenCampsPageState extends State<OpenCampsPage> {
  bool _showMap = false;

  Future<void> _apply(Camp camp) async {
    final repository = context.read<CampRepository>();
    if (!await requireConfirmedEmail(context) || !mounted) return;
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

  Future<void> _cancel(Camp camp) async {
    final repository = context.read<CampRepository>();
    final uid = context.read<AuthRepository>().userId;
    final confirmed = await confirm(
      context,
      title: 'Cancel your application?',
      message: '${camp.hospitalName} will no longer expect you.',
      action: 'Cancel application',
    );
    if (!confirmed) return;
    await repository.cancelApplication(camp, uid);
    if (mounted) showMessage(context, 'Application cancelled');
  }

  @override
  Widget build(BuildContext context) {
    final session = context.read<Session>();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Donation camps'),
        actions: [
          MapSwitch(
            showMap: _showMap,
            onChanged: (value) => setState(() => _showMap = value),
          ),
        ],
      ),
      body: ValueListenableBuilder(
        valueListenable: session.applications,
        builder: (context, applications, _) => PlacesView<Camp>(
          showMap: _showMap,
          places: session.openCamps,
          idOf: (camp) => camp.path,
          locationOf: (camp) => camp.location,
          icon: Icons.water_drop,
          emptyMessage: 'No donation camps right now.',
          cardBuilder: (context, camp, distance) {
            final application = applications.data
                ?.where((application) => application.campPath == camp.path)
                .firstOrNull;
            return InfoCard(
              title: camp.name,
              badge: camp.hasStarted ? 'Live' : null,
              badgeColor: AppColors.success,
              lines: [
                InfoLine(Icons.local_hospital, camp.hospitalName),
                InfoLine.address(
                  camp.landmark.isEmpty
                      ? camp.address
                      : '${camp.address}, near ${camp.landmark}',
                  camp.location,
                ),
                InfoLine(Icons.event, formatDateTime(camp.startsAt)),
                InfoLine.phone(camp.contact),
                InfoLine(Icons.near_me, distance),
              ],
              actions: [
                switch (application?.status) {
                  null => ActionButton(
                    label: 'Apply',
                    onPressed: applications.hasData ? () => _apply(camp) : null,
                  ),
                  ApplicantStatus.pending => ActionButton(
                    label: 'Applied: cancel',
                    outlined: true,
                    onPressed: () => _cancel(camp),
                  ),
                  ApplicantStatus.accepted ||
                  ApplicantStatus.rejected => const ActionButton(
                    label: 'Screening done',
                    onPressed: null,
                  ),
                },
              ],
            );
          },
        ),
      ),
    );
  }
}
