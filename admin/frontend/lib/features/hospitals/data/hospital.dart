import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';

enum HospitalStatus {
  pending('Waiting for approval', AppColors.warning),
  approved('Approved', AppColors.success),
  rejected('Rejected', AppColors.muted);

  const HospitalStatus(this.label, this.color);

  final String label;
  final Color color;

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
    required this.status,
  });

  factory Hospital.fromMap(String id, Map<String, dynamic> data) => Hospital(
        id: id,
        name: data['name'] as String? ?? '',
        email: data['email'] as String? ?? '',
        address: data['address'] as String? ?? '',
        status: HospitalStatus.parse(data['status']),
      );

  final String id;
  final String name;
  final String email;
  final String address;
  final HospitalStatus status;
}

class Camp {
  const Camp({
    required this.id,
    required this.hospitalId,
    required this.name,
    required this.startsAt,
    required this.isOpen,
    required this.donorCount,
  });

  factory Camp.fromMap(
    String id,
    String hospitalId,
    Map<String, dynamic> data, {
    required int donorCount,
  }) =>
      Camp(
        id: id,
        hospitalId: hospitalId,
        name: data['name'] as String? ?? '',
        startsAt: (data['startsAt'] as Timestamp?)?.toDate(),
        isOpen: data['status'] == 'open',
        donorCount: donorCount,
      );

  final String id;
  final String hospitalId;
  final String name;
  final DateTime? startsAt;
  final bool isOpen;

  /// Everyone who applied, including people who were not accepted.
  final int donorCount;
}

/// Someone who applied to donate at a camp.
class CampDonor {
  const CampDonor({
    required this.name,
    required this.email,
    required this.phone,
    required this.birthDate,
    required this.gender,
    required this.bloodGroup,
    required this.status,
  });

  factory CampDonor.fromMap(Map<String, dynamic> data) => CampDonor(
        name: data['name'] as String? ?? '',
        email: data['email'] as String? ?? '',
        phone: data['phone'] as String? ?? '',
        birthDate: data['birthDate'] as String? ?? '',
        gender: data['gender'] as String? ?? '',
        bloodGroup: data['bloodGroup'] as String? ?? '',
        status: switch (data['status']) {
          'accepted' => 'Donated',
          'rejected' => 'Could not donate',
          _ => 'Not screened yet',
        },
      );

  final String name;
  final String email;
  final String phone;
  final String birthDate;
  final String gender;
  final String bloodGroup;
  final String status;
}
