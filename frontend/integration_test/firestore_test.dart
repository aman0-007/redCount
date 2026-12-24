import 'dart:convert';

import 'package:blood_donor/core/backend/app_exception.dart';
import 'package:blood_donor/core/location/geo_location.dart';
import 'package:blood_donor/core/medical/medical_policy.dart';
import 'package:blood_donor/features/account/data/account_repository.dart';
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
  Future<void> initialize({
    String? clientId,
    String? serverClientId,
    String? nonce,
    String? hostedDomain,
  }) async {}

  @override
  Future<void> signOut() async {}
}

/// Streams may repeat an older value first, so this waits for the expected one.
Future<T> until<T>(Stream<T> stream, bool Function(T value) matches) =>
    stream.firstWhere(matches).timeout(const Duration(seconds: 10));

/// Each run uses its own accounts, so old data does not matter.
final _run = DateTime.now().millisecondsSinceEpoch;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  late AuthRepository auth;
  late AccountRepository account;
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
    account = AccountRepository(db, auth);
    donors = DonorRepository(db, auth);
    hospitals = HospitalRepository(db, auth);
    camps = CampRepository(db, donors);
    requests = RequestRepository(db, auth, donors);
    admin = AdminRepository(db);
  });

  String email(String name) => '$name$_run@gmail.com';
  Future<void> signUp(String name) async {
    await auth.signUp(email(name), _password);
    await _confirmEmail(auth.userId);
    expect(await auth.checkEmailVerified(), isTrue);
  }

  Future<void> signIn(String name) => auth.signIn(email(name), _password);
  Future<Donor> me([bool Function(Donor donor)? matches]) async =>
      (await until<Donor?>(
        donors.watch(auth.userId),
        (donor) => donor != null && (matches?.call(donor) ?? true),
      ))!;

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

  Future<void> register(
    String name, {
    int birthYear = 1995,
    bool checkEligibility = true,
  }) async {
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
    if (checkEligibility) {
      await donors.submitEligibility(await me(), healthy);
    }
  }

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
    await register('mover', checkEligibility: false);
    await donors.updateLocation(await me(), _mumbai, 'Sion');
    await me((donor) => donor.address == 'Sion');
    await donors.updatePhone(' 9000000009 ');
    await me((donor) => donor.phone == '9000000009');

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

    await register('unfit', checkEligibility: false);
    await expectLater(donors.requireMayDonate(), throwsA(isA<AppException>()));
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
    )).single;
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
    await camps.cancelApplication(camp, visitor);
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
    }) => camps.screen(
      camp,
      applicant,
      answers: {for (final q in ScreeningQuestion.values) q: yes.contains(q)},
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
    final record = (await admin.loadDonors()).singleWhere(
      (item) => item.donor.id == visitor,
    );
    expect(record.lastDonation, isNotNull);
  });

  test('request: post, accept, withdraw, confirm, cancel, report', () async {
    await register('patient');
    final patient = auth.userId;
    Future<void> post(int units) => requests.create(
      patientName: 'Patient $units',
      mobile: '9000000001',
      gender: 'Male',
      bloodGroup: 'A+',
      units: units,
      location: _mumbai,
      address: 'Ward 3',
      requiredBy: DateTime.now(),
    );
    Future<BloodRequest> mine(int units, RequestStatus status) async {
      bool matches(BloodRequest item) =>
          item.units == units && item.status == status;
      final found = await until(
        requests.watchMine(patient),
        (all) => all.any(matches),
      );
      return found.firstWhere(matches);
    }

    await post(1);
    await post(2);
    await post(3);
    await expectLater(post(4), throwsA(isA<AppException>()));
    final first = await mine(1, RequestStatus.open);
    final second = await mine(2, RequestStatus.open);
    final third = await mine(3, RequestStatus.open);
    expect((await requests.patient(first.id)).name, 'Patient 1');

    await requests.cancel(second.id);
    await mine(2, RequestStatus.cancelled);

    await register('child', birthYear: DateTime.now().year - 10);
    await expectLater(requests.accept(first.id), throwsA(isA<AppException>()));

    await register('giver');
    final giver = auth.userId;
    await until(
      requests.watchOpen(near: _mumbai),
      (found) => found.any((item) => item.id == first.id),
    );
    final farAway = await requests
        .watchOpen(near: const GeoLocation(28.6, 77.2))
        .first;
    expect(farAway.any((item) => item.id == first.id), isFalse);

    await expectLater(requests.patient(first.id), throwsA(isA<AppException>()));
    await requests.accept(first.id);
    expect((await requests.patient(first.id)).mobile, '9000000001');
    await requests.withdraw(first.id);
    await requests.accept(first.id);
    await requests.accept(third.id);
    await requests.report(third, ReportReason.money);
    await expectLater(requests.accept(second.id), throwsA(isA<AppException>()));

    await signIn('patient');
    await until(
      requests.watchDonors(first.id),
      (found) => found.any((item) => item.id == giver),
    );
    await requests.confirmDonation(first.id, giver);
    await mine(1, RequestStatus.fulfilled);

    await signIn('giver');
    await until(
      requests.watchResponses(giver),
      (found) => found.any((item) => item.hasDonated),
    );
    expect(await livesSaved(giver), 1);
    await expectLater(
      requests.withdraw(first.id),
      throwsA(isA<AppException>()),
    );
    await expectLater(admin.loadReports(), throwsA(isA<AppException>()));

    await signUp('moderator');
    await _makeAdmin(auth.userId);
    final report = (await admin.loadReports()).singleWhere(
      (item) => item.requestId == third.id,
    );
    expect(report.requester, 'patient$_run');
    await admin.settleReports(report, removeRequest: true);
    await admin.setBlocked(patient, blocked: true, adminId: auth.userId);
    expect(
      (await admin.loadBlockedUsers()).any((user) => user.id == patient),
      isTrue,
    );
    await signIn('patient');
    await mine(3, RequestStatus.cancelled);
    await expectLater(requests.accept(first.id), throwsA(isA<AppException>()));
  });

  test('nothing is shared before the email is confirmed', () async {
    await auth.signUp(email('unconfirmed'), _password);
    await expectLater(
      hospitals.register(name: 'X', location: _mumbai, address: 'Y'),
      throwsA(isA<AppException>()),
    );
  });

  test('deleting an account removes everything about its owner', () async {
    // A hospital with one camp, a donor who has donated to a request, applied
    // to the camp and posted a request that someone else accepted.
    await signUp('clinic');
    await hospitals.register(
      name: 'Clinic $_run',
      location: _mumbai,
      address: 'Sion',
    );
    final clinic = (await hospitals.watch(auth.userId).first)!;
    await signUp('boss');
    await _makeAdmin(auth.userId);
    await admin.setHospitalStatus(clinic.id, HospitalStatus.approved);
    await signIn('clinic');
    await camps.create(
      clinic,
      name: 'Last camp $_run',
      email: 'camp@gmail.com',
      contact: '9876543210',
      location: _mumbai,
      address: 'Hall',
      landmark: '',
      startsAt: DateTime.now().add(const Duration(days: 2)),
    );
    final camp = (await until(
      camps.watchForHospital(clinic.id),
      (found) => found.isNotEmpty,
    )).single;
    await camps.addWalkInDonor(
      camp,
      name: 'Walk-in',
      phone: '9123456780',
      birthDate: DateTime(1990),
      gender: 'Male',
      bloodGroup: 'B+',
    );

    Future<BloodRequest> post() async {
      await requests.create(
        patientName: 'Patient',
        mobile: '9000000001',
        gender: 'Male',
        bloodGroup: 'A+',
        units: 1,
        location: _mumbai,
        address: 'Ward 3',
        requiredBy: DateTime.now(),
      );
      return (await until(
        requests.watchMine(auth.userId),
        (found) => found.isNotEmpty,
      )).first;
    }

    await register('stays');
    final stays = auth.userId;
    final theirs = await post();
    await register('leaver');
    final leaver = auth.userId;
    final own = await post();
    await requests.accept(theirs.id);
    await camps.apply(camp);
    await signIn('stays');
    await requests.confirmDonation(theirs.id, leaver);
    await requests.accept(own.id);

    await signIn('leaver');
    await expectLater(
      account.deleteAccount(password: 'wrong'),
      throwsA(isA<AppException>()),
    );
    expect((await me()).id, leaver);
    expect(await account.deleteAccount(password: _password), isTrue);
    await expectLater(signIn('leaver'), throwsA(isA<AppException>()));
    expect(await _documentsAbout(leaver), isEmpty);

    await signIn('stays');
    expect((await me()).id, stays);
    await until(
      requests.watchMine(stays),
      (found) =>
          found.first.acceptedBy.isEmpty &&
          found.first.status == RequestStatus.fulfilled,
    );

    await signIn('clinic');
    expect(await account.deleteAccount(password: _password), isTrue);
    expect(await _documentsAbout(clinic.id), isEmpty);
  });
}

const _project = 'http://$_host:8080/v1/projects/';
String get _documents =>
    '$_project${DefaultFirebaseOptions.currentPlatform.projectId}'
    '/databases/(default)/documents';

/// The emulators accept the token "owner" as an administrator.
Future<Object?> _asOwner(String method, String url, Object body) async {
  final request = http.Request(method, Uri.parse(url))
    ..headers['Authorization'] = 'Bearer owner'
    ..headers['Content-Type'] = 'application/json'
    ..body = jsonEncode(body);
  final response = await http.Response.fromStream(await request.send());
  expect(response.statusCode, 200);
  return jsonDecode(response.body);
}

/// Every document, in any collection, whose path or content has this id.
Future<List<String>> _documentsAbout(String uid) async {
  final found = <String>[];
  for (final collection in [
    'donors',
    'donorDirectory',
    'hospitals',
    'camps',
    'applicants',
    'bloodRequests',
    'private',
    'responses',
    'requestSlots',
  ]) {
    final rows = await _asOwner('POST', '$_documents:runQuery', {
      'structuredQuery': {
        'from': [
          {'collectionId': collection, 'allDescendants': true},
        ],
      },
    }) as List;
    for (final row in rows) {
      if (jsonEncode(row).contains(uid)) found.add(jsonEncode(row));
    }
  }
  return found;
}

/// Does what `npm run admins -- add` does.
Future<void> _makeAdmin(String uid) => _asOwner(
  'PATCH',
  '$_documents/admins/$uid',
  {'fields': <String, Object>{}},
);

/// Does what opening the link in the email does.
Future<void> _confirmEmail(String uid) => _asOwner(
  'POST',
  'http://$_host:9099/identitytoolkit.googleapis.com/v1/projects/'
      '${DefaultFirebaseOptions.currentPlatform.projectId}/accounts:update',
  {'localId': uid, 'emailVerified': true},
);
