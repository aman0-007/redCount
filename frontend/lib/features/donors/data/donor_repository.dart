import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/backend/backend_client.dart';
import '../../../core/location/geo_location.dart';
import '../../../core/utils/dates.dart';
import 'donor.dart';

/// Answers to the self-check. True means the risk applies.
class EligibilityAnswers {
  const EligibilityAnswers({
    required this.underweight,
    required this.hasListedCondition,
    required this.recentTattoo,
    required this.recentImmunisation,
  });

  final bool underweight;
  final bool hasListedCondition;
  final bool recentTattoo;
  final bool recentImmunisation;

  Map<String, dynamic> toJson() => {
        'underweight': underweight,
        'hasListedCondition': hasListedCondition,
        'recentTattoo': recentTattoo,
        'recentImmunisation': recentImmunisation,
      };
}

class DonorRepository {
  DonorRepository(this._db, this._backend);

  /// The security rules refuse directory searches larger than this.
  static const _searchLimit = 100;
  static const searchRadiusKm = 50.0;
  static const _kmPerDegreeLatitude = 111.0;

  final FirebaseFirestore _db;
  final BackendClient _backend;

  /// Emits null when the account has no donor profile.
  Stream<Donor?> watch(String uid) =>
      _db.collection('donors').doc(uid).snapshots().map((doc) {
        final data = doc.data();
        // Accounts from the old app may have an empty document here.
        return data?['name'] == null ? null : Donor.fromMap(doc.id, data!);
      });

  Future<void> register({
    required String name,
    required String phone,
    required DateTime birthDate,
    required String gender,
    required String bloodGroup,
    required GeoLocation location,
    required String address,
  }) =>
      _backend.call('registerDonor', {
        'name': name,
        'phone': phone,
        'birthDate': toIsoDate(birthDate),
        'gender': gender,
        'bloodGroup': bloodGroup,
        'location': location.toJson(),
        'address': address,
      });

  Future<void> updateLocation(GeoLocation location, String address) =>
      _backend.call('updateDonorLocation', {
        'location': location.toJson(),
        'address': address,
      });

  Future<Eligibility> submitEligibility(EligibilityAnswers answers) async {
    final result = await _backend.call('submitEligibility', answers.toJson());
    return Eligibility.parse(result['eligibility']);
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
}
