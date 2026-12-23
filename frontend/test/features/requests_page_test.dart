import 'package:blood_donor/features/requests/presentation/requests_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  testWidgets('hides own requests and asks before sharing details',
      (tester) async {
    final requests = FakeRequests(
      open: [bloodRequest('1'), bloodRequest('2', requesterId: 'me')],
    );
    await tester.pumpWidget(withFakes(
      const MaterialApp(home: RequestsPage()),
      requests: requests,
    ));
    await settle(tester);
    expect(find.text('Patient 1'), findsOneWidget);
    expect(find.text('Patient 2'), findsNothing);

    await tester.tap(find.text('Accept'));
    await settle(tester);
    expect(requests.accepted, isEmpty);
    await tester.tap(find.text('Accept').last);
    await settle(tester);
    expect(requests.accepted, ['1']);
  });

  testWidgets('shows the contact only once accepted', (tester) async {
    await tester.pumpWidget(withFakes(
      const MaterialApp(home: RequestsPage()),
      requests: FakeRequests(
        open: [
          bloodRequest('1', acceptedBy: ['me']),
        ],
      ),
    ));
    await settle(tester);
    await tester.tap(find.text('Accepted: show contact'));
    await settle(tester);
    expect(find.textContaining('9000000001'), findsOneWidget);
  });
}
