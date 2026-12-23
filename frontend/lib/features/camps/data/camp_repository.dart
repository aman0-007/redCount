import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/backend/backend_client.dart';
import '../../../core/location/geo_location.dart';
import '../../../core/utils/dates.dart';
import 'camp.dart';

class CampRepository {
  CampRepository(this._db, this._backend);

  final FirebaseFirestore _db;
  final BackendClient _backend;

  /// Open camps of every hospital, soonest first.
  Stream<List<Camp>> watchOpen() => _db
      .collectionGroup('camps')
      .where('status', isEqualTo: 'open')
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

  Stream<List<Applicant>> watchApplicants(Camp camp) => _db
      .collection('hospitals')
      .doc(camp.hospitalId)
      .collection('camps')
      .doc(camp.id)
      .collection('applicants')
      .snapshots()
      .map((snapshot) => [
            for (final doc in snapshot.docs)
              Applicant.fromMap(doc.id, doc.data()),
          ]);

  /// Ids of camps and requests the donor has applied or donated to.
  Stream<Set<String>> watchDonationIds(String donorId) => _db
      .collection('donors')
      .doc(donorId)
      .collection('donations')
      .snapshots()
      .map((snapshot) => {for (final doc in snapshot.docs) doc.id});

  Future<void> create({
    required String name,
    required String email,
    required String contact,
    required GeoLocation location,
    required String address,
    required String landmark,
    required DateTime startsAt,
  }) =>
      _backend.call('createCamp', {
        'name': name,
        'email': email,
        'contact': contact,
        'location': location.toJson(),
        'address': address,
        'landmark': landmark,
        'startsAt': startsAt.toUtc().toIso8601String(),
      });

  Future<void> close(Camp camp) =>
      _backend.call('closeCamp', {'campId': camp.id});

  Future<void> apply(Camp camp) => _backend.call('applyToCamp', {
        'hospitalId': camp.hospitalId,
        'campId': camp.id,
      });

  Future<void> addWalkInDonor(
    Camp camp, {
    required String name,
    required String email,
    required String phone,
    required DateTime birthDate,
    required String gender,
    required String bloodGroup,
  }) =>
      _backend.call('addWalkInDonor', {
        'campId': camp.id,
        'name': name,
        'email': email,
        'phone': phone,
        'birthDate': toIsoDate(birthDate),
        'gender': gender,
        'bloodGroup': bloodGroup,
      });

  Future<ScreeningOutcome> screen(
    Camp camp,
    Applicant applicant, {
    required Map<ScreeningQuestion, bool> answers,
    required String vesAutonomous,
    required String bdcSource,
    required String reference,
    required bool reviewConfirmed,
  }) async {
    final result = await _backend.call('screenDonor', {
      'campId': camp.id,
      'donorId': applicant.id,
      'reviewConfirmed': reviewConfirmed,
      'answers': {
        for (final entry in answers.entries) entry.key.name: entry.value,
      },
      'details': {
        'vesAutonomous': vesAutonomous,
        'bdcSource': bdcSource,
        'reference': reference,
      },
    });
    return ScreeningOutcome.values.byName(result['outcome'] as String);
  }

  static List<Camp> _toCamps(QuerySnapshot<Map<String, dynamic>> snapshot) =>
      [for (final doc in snapshot.docs) Camp.fromMap(doc.id, doc.data())];
}
