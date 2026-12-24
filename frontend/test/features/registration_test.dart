import 'package:blood_donor/app/app.dart';
import 'package:blood_donor/features/auth/presentation/account_type.dart';
import 'package:blood_donor/features/auth/presentation/complete_profile_page.dart';
import 'package:blood_donor/features/auth/presentation/sign_up_page.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../support/fakes.dart';

void main() {
  for (final (button, type) in [
    ('Register as a donor', AccountType.donor),
    ('Register a hospital', AccountType.hospital),
  ]) {
    testWidgets('$button: the choice is kept for step two', (tester) async {
      tester.view.physicalSize = const Size(1200, 2700);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        withFakes(const BloodDonationApp(), auth: FakeAuth(null)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
      final context = tester.element(find.byType(SignUpPage));
      expect(context.read<AccountTypeChoice>().value, type);
    });
  }

  testWidgets('step two shows the form for the chosen type', (tester) async {
    tester.view.physicalSize = const Size(1200, 4000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      withFakes(const MaterialApp(home: CompleteProfilePage())),
    );
    expect(find.text('Register as donor'), findsOneWidget);
    await tester.tap(find.text('Hospital'));
    await tester.pump();
    expect(find.text('Request approval'), findsOneWidget);
    expect(find.text('Register as donor'), findsNothing);
  });
}
