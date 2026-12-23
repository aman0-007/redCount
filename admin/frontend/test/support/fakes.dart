import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redcountadmin/app/app.dart';
import 'package:redcountadmin/core/excel_export.dart';
import 'package:redcountadmin/features/auth/data/auth_repository.dart';
import 'package:redcountadmin/features/donors/data/donor.dart';
import 'package:redcountadmin/features/donors/data/donor_repository.dart';
import 'package:redcountadmin/features/hospitals/data/hospital.dart';
import 'package:redcountadmin/features/hospitals/data/hospital_repository.dart';

class FakeAuth extends Fake implements AuthRepository {
  FakeAuth({this.uid = 'boss', this.access = AdminAccess.granted});

  final String? uid;
  final AdminAccess access;

  @override
  Stream<String?> get userIds => Stream.value(uid);

  @override
  Future<AdminAccess> checkAccess() async => access;

  @override
  Future<void> signOut() async {}
}

class FakeDonors extends Fake implements DonorRepository {
  @override
  Future<int> count() async => 2;

  @override
  Future<List<Donor>> loadAll() async => [
        Donor(
          name: 'Asha',
          email: 'asha@gmail.com',
          phone: '0987654321',
          birthDate: '1995-04-12',
          gender: 'Female',
          bloodGroup: 'O+',
          lastDonation: DateTime(2024, 10, 20),
        ),
        const Donor(
          name: 'Ravi',
          email: 'ravi@gmail.com',
          phone: '9123456780',
          birthDate: '1990-01-01',
          gender: 'Male',
          bloodGroup: 'B+',
          lastDonation: null,
        ),
      ];
}

class FakeHospitals extends Fake implements HospitalRepository {
  final Map<String, HospitalStatus> changes = {};

  @override
  Stream<List<Hospital>> watchAll() => Stream.value(const [
        Hospital(
          id: 'h1',
          name: 'City Hospital',
          email: 'city@gmail.com',
          address: 'Sion',
          status: HospitalStatus.pending,
        ),
        Hospital(
          id: 'h2',
          name: 'Red Bank',
          email: 'bank@gmail.com',
          address: 'Chembur',
          status: HospitalStatus.approved,
        ),
      ]);

  @override
  Future<void> setStatus(String hospitalId, HospitalStatus status) async =>
      changes[hospitalId] = status;

  @override
  Future<List<Camp>> loadCamps(String hospitalId) async => [
        Camp(
          id: 'c1',
          hospitalId: hospitalId,
          name: 'Winter camp',
          startsAt: DateTime(2024, 10, 20),
          isOpen: true,
          donorCount: 1,
        ),
      ];

  @override
  Future<List<CampDonor>> loadDonors(Camp camp) async => const [
        CampDonor(
          name: 'Asha',
          email: 'asha@gmail.com',
          phone: '0987654321',
          birthDate: '1995-04-12',
          gender: 'Female',
          bloodGroup: 'O+',
          status: 'Donated',
        ),
      ];
}

class FakeExport extends Fake implements ExcelExport {
  String? fileName;
  List<List<String>>? rows;

  @override
  Future<void> share({
    required String fileName,
    required List<String> headers,
    required List<List<String>> rows,
  }) async {
    this.fileName = fileName;
    this.rows = rows;
  }
}

Widget adminApp({
  AuthRepository? auth,
  HospitalRepository? hospitals,
  ExcelExport? export,
}) =>
    AdminApp(
      auth: auth ?? FakeAuth(),
      donors: FakeDonors(),
      hospitals: hospitals ?? FakeHospitals(),
      export: export ?? FakeExport(),
    );
