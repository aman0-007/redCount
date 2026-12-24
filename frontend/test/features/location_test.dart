import 'dart:async';

import 'package:app_map/app_map.dart';
import 'package:blood_donor/app/app.dart';
import 'package:blood_donor/core/location/location_service.dart';
import 'package:blood_donor/features/donors/presentation/donor_search_page.dart';
import 'package:blood_donor/features/hospitals/presentation/blood_banks_page.dart';
import 'package:blood_donor/features/requests/presentation/create_request_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

Future<void> tab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await settle(tester);
}

void main() {
  testWidgets('lists offer to turn location on, but never ask by themselves', (
    tester,
  ) async {
    final location = FakeLocation(LocationProblem.off);
    await tester.pumpWidget(
      withFakes(const MaterialApp(home: BloodBanksPage()), location: location),
    );
    await settle(tester);
    expect(find.text('Location is off'), findsOneWidget);
    expect(location.asked, 0);

    await tester.tap(find.text('Turn on'));
    await settle(tester);
    expect(location.asked, 1);
    expect(find.text('Location is off'), findsNothing);
    expect(find.text('Less than 1 km away'), findsOneWidget);
  });

  testWidgets('a user who says no can still open the settings', (tester) async {
    final location = FakeLocation(LocationProblem.off)..stubborn = true;
    await tester.pumpWidget(
      withFakes(const MaterialApp(home: BloodBanksPage()), location: location),
    );
    await settle(tester);
    await tester.tap(find.text('Turn on'));
    await settle(tester);
    expect(find.text('Location is still off'), findsOneWidget);
    await tester.tap(find.text('Settings'));
    await settle(tester);
    expect(location.openedSettings, 1);
  });

  testWidgets('blocked: opens the settings, and looks again afterwards', (
    tester,
  ) async {
    final location = FakeLocation(LocationProblem.blocked);
    await tester.pumpWidget(
      withFakes(const MaterialApp(home: DonorSearchPage()), location: location),
    );
    await settle(tester);
    expect(find.text('Location is blocked'), findsOneWidget);
    await tester.tap(find.text('Settings'));
    await settle(tester);
    expect(location.openedSettings, 1);
    expect(location.asked, 0);

    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    location.problem = null;
    for (final state in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(state);
    }
    await settle(tester);
    expect(find.text('Location is blocked'), findsNothing);
    expect(find.text('Meera'), findsOneWidget);
  });

  testWidgets('the map asks to turn location on', (tester) async {
    AppMap? map;
    AppMap.testBuilder = (widget) {
      map = widget;
      return const SizedBox.expand();
    };
    addTearDown(() => AppMap.testBuilder = null);
    tester.view.physicalSize = const Size(1200, 5000);
    addTearDown(tester.view.reset);
    final location = FakeLocation(LocationProblem.off)..stubborn = true;
    await tester.pumpWidget(
      withFakes(
        const MaterialApp(home: CreateRequestPage()),
        location: location,
      ),
    );
    await tester.tap(find.text('Select location'));
    await settle(tester);
    map!.onReady!();
    await settle(tester);
    expect(location.asked, 1);
    expect(find.text('Location is off'), findsOneWidget);

    location.stubborn = false;
    await tester.tap(find.text('Turn on'));
    await settle(tester);
    expect(find.text('Location is off'), findsNothing);
    expect(map!.myPosition, mumbai.toMapPoint());
    await tester.tap(find.text('Use this location'));
    await settle(tester);
    expect(find.text('Change location'), findsOneWidget);
    expect(find.text('Some street'), findsOneWidget);
  });

  testWidgets('Search reloads when the saved location changes', (tester) async {
    AppMap.testBuilder = (_) => const SizedBox.expand();
    addTearDown(() => AppMap.testBuilder = null);
    final donors = FakeDonors(profile: donor());
    await tester.pumpWidget(
      withFakes(const BloodDonationApp(), donors: donors),
    );
    await settle(tester);
    await tab(tester, 'Search');
    await tab(tester, 'Profile');
    await tester.ensureVisible(find.text('Change location'));
    await settle(tester);
    await tester.tap(find.text('Change location'));
    await settle(tester);
    await tester.tap(find.text('Use this location'));
    await settle(tester);
    await tab(tester, 'Search');
    expect(find.text('Meera'), findsOneWidget);
    expect(donors.searches, 2);
  });

  testWidgets('back leads to the home tab first', (tester) async {
    await tester.pumpWidget(
      withFakes(const BloodDonationApp(), donors: FakeDonors(profile: donor())),
    );
    await settle(tester);
    await tab(tester, 'Search');
    await tester.binding.handlePopRoute();
    await settle(tester);
    final bar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(bar.selectedIndex, 0);
  });

  testWidgets('tells when the phone is offline', (tester) async {
    final online = StreamController<bool>();
    await tester.pumpWidget(
      withFakes(
        const BloodDonationApp(),
        connection: FakeConnection(online.stream),
      ),
    );
    online.add(false);
    await settle(tester);
    expect(find.textContaining('No internet'), findsOneWidget);
    online.add(true);
    await settle(tester);
    expect(find.textContaining('No internet'), findsNothing);
  });

  testWidgets('a form scrolls to its first mistake', (tester) async {
    await tester.pumpWidget(
      withFakes(const MaterialApp(home: CreateRequestPage())),
    );
    await tester.scrollUntilVisible(
      find.text('Submit'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Submit'));
    await settle(tester);
    expect(tester.getTopLeft(find.text('Patient name')).dy, greaterThan(0));
  });

  testWidgets('without any place, Search says what to do', (tester) async {
    await tester.pumpWidget(
      withFakes(
        const MaterialApp(home: DonorSearchPage()),
        location: FakeLocation(LocationProblem.denied),
      ),
    );
    await settle(tester);
    expect(find.textContaining('add one to your profile'), findsOneWidget);
    await tester.tap(find.text('Allow'));
    await settle(tester);
    expect(find.text('Meera'), findsOneWidget);
  });
}
