import 'package:blood_donor/app/app.dart';
import 'package:blood_donor/features/hospitals/data/hospital.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  Future<void> open(
    WidgetTester tester, {
    FakeAuth? auth,
    FakeDonors? donors,
    FakeHospitals? hospitals,
    FakeAdmin? admin,
  }) async {
    await tester.pumpWidget(
      withFakes(
        const BloodDonationApp(),
        auth: auth,
        donors: donors,
        hospitals: hospitals,
        admin: admin,
      ),
    );
    await settle(tester);
  }

  testWidgets('signed out: welcome page', (tester) async {
    await open(tester, auth: FakeAuth(null));
    expect(find.text('Login'), findsOneWidget);
  });

  testWidgets('donor: home page', (tester) async {
    await open(tester, donors: FakeDonors(profile: donor()));
    expect(find.text('Nearby donors'), findsOneWidget);
  });

  testWidgets('admin: dashboard, also with a donor profile', (tester) async {
    await open(
      tester,
      donors: FakeDonors(profile: donor()),
      admin: FakeAdmin(),
    );
    expect(find.text('1 waiting for approval'), findsOneWidget);
    expect(find.text('Nearby donors'), findsNothing);
  });

  testWidgets('approved hospital: hospital home', (tester) async {
    await open(
      tester,
      hospitals: FakeHospitals(hospital(HospitalStatus.approved)),
    );
    expect(find.text('New camp'), findsOneWidget);
  });

  testWidgets('unapproved hospital: waiting page', (tester) async {
    await open(
      tester,
      hospitals: FakeHospitals(hospital(HospitalStatus.pending)),
    );
    expect(find.text('Waiting for approval'), findsOneWidget);
    expect(find.text('New camp'), findsNothing);
  });

  testWidgets('no profile: asked to complete it, not treated as a hospital', (
    tester,
  ) async {
    await open(tester);
    expect(find.text('Complete your profile'), findsOneWidget);
  });

  testWidgets('load error: does not guess the account type', (tester) async {
    await open(tester, donors: FakeDonors(watchError: Exception('offline')));
    expect(
      find.textContaining('Your account could not be loaded.'),
      findsOneWidget,
    );
  });
}
