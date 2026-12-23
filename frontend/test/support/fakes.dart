import 'dart:async';

import 'package:blood_donor/app/app_dependencies.dart';
import 'package:blood_donor/core/backend/backend_client.dart';
import 'package:blood_donor/core/location/geo_location.dart';
import 'package:blood_donor/core/location/location_service.dart';
import 'package:blood_donor/features/auth/data/auth_repository.dart';
import 'package:blood_donor/features/camps/data/camp.dart';
import 'package:blood_donor/features/camps/data/camp_repository.dart';
import 'package:blood_donor/features/donors/data/donor.dart';
import 'package:blood_donor/features/donors/data/donor_repository.dart';
import 'package:blood_donor/features/hospitals/data/hospital.dart';
import 'package:blood_donor/features/hospitals/data/hospital_repository.dart';
import 'package:blood_donor/features/requests/data/blood_request.dart';
import 'package:blood_donor/features/requests/data/request_repository.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const mumbai = GeoLocation(19.076, 72.8777);

Donor donor({Eligibility eligibility = Eligibility.pending}) => Donor(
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
      livesSaved: 2,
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
  String requesterId = 'other',
  List<String> acceptedBy = const [],
}) =>
    BloodRequest(
      id: id,
      requesterId: requesterId,
      patientName: 'Patient $id',
      gender: 'Male',
      bloodGroup: 'A+',
      units: 2,
      unitsReceived: 0,
      address: 'Ward 3',
      location: mumbai,
      requiredBy: '2030-01-05',
      status: RequestStatus.open,
      acceptedBy: acceptedBy,
    );

class FakeAuth extends Fake implements AuthRepository {
  FakeAuth([this.uid = 'me']);

  final String? uid;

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
  Future<Eligibility> submitEligibility(EligibilityAnswers answers) async {
    submitted = answers;
    return Eligibility.eligible;
  }

  @override
  Future<List<DonorListing>> search(
    GeoLocation center, {
    String? bloodGroup,
  }) async =>
      const [
        DonorListing(name: 'Meera', bloodGroup: 'A+', location: mumbai),
        DonorListing(
          name: 'Kabir',
          bloodGroup: 'O-',
          location: GeoLocation(19.12, 72.9),
        ),
      ];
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
  FakeCamps({this.outcomes = const []});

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

  @override
  Stream<Set<String>> watchDonationIds(String donorId) =>
      Stream.value(const {});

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
  Stream<List<BloodRequest>> watchOpen() => Stream.value(open);

  @override
  Stream<List<BloodRequest>> watchMine(String uid) => Stream.value(mine);

  @override
  Future<void> accept(String requestId) async => accepted.add(requestId);

  @override
  Future<String> contactNumber(String requestId) async => '9000000001';
}

class FakeLocation extends Fake implements LocationService {
  @override
  Future<GeoLocation?> current() async => mumbai;
}

/// Records calls instead of sending them.
class RecordingBackend extends Fake implements BackendClient {
  final Map<String, Map<String, dynamic>> calls = {};

  @override
  Future<Map<String, dynamic>> call(
    String name, [
    Map<String, dynamic> data = const {},
  ]) async {
    calls[name] = data;
    return {'eligibility': 'eligible', 'outcome': 'accepted'};
  }
}

class UnusedFirestore extends Fake implements FirebaseFirestore {}

Widget withFakes(
  Widget child, {
  AuthRepository? auth,
  DonorRepository? donors,
  HospitalRepository? hospitals,
  CampRepository? camps,
  RequestRepository? requests,
}) =>
    AppDependencies(
      auth: auth ?? FakeAuth(),
      donors: donors ?? FakeDonors(),
      hospitals: hospitals ?? FakeHospitals(),
      camps: camps ?? FakeCamps(),
      requests: requests ?? FakeRequests(),
      location: FakeLocation(),
      child: child,
    );

/// Lets animations finish. `pumpAndSettle` cannot be used while a dialog is
/// open, because the button behind it keeps showing its progress spinner.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}
