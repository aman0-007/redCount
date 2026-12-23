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

  /// Key of this camp in a donor's donation history. Matches the backend.
  String get donationId => '${hospitalId}_$id';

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

enum ScreeningOutcome { accepted, rejected, needsReview }

/// Questions the hospital asks at the camp. The names match the backend.
enum ScreeningQuestion {
  hasDiabetes('Do you have diabetes?'),
  heartOrLungProblems(
    'Have you ever had problems with your heart or lungs?',
  ),
  recentCovid19('In the last 28 days have you had COVID-19?'),
  hivPositive('Have you ever had a positive test for the HIV/AIDS virus?'),
  hadCancer('Have you ever had cancer?'),
  recentVaccination('In the last 3 months have you had a vaccination?');

  const ScreeningQuestion(this.text);

  final String text;
}
