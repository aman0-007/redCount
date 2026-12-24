import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/backend/firestore_write.dart';
import '../../camps/data/camp.dart';
import '../../donors/data/donor.dart';
import '../../hospitals/data/hospital.dart';
import '../../requests/data/blood_request.dart';

typedef _Data = Map<String, dynamic>;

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
    final result = await _db.collection('donors').orderBy('name').count().get();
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
      final date =
          (data['screenedAt'] ??
                  data['appliedAt'] ??
                  data['donatedAt'] ??
                  data['acceptedAt'])
              as Timestamp?;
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
          DonorRecord(Donor.fromMap(doc.id, doc.data()), lastDonation[doc.id]),
    ]..sort((a, b) => _byName(a.donor.name, b.donor.name));
  });

  /// Every hospital: waiting ones first, then by name.
  Stream<List<Hospital>> watchHospitals() => _hospitals.snapshots().map(
    (snapshot) =>
        [for (final doc in snapshot.docs) Hospital.fromMap(doc.id, doc.data())]
          ..sort((a, b) {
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
        return Future.wait(
          camps.docs.map((doc) async {
            final donors = await doc.reference
                .collection('applicants')
                .count()
                .get();
            return CampSummary(
              Camp.fromMap(doc.id, doc.data()),
              donors.count ?? 0,
            );
          }),
        );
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

  /// Reported requests with their requester, most reports first.
  Future<List<ReportedRequest>> loadReports() => withUserMessages(() async {
    final reports = await _db
        .collection('reports')
        .orderBy('createdAt', descending: true)
        .limit(200)
        .get();
    final byRequest = <String, List<QueryDocumentSnapshot<_Data>>>{};
    for (final doc in reports.docs) {
      byRequest.putIfAbsent(doc['requestId'] as String, () => []).add(doc);
    }
    final found = await Future.wait(
      byRequest.entries.map((entry) async {
        final requesterId = entry.value.first['requesterId'] as String;
        final request = await _db
            .collection('bloodRequests')
            .doc(entry.key)
            .get();
        return ReportedRequest(
          requestId: entry.key,
          requesterId: requesterId,
          requester: await _donorName(requesterId),
          isOpen: request.data()?['status'] == 'open',
          reportIds: [for (final doc in entry.value) doc.id],
          reasons: {
            for (final doc in entry.value)
              ReportReason.values.asNameMap()[doc['reason']] ??
                  ReportReason.other,
          },
        );
      }),
    );
    return found
      ..sort((a, b) => b.reportIds.length.compareTo(a.reportIds.length));
  });

  /// Closes the reports, and takes the request offline if [removeRequest].
  Future<void> settleReports(
    ReportedRequest reported, {
    required bool removeRequest,
  }) => firestoreWrite(_db, (transaction) async {
    if (removeRequest && reported.isOpen) {
      transaction.update(
        _db.collection('bloodRequests').doc(reported.requestId),
        {'status': RequestStatus.cancelled.name},
      );
    }
    for (final id in reported.reportIds) {
      transaction.delete(_db.collection('reports').doc(id));
    }
  });

  Future<List<BlockedUser>> loadBlockedUsers() => withUserMessages(() async {
    final blocked = await _db.collection('blockedUsers').get();
    return Future.wait(
      blocked.docs.map(
        (doc) async => BlockedUser(doc.id, await _donorName(doc.id)),
      ),
    );
  });

  /// Blocked users can sign in, but cannot contact anyone.
  Future<void> setBlocked(
    String uid, {
    required bool blocked,
    required String adminId,
  }) => firestoreWrite(_db, (transaction) async {
    final doc = _db.collection('blockedUsers').doc(uid);
    if (!blocked) {
      transaction.delete(doc);
      return;
    }
    transaction.set(doc, {
      'blockedBy': adminId,
      'blockedAt': FieldValue.serverTimestamp(),
    });
  });

  Future<String> _donorName(String uid) async {
    final donor = await _db.collection('donors').doc(uid).get();
    return donor.data()?['name'] as String? ?? 'Deleted account';
  }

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

/// A blood request that users have reported.
class ReportedRequest {
  const ReportedRequest({
    required this.requestId,
    required this.requesterId,
    required this.requester,
    required this.isOpen,
    required this.reportIds,
    required this.reasons,
  });

  final String requestId;
  final String requesterId;
  final String requester;
  final bool isOpen;
  final List<String> reportIds;
  final Set<ReportReason> reasons;
}

class BlockedUser {
  const BlockedUser(this.id, this.name);

  final String id;
  final String name;
}
