import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/location/geo_location.dart';

class Camp {
  const Camp({
    required this.id,
    required this.hospitalId,
    required this.hospitalName,
    required this.name,
    required this.contact,
    required this.address,
    required this.landmark,
    required this.location,
    required this.startsAt,
    required this.isOpen,
  });

  factory Camp.fromMap(String id, Map<String, dynamic> data) => Camp(
        id: id,
        hospitalId: data['hospitalId'] as String,
        hospitalName: data['hospitalName'] as String? ?? '',
        name: data['name'] as String? ?? '',
        contact: data['contact'] as String? ?? '',
        address: data['address'] as String? ?? '',
        landmark: data['landmark'] as String? ?? '',
        location: GeoLocation.fromFirestore(data['location']),
        startsAt: (data['startsAt'] as Timestamp).toDate(),
        isOpen: data['status'] == 'open',
      );

  final String id;
  final String hospitalId;
  final String hospitalName;
  final String name;
  final String contact;
  final String address;
  final String landmark;
  final GeoLocation? location;
  final DateTime startsAt;
  final bool isOpen;

  /// Where the camp is stored. Camp ids alone are not unique.
  String get path => 'hospitals/$hospitalId/camps/$id';

  bool get hasStarted => !startsAt.isAfter(DateTime.now());
}

enum ApplicantStatus {
  pending,
  accepted,
  rejected;

  static ApplicantStatus parse(Object? value) => values.firstWhere(
        (item) => item.name == value,
        orElse: () => pending,
      );
}

class Applicant {
  const Applicant({
    required this.id,
    required this.name,
    required this.email,
    required this.phone,
    required this.birthDate,
    required this.gender,
    required this.bloodGroup,
    required this.status,
  });

  factory Applicant.fromMap(String id, Map<String, dynamic> data) => Applicant(
        id: id,
        name: data['name'] as String? ?? '',
        email: data['email'] as String? ?? '',
        phone: data['phone'] as String? ?? '',
        birthDate: data['birthDate'] as String? ?? '',
        gender: data['gender'] as String? ?? '',
        bloodGroup: data['bloodGroup'] as String? ?? '',
        status: ApplicantStatus.parse(data['status']),
      );

  final String id;
  final String name;
  final String email;
  final String phone;
  final String birthDate;
  final String gender;
  final String bloodGroup;
  final ApplicantStatus status;

  /// [query] must be lower case.
  bool matches(String query) =>
      name.toLowerCase().contains(query) ||
      email.toLowerCase().contains(query) ||
      bloodGroup.toLowerCase().contains(query);
}

/// The signed-in donor's own application to a camp.
class CampApplication {
  const CampApplication({
    required this.campPath,
    required this.status,
    this.donatedAt,
  });

  factory CampApplication.fromMap(String campPath, Map<String, dynamic> data) {
    final status = ApplicantStatus.parse(data['status']);
    // Donations copied from the old app only have the second date.
    final date = (data['screenedAt'] ?? data['appliedAt']) as Timestamp?;
    return CampApplication(
      campPath: campPath,
      status: status,
      donatedAt: status == ApplicantStatus.accepted ? date?.toDate() : null,
    );
  }

  /// See [Camp.path].
  final String campPath;
  final ApplicantStatus status;

  /// Null when the donor has not donated, or the date is unknown.
  final DateTime? donatedAt;
}
