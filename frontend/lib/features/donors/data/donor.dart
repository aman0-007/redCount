import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/location/geo_location.dart';
import '../../../core/medical/medical_policy.dart';

enum Eligibility {
  pending,
  eligible,
  notEligible;

  static Eligibility parse(Object? value) => values.firstWhere(
        (item) => item.name == value,
        orElse: () => pending,
      );
}

/// The signed-in donor's own, private profile.
class Donor {
  const Donor({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.birthDate,
    required this.gender,
    required this.bloodGroup,
    required this.address,
    required this.location,
    required this.eligibility,
    this.eligibilityCheckedAt,
  });

  factory Donor.fromMap(String id, Map<String, dynamic> data) => Donor(
        id: id,
        name: data['name'] as String,
        email: data['email'] as String? ?? '',
        phone: data['phone'] as String? ?? '',
        birthDate: data['birthDate'] as String? ?? '',
        gender: data['gender'] as String? ?? '',
        bloodGroup: data['bloodGroup'] as String? ?? '',
        address: data['address'] as String? ?? '',
        location: GeoLocation.fromFirestore(data['location']),
        eligibility: Eligibility.parse(data['eligibility']),
        eligibilityCheckedAt:
            (data['eligibilityCheckedAt'] as Timestamp?)?.toDate(),
      );

  final String id;
  final String name;
  final String email;
  final String phone;
  final String birthDate;
  final String gender;
  final String bloodGroup;
  final String address;
  final GeoLocation? location;
  final Eligibility eligibility;

  /// Null until the first self-check.
  final DateTime? eligibilityCheckedAt;

  /// When the self-check opens again, or null if it is open now.
  DateTime? get nextSelfCheck {
    final next = eligibilityCheckedAt?.add(selfCheckInterval);
    return next != null && next.isAfter(DateTime.now()) ? next : null;
  }
}

/// What other people can see about a donor. Location is approximate.
class DonorListing {
  const DonorListing({
    required this.name,
    required this.bloodGroup,
    required this.location,
  });

  factory DonorListing.fromMap(Map<String, dynamic> data) => DonorListing(
        name: data['name'] as String,
        bloodGroup: data['bloodGroup'] as String,
        location: GeoLocation(
          (data['latitude'] as num).toDouble(),
          (data['longitude'] as num).toDouble(),
        ),
      );

  final String name;
  final String bloodGroup;
  final GeoLocation location;
}
