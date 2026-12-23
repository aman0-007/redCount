import 'package:blood_donor/core/medical/medical_policy.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('donors must be 18, counted from their birthday', () {
    final today = DateTime.utc(2024, 3, 5, 12);
    expect(isOldEnough('2006-03-05', today), isTrue);
    expect(isOldEnough('2006-03-06', today), isFalse);
    expect(isOldEnough('1990-12-31', today), isTrue);
  });

  test('any risk in the self-check rules a donor out', () {
    for (var risk = -1; risk < 4; risk++) {
      final answers = EligibilityAnswers(
        underweight: risk == 0,
        hasListedCondition: risk == 1,
        recentTattoo: risk == 2,
        recentImmunisation: risk == 3,
      );
      expect(answers.mayDonate, risk == -1);
    }
  });

  group('screening', () {
    ScreeningOutcome outcome(
      Set<ScreeningQuestion> yes, {
      bool reviewConfirmed = false,
    }) =>
        screeningOutcome(
          {for (final q in ScreeningQuestion.values) q: yes.contains(q)},
          reviewConfirmed: reviewConfirmed,
        );

    test('accepts a donor without risks', () {
      expect(outcome({}), ScreeningOutcome.accepted);
    });

    for (final question in [
      ScreeningQuestion.hivPositive,
      ScreeningQuestion.hadCancer,
      ScreeningQuestion.heartOrLungProblems,
      ScreeningQuestion.recentCovid19,
    ]) {
      test('always rejects ${question.name}', () {
        expect(
          outcome({question}, reviewConfirmed: true),
          ScreeningOutcome.rejected,
        );
      });
    }

    for (final question in [
      ScreeningQuestion.hasDiabetes,
      ScreeningQuestion.recentVaccination,
    ]) {
      test('needs a review for ${question.name}', () {
        expect(outcome({question}), ScreeningOutcome.needsReview);
        expect(
          outcome({question}, reviewConfirmed: true),
          ScreeningOutcome.accepted,
        );
      });
    }
  });
}
