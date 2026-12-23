import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firestore_errors.dart';
import 'hospital.dart';

class HospitalRepository {
  HospitalRepository(this._db);

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _hospitals =>
      _db.collection('hospitals');

  /// Every hospital: waiting ones first, then by name.
  Stream<List<Hospital>> watchAll() => _hospitals.snapshots().map(
        (snapshot) => [
          for (final doc in snapshot.docs) Hospital.fromMap(doc.id, doc.data()),
        ]..sort((a, b) {
            final byStatus = a.status.index.compareTo(b.status.index);
            return byStatus != 0
                ? byStatus
                : a.name.toLowerCase().compareTo(b.name.toLowerCase());
          }),
      );

  /// A transaction, because a normal write waits silently while offline.
  Future<void> setStatus(String hospitalId, HospitalStatus status) =>
      withUserMessages(
        () => _db.runTransaction(
          (transaction) async => transaction.update(
            _hospitals.doc(hospitalId),
            {'status': status.name},
          ),
          timeout: const Duration(seconds: 15),
        ),
      );

  /// Newest first.
  Future<List<Camp>> loadCamps(String hospitalId) => withUserMessages(() async {
        final camps = await _hospitals
            .doc(hospitalId)
            .collection('camps')
            .orderBy('startsAt', descending: true)
            .get();
        return Future.wait(camps.docs.map((doc) async {
          final donors =
              await doc.reference.collection('applicants').count().get();
          return Camp.fromMap(
            doc.id,
            hospitalId,
            doc.data(),
            donorCount: donors.count ?? 0,
          );
        }));
      });

  Future<List<CampDonor>> loadDonors(Camp camp) => withUserMessages(() async {
        final donors = await _hospitals
            .doc(camp.hospitalId)
            .collection('camps')
            .doc(camp.id)
            .collection('applicants')
            .orderBy('name')
            .get();
        return [for (final doc in donors.docs) CampDonor.fromMap(doc.data())];
      });
}
