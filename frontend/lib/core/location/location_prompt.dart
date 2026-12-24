import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../features/session/session.dart';
import '../theme/app_theme.dart';
import 'location_service.dart';

extension LocationProblemText on LocationProblem {
  String get title => switch (this) {
    LocationProblem.off => 'Location is off',
    LocationProblem.denied => 'Location is not allowed',
    LocationProblem.blocked => 'Location is blocked',
    LocationProblem.notFound => 'Your location was not found',
  };

  String get hint => switch (this) {
    LocationProblem.off => 'Turn it on to see how far away places are.',
    LocationProblem.denied => 'Allow it to see how far away places are.',
    LocationProblem.blocked =>
      'In the settings, open Permissions and allow Location.',
    LocationProblem.notFound => 'It works best near a window or outside.',
  };

  String get action => switch (this) {
    LocationProblem.off => 'Turn on',
    LocationProblem.denied => 'Allow',
    LocationProblem.blocked => 'Settings',
    LocationProblem.notFound => 'Try again',
  };
}

/// Helps the user to solve [problem]: asks, or opens the right settings page.
Future<void> fixLocation(BuildContext context, LocationProblem problem) async {
  final service = context.read<LocationService>();
  if (problem == LocationProblem.blocked) return service.openAppSettings();

  final messenger = ScaffoldMessenger.of(context);
  final result = await context.read<Session>().locate();
  if (result.problem != LocationProblem.off) return;
  // They said no, or this phone cannot show the question.
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: const Text('Location is still off'),
        action: SnackBarAction(
          label: 'Settings',
          onPressed: service.openLocationSettings,
        ),
      ),
    );
}

/// Tells why distances are missing, with a button to fix it. Shows nothing when
/// the position is known.
class LocationBanner extends StatefulWidget {
  const LocationBanner({super.key});

  @override
  State<LocationBanner> createState() => _LocationBannerState();
}

class _LocationBannerState extends State<LocationBanner> {
  late final Session _session = context.read<Session>();
  late final AppLifecycleListener _lifecycle;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    // The user may come back from the settings with location switched on.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        if (_session.position.value.data?.problem != null) {
          _session.recheckLocation();
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _fix(LocationProblem problem) async {
    setState(() => _busy = true);
    await fixLocation(context, problem);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _session.position,
    builder: (context, position, _) {
      final problem = position.data?.problem;
      return AnimatedSize(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.topCenter,
        child: problem == null
            ? const SizedBox(width: double.infinity)
            : _banner(problem),
      );
    },
  );

  Widget _banner(LocationProblem problem) => Card(
    margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
    color: AppColors.tint,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      child: Row(
        children: [
          const Icon(Icons.location_off, color: AppColors.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  problem.title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  problem.hint,
                  style: const TextStyle(color: AppColors.muted, fontSize: 13),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: _busy ? null : () => _fix(problem),
            child: Text(_busy ? 'Wait…' : problem.action),
          ),
        ],
      ),
    ),
  );
}
