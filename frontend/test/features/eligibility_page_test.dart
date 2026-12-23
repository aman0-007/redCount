import 'package:blood_donor/features/eligibility/presentation/eligibility_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

void main() {
  late FakeDonors donors;

  Future<void> answer(WidgetTester tester, List<String> answers) async {
    donors = FakeDonors();
    await tester.pumpWidget(withFakes(
      const MaterialApp(home: EligibilityPage()),
      donors: donors,
    ));
    for (final text in answers) {
      await tester.tap(find.text(text));
      await tester.pump();
    }
  }

  testWidgets('sends each answer for its own question', (tester) async {
    await answer(tester, ['No', 'No', 'Yes', 'No', 'Submit']);
    expect(donors.submitted!.toJson(), {
      'underweight': false,
      'hasListedCondition': false,
      'recentTattoo': true,
      'recentImmunisation': false,
    });
  });

  testWidgets('going back replaces the previous answer', (tester) async {
    await answer(
      tester,
      ['Yes', 'Previous question', 'No', 'No', 'No', 'No', 'Submit'],
    );
    expect(donors.submitted!.toJson().values, everyElement(isFalse));
  });

  testWidgets('cannot submit before every question is answered',
      (tester) async {
    await answer(tester, ['No', 'No', 'No']);
    expect(find.text('Submit'), findsNothing);
  });
}
