import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/backend/app_exception.dart';
import '../../../core/backend/firestore_write.dart';
import '../../../core/location/geo_location.dart';
import '../../../core/location/near_query.dart';
import '../../../core/medical/medical_policy.dart';
import '../../../core/utils/dates.dart';
import '../../auth/data/auth_repository.dart';
import 'donor.dart';

class DonorRepository {
  DonorRepository(this._db, this._auth);

  /// The security rules refuse directory searches larger than this.
  static const _searchLimit = 100;
  static const searchRadiusKm = 50.0;
  static const _searchSteps = [5.0, 15.0, searchRadiusKm];
  static const _enoughDonors = 20;

  final FirebaseFirestore _db;
  final AuthRepository _auth;

  /// Emits null when the account has no donor profile.
  Stream<Donor?> watch(String uid) => _donor(uid).snapshots().map(_toDonor);

  Future<void> register({
    required String name,
    required String phone,
    required DateTime birthDate,
    required String gender,
    required String bloodGroup,
    required GeoLocation location,
    required String address,
  }) => firestoreWrite(_db, (transaction) async {
    final donor = Donor(
      id: _auth.userId,
      name: name.trim(),
      email: _auth.email,
      phone: phone.trim(),
      birthDate: toIsoDate(birthDate),
      gender: gender,
      bloodGroup: bloodGroup,
      address: address.trim(),
      location: location,
      eligibility: Eligibility.pending,
    );
    transaction.set(_donor(donor.id), {
      'name': donor.name,
      'email': donor.email,
      'phone': donor.phone,
      'birthDate': donor.birthDate,
      'gender': donor.gender,
      'bloodGroup': donor.bloodGroup,
      'address': donor.address,
      'location': location.toFirestore(),
      'eligibility': donor.eligibility.name,
      'acceptedTermsAt': FieldValue.serverTimestamp(),
    });
    _updateListing(transaction, donor, location, donor.eligibility);
  });

  Future<void> updateLocation(
    Donor donor,
    GeoLocation location,
    String address,
  ) => firestoreWrite(_db, (transaction) async {
    transaction.update(_donor(donor.id), {
      'location': location.toFirestore(),
      'address': address.trim(),
    });
    _updateListing(transaction, donor, location, donor.eligibility);
  });

  /// Requests and applications the donor has already sent keep the old number.
  Future<void> updatePhone(String phone) =>
      firestoreWrite(_db, (transaction) async {
        transaction.update(_donor(_auth.userId), {'phone': phone.trim()});
      });

  /// The security rules also refuse a second check within
  /// [selfCheckInterval].
  Future<Eligibility> submitEligibility(
    Donor donor,
    EligibilityAnswers answers,
  ) async {
    final next = donor.nextSelfCheck;
    if (next != null) {
      throw AppException('You can check again on ${formatDateTime(next)}.');
    }
    final result = answers.mayDonate
        ? Eligibility.eligible
        : Eligibility.notEligible;
    await firestoreWrite(_db, (transaction) async {
      transaction.update(_donor(donor.id), {
        'eligibility': result.name,
        'eligibilityCheckedAt': FieldValue.serverTimestamp(),
      });
      _updateListing(transaction, donor, donor.location, result);
    });
    return result;
  }

  /// The signed-in donor's profile, if they may donate. Otherwise fails with a
  /// message that says why.
  Future<Donor> requireMayDonate() async {
    // Asks the server: a saved copy could hold an older self-check result.
    final donor = _toDonor(
      await withUserMessages(
        () => _donor(_auth.userId).get(const GetOptions(source: Source.server)),
      ),
    );
    if (donor == null) {
      throw const AppException('Complete your donor profile first.');
    }
    if (donor.eligibility == Eligibility.pending) {
      throw const AppException(
        'Check your eligibility on the home page first. It is four quick '
        'questions.',
      );
    }
    if (donor.eligibility == Eligibility.notEligible) {
      final next = donor.nextSelfCheck;
      throw AppException(
        'Your last self-check says you cannot donate right now. '
        '${next == null ? 'Retake it if your situation has changed.' : 'You can check again on ${formatDateTime(next)}.'}',
      );
    }
    if (!isOldEnough(donor.birthDate, DateTime.now())) {
      throw const AppException(
        'You must be at least $minimumDonorAge years old to donate.',
      );
    }
    return donor;
  }

  /// Other listed donors within [searchRadiusKm] of [center], nearest first.
  ///
  /// Looks close by first, and further away only while there are few results.
  /// So a big city cannot fill the search limit with people who live far away.
  Future<List<DonorListing>> search(
    GeoLocation center, {
    String? bloodGroup,
  }) async {
    for (final radius in _searchSteps) {
      final found = await _searchWithin(radius, center, bloodGroup);
      if (found.length >= _enoughDonors || radius == _searchSteps.last) {
        return found;
      }
    }
    return const [];
  }

  Future<List<DonorListing>> _searchWithin(
    double radiusKm,
    GeoLocation center,
    String? bloodGroup,
  ) async {
    Query<Map<String, dynamic>> query = _db.collection('donorDirectory');
    if (bloodGroup != null) {
      query = query.where('bloodGroup', isEqualTo: bloodGroup);
    }
    final snapshot = await whereNear(
      query,
      center,
      radiusKm,
    ).orderBy('latitude').orderBy('longitude').limit(_searchLimit).get();
    double distance(DonorListing donor) => center.distanceKmTo(donor.location);
    return snapshot.docs
        .where((doc) => doc.id != _auth.userId)
        .map((doc) => DonorListing.fromMap(doc.data()))
        .where((donor) => distance(donor) <= radiusKm)
        .toList()
      ..sort((a, b) => distance(a).compareTo(distance(b)));
  }

  static Donor? _toDonor(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    // Accounts from the old app may have an empty document here.
    return data?['name'] == null ? null : Donor.fromMap(doc.id, data!);
  }

  DocumentReference<Map<String, dynamic>> _donor(String uid) =>
      _db.collection('donors').doc(uid);

  /// Keeps the public listing in step with the private profile. Donors who
  /// cannot donate, or have no location, are not listed.
  void _updateListing(
    Transaction transaction,
    Donor donor,
    GeoLocation? location,
    Eligibility eligibility,
  ) {
    final listing = _db.collection('donorDirectory').doc(donor.id);
    if (location == null || eligibility == Eligibility.notEligible) {
      transaction.delete(listing);
      return;
    }
    transaction.set(listing, {
      'name': donor.name,
      'bloodGroup': donor.bloodGroup,
      'latitude': location.approximate.latitude,
      'longitude': location.approximate.longitude,
    });
  }
}
