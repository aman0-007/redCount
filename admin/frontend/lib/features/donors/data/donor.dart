class Donor {
  const Donor({
    required this.name,
    required this.email,
    required this.phone,
    required this.birthDate,
    required this.gender,
    required this.bloodGroup,
    required this.lastDonation,
  });

  factory Donor.fromMap(Map<String, dynamic> data, DateTime? lastDonation) =>
      Donor(
        name: data['name'] as String? ?? '',
        email: data['email'] as String? ?? '',
        phone: data['phone'] as String? ?? '',
        birthDate: data['birthDate'] as String? ?? '',
        gender: data['gender'] as String? ?? '',
        bloodGroup: data['bloodGroup'] as String? ?? '',
        lastDonation: lastDonation,
      );

  final String name;
  final String email;
  final String phone;
  final String birthDate;
  final String gender;
  final String bloodGroup;
  final DateTime? lastDonation;

  /// [query] must be lower case.
  bool matches(String query) =>
      name.toLowerCase().contains(query) ||
      bloodGroup.toLowerCase().contains(query) ||
      phone.contains(query);
}
