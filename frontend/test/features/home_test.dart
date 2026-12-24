import 'package:app_map/app_map.dart';
import 'package:blood_donor/app/app.dart';
import 'package:blood_donor/features/camps/data/camp.dart';
import 'package:blood_donor/features/donors/data/donor.dart';
import 'package:blood_donor/features/hospitals/presentation/blood_banks_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

void main() {
  Future<void> open(
    WidgetTester tester, {
    Donor? profile,
    FakeDonors? donors,
    FakeCamps? camps,
    FakeRequests? requests,
  }) async {
    // Tall, so that the whole home page is built.
    tester.view
      ..physicalSize = const Size(400, 2400)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      withFakes(
        const BloodDonationApp(),
        donors: donors ?? FakeDonors(profile: profile ?? donor()),
        camps: camps,
        requests: requests,
      ),
    );
    await settle(tester);
  }

  Future<void> tab(WidgetTester tester, String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text(label),
      ),
    );
    await settle(tester);
  }

  testWidgets('shows impact, matching patients and the next camp', (
    tester,
  ) async {
    await open(
      tester,
      requests: FakeRequests(
        open: [
          bloodRequest('1'),
          bloodRequest('2', requesterId: 'me'),
          bloodRequest('3', bloodGroup: 'A-'), // O+ cannot give to A-
        ],
        mine: [
          bloodRequest('2', requesterId: 'me', acceptedBy: ['d1']),
        ],
      ),
    );
    expect(find.text('04/05/2020'), findsOneWidget);
    expect(find.text('Any time'), findsOneWidget);
    expect(find.text('Patients you can help'), findsOneWidget);
    expect(find.text('Blood needed'), findsOneWidget);
    expect(find.text('Patient 2'), findsOneWidget);
    expect(find.text('Patient 1'), findsNothing);
    expect(find.text('Accepted by 1 donor(s)'), findsOneWidget);
    expect(find.text('Next camp near you'), findsOneWidget);
  });

  testWidgets('a camp the donor applied to comes first', (tester) async {
    await open(
      tester,
      camps: FakeCamps(
        applications: [
          CampApplication(campPath: camp.path, status: ApplicantStatus.pending),
        ],
      ),
    );
    expect(find.text('Your next camp'), findsOneWidget);
  });

  testWidgets('does not offer patients to a donor who cannot donate', (
    tester,
  ) async {
    await open(
      tester,
      profile: donor(eligibility: Eligibility.notEligible),
      requests: FakeRequests(open: [bloodRequest('1')]),
    );
    expect(find.text('Patients you can help'), findsNothing);
  });

  testWidgets('eligibility can be checked once a week', (tester) async {
    Future<void> openAfter(Duration age) => open(
      tester,
      profile: donor(
        eligibility: Eligibility.eligible,
        checkedAt: DateTime.now().subtract(age),
      ),
    );
    await openAfter(const Duration(days: 6));
    expect(find.textContaining('Next check:'), findsOneWidget);
    await tester.tap(find.text('You can apply to donate blood'));
    await settle(tester);
    expect(find.text('Eligibility'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    await openAfter(const Duration(days: 8));
    await tester.tap(find.text('Tap to check again'));
    await settle(tester);
    expect(find.text('Eligibility'), findsOneWidget);
  });

  testWidgets('opening pages again does not load the same data again', (
    tester,
  ) async {
    final donors = FakeDonors(profile: donor());
    final camps = FakeCamps();
    await open(tester, donors: donors, camps: camps);
    for (var i = 0; i < 3; i++) {
      await tab(tester, 'Profile');
      expect(find.text('Lives saved'), findsOneWidget);
      await tab(tester, 'Search');
      expect(find.text('Meera'), findsOneWidget);
      await tab(tester, 'Home');
      await tester.tap(find.text('Nearby donors'));
      await settle(tester);
      await tester.pageBack();
      await settle(tester);
    }
    expect(camps.applicationLoads, 1);
    expect(donors.searches, 1);

    await tab(tester, 'Search');
    await tester.tap(find.byTooltip('Refresh'));
    await settle(tester);
    expect(donors.searches, 2);
  });

  testWidgets('blood banks: tapping a pin shows its card', (tester) async {
    AppMap.testBuilder = (map) => Column(
      children: [
        for (final marker in map.markers)
          TextButton(
            onPressed: () => map.onMarkerTap!(marker.id),
            child: Text('pin ${marker.id}'),
          ),
      ],
    );
    addTearDown(() => AppMap.testBuilder = null);
    await tester.pumpWidget(
      withFakes(const MaterialApp(home: BloodBanksPage())),
    );
    await settle(tester);
    expect(find.text('City Hospital'), findsOneWidget);
    await tester.tap(find.byTooltip('Show map'));
    await settle(tester);
    expect(find.text('City Hospital'), findsNothing);
    await tester.tap(find.text('pin me'));
    await settle(tester);
    expect(find.text('City Hospital'), findsOneWidget);
  });
}
