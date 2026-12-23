import 'dart:convert';

import 'package:blood_donor/core/backend/app_exception.dart';
import 'package:blood_donor/core/location/geo_location.dart';
import 'package:blood_donor/core/medical/medical_policy.dart';
import 'package:blood_donor/features/admin/data/admin_repository.dart';
import 'package:blood_donor/features/auth/data/auth_repository.dart';
import 'package:blood_donor/features/camps/data/camp.dart';
import 'package:blood_donor/features/camps/data/camp_repository.dart';
import 'package:blood_donor/features/donors/data/donation_history.dart';
import 'package:blood_donor/features/donors/data/donor.dart';
import 'package:blood_donor/features/donors/data/donor_repository.dart';
import 'package:blood_donor/features/hospitals/data/hospital.dart';
import 'package:blood_donor/features/hospitals/data/hospital_repository.dart';
import 'package:blood_donor/features/requests/data/blood_request.dart';
import 'package:blood_donor/features/requests/data/request_repository.dart';
import 'package:blood_donor/firebase_options.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:integration_test/integration_test.dart';

/// Runs every write of the app against the real security rules, in the local
/// Firebase emulators. See "Tests" in the README.
const _host = String.fromEnvironment('EMULATOR_HOST');

const _password = 'Abcdef1!';
const _mumbai = GeoLocation(19.0761, 72.8774);

class _NoGoogle extends Fake implements GoogleSignIn {
  @override
  Future<GoogleSignInAccount?> signOut() async => null;
}

/// Streams may repeat an older value first, so this waits for the expected one.
Future<T> until<T>(Stream<T> stream, bool Function(T value) matches) =>
    stream.firstWhere(matches).timeout(const Duration(seconds: 10));

/// Each run uses its own accounts, so old data does not matter.
final _run = DateTime.now().millisecondsSinceEpoch;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AuthRepository auth;
  late DonorRepository donors;
  late HospitalRepository hospitals;
  late CampRepository camps;
  late RequestRepository requests;
  late AdminRepository admin;

  setUpAll(() async {
    if (_host.isEmpty) fail('Set EMULATOR_HOST, see the README');
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await FirebaseAuth.instance.useAuthEmulator(_host, 9099);
    final db = FirebaseFirestore.instance..useFirestoreEmulator(_host, 8080);
    auth = AuthRepository(FirebaseAuth.instance, _NoGoogle());
    donors = DonorRepository(db, auth);
    hospitals = HospitalRepository(db, auth);
    camps = CampRepository(db, donors);
    requests = RequestRepository(db, auth, donors);
    admin = AdminRepository(db);
  });

  String email(String name) => '$name$_run@gmail.com';
  Future<void> signUp(String name) => auth.signUp(email(name), _password);
  Future<void> signIn(String name) => auth.signIn(email(name), _password);
  Future<Donor> me([bool Function(Donor donor)? matches]) async =>
      (await until<Donor?>(
        donors.watch(auth.userId),
        (donor) => donor != null && (matches?.call(donor) ?? true),
      ))!;

  Future<void> register(String name, {int birthYear = 1995}) async {
    await signUp(name);
    await donors.register(
      name: ' $name$_run ',
      phone: '9876543210',
      birthDate: DateTime(birthYear, 4, 12),
      gender: 'Female',
      bloodGroup: 'O+',
      location: _mumbai,
      address: 'Chembur',
    );
  }

  const healthy = EligibilityAnswers(
    underweight: false,
    hasListedCondition: false,
    recentTattoo: false,
    recentImmunisation: false,
  );
  const tattooed = EligibilityAnswers(
    underweight: false,
    hasListedCondition: false,
    recentTattoo: true,
    recentImmunisation: false,
  );

  /// Must be called by someone else: donors do not find themselves.
  Future<bool> isListed(String name) async {
    final found = await donors.search(_mumbai, bloodGroup: 'O+');
    return found.any((donor) => donor.name == name);
  }

  Future<int> livesSaved(String uid) async => DonationHistory.of(
        await camps.watchApplications(uid).first,
        await requests.watchResponses(uid).first,
      ).count;

  test('donor: register, move and check eligibility', () async {
    final name = 'mover$_run';
    await register('mover');
    await donors.updateLocation(await me(), _mumbai, 'Sion');
    await me((donor) => donor.address == 'Sion');

    final before = await me();
    expect(
      await donors.submitEligibility(before, healthy),
      Eligibility.eligible,
    );
    final checked = await me((donor) => donor.eligibilityCheckedAt != null);
    expect(checked.eligibility, Eligibility.eligible);
    expect(checked.nextSelfCheck, isNotNull);
    expect(await isListed(name), isFalse, reason: 'found themselves');
    // Once refused by the app, and once by the security rules.
    for (final donor in [checked, before]) {
      await expectLater(
        donors.submitEligibility(donor, tattooed),
        throwsA(isA<AppException>()),
      );
    }

    await register('unfit');
    expect(await isListed(name), isTrue);
    expect(
      await donors.submitEligibility(await me(), tattooed),
      Eligibility.notEligible,
    );
    await expectLater(donors.requireMayDonate(), throwsA(isA<AppException>()));
    await signIn('mover');
    expect(await isListed('unfit$_run'), isFalse);
  });

  test('camp: approval, applying, walk-ins, screening and closing', () async {
    await signUp('hospital');
    await hospitals.register(
      name: 'City $_run',
      location: _mumbai,
      address: 'Sion',
    );
    final waiting = (await hospitals.watch(auth.userId).first)!;
    expect(waiting.status, HospitalStatus.pending);

    Future<void> createCamp() => camps.create(
          waiting,
          name: 'Camp $_run',
          email: 'camp@gmail.com',
          contact: '9876543210',
          location: _mumbai,
          address: 'Main hall',
          landmark: '',
          startsAt: DateTime.now().add(const Duration(days: 1)),
        );
    await expectLater(createCamp(), throwsA(isA<AppException>()));
    await expectLater(
      admin.setHospitalStatus(waiting.id, HospitalStatus.approved),
      throwsA(isA<AppException>()),
    );

    await signUp('admin');
    expect(await admin.watchIsAdmin(auth.userId).first, isFalse);
    await _makeAdmin(auth.userId);
    await until(admin.watchIsAdmin(auth.userId), (isAdmin) => isAdmin);
    expect(await auth.checkEmailVerified(), isTrue);
    await until(
      admin.watchHospitals(),
      (found) => found.any((item) => item.id == waiting.id),
    );
    await admin.setHospitalStatus(waiting.id, HospitalStatus.approved);

    await signIn('hospital');
    await createCamp();
    await until(
      hospitals.watchApproved(),
      (found) => found.any((item) => item.id == waiting.id),
    );
    final camp = (await until(
      camps.watchForHospital(waiting.id),
      (found) => found.isNotEmpty,
    ))
        .single;
    await camps.addWalkInDonor(
      camp,
      name: 'Walk-in',
      phone: '9123456780',
      birthDate: DateTime(1990),
      gender: 'Male',
      bloodGroup: 'B+',
    );

    await register('visitor');
    final visitor = auth.userId;
    await until(
      camps.watchOpen(),
      (found) => found.any((item) => item.path == camp.path),
    );
    await camps.apply(camp);
    await until(
      camps.watchApplications(visitor),
      (found) => found.any((item) => item.campPath == camp.path),
    );
    expect(await livesSaved(visitor), 0);

    await signIn('hospital');
    final applicants = await until(
      camps.watchApplicants(camp),
      (found) => found.length == 2,
    );
    Future<ScreeningOutcome> screen(
      Applicant applicant,
      Set<ScreeningQuestion> yes, {
      bool reviewConfirmed = false,
    }) =>
        camps.screen(
          camp,
          applicant,
          answers: {
            for (final q in ScreeningQuestion.values) q: yes.contains(q),
          },
          vesAutonomous: '',
          bdcSource: '',
          reference: '',
          reviewConfirmed: reviewConfirmed,
        );
    final applied = applicants.singleWhere((item) => item.id == visitor);
    final walkIn = applicants.singleWhere((item) => item.id != visitor);
    const diabetes = {ScreeningQuestion.hasDiabetes};
    expect(await screen(applied, diabetes), ScreeningOutcome.needsReview);
    expect(
      await screen(applied, diabetes, reviewConfirmed: true),
      ScreeningOutcome.accepted,
    );
    expect(
      await screen(walkIn, {ScreeningQuestion.hivPositive}),
      ScreeningOutcome.rejected,
    );
    await camps.close(camp);

    await signIn('visitor');
    await until(
      camps.watchApplications(visitor),
      (found) => found.any((item) => item.status == ApplicantStatus.accepted),
    );
    expect(await livesSaved(visitor), 1);
    await expectLater(camps.apply(camp), throwsA(isA<AppException>()));
    await expectLater(admin.loadDonors(), throwsA(isA<AppException>()));

    await signIn('admin');
    final summary = (await admin.loadCamps(waiting.id)).single;
    expect(summary.donorCount, 2);
    expect(await admin.loadCampDonors(summary.camp), hasLength(2));
    expect(await admin.countDonors(), greaterThan(0));
    final record = (await admin.loadDonors())
        .singleWhere((item) => item.donor.id == visitor);
    expect(record.lastDonation, isNotNull);
  });

  test('request: post, accept, confirm and cancel', () async {
    await register('patient');
    final patient = auth.userId;
    Future<void> post(String name) => requests.create(
          patientName: name,
          mobile: '9000000001',
          gender: 'Male',
          bloodGroup: 'A+',
          units: 1,
          location: _mumbai,
          address: 'Ward 3',
          requiredBy: DateTime.now(),
        );
    Future<BloodRequest> mine(String name, RequestStatus status) async {
      bool matches(BloodRequest item) =>
          item.patientName == name && item.status == status;
      final found = await until(
        requests.watchMine(patient),
        (all) => all.any(matches),
      );
      return found.firstWhere(matches);
    }

    await post('First');
    await post('Second');
    final first = await mine('First', RequestStatus.open);
    final second = await mine('Second', RequestStatus.open);

    await requests.cancel(second.id);
    await mine('Second', RequestStatus.cancelled);

    await register('child', birthYear: DateTime.now().year - 10);
    await expectLater(
      requests.accept(first.id),
      throwsA(isA<AppException>()),
    );

    await register('giver');
    final giver = auth.userId;
    await until(
      requests.watchOpen(),
      (found) => found.any((item) => item.id == first.id),
    );
    await requests.accept(first.id);
    expect(await requests.contactNumber(first.id), '9000000001');
    await expectLater(
      requests.accept(second.id),
      throwsA(isA<AppException>()),
    );

    await signIn('patient');
    await until(
      requests.watchDonors(first.id),
      (found) => found.any((item) => item.id == giver),
    );
    await requests.confirmDonation(first.id, giver);
    await mine('First', RequestStatus.fulfilled);

    await signIn('giver');
    await until(
      requests.watchResponses(giver),
      (found) => found.any((item) => item.hasDonated),
    );
    expect(await livesSaved(giver), 1);
  });
}

/// Does what `npm run admins -- add` does, and confirms the email. The
/// emulators accept the token "owner" as an administrator.
Future<void> _makeAdmin(String uid) async {
  final project = DefaultFirebaseOptions.currentPlatform.projectId;
  Future<void> send(String method, String url, Object body) async {
    final request = http.Request(method, Uri.parse('http://$_host:$url'))
      ..headers['Authorization'] = 'Bearer owner'
      ..headers['Content-Type'] = 'application/json'
      ..body = jsonEncode(body);
    expect((await request.send()).statusCode, 200);
  }

  await send(
    'PATCH',
    '8080/v1/projects/$project/databases/(default)/documents/admins/$uid',
    {'fields': <String, Object>{}},
  );
  await send(
    'POST',
    '9099/identitytoolkit.googleapis.com/v1/projects/$project/accounts:update',
    {'localId': uid, 'emailVerified': true},
  );
}
