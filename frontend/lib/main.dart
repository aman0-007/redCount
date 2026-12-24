import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'app/app.dart';
import 'app/app_dependencies.dart';
import 'firebase_options.dart';

/// Run with `--dart-define=EMULATOR_HOST=10.0.2.2` (Android emulator) or
/// `localhost` to use the local Firebase emulators instead of production.
const _emulatorHost = String.fromEnvironment('EMULATOR_HOST');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  if (_emulatorHost.isNotEmpty) {
    await FirebaseAuth.instance.useAuthEmulator(_emulatorHost, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(_emulatorHost, 8080);
  }
  _reportCrashes();
  runApp(AppDependencies.firebase(child: const BloodDonationApp()));
}

/// Sends crashes of released apps to Firebase Crashlytics. They hold no name,
/// email or user id; keep it that way, the privacy policy promises it.
void _reportCrashes() {
  if (!kReleaseMode || kIsWeb) return;
  final crashlytics = FirebaseCrashlytics.instance;
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    crashlytics.recordFlutterError(details);
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    crashlytics.recordError(error, stack, fatal: true);
    return true;
  };
}
