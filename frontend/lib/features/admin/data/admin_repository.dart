import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/backend/firestore_write.dart';
import '../../camps/data/camp.dart';
import '../../donors/data/donor.dart';
import '../../hospitals/data/hospital.dart';

/// What only admins can do. The security rules refuse everyone else.
class AdminRepository {
  AdminRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _hospitals =>
      _db.collection('hospitals');

  /// Admins are added with the command in `backend/admin`.
  Stream<bool> watchIsAdmin(String uid) =>
      _db.collection('admins').doc(uid).snapshots().map((doc) => doc.exists);

  /// Counting is much cheaper than loading: one read per 1,000 documents.
  /// Ordering by name leaves out empty documents from the old app.
  Future<int> countDonors() => withUserMessages(() async {
        final result =
            await _db.collection('donors').orderBy('name').count().get();
        return result.count ?? 0;
      });

  /// Every donor, by name. Costs one read per donor and per donation, so this
  /// loads once instead of listening for changes.
  Future<List<DonorRecord>> loadDonors() => withUserMessages(() async {
        final [donors, camps, requests] = await Future.wait([
          _db.collection('donors').get(),
          _db
              .collectionGroup('applicants')
              .where('status', isEqualTo: 'accepted')
              .get(),
          _db
              .collectionGroup('responses')
              .where('status', isEqualTo: 'donated')
              .get(),
        ]);

        final lastDonation = <String, DateTime>{};
        for (final doc in [...camps.docs, ...requests.docs]) {
          final data = doc.data();
          final donorId = data['donorId'] as String?;
          // Donations copied from the old app only have the second date.
          final date = (data['screenedAt'] ??
              data['appliedAt'] ??
              data['donatedAt'] ??
              data['acceptedAt']) as Timestamp?;
          if (donorId == null || date == null) continue;
          final earlier = lastDonation[donorId];
          if (earlier == null || date.toDate().isAfter(earlier)) {
            lastDonation[donorId] = date.toDate();
          }
        }

        return [
          for (final doc in donors.docs)
            // Accounts from the old app may have an empty document here.
            if (doc.data()['name'] != null)
              DonorRecord(
                Donor.fromMap(doc.id, doc.data()),
                lastDonation[doc.id],
              ),
        ]..sort((a, b) => _byName(a.donor.name, b.donor.name));
      });

  /// Every hospital: waiting ones first, then by name.
  Stream<List<Hospital>> watchHospitals() => _hospitals.snapshots().map(
        (snapshot) => [
          for (final doc in snapshot.docs) Hospital.fromMap(doc.id, doc.data()),
        ]..sort((a, b) {
            final byStatus = a.status.index.compareTo(b.status.index);
            return byStatus != 0 ? byStatus : _byName(a.name, b.name);
          }),
      );

  Future<void> setHospitalStatus(String hospitalId, HospitalStatus status) =>
      firestoreWrite(_db, (transaction) async {
        transaction.update(_hospitals.doc(hospitalId), {'status': status.name});
      });

  /// A hospital's camps, newest first.
  Future<List<CampSummary>> loadCamps(String hospitalId) =>
      withUserMessages(() async {
        final camps = await _hospitals
            .doc(hospitalId)
            .collection('camps')
            .orderBy('startsAt', descending: true)
            .get();
        return Future.wait(camps.docs.map((doc) async {
          final donors =
              await doc.reference.collection('applicants').count().get();
          return CampSummary(
            Camp.fromMap(doc.id, doc.data()),
            donors.count ?? 0,
          );
        }));
      });

  Future<List<Applicant>> loadCampDonors(Camp camp) =>
      withUserMessages(() async {
        final donors = await _db
            .doc(camp.path)
            .collection('applicants')
            .orderBy('name')
            .get();
        return [
          for (final doc in donors.docs) Applicant.fromMap(doc.id, doc.data()),
        ];
      });

  static int _byName(String a, String b) =>
      a.toLowerCase().compareTo(b.toLowerCase());
}

class DonorRecord {
  const DonorRecord(this.donor, this.lastDonation);

  final Donor donor;
  final DateTime? lastDonation;

  /// [query] must be lower case.
  bool matches(String query) =>
      donor.name.toLowerCase().contains(query) ||
      donor.bloodGroup.toLowerCase().contains(query) ||
      donor.phone.contains(query);
}

class CampSummary {
  const CampSummary(this.camp, this.donorCount);

  final Camp camp;

  /// Everyone who applied, including people who were not accepted.
  final int donorCount;
}
