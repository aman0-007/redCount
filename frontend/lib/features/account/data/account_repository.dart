import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/backend/firestore_write.dart';
import '../../auth/data/auth_repository.dart';

typedef _Docs = List<DocumentSnapshot<Map<String, dynamic>>>;

class AccountRepository {
  AccountRepository(this._db, this._auth);

  final FirebaseFirestore _db;
  final AuthRepository _auth;

  /// Deletes the account and everything stored about its owner. What stays are
  /// other people's own records, such as another donor's donation.
  ///
  /// [password] is null for accounts that sign in with Google. Returns false
  /// when the user closes the Google window.
  ///
  /// The security rules allow most of this only once the profile is gone. If it
  /// stops half-way, the user sees the "complete your profile" page, where they
  /// can delete the account again.
  Future<bool> deleteAccount({String? password}) async {
    if (!await _auth.reauthenticate(password: password)) return false;
    final uid = _auth.userId;
    await withUserMessages(() async {
      final requests = await _find(
        _db.collection('bloodRequests').where('requesterId', isEqualTo: uid),
      );
      final responses = await _find(
        _db.collectionGroup('responses').where('donorId', isEqualTo: uid),
      );
      final applications = await _find(
        _db.collectionGroup('applicants').where('donorId', isEqualTo: uid),
      );
      final slots = await _find(
        _db.collection('donors').doc(uid).collection('requestSlots'),
      );
      final camps = await _find(
        _db.collection('hospitals').doc(uid).collection('camps'),
      );

      final profile = _db.batch()
        ..delete(_db.collection('donors').doc(uid))
        ..delete(_db.collection('donorDirectory').doc(uid))
        ..delete(_db.collection('hospitals').doc(uid));
      await profile.commit();

      for (final request in requests) {
        await _deleteRequest(request.reference);
      }
      for (final response in responses) {
        await _deleteResponse(response, uid);
      }
      for (final doc in [...applications, ...slots]) {
        await doc.reference.delete();
      }
      for (final camp in camps) {
        await _deleteCamp(camp.reference);
      }
    });
    await _auth.deleteUser();
    return true;
  }

  /// Not from the phone's saved copy, which may be incomplete.
  Future<_Docs> _find(Query<Map<String, dynamic>> query) async =>
      (await query.get(const GetOptions(source: Source.server))).docs;

  Future<void> _deleteRequest(
    DocumentReference<Map<String, dynamic>> request,
  ) async {
    final batch = _db.batch()
      ..delete(request.collection('private').doc('contact'));
    for (final response in await _find(request.collection('responses'))) {
      if (response.data()?['status'] == 'accepted') {
        batch.delete(response.reference);
      }
    }
    batch.delete(request);
    await batch.commit();
  }

  /// Also takes the donor off the request, if that still exists.
  Future<void> _deleteResponse(
    DocumentSnapshot<Map<String, dynamic>> response,
    String uid,
  ) => _db.runTransaction((transaction) async {
    final request = await transaction.get(response.reference.parent.parent!);
    final acceptedBy = request.data()?['acceptedBy'] as List? ?? const [];
    if (acceptedBy.contains(uid)) {
      transaction.update(request.reference, {
        'acceptedBy': FieldValue.arrayRemove([uid]),
      });
    }
    transaction.delete(response.reference);
  });

  /// Donors keep the record of their own donation.
  Future<void> _deleteCamp(DocumentReference<Map<String, dynamic>> camp) async {
    for (final applicant in await _find(camp.collection('applicants'))) {
      final data = applicant.data()!;
      if (data['status'] == 'pending' || data['donorId'] == null) {
        await applicant.reference.delete();
      }
    }
    await camp.delete();
  }
}
