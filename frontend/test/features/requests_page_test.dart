import 'package:blood_donor/features/requests/data/blood_request.dart';
import 'package:blood_donor/features/requests/presentation/requests_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

void main() {
  testWidgets('hides own requests and asks before sharing details', (
    tester,
  ) async {
    final requests = FakeRequests(
      open: [
        bloodRequest('1'),
        bloodRequest('2', requesterId: 'me'),
      ],
    );
    await tester.pumpWidget(
      withFakes(const MaterialApp(home: RequestsPage()), requests: requests),
    );
    await settle(tester);
    expect(find.text('Blood needed'), findsOneWidget);
    expect(find.text('Patient 1'), findsNothing);

    await tester.tap(find.text('Accept'));
    await settle(tester);
    expect(requests.accepted, isEmpty);
    await tester.tap(find.text('Accept').last);
    await settle(tester);
    expect(requests.accepted, ['1']);
  });

  testWidgets('shows the patient after accepting, and can withdraw', (
    tester,
  ) async {
    final requests = FakeRequests(
      open: [
        bloodRequest('1', acceptedBy: ['me']),
      ],
    );
    await tester.pumpWidget(
      withFakes(const MaterialApp(home: RequestsPage()), requests: requests),
    );
    await settle(tester);
    expect(find.text('Patient 1'), findsOneWidget);
    expect(find.text('9000000001'), findsOneWidget);
    await tester.tap(find.text('Withdraw'));
    await settle(tester);
    await tester.tap(find.text('Withdraw').last);
    await settle(tester);
    expect(requests.withdrawn, ['1']);
  });

  testWidgets('a request can be reported', (tester) async {
    final requests = FakeRequests(open: [bloodRequest('1')]);
    await tester.pumpWidget(
      withFakes(const MaterialApp(home: RequestsPage()), requests: requests),
    );
    await settle(tester);
    await tester.tap(find.text('Report this request'));
    await settle(tester);
    await tester.tap(find.text('They ask for money'));
    await settle(tester);
    expect(requests.reports, {'1': ReportReason.money});
  });

  testWidgets('accepting needs a confirmed email', (tester) async {
    final requests = FakeRequests(open: [bloodRequest('1')]);
    await tester.pumpWidget(
      withFakes(
        const MaterialApp(home: RequestsPage()),
        auth: FakeAuth('me', false),
        requests: requests,
      ),
    );
    await settle(tester);
    await tester.tap(find.text('Accept'));
    await settle(tester);
    expect(find.text('Confirm your email'), findsOneWidget);
    await tester.tap(find.text('I have opened it'));
    await settle(tester);
    expect(find.textContaining('Not confirmed yet'), findsOneWidget);
    await tester.tap(find.text('Not now'));
    await settle(tester);
    expect(find.text('Accept this request?'), findsNothing);
    expect(requests.accepted, isEmpty);
  });
}
