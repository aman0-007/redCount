import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/backend/firestore_write.dart';
import '../../../core/location/geo_location.dart';
import '../../auth/data/auth_repository.dart';
import 'hospital.dart';

class HospitalRepository {
  HospitalRepository(this._db, this._auth);

  final FirebaseFirestore _db;
  final AuthRepository _auth;

  /// Emits null when the account has no hospital profile.
  Stream<Hospital?> watch(String uid) =>
      _db.collection('hospitals').doc(uid).snapshots().map((doc) {
        final data = doc.data();
        return data == null ? null : Hospital.fromMap(doc.id, data);
      });

  Stream<List<Hospital>> watchApproved() => _db
      .collection('hospitals')
      .where('status', isEqualTo: HospitalStatus.approved.name)
      .limit(200)
      .snapshots()
      .map((snapshot) => [
            for (final doc in snapshot.docs)
              Hospital.fromMap(doc.id, doc.data()),
          ]);

  /// Starts as pending. Approve hospitals in the Firebase console.
  Future<void> register({
    required String name,
    required GeoLocation location,
    required String address,
  }) =>
      firestoreWrite(_db, (transaction) async {
        transaction.set(_db.collection('hospitals').doc(_auth.userId), {
          'name': name.trim(),
          'email': _auth.email,
          'address': address.trim(),
          'location': location.toFirestore(),
          'status': HospitalStatus.pending.name,
        });
      });
}
