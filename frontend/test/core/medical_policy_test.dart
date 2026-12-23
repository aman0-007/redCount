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

  test('red cells only go to patients who can receive them', () {
    const canReceiveFrom = {
      'O-': ['O-'],
      'O+': ['O-', 'O+'],
      'A-': ['O-', 'A-'],
      'A+': ['O-', 'O+', 'A-', 'A+'],
      'B-': ['O-', 'B-'],
      'B+': ['O-', 'O+', 'B-', 'B+'],
      'AB-': ['O-', 'A-', 'B-', 'AB-'],
      'AB+': ['O-', 'O+', 'A-', 'A+', 'B-', 'B+', 'AB-', 'AB+'],
    };
    for (final MapEntry(key: patient, value: donors)
        in canReceiveFrom.entries) {
      expect(
        canReceiveFrom.keys.where((donor) => canGiveTo(donor, patient)),
        unorderedEquals(donors),
        reason: patient,
      );
    }
  });

  test('next donation: 90 days for men, 120 for others', () {
    final last = DateTime.utc(2024, 1, 1);
    expect(nextDonationDate(last, 'Male'), DateTime.utc(2024, 3, 31));
    expect(nextDonationDate(last, 'Female'), DateTime.utc(2024, 4, 30));
    expect(nextDonationDate(last, 'Other'), DateTime.utc(2024, 4, 30));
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
