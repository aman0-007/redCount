import 'dart:async';

import 'package:blood_donor/app/app_dependencies.dart';
import 'package:blood_donor/core/connection.dart';
import 'package:blood_donor/core/excel_export.dart';
import 'package:blood_donor/core/location/geo_location.dart';
import 'package:blood_donor/core/location/location_service.dart';
import 'package:blood_donor/core/medical/medical_policy.dart';
import 'package:blood_donor/features/account/data/account_repository.dart';
import 'package:blood_donor/features/admin/data/admin_repository.dart';
import 'package:blood_donor/features/auth/data/auth_repository.dart';
import 'package:blood_donor/features/camps/data/camp.dart';
import 'package:blood_donor/features/camps/data/camp_repository.dart';
import 'package:blood_donor/features/donors/data/donor.dart';
import 'package:blood_donor/features/donors/data/donor_repository.dart';
import 'package:blood_donor/features/hospitals/data/hospital.dart';
import 'package:blood_donor/features/hospitals/data/hospital_repository.dart';
import 'package:blood_donor/features/requests/data/blood_request.dart';
import 'package:blood_donor/features/requests/data/request_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

const mumbai = GeoLocation(19.076, 72.8777);

Donor donor({
  Eligibility eligibility = Eligibility.pending,
  DateTime? checkedAt,
}) => Donor(
  id: 'me',
  name: 'Asha',
  email: 'asha@gmail.com',
  phone: '9876543210',
  birthDate: '1995-04-12',
  gender: 'Female',
  bloodGroup: 'O+',
  address: 'Chembur',
  location: mumbai,
  eligibility: eligibility,
  eligibilityCheckedAt: checkedAt,
);

Hospital hospital(HospitalStatus status) => Hospital(
  id: 'me',
  name: 'City Hospital',
  email: 'city@gmail.com',
  address: 'Sion',
  location: mumbai,
  status: status,
);

final camp = Camp(
  id: 'c1',
  hospitalId: 'h1',
  hospitalName: 'City Hospital',
  name: 'Winter camp',
  contact: '9876543210',
  address: 'Main hall',
  landmark: '',
  location: mumbai,
  startsAt: DateTime(2030, 1, 5, 9, 30),
  isOpen: true,
);

const applicant = Applicant(
  id: 'd1',
  name: 'Ravi',
  email: 'ravi@gmail.com',
  phone: '9123456780',
  birthDate: '1990-01-01',
  gender: 'Male',
  bloodGroup: 'B+',
  status: ApplicantStatus.pending,
);

BloodRequest bloodRequest(
  String id, {
  String bloodGroup = 'A+',
  String requesterId = 'other',
  List<String> acceptedBy = const [],
}) => BloodRequest(
  id: id,
  requesterId: requesterId,
  bloodGroup: bloodGroup,
  units: 2,
  unitsReceived: 0,
  location: mumbai,
  requiredBy: '2030-01-05',
  status: RequestStatus.open,
  acceptedBy: acceptedBy,
);

class FakeAuth extends Fake implements AuthRepository {
  FakeAuth([this.uid = 'me', this.emailVerified = true]);

  final String? uid;
  final bool emailVerified;

  @override
  bool get isEmailVerified => emailVerified;

  @override
  bool get hasPassword => true;

  @override
  String get email => 'asha@gmail.com';

  @override
  Future<bool> checkEmailVerified() async => emailVerified;

  @override
  Stream<String?> get userIds => Stream.value(uid);

  @override
  String get userId => uid!;

  @override
  Future<void> signOut() async {}
}

class FakeDonors extends Fake implements DonorRepository {
  FakeDonors({this.profile, this.watchError});

  final Donor? profile;
  final Object? watchError;
  EligibilityAnswers? submitted;

  @override
  Stream<Donor?> watch(String uid) =>
      watchError == null ? Stream.value(profile) : Stream.error(watchError!);

  @override
  Future<Eligibility> submitEligibility(
    Donor donor,
    EligibilityAnswers answers,
  ) async {
    submitted = answers;
    return Eligibility.eligible;
  }

  int searches = 0;

  @override
  Future<void> updateLocation(
    Donor donor,
    GeoLocation location,
    String address,
  ) async {}

  @override
  Future<List<DonorListing>> search(
    GeoLocation center, {
    String? bloodGroup,
  }) async {
    searches++;
    return const [
      DonorListing(name: 'Meera', bloodGroup: 'A+', location: mumbai),
      DonorListing(
        name: 'Kabir',
        bloodGroup: 'O-',
        location: GeoLocation(19.12, 72.9),
      ),
    ];
  }
}

class FakeHospitals extends Fake implements HospitalRepository {
  FakeHospitals([this.profile]);

  final Hospital? profile;

  @override
  Stream<Hospital?> watch(String uid) => Stream.value(profile);

  @override
  Stream<List<Hospital>> watchApproved() =>
      Stream.value([hospital(HospitalStatus.approved)]);
}

class FakeCamps extends Fake implements CampRepository {
  FakeCamps({this.outcomes = const [], this.applications = const []});

  final List<CampApplication> applications;

  /// Results of successive [screen] calls.
  final List<ScreeningOutcome> outcomes;
  final List<bool> reviewConfirmations = [];
  Map<ScreeningQuestion, bool>? answers;

  @override
  Stream<List<Camp>> watchOpen() => Stream.value([camp]);

  @override
  Stream<List<Camp>> watchForHospital(String hospitalId) =>
      Stream.value([camp]);

  @override
  Stream<List<Applicant>> watchApplicants(Camp camp) =>
      Stream.value(const [applicant]);

  /// How often the donor's applications were loaded.
  int applicationLoads = 0;

  @override
  Stream<List<CampApplication>> watchApplications(String donorId) {
    applicationLoads++;
    return Stream.value(applications);
  }

  final List<String> cancelled = [];

  @override
  Future<void> cancelApplication(Camp camp, String donorId) async =>
      cancelled.add(camp.path);

  @override
  Future<ScreeningOutcome> screen(
    Camp camp,
    Applicant applicant, {
    required Map<ScreeningQuestion, bool> answers,
    required String vesAutonomous,
    required String bdcSource,
    required String reference,
    required bool reviewConfirmed,
  }) async {
    this.answers = Map.of(answers);
    reviewConfirmations.add(reviewConfirmed);
    return outcomes[reviewConfirmations.length - 1];
  }
}

class FakeRequests extends Fake implements RequestRepository {
  FakeRequests({this.open = const [], this.mine = const []});

  final List<BloodRequest> open;
  final List<BloodRequest> mine;
  final List<String> accepted = [];

  @override
  Stream<List<BloodRequest>> watchOpen({GeoLocation? near}) =>
      Stream.value(open);

  @override
  Stream<List<BloodRequest>> watchMine(String uid) => Stream.value(mine);

  @override
  Stream<List<RequestResponse>> watchResponses(String donorId) => Stream.value([
    RequestResponse(
      requestId: 'old',
      hasDonated: true,
      donatedAt: DateTime(2020, 5, 4),
    ),
    const RequestResponse(requestId: 'old2', hasDonated: false),
  ]);

  @override
  Future<void> accept(String requestId) async => accepted.add(requestId);

  @override
  Future<PatientDetails> patient(String requestId) async => PatientDetails(
    name: 'Patient $requestId',
    gender: 'Male',
    mobile: '9000000001',
    address: 'Ward 3',
  );

  final List<String> withdrawn = [];
  final Map<String, ReportReason> reports = {};

  @override
  Future<void> withdraw(String requestId) async => withdrawn.add(requestId);

  @override
  Future<void> report(BloodRequest request, ReportReason reason) async =>
      reports[request.id] = reason;
}

class FakeLocation extends Fake implements LocationService {
  FakeLocation([this.problem]);

  /// Why the position is unknown. Asking solves it, unless it is [stubborn].
  LocationProblem? problem;
  bool stubborn = false;
  int asked = 0;
  int openedSettings = 0;

  @override
  Future<DevicePosition> find({required bool ask}) async {
    if (ask) {
      asked++;
      if (!stubborn) problem = null;
    }
    return problem == null
        ? const DevicePosition.found(mumbai)
        : DevicePosition.failed(problem!);
  }

  @override
  Future<void> openAppSettings() async => openedSettings++;

  @override
  Future<void> openLocationSettings() async => openedSettings++;

  @override
  Future<String> addressOf(GeoLocation location) async => 'Some street';

  @override
  Future<GeoLocation?> search(String text) async =>
      text == 'Pune' ? const GeoLocation(18.52, 73.86) : null;
}

class FakeConnection extends Fake implements Connection {
  FakeConnection([this.isOnline = const Stream.empty()]);

  @override
  final Stream<bool> isOnline;
}

class FakeAccount extends Fake implements AccountRepository {
  String? password;
  int deletions = 0;

  @override
  Future<bool> deleteAccount({String? password}) async {
    this.password = password;
    deletions++;
    return true;
  }
}

class FakeAdmin extends Fake implements AdminRepository {
  FakeAdmin({this.isAdmin = true});

  final bool isAdmin;
  final Map<String, HospitalStatus> changes = {};

  @override
  Stream<bool> watchIsAdmin(String uid) => Stream.value(isAdmin);

  @override
  Future<int> countDonors() async => 2;

  @override
  Future<List<DonorRecord>> loadDonors() async => [
    DonorRecord(donor(), DateTime(2024, 10, 20)),
    const DonorRecord(
      Donor(
        id: 'd2',
        name: 'Ravi',
        email: 'ravi@gmail.com',
        phone: '9123456780',
        birthDate: '1990-01-01',
        gender: 'Male',
        bloodGroup: 'B+',
        address: 'Sion',
        location: null,
        eligibility: Eligibility.pending,
      ),
      null,
    ),
  ];

  @override
  Stream<List<Hospital>> watchHospitals() => Stream.value([
    hospital(HospitalStatus.pending),
    const Hospital(
      id: 'h2',
      name: 'Red Bank',
      email: 'bank@gmail.com',
      address: 'Chembur',
      location: null,
      status: HospitalStatus.approved,
    ),
  ]);

  @override
  Future<void> setHospitalStatus(
    String hospitalId,
    HospitalStatus status,
  ) async => changes[hospitalId] = status;

  final List<String> settled = [];
  final Set<String> blocked = {};

  @override
  Future<List<ReportedRequest>> loadReports() async => [
    if (settled.isEmpty)
      const ReportedRequest(
        requestId: 'r1',
        requesterId: 'spammer',
        requester: 'Spam Sender',
        isOpen: true,
        reportIds: ['r1_a', 'r1_b'],
        reasons: {ReportReason.money},
      ),
  ];

  @override
  Future<void> settleReports(
    ReportedRequest reported, {
    required bool removeRequest,
  }) async => settled.add('${reported.requestId} $removeRequest');

  @override
  Future<List<BlockedUser>> loadBlockedUsers() async => [
    for (final uid in blocked) BlockedUser(uid, 'Spam Sender'),
  ];

  @override
  Future<void> setBlocked(
    String uid, {
    required bool blocked,
    required String adminId,
  }) async => blocked ? this.blocked.add(uid) : this.blocked.remove(uid);

  @override
  Future<List<CampSummary>> loadCamps(String hospitalId) async => [
    CampSummary(camp, 1),
  ];

  @override
  Future<List<Applicant>> loadCampDonors(Camp camp) async => const [applicant];
}

class FakeExport extends Fake implements ExcelExport {
  String? fileName;
  List<List<String>>? rows;

  @override
  Future<void> share({
    required String fileName,
    required List<String> headers,
    required List<List<String>> rows,
  }) async {
    this.fileName = fileName;
    this.rows = rows;
  }
}

Widget withFakes(
  Widget child, {
  AuthRepository? auth,
  LocationService? location,
  Connection? connection,
  AccountRepository? account,
  DonorRepository? donors,
  HospitalRepository? hospitals,
  CampRepository? camps,
  RequestRepository? requests,
  AdminRepository? admin,
  ExcelExport? export,
}) => AppDependencies(
  auth: auth ?? FakeAuth(),
  account: account ?? FakeAccount(),
  donors: donors ?? FakeDonors(),
  hospitals: hospitals ?? FakeHospitals(),
  camps: camps ?? FakeCamps(),
  requests: requests ?? FakeRequests(),
  location: location ?? FakeLocation(),
  connection: connection ?? FakeConnection(),
  admin: admin ?? FakeAdmin(isAdmin: false),
  export: export ?? FakeExport(),
  child: child,
);

/// Lets animations finish. `pumpAndSettle` cannot be used while a dialog is
/// open, because the button behind it keeps showing its progress spinner.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
