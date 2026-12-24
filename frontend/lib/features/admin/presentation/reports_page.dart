import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/action_button.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/messages.dart';
import '../../../core/widgets/shared_view.dart';
import '../../auth/data/auth_repository.dart';
import '../../session/session.dart';
import '../data/admin_repository.dart';

/// Requests that users reported, and the people admins have blocked.
class ReportsPage extends StatelessWidget {
  const ReportsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.read<Session>();
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Reports'),
          actions: [
            RefreshButton(
              onRefresh: () => Future.wait([
                session.reports.refresh(),
                session.blockedUsers.refresh(),
              ]),
            ),
          ],
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Reported'),
              Tab(text: 'Blocked'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            SharedListView<ReportedRequest>(
              value: session.reports,
              emptyMessage: 'Nobody has reported anything.',
              itemBuilder: (_, reported) => _ReportCard(reported),
            ),
            SharedListView<BlockedUser>(
              value: session.blockedUsers,
              emptyMessage: 'Nobody is blocked.',
              itemBuilder: (context, user) => InfoCard(
                title: user.name,
                actions: [
                  ActionButton(
                    label: 'Unblock',
                    outlined: true,
                    onPressed: () =>
                        _setBlocked(context, user.id, blocked: false),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> _setBlocked(
  BuildContext context,
  String uid, {
  required bool blocked,
}) async {
  final session = context.read<Session>();
  await context.read<AdminRepository>().setBlocked(
    uid,
    blocked: blocked,
    adminId: context.read<AuthRepository>().userId,
  );
  await session.blockedUsers.refresh();
}

class _ReportCard extends StatelessWidget {
  const _ReportCard(this.reported);

  final ReportedRequest reported;

  Future<void> _settle(BuildContext context, {required bool remove}) async {
    final session = context.read<Session>();
    final repository = context.read<AdminRepository>();
    final confirmed = await confirm(
      context,
      title: remove ? 'Remove this request?' : 'Dismiss these reports?',
      message: remove
          ? 'Donors will no longer see it.'
          : 'The request stays online.',
      action: remove ? 'Remove' : 'Dismiss',
    );
    if (!confirmed) return;
    await repository.settleReports(reported, removeRequest: remove);
    await session.reports.refresh();
  }

  Future<void> _block(BuildContext context) async {
    final confirmed = await confirm(
      context,
      title: 'Block ${reported.requester}?',
      message:
          'They can still sign in, but cannot post or accept requests, or '
          'apply to camps. Their open requests stay online until you remove '
          'them.',
      action: 'Block',
    );
    if (!confirmed || !context.mounted) return;
    await _setBlocked(context, reported.requesterId, blocked: true);
    if (context.mounted) showMessage(context, '${reported.requester} blocked');
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: context.read<Session>().blockedUsers,
    builder: (context, blockedUsers, _) {
      final isBlocked =
          blockedUsers.data?.any((user) => user.id == reported.requesterId) ??
          false;
      return InfoCard(
        title: 'Posted by ${reported.requester}',
        badge: '${reported.reportIds.length}',
        badgeColor: AppColors.warning,
        lines: [
          for (final reason in reported.reasons)
            InfoLine(Icons.flag, reason.label),
          InfoLine(
            Icons.info,
            reported.isOpen ? 'Still online' : 'No longer online',
          ),
          if (isBlocked) const InfoLine(Icons.block, 'This user is blocked'),
        ],
        actions: [
          if (reported.isOpen)
            ActionButton(
              label: 'Remove request',
              onPressed: () => _settle(context, remove: true),
            ),
          if (!isBlocked)
            ActionButton(
              label: 'Block user',
              outlined: true,
              onPressed: () => _block(context),
            ),
          ActionLink(
            label: 'Dismiss',
            onPressed: () => _settle(context, remove: false),
          ),
        ],
      );
    },
  );
}
