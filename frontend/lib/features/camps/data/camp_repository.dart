import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/backend/app_exception.dart';
import '../../../core/backend/firestore_write.dart';
import '../../../core/location/geo_location.dart';
import '../../../core/medical/medical_policy.dart';
import '../../../core/utils/dates.dart';
import '../../donors/data/donor_repository.dart';
import '../../hospitals/data/hospital.dart';
import 'camp.dart';

class CampRepository {
  CampRepository(this._db, this._donors);

  final FirebaseFirestore _db;
  final DonorRepository _donors;

  /// Open camps of every hospital, soonest first.
  Stream<List<Camp>> watchOpen() => _db
      .collectionGroup('camps')
      .where('status', isEqualTo: 'open')
      // Hospitals may forget to close a camp, so older ones are left out.
      .where(
        'startsAt',
        isGreaterThan: Timestamp.fromDate(
          DateTime.now().subtract(const Duration(days: 1)),
        ),
      )
      .orderBy('startsAt')
      .limit(100)
      .snapshots()
      .map(_toCamps);

  /// All camps of one hospital, newest first.
  Stream<List<Camp>> watchForHospital(String hospitalId) => _db
      .collection('hospitals')
      .doc(hospitalId)
      .collection('camps')
      .orderBy('startsAt', descending: true)
      .snapshots()
      .map(_toCamps);

  Stream<List<Applicant>> watchApplicants(Camp camp) => _applicants(camp)
      .snapshots()
      .map(
        (snapshot) => [
          for (final doc in snapshot.docs)
            Applicant.fromMap(doc.id, doc.data()),
        ],
      );

  /// Everything the donor has applied to, at any camp.
  Stream<List<CampApplication>> watchApplications(String donorId) => _db
      .collectionGroup('applicants')
      .where('donorId', isEqualTo: donorId)
      .snapshots()
      .map(
        (snapshot) => [
          for (final doc in snapshot.docs)
            CampApplication.fromMap(
              doc.reference.parent.parent!.path,
              doc.data(),
            ),
        ],
      );

  Future<void> create(
    Hospital hospital, {
    required String name,
    required String email,
    required String contact,
    required GeoLocation location,
    required String address,
    required String landmark,
    required DateTime startsAt,
  }) async {
    if (startsAt.isBefore(DateTime.now())) {
      throw const AppException('Choose a start time in the future.');
    }
    await firestoreWrite(_db, (transaction) async {
      final camps = _db
          .collection('hospitals')
          .doc(hospital.id)
          .collection('camps');
      transaction.set(camps.doc(), {
        'name': name.trim(),
        'hospitalId': hospital.id,
        'hospitalName': hospital.name,
        'email': email.trim(),
        'contact': contact.trim(),
        'address': address.trim(),
        'landmark': landmark.trim(),
        'location': location.toFirestore(),
        'startsAt': Timestamp.fromDate(startsAt),
        'status': 'open',
      });
    });
  }

  Future<void> close(Camp camp) => firestoreWrite(_db, (transaction) async {
    transaction.update(_db.doc(camp.path), {'status': 'closed'});
  });

  Future<void> apply(Camp camp) async {
    final donor = await _donors.requireMayDonate();
    await firestoreWrite(_db, (transaction) async {
      transaction.set(_applicants(camp).doc(donor.id), {
        'donorId': donor.id,
        'name': donor.name,
        'email': donor.email,
        'phone': donor.phone,
        'birthDate': donor.birthDate,
        'gender': donor.gender,
        'bloodGroup': donor.bloodGroup,
        'status': ApplicantStatus.pending.name,
        'appliedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Possible until the hospital has screened the donor.
  Future<void> cancelApplication(Camp camp, String donorId) =>
      firestoreWrite(_db, (transaction) async {
        transaction.delete(_applicants(camp).doc(donorId));
      });

  /// Adds someone who has no account in the app.
  Future<void> addWalkInDonor(
    Camp camp, {
    required String name,
    required String phone,
    required DateTime birthDate,
    required String gender,
    required String bloodGroup,
  }) async {
    if (!isOldEnough(toIsoDate(birthDate), DateTime.now())) {
      throw const AppException(
        'Donors must be at least $minimumDonorAge years old.',
      );
    }
    await firestoreWrite(_db, (transaction) async {
      transaction.set(_applicants(camp).doc(), {
        'donorId': null,
        'name': name.trim(),
        'email': '',
        'phone': phone.trim(),
        'birthDate': toIsoDate(birthDate),
        'gender': gender,
        'bloodGroup': bloodGroup,
        'status': ApplicantStatus.pending.name,
        'appliedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Saves the result, unless it is [ScreeningOutcome.needsReview].
  Future<ScreeningOutcome> screen(
    Camp camp,
    Applicant applicant, {
    required Map<ScreeningQuestion, bool> answers,
    required String vesAutonomous,
    required String bdcSource,
    required String reference,
    required bool reviewConfirmed,
  }) async {
    final outcome = screeningOutcome(answers, reviewConfirmed: reviewConfirmed);
    if (outcome == ScreeningOutcome.needsReview) return outcome;
    await firestoreWrite(_db, (transaction) async {
      transaction.update(_applicants(camp).doc(applicant.id), {
        'status': outcome.name,
        'answers': {
          for (final entry in answers.entries) entry.key.name: entry.value,
        },
        'details': {
          'vesAutonomous': vesAutonomous.trim(),
          'bdcSource': bdcSource.trim(),
          'reference': reference.trim(),
        },
        'reviewConfirmed': reviewConfirmed,
        'screenedAt': FieldValue.serverTimestamp(),
      });
    });
    return outcome;
  }

  CollectionReference<Map<String, dynamic>> _applicants(Camp camp) =>
      _db.doc(camp.path).collection('applicants');

  static List<Camp> _toCamps(QuerySnapshot<Map<String, dynamic>> snapshot) => [
    for (final doc in snapshot.docs) Camp.fromMap(doc.id, doc.data()),
  ];
}
