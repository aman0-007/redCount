import 'package:blood_donor/app/app.dart';
import 'package:blood_donor/features/hospitals/data/hospital.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

void main() {
  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    await settle(tester);
  }

  Widget adminApp({FakeAuth? auth, FakeAdmin? admin, FakeExport? export}) =>
      withFakes(
        const BloodDonationApp(),
        auth: auth,
        admin: admin ?? FakeAdmin(),
        export: export,
      );

  testWidgets('email not verified: no data, can ask for the email', (
    tester,
  ) async {
    await tester.pumpWidget(adminApp(auth: FakeAuth('me', false)));
    await tester.pumpAndSettle();
    expect(find.text('Send the email'), findsOneWidget);
    expect(find.text('Donors'), findsNothing);
  });

  testWidgets('donors: search, then export what is shown', (tester) async {
    final export = FakeExport();
    await tester.pumpWidget(adminApp(export: export));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Donors'));
    expect(find.text('Ravi'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'ash');
    await tester.pump();
    expect(find.text('Ravi'), findsNothing);
    await tap(tester, find.byIcon(Icons.download));
    expect(export.rows!.single.first, 'Asha');
    expect(export.rows!.single.last, '20/10/2024');
  });

  testWidgets('hospitals: approving needs a confirmation', (tester) async {
    final admin = FakeAdmin();
    await tester.pumpWidget(adminApp(admin: admin));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Hospitals'));
    await tap(tester, find.text('City Hospital'));
    await tap(tester, find.widgetWithText(FilledButton, 'Approve'));
    await tap(tester, find.text('Back'));
    expect(admin.changes, isEmpty);
    await tap(tester, find.widgetWithText(FilledButton, 'Approve'));
    await tap(tester, find.widgetWithText(TextButton, 'Approve'));
    expect(admin.changes, {'me': HospitalStatus.approved});
    expect(find.widgetWithText(FilledButton, 'Approve'), findsNothing);
  });

  testWidgets('camp donors can be exported', (tester) async {
    final export = FakeExport();
    await tester.pumpWidget(adminApp(export: export));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Hospitals'));
    await tap(tester, find.text('Red Bank'));
    await tap(tester, find.text('Winter camp'));
    await tap(tester, find.byIcon(Icons.download));
    expect(export.fileName, 'Donors Winter camp');
    expect(export.rows, hasLength(1));
  });
}
