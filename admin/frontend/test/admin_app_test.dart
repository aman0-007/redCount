import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:redcountadmin/features/auth/data/auth_repository.dart';
import 'package:redcountadmin/features/hospitals/data/hospital.dart';

import 'support/fakes.dart';

void main() {
  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.tap(finder);
    // Not pumpAndSettle: a busy button animates while a dialog is open.
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  group('access', () {
    testWidgets('signed out: login', (tester) async {
      await tester.pumpWidget(adminApp(auth: FakeAuth(uid: null)));
      await tester.pumpAndSettle();
      expect(find.text('Login'), findsOneWidget);
    });

    testWidgets('not an admin: no data', (tester) async {
      await tester.pumpWidget(
        adminApp(auth: FakeAuth(access: AdminAccess.denied)),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('does not have admin access'), findsOneWidget);
      expect(find.text('Donors'), findsNothing);
    });

    testWidgets('email not verified: can ask for the email', (tester) async {
      await tester.pumpWidget(
        adminApp(auth: FakeAuth(access: AdminAccess.emailNotVerified)),
      );
      await tester.pumpAndSettle();
      expect(find.text('Send the email'), findsOneWidget);
      expect(find.text('Donors'), findsNothing);
    });

    testWidgets('admin: dashboard', (tester) async {
      await tester.pumpWidget(adminApp());
      await tester.pumpAndSettle();
      expect(find.text('1 waiting for approval'), findsOneWidget);
    });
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
    final hospitals = FakeHospitals();
    await tester.pumpWidget(adminApp(hospitals: hospitals));
    await tester.pumpAndSettle();
    await tap(tester, find.text('Hospitals'));
    await tap(tester, find.text('City Hospital'));
    await tap(tester, find.widgetWithText(FilledButton, 'Approve'));
    await tap(tester, find.text('Back'));
    expect(hospitals.changes, isEmpty);
    await tap(tester, find.widgetWithText(FilledButton, 'Approve'));
    await tap(tester, find.widgetWithText(TextButton, 'Approve'));
    expect(hospitals.changes, {'h1': HospitalStatus.approved});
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
