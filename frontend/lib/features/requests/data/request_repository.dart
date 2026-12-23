import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/backend/firestore_write.dart';
import '../../../core/location/geo_location.dart';
import '../../../core/utils/dates.dart';
import '../../auth/data/auth_repository.dart';
import '../../donors/data/donor_repository.dart';
import 'blood_request.dart';

class RequestRepository {
  RequestRepository(this._db, this._auth, this._donors);

  final FirebaseFirestore _db;
  final AuthRepository _auth;
  final DonorRepository _donors;

  CollectionReference<Map<String, dynamic>> get _requests =>
      _db.collection('bloodRequests');

  /// Open requests that are still needed, most urgent first.
  Stream<List<BloodRequest>> watchOpen() => _requests
      .where('status', isEqualTo: RequestStatus.open.name)
      .where('requiredBy', isGreaterThanOrEqualTo: toIsoDate(DateTime.now()))
      .orderBy('requiredBy')
      .limit(100)
      .snapshots()
      .map(_toRequests);

  /// Everything one user has asked for, newest first.
  Stream<List<BloodRequest>> watchMine(String uid) => _requests
      .where('requesterId', isEqualTo: uid)
      .orderBy('createdAt', descending: true)
      .limit(100)
      .snapshots()
      .map(_toRequests);

  Stream<List<RequestDonor>> watchDonors(String requestId) =>
      _responses(requestId).snapshots().map(
            (snapshot) => [
              for (final doc in snapshot.docs)
                RequestDonor.fromMap(doc.id, doc.data()),
            ],
          );

  /// Every request the donor has accepted.
  Stream<List<RequestResponse>> watchResponses(String donorId) => _db
      .collectionGroup('responses')
      .where('donorId', isEqualTo: donorId)
      .snapshots()
      .map((snapshot) => [
            for (final doc in snapshot.docs)
              RequestResponse.fromMap(doc.data()),
          ]);

  /// Readable only by the requester and donors who accepted.
  Future<String> contactNumber(String requestId) async {
    final doc = await _contact(requestId).get();
    return doc.data()?['mobile'] as String? ?? '';
  }

  Future<void> create({
    required String patientName,
    required String mobile,
    required String gender,
    required String bloodGroup,
    required int units,
    required GeoLocation location,
    required String address,
    required DateTime requiredBy,
  }) =>
      firestoreWrite(_db, (transaction) async {
        final request = _requests.doc();
        transaction.set(request, {
          'requesterId': _auth.userId,
          'patientName': patientName.trim(),
          'gender': gender,
          'bloodGroup': bloodGroup,
          'units': units,
          'unitsReceived': 0,
          'address': address.trim(),
          'location': location.toFirestore(),
          'requiredBy': toIsoDate(requiredBy),
          'status': RequestStatus.open.name,
          'acceptedBy': <String>[],
          'createdAt': FieldValue.serverTimestamp(),
        });
        transaction.set(_contact(request.id), {'mobile': mobile.trim()});
      });

  Future<void> cancel(String requestId) =>
      firestoreWrite(_db, (transaction) async {
        transaction.update(
          _requests.doc(requestId),
          {'status': RequestStatus.cancelled.name},
        );
      });

  /// Shares the donor's contact details with the requester.
  Future<void> accept(String requestId) async {
    final donor = await _donors.requireMayDonate();
    await firestoreWrite(_db, (transaction) async {
      transaction.update(_requests.doc(requestId), {
        'acceptedBy': FieldValue.arrayUnion([donor.id]),
      });
      transaction.set(_responses(requestId).doc(donor.id), {
        'donorId': donor.id,
        'name': donor.name,
        'phone': donor.phone,
        'gender': donor.gender,
        'bloodGroup': donor.bloodGroup,
        'status': 'accepted',
        'acceptedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  /// Records one received unit, and closes the request after the last one.
  Future<void> confirmDonation(String requestId, String donorId) =>
      firestoreWrite(_db, (transaction) async {
        final doc = await transaction.get(_requests.doc(requestId));
        final request = BloodRequest.fromMap(doc.id, doc.data()!);
        final received = request.unitsReceived + 1;
        transaction.update(doc.reference, {
          'unitsReceived': received,
          'status': received >= request.units
              ? RequestStatus.fulfilled.name
              : RequestStatus.open.name,
        });
        transaction.update(
          _responses(requestId).doc(donorId),
          {'status': 'donated', 'donatedAt': FieldValue.serverTimestamp()},
        );
      });

  CollectionReference<Map<String, dynamic>> _responses(String requestId) =>
      _requests.doc(requestId).collection('responses');

  DocumentReference<Map<String, dynamic>> _contact(String requestId) =>
      _requests.doc(requestId).collection('private').doc('contact');

  static List<BloodRequest> _toRequests(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) =>
      [
        for (final doc in snapshot.docs)
          BloodRequest.fromMap(doc.id, doc.data()),
      ];
}
