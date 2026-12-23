import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/backend/backend_client.dart';
import '../../../core/location/geo_location.dart';
import '../../../core/utils/dates.dart';
import 'blood_request.dart';

class RequestRepository {
  RequestRepository(this._db, this._backend);

  final FirebaseFirestore _db;
  final BackendClient _backend;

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
      _requests.doc(requestId).collection('donors').snapshots().map(
            (snapshot) => [
              for (final doc in snapshot.docs)
                RequestDonor.fromMap(doc.id, doc.data()),
            ],
          );

  /// Readable only by the requester and donors who accepted.
  Future<String> contactNumber(String requestId) async {
    final doc = await _requests
        .doc(requestId)
        .collection('private')
        .doc('contact')
        .get();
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
      _backend.call('createRequest', {
        'patientName': patientName,
        'mobile': mobile,
        'gender': gender,
        'bloodGroup': bloodGroup,
        'units': units,
        'location': location.toJson(),
        'address': address,
        'requiredBy': toIsoDate(requiredBy),
      });

  Future<void> cancel(String requestId) =>
      _backend.call('cancelRequest', {'requestId': requestId});

  Future<void> accept(String requestId) =>
      _backend.call('acceptRequest', {'requestId': requestId});

  Future<void> confirmDonation(String requestId, String donorId) =>
      _backend.call('confirmDonation', {
        'requestId': requestId,
        'donorId': donorId,
      });

  static List<BloodRequest> _toRequests(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) =>
      [
        for (final doc in snapshot.docs)
          BloodRequest.fromMap(doc.id, doc.data()),
      ];
}
