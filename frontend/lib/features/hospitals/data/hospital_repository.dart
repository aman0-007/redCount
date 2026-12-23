import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/backend/backend_client.dart';
import '../../../core/location/geo_location.dart';
import 'hospital.dart';

class HospitalRepository {
  HospitalRepository(this._db, this._backend);

  final FirebaseFirestore _db;
  final BackendClient _backend;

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

  Future<void> register({
    required String name,
    required GeoLocation location,
    required String address,
  }) =>
      _backend.call('registerHospital', {
        'name': name,
        'location': location.toJson(),
        'address': address,
      });
}
