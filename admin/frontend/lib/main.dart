import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'app/app.dart';
import 'core/excel_export.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/donors/data/donor_repository.dart';
import 'features/hospitals/data/hospital_repository.dart';
import 'firebase_options.dart';

/// Run with `--dart-define=EMULATOR_HOST=10.0.2.2` (Android emulator) or
/// `localhost` to use the local Firebase emulators instead of production.
const _emulatorHost = String.fromEnvironment('EMULATOR_HOST');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  final db = FirebaseFirestore.instance;
  if (_emulatorHost.isNotEmpty) {
    await FirebaseAuth.instance.useAuthEmulator(_emulatorHost, 9099);
    db.useFirestoreEmulator(_emulatorHost, 8080);
  }
  runApp(AdminApp(
    auth: AuthRepository(FirebaseAuth.instance, db),
    donors: DonorRepository(db),
    hospitals: HospitalRepository(db),
    export: ExcelExport(),
  ));
}
