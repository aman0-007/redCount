import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:provider/provider.dart';

import '../core/backend/backend_client.dart';
import '../core/location/location_service.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/camps/data/camp_repository.dart';
import '../features/donors/data/donor_repository.dart';
import '../features/hospitals/data/hospital_repository.dart';
import '../features/requests/data/request_repository.dart';

/// Makes the repositories available to every screen via `context.read`.
/// Tests pass their own; the app uses [AppDependencies.firebase].
class AppDependencies extends StatelessWidget {
  const AppDependencies({
    super.key,
    required this.auth,
    required this.donors,
    required this.hospitals,
    required this.camps,
    required this.requests,
    required this.location,
    required this.child,
  });

  factory AppDependencies.firebase({required Widget child}) {
    final db = FirebaseFirestore.instance;
    final backend = BackendClient(FirebaseFunctions.instance);
    return AppDependencies(
      auth: AuthRepository(FirebaseAuth.instance, GoogleSignIn()),
      donors: DonorRepository(db, backend),
      hospitals: HospitalRepository(db, backend),
      camps: CampRepository(db, backend),
      requests: RequestRepository(db, backend),
      location: LocationService(),
      child: child,
    );
  }

  final AuthRepository auth;
  final DonorRepository donors;
  final HospitalRepository hospitals;
  final CampRepository camps;
  final RequestRepository requests;
  final LocationService location;
  final Widget child;

  @override
  Widget build(BuildContext context) => MultiProvider(
        providers: [
          Provider.value(value: auth),
          Provider.value(value: donors),
          Provider.value(value: hospitals),
          Provider.value(value: camps),
          Provider.value(value: requests),
          Provider.value(value: location),
        ],
        child: child,
      );
}
