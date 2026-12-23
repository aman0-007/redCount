import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../core/excel_export.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/donors/data/donor_repository.dart';
import '../features/hospitals/data/hospital_repository.dart';
import 'admin_gate.dart';

class AdminApp extends StatelessWidget {
  const AdminApp({
    super.key,
    required this.auth,
    required this.donors,
    required this.hospitals,
    required this.export,
  });

  final AuthRepository auth;
  final DonorRepository donors;
  final HospitalRepository hospitals;
  final ExcelExport export;

  @override
  Widget build(BuildContext context) => MultiProvider(
        providers: [
          Provider.value(value: auth),
          Provider.value(value: donors),
          Provider.value(value: hospitals),
          Provider.value(value: export),
        ],
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Red Count Admin',
          theme: buildAppTheme(),
          home: const AdminGate(),
        ),
      );
}
