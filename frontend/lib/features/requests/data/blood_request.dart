import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/location/geo_location.dart';

enum RequestStatus { open, fulfilled, cancelled }

/// Why a user reported a request. The security rules know these names.
enum ReportReason {
  fake('It looks fake'),
  money('They ask for money'),
  abuse('They are rude or threatening'),
  other('Something else');

  const ReportReason(this.label);

  final String label;
}

class BloodRequest {
  const BloodRequest({
    required this.id,
    required this.requesterId,
    required this.bloodGroup,
    required this.units,
    required this.unitsReceived,
    required this.location,
    required this.requiredBy,
    required this.status,
    required this.acceptedBy,
  });

  factory BloodRequest.fromMap(String id, Map<String, dynamic> data) =>
      BloodRequest(
        id: id,
        requesterId: data['requesterId'] as String,
        bloodGroup: data['bloodGroup'] as String? ?? '',
        units: (data['units'] as num?)?.toInt() ?? 1,
        unitsReceived: (data['unitsReceived'] as num?)?.toInt() ?? 0,
        location: _location(data),
        requiredBy: data['requiredBy'] as String? ?? '',
        status: RequestStatus.values.byName(data['status'] as String),
        acceptedBy: List<String>.from(data['acceptedBy'] as List? ?? const []),
      );

  final String id;
  final String requesterId;
  final String bloodGroup;
  final int units;
  final int unitsReceived;

  /// Approximate. The exact place is in [PatientDetails].
  final GeoLocation? location;
  final String requiredBy;
  final RequestStatus status;
  final List<String> acceptedBy;

  static GeoLocation? _location(Map<String, dynamic> data) {
    final latitude = data['latitude'] as num?;
    final longitude = data['longitude'] as num?;
    return latitude == null || longitude == null
        ? null
        : GeoLocation(latitude.toDouble(), longitude.toDouble());
  }
}

/// Who a request is for, and how to reach them. Visible to the requester and
/// to donors who accepted.
class PatientDetails {
  const PatientDetails({
    required this.name,
    required this.gender,
    required this.mobile,
    required this.address,
    this.location,
  });

  factory PatientDetails.fromMap(Map<String, dynamic> data) => PatientDetails(
    name: data['patientName'] as String? ?? 'Patient',
    gender: data['gender'] as String? ?? '',
    mobile: data['mobile'] as String? ?? '',
    address: data['address'] as String? ?? '',
    location: GeoLocation.fromFirestore(data['location']),
  );

  final String name;
  final String gender;
  final String mobile;
  final String address;
  final GeoLocation? location;
}

/// A donor who accepted a request. Visible to the requester only.
class RequestDonor {
  const RequestDonor({
    required this.id,
    required this.name,
    required this.phone,
    required this.gender,
    required this.bloodGroup,
    required this.hasDonated,
  });

  factory RequestDonor.fromMap(String id, Map<String, dynamic> data) =>
      RequestDonor(
        id: id,
        name: data['name'] as String? ?? '',
        phone: data['phone'] as String? ?? '',
        gender: data['gender'] as String? ?? '',
        bloodGroup: data['bloodGroup'] as String? ?? '',
        hasDonated: data['status'] == 'donated',
      );

  final String id;
  final String name;
  final String phone;
  final String gender;
  final String bloodGroup;
  final bool hasDonated;
}

/// The signed-in donor's own answer to someone's request.
class RequestResponse {
  const RequestResponse({
    required this.requestId,
    required this.hasDonated,
    this.donatedAt,
  });

  factory RequestResponse.fromMap(
    String requestId,
    Map<String, dynamic> data,
  ) => RequestResponse(
    requestId: requestId,
    hasDonated: data['status'] == 'donated',
    // Donations copied from the old app only have the second date.
    donatedAt: ((data['donatedAt'] ?? data['acceptedAt']) as Timestamp?)
        ?.toDate(),
  );

  final String requestId;
  final bool hasDonated;
  final DateTime? donatedAt;
}
