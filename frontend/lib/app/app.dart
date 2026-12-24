import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';
import 'auth_gate.dart';
import 'offline_banner.dart';

class BloodDonationApp extends StatelessWidget {
  const BloodDonationApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    debugShowCheckedModeBanner: false,
    title: 'RedCount',
    theme: buildAppTheme(),
    builder: (_, child) => OfflineBanner(child: child!),
    home: const AuthGate(),
  );
}
