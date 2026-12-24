import 'package:blood_donor/core/medical/medical_policy.dart';
import 'package:blood_donor/features/camps/presentation/donor_screening_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../support/fakes.dart';

void main() {
  Future<void> open(WidgetTester tester, FakeCamps camps) async {
    tester.view.physicalSize = const Size(1200, 4000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      withFakes(
        MaterialApp(
          home: Scaffold(
            body: DonorScreeningPage(camp: camp, applicant: applicant),
          ),
        ),
        camps: camps,
      ),
    );
  }

  Future<void> answerAllNo(WidgetTester tester) async {
    for (var i = 0; i < ScreeningQuestion.values.length; i++) {
      await tester.tap(find.text('No').at(i));
      await tester.pump();
    }
  }

  Future<void> submit(WidgetTester tester) async {
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    await tester.tap(find.text('Submit screening'));
    await settle(tester);
  }

  testWidgets('needs every answer and the confirmation', (tester) async {
    await open(tester, FakeCamps());
    FilledButton button() =>
        tester.widget(find.widgetWithText(FilledButton, 'Submit screening'));
    expect(button().onPressed, isNull);
    await answerAllNo(tester);
    expect(button().onPressed, isNull);
    await tester.tap(find.byType(Checkbox));
    await tester.pump();
    expect(button().onPressed, isNotNull);
  });

  testWidgets('leaving the review dialog accepts nothing', (tester) async {
    final camps = FakeCamps(outcomes: [ScreeningOutcome.needsReview]);
    await open(tester, camps);
    await answerAllNo(tester);
    await submit(tester);
    await tester.tap(find.text('Back'));
    await settle(tester);
    expect(camps.reviewConfirmations, [false]);
    expect(find.text('Submit screening'), findsOneWidget);
  });

  testWidgets('confirming the review sends it again', (tester) async {
    final camps = FakeCamps(
      outcomes: [ScreeningOutcome.needsReview, ScreeningOutcome.accepted],
    );
    await open(tester, camps);
    await answerAllNo(tester);
    await submit(tester);
    await tester.tap(find.text('Yes, accept'));
    await settle(tester);
    expect(camps.reviewConfirmations, [false, true]);
  });
}
