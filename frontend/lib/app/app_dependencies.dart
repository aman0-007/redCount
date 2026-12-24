import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/widgets.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:provider/provider.dart';

import '../core/connection.dart';
import '../core/excel_export.dart';
import '../core/location/location_service.dart';
import '../features/account/data/account_repository.dart';
import '../features/admin/data/admin_repository.dart';
import '../features/auth/data/auth_repository.dart';
import '../features/auth/presentation/account_type.dart';
import '../features/camps/data/camp_repository.dart';
import '../features/donors/data/donor_repository.dart';
import '../features/hospitals/data/hospital_repository.dart';
import '../features/requests/data/request_repository.dart';
import '../features/session/session.dart';

/// Makes the shared state ([Session]) and the repositories available to every
/// screen via `context.read`.
///
/// Tests pass their own; the app uses [AppDependencies.firebase].
class AppDependencies extends StatelessWidget {
  const AppDependencies({
    super.key,
    required this.auth,
    required this.account,
    required this.donors,
    required this.hospitals,
    required this.camps,
    required this.requests,
    required this.location,
    required this.connection,
    required this.admin,
    required this.export,
    required this.child,
  });

  factory AppDependencies.firebase({required Widget child}) {
    final db = FirebaseFirestore.instance;
    final auth = AuthRepository(FirebaseAuth.instance, GoogleSignIn.instance);
    final donors = DonorRepository(db, auth);
    return AppDependencies(
      auth: auth,
      account: AccountRepository(db, auth),
      donors: donors,
      hospitals: HospitalRepository(db, auth),
      camps: CampRepository(db, donors),
      requests: RequestRepository(db, auth, donors),
      location: LocationService(),
      connection: Connection(),
      admin: AdminRepository(db),
      export: ExcelExport(),
      child: child,
    );
  }

  final AuthRepository auth;
  final AccountRepository account;
  final DonorRepository donors;
  final HospitalRepository hospitals;
  final CampRepository camps;
  final RequestRepository requests;
  final LocationService location;
  final Connection connection;
  final AdminRepository admin;
  final ExcelExport export;
  final Widget child;

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      Provider.value(value: auth),
      Provider.value(value: account),
      Provider.value(value: donors),
      Provider.value(value: hospitals),
      Provider.value(value: camps),
      Provider.value(value: requests),
      Provider.value(value: location),
      Provider.value(value: connection),
      Provider.value(value: admin),
      Provider.value(value: export),
      Provider(
        create: (_) => Session(
          auth: auth,
          donors: donors,
          hospitals: hospitals,
          camps: camps,
          requests: requests,
          location: location,
          admin: admin,
        ),
        dispose: (_, session) => session.dispose(),
      ),
      ChangeNotifierProvider(create: (_) => AccountTypeChoice()),
    ],
    child: child,
  );
}
