import '../../../core/location/geo_location.dart';

enum HospitalStatus {
  pending,
  approved,
  rejected;

  static HospitalStatus parse(Object? value) => values.firstWhere(
        (item) => item.name == value,
        orElse: () => pending,
      );
}

class Hospital {
  const Hospital({
    required this.id,
    required this.name,
    required this.email,
    required this.address,
    required this.location,
    required this.status,
  });

  factory Hospital.fromMap(String id, Map<String, dynamic> data) => Hospital(
        id: id,
        name: data['name'] as String? ?? '',
        email: data['email'] as String? ?? '',
        address: data['address'] as String? ?? '',
        location: GeoLocation.fromFirestore(data['location']),
        status: HospitalStatus.parse(data['status']),
      );

  final String id;
  final String name;
  final String email;
  final String address;
  final GeoLocation? location;
  final HospitalStatus status;
}
