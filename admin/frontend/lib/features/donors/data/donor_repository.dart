import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/firestore_errors.dart';
import 'donor.dart';

class DonorRepository {
  DonorRepository(this._db);

  final FirebaseFirestore _db;

  /// Counting is much cheaper than loading: one read per 1,000 documents.
  /// Ordering by name leaves out empty documents from the old app.
  Future<int> count() => withUserMessages(() async {
        final result =
            await _db.collection('donors').orderBy('name').count().get();
        return result.count ?? 0;
      });

  /// Every donor, by name. Costs one read per donor and per donation, so this
  /// loads once instead of listening for changes.
  Future<List<Donor>> loadAll() => withUserMessages(() async {
        final (donors, camps, requests) = await (
          _db.collection('donors').get(),
          _db
              .collectionGroup('applicants')
              .where('status', isEqualTo: 'accepted')
              .get(),
          _db
              .collectionGroup('responses')
              .where('status', isEqualTo: 'donated')
              .get(),
        ).wait;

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
              Donor.fromMap(doc.data(), lastDonation[doc.id]),
        ]..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          );
      });
}
