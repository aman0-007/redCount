import 'package:blood_donor/features/account/presentation/account_page.dart';
import 'package:blood_donor/features/admin/presentation/reports_page.dart';
import 'package:blood_donor/features/auth/presentation/complete_profile_page.dart';
import 'package:blood_donor/features/camps/data/camp.dart';
import 'package:blood_donor/features/camps/presentation/open_camps_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

void main() {
  testWidgets('deleting the account asks for the password and confirms', (
    tester,
  ) async {
    final account = FakeAccount();
    await tester.pumpWidget(
      withFakes(const MaterialApp(home: AccountPage()), account: account),
    );
    await tester.tap(find.text('Delete account'));
    await settle(tester);
    await tester.tap(find.text('Delete my account'));
    await settle(tester);
    expect(find.text('Delete your account?'), findsNothing);

    await tester.enterText(find.byType(TextFormField), 'secret');
    await tester.tap(find.text('Delete my account'));
    await settle(tester);
    expect(account.deletions, 0);
    await tester.tap(find.text('Delete'));
    await settle(tester);
    expect(account.deletions, 1);
    expect(account.password, 'secret');
  });

  testWidgets('the legal texts open', (tester) async {
    await tester.pumpWidget(withFakes(const MaterialApp(home: AccountPage())));
    for (final (title, heading) in [
      ('Privacy policy', 'What we store'),
      ('Terms of use', 'Not a medical or emergency service'),
    ]) {
      await tester.tap(find.text(title));
      await settle(tester);
      expect(find.text(heading), findsOneWidget);
      expect(find.textContaining('**'), findsNothing);
      await tester.pageBack();
      await settle(tester);
    }
  });

  testWidgets('registering needs consent', (tester) async {
    tester.view.physicalSize = const Size(1200, 5000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      withFakes(const MaterialApp(home: CompleteProfilePage())),
    );
    await tester.tap(find.text('Register as donor'));
    await settle(tester);
    expect(find.text('Please read and accept this first'), findsOneWidget);
    await tester.tap(find.byType(Checkbox));
    await tester.tap(find.text('Register as donor'));
    await settle(tester);
    expect(find.text('Please read and accept this first'), findsNothing);
  });

  testWidgets('a camp application can be cancelled until screening', (
    tester,
  ) async {
    for (final status in [ApplicantStatus.pending, ApplicantStatus.accepted]) {
      final camps = FakeCamps(
        applications: [CampApplication(campPath: camp.path, status: status)],
      );
      await tester.pumpWidget(const SizedBox());
      await tester.pumpWidget(
        withFakes(const MaterialApp(home: OpenCampsPage()), camps: camps),
      );
      await settle(tester);
      if (status == ApplicantStatus.accepted) {
        expect(find.text('Screening done'), findsOneWidget);
        continue;
      }
      await tester.tap(find.text('Applied: cancel'));
      await settle(tester);
      await tester.tap(find.text('Cancel application'));
      await settle(tester);
      expect(camps.cancelled, [camp.path]);
    }
  });

  testWidgets('admins can block a reported user and remove the request', (
    tester,
  ) async {
    final admin = FakeAdmin();
    await tester.pumpWidget(
      withFakes(const MaterialApp(home: ReportsPage()), admin: admin),
    );
    await settle(tester);
    expect(find.text('They ask for money'), findsOneWidget);
    await tester.tap(find.text('Block user'));
    await settle(tester);
    await tester.tap(find.text('Block'));
    await settle(tester);
    expect(admin.blocked, {'spammer'});
    expect(find.text('Block user'), findsNothing);

    await tester.tap(find.text('Remove request'));
    await settle(tester);
    await tester.tap(find.text('Remove'));
    await settle(tester);
    expect(admin.settled, ['r1 true']);
    expect(find.text('Nobody has reported anything.'), findsOneWidget);
  });
}
