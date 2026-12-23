import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/backend/app_exception.dart';
import '../../../core/backend/firestore_write.dart';
import '../../../core/location/geo_location.dart';
import '../../../core/medical/medical_policy.dart';
import '../../../core/utils/dates.dart';
import '../../auth/data/auth_repository.dart';
import 'donor.dart';

class DonorRepository {
  DonorRepository(this._db, this._auth);

  /// The security rules refuse directory searches larger than this.
  static const _searchLimit = 100;
  static const searchRadiusKm = 50.0;
  static const _kmPerDegreeLatitude = 111.0;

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
  }) =>
      firestoreWrite(_db, (transaction) async {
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
        });
        _updateListing(transaction, donor, location, donor.eligibility);
      });

  Future<void> updateLocation(
    Donor donor,
    GeoLocation location,
    String address,
  ) =>
      firestoreWrite(_db, (transaction) async {
        transaction.update(_donor(donor.id), {
          'location': location.toFirestore(),
          'address': address.trim(),
        });
        _updateListing(transaction, donor, location, donor.eligibility);
      });

  Future<Eligibility> submitEligibility(
    Donor donor,
    EligibilityAnswers answers,
  ) async {
    final result =
        answers.mayDonate ? Eligibility.eligible : Eligibility.notEligible;
    await firestoreWrite(_db, (transaction) async {
      transaction.update(_donor(donor.id), {'eligibility': result.name});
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
    if (donor.eligibility == Eligibility.notEligible) {
      throw const AppException(
        'Your last self-check says you cannot donate right now. '
        'Retake it if your situation has changed.',
      );
    }
    if (!isOldEnough(donor.birthDate, DateTime.now())) {
      throw const AppException(
        'You must be at least $minimumDonorAge years old to donate.',
      );
    }
    return donor;
  }

  /// Counts confirmed donations to requests and at camps.
  Future<int> livesSaved(String uid) async {
    Future<int> count(String collection, String status) async {
      final own = await _db
          .collectionGroup(collection)
          .where('donorId', isEqualTo: uid)
          .get();
      return own.docs.where((doc) => doc.data()['status'] == status).length;
    }

    final counts = await Future.wait([
      count('responses', 'donated'),
      count('applicants', 'accepted'),
    ]);
    return counts.first + counts.last;
  }

  /// Listed donors within [searchRadiusKm] of [center], nearest first.
  Future<List<DonorListing>> search(
    GeoLocation center, {
    String? bloodGroup,
  }) async {
    const latitudeRange = searchRadiusKm / _kmPerDegreeLatitude;
    Query<Map<String, dynamic>> query = _db.collection('donorDirectory');
    if (bloodGroup != null) {
      query = query.where('bloodGroup', isEqualTo: bloodGroup);
    }
    final snapshot = await query
        .where(
          'latitude',
          isGreaterThanOrEqualTo: center.latitude - latitudeRange,
          isLessThanOrEqualTo: center.latitude + latitudeRange,
        )
        .orderBy('latitude')
        .limit(_searchLimit)
        .get();
    double distance(DonorListing donor) => center.distanceKmTo(donor.location);
    return snapshot.docs
        .map((doc) => DonorListing.fromMap(doc.data()))
        .where((donor) => distance(donor) <= searchRadiusKm)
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
      'latitude': _approximate(location.latitude),
      'longitude': _approximate(location.longitude),
    });
  }

  /// Two decimals is about one kilometre: enough to sort by, not to locate.
  static double _approximate(double degrees) => (degrees * 100).round() / 100;
}
