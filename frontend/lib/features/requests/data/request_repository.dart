import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/backend/app_exception.dart';
import '../../../core/backend/firestore_write.dart';
import '../../../core/location/geo_location.dart';
import '../../../core/location/near_query.dart';
import '../../../core/utils/dates.dart';
import '../../auth/data/auth_repository.dart';
import '../../donors/data/donor_repository.dart';
import 'blood_request.dart';

class RequestRepository {
  RequestRepository(this._db, this._auth, this._donors);

  static const maxRequestsPerDay = 3;

  final FirebaseFirestore _db;
  final AuthRepository _auth;
  final DonorRepository _donors;

  CollectionReference<Map<String, dynamic>> get _requests =>
      _db.collection('bloodRequests');

  /// Open requests that are still needed, most urgent first. With [near], only
  /// those a donor there could travel to.
  Stream<List<BloodRequest>> watchOpen({GeoLocation? near}) {
    final open = _requests
        .where('status', isEqualTo: RequestStatus.open.name)
        .where('requiredBy', isGreaterThanOrEqualTo: toIsoDate(DateTime.now()));
    final query = near == null
        ? open.orderBy('requiredBy')
        : whereNear(
            open,
            near,
            DonorRepository.searchRadiusKm,
          ).orderBy('requiredBy').orderBy('latitude').orderBy('longitude');
    return query.limit(100).snapshots().map(_toRequests);
  }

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
      .map(
        (snapshot) => [
          for (final doc in snapshot.docs)
            RequestResponse.fromMap(
              doc.reference.parent.parent!.id,
              doc.data(),
            ),
        ],
      );

  /// Readable only by the requester and donors who accepted.
  Future<PatientDetails> patient(String requestId) => withUserMessages(
    () async => PatientDetails.fromMap(
      (await _contact(requestId).get()).data() ?? const {},
    ),
  );

  Future<void> create({
    required String patientName,
    required String mobile,
    required String gender,
    required String bloodGroup,
    required int units,
    required GeoLocation location,
    required String address,
    required DateTime requiredBy,
  }) => firestoreWrite(_db, (transaction) async {
    final request = _requests.doc();
    final slot = await _freeSlot(transaction);
    final area = location.approximate;
    transaction.set(request, {
      'requesterId': _auth.userId,
      'bloodGroup': bloodGroup,
      'units': units,
      'unitsReceived': 0,
      'latitude': area.latitude,
      'longitude': area.longitude,
      'requiredBy': toIsoDate(requiredBy),
      'status': RequestStatus.open.name,
      'acceptedBy': <String>[],
      'createdAt': FieldValue.serverTimestamp(),
      'slot': slot.id,
    });
    transaction.set(slot, {
      'requestId': request.id,
      'usedAt': FieldValue.serverTimestamp(),
    });
    transaction.set(_contact(request.id), {
      'patientName': patientName.trim(),
      'gender': gender,
      'mobile': mobile.trim(),
      'address': address.trim(),
      'location': location.toFirestore(),
    });
  });

  /// Each donor has three slots, and each is free again after a day. The
  /// security rules enforce this.
  Future<DocumentReference<Map<String, dynamic>>> _freeSlot(
    Transaction transaction,
  ) async {
    final slots = _db
        .collection('donors')
        .doc(_auth.userId)
        .collection('requestSlots');
    for (var i = 0; i < maxRequestsPerDay; i++) {
      final slot = await transaction.get(slots.doc('$i'));
      final usedAt = (slot.data()?['usedAt'] as Timestamp?)?.toDate();
      if (usedAt == null ||
          DateTime.now().difference(usedAt) >= const Duration(days: 1)) {
        return slot.reference;
      }
    }
    throw const AppException(
      'You can post $maxRequestsPerDay requests a day. Please try again '
      'tomorrow, or ask for more units in one request.',
    );
  }

  Future<void> cancel(String requestId) =>
      firestoreWrite(_db, (transaction) async {
        transaction.update(_requests.doc(requestId), {
          'status': RequestStatus.cancelled.name,
        });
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

  /// Takes back an acceptance. Not possible after donating.
  Future<void> withdraw(String requestId) =>
      firestoreWrite(_db, (transaction) async {
        transaction.update(_requests.doc(requestId), {
          'acceptedBy': FieldValue.arrayRemove([_auth.userId]),
        });
        transaction.delete(_responses(requestId).doc(_auth.userId));
      });

  /// Tells the admins about a request that looks wrong.
  Future<void> report(BloodRequest request, ReportReason reason) {
    final id = '${request.id}_${_auth.userId}';
    return firestoreWrite(_db, (transaction) async {
      transaction.set(_db.collection('reports').doc(id), {
        'requestId': request.id,
        'requesterId': request.requesterId,
        'reporterId': _auth.userId,
        'reason': reason.name,
        'createdAt': FieldValue.serverTimestamp(),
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
        transaction.update(_responses(requestId).doc(donorId), {
          'status': 'donated',
          'donatedAt': FieldValue.serverTimestamp(),
        });
      });

  CollectionReference<Map<String, dynamic>> _responses(String requestId) =>
      _requests.doc(requestId).collection('responses');

  DocumentReference<Map<String, dynamic>> _contact(String requestId) =>
      _requests.doc(requestId).collection('private').doc('contact');

  static List<BloodRequest> _toRequests(
    QuerySnapshot<Map<String, dynamic>> snapshot,
  ) => [
    for (final doc in snapshot.docs) BloodRequest.fromMap(doc.id, doc.data()),
  ];
}
