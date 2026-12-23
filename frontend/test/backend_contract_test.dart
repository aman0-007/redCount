import 'dart:convert';
import 'dart:io';

import 'package:blood_donor/features/camps/data/camp.dart';
import 'package:blood_donor/features/camps/data/camp_repository.dart';
import 'package:blood_donor/features/donors/data/donor_repository.dart';
import 'package:blood_donor/features/hospitals/data/hospital_repository.dart';
import 'package:blood_donor/features/requests/data/request_repository.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

/// The backend checks the same file against its schemas, so the app and the
/// backend cannot drift apart unnoticed.
const _fixture = '../backend/functions/test/fixtures/app-payloads.json';

void main() {
  test('sends exactly the payloads the backend is tested with', () async {
    final backend = RecordingBackend();
    final db = UnusedFirestore();
    final donors = DonorRepository(db, backend);
    final camps = CampRepository(db, backend);
    final requests = RequestRepository(db, backend);

    await donors.register(
      name: 'Asha',
      phone: '9876543210',
      birthDate: DateTime(1995, 4, 12),
      gender: 'Female',
      bloodGroup: 'O+',
      location: mumbai,
      address: 'Chembur',
    );
    await donors.updateLocation(mumbai, 'Chembur');
    await donors.submitEligibility(const EligibilityAnswers(
      underweight: false,
      hasListedCondition: false,
      recentTattoo: false,
      recentImmunisation: false,
    ));
    await HospitalRepository(db, backend).register(
      name: 'City Hospital',
      location: mumbai,
      address: 'Sion',
    );
    await camps.create(
      name: 'Winter camp',
      email: 'camp@gmail.com',
      contact: '9876543210',
      location: mumbai,
      address: 'Main hall',
      landmark: '',
      startsAt: DateTime.utc(2090, 1, 5, 9, 30),
    );
    await camps.close(camp);
    await camps.apply(camp);
    await camps.addWalkInDonor(
      camp,
      name: 'Ravi',
      email: 'ravi@gmail.com',
      phone: '9123456780',
      birthDate: DateTime(1990),
      gender: 'Male',
      bloodGroup: 'B+',
    );
    await camps.screen(
      camp,
      applicant,
      answers: {for (final q in ScreeningQuestion.values) q: false},
      vesAutonomous: '',
      bdcSource: '',
      reference: '',
      reviewConfirmed: false,
    );
    await requests.create(
      patientName: 'Ravi',
      mobile: '9123456780',
      gender: 'Male',
      bloodGroup: 'A+',
      units: 2,
      location: mumbai,
      address: 'Ward 3',
      requiredBy: DateTime(2090, 1, 5),
    );
    await requests.cancel('r1');
    await requests.accept('r1');
    await requests.confirmDonation('r1', 'd1');

    final file = File(_fixture);
    if (Platform.environment['UPDATE_FIXTURE'] == '1') {
      file.writeAsStringSync(
        '${const JsonEncoder.withIndent('  ').convert(backend.calls)}\n',
      );
    }
    expect(jsonDecode(jsonEncode(backend.calls)),
        jsonDecode(file.readAsStringSync()));
  });
}
