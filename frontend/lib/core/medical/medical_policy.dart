/// All medical decisions the app makes.
///
/// `backend/firestore.rules` enforces the same rules, so change both together.
/// The criteria have not been reviewed by a medical professional and must be
/// before real use.
library;

const minimumDonorAge = 18;

/// [birthDate] is YYYY-MM-DD. Uses UTC, like the security rules.
bool isOldEnough(String birthDate, DateTime now) {
  final today = now.toUtc();
  final latest =
      (today.year - minimumDonorAge) * 10000 + today.month * 100 + today.day;
  return int.parse(birthDate.replaceAll('-', '')) <= latest;
}

/// Answers to the donor's self-check. True means the risk applies.
class EligibilityAnswers {
  const EligibilityAnswers({
    required this.underweight,
    required this.hasListedCondition,
    required this.recentTattoo,
    required this.recentImmunisation,
  });

  final bool underweight;
  final bool hasListedCondition;
  final bool recentTattoo;
  final bool recentImmunisation;

  /// Any single risk rules a donor out.
  bool get mayDonate => !(underweight ||
      hasListedCondition ||
      recentTattoo ||
      recentImmunisation);
}

/// What a "yes" to a screening question means.
enum YesMeans { reject, needsReview }

/// Questions the hospital asks at the camp.
enum ScreeningQuestion {
  hasDiabetes('Do you have diabetes?', YesMeans.needsReview),
  heartOrLungProblems(
    'Have you ever had problems with your heart or lungs?',
    YesMeans.reject,
  ),
  recentCovid19(
    'In the last 28 days have you had COVID-19?',
    YesMeans.reject,
  ),
  hivPositive(
    'Have you ever had a positive test for the HIV/AIDS virus?',
    YesMeans.reject,
  ),
  hadCancer('Have you ever had cancer?', YesMeans.reject),
  recentVaccination(
    'In the last 3 months have you had a vaccination?',
    YesMeans.needsReview,
  );

  const ScreeningQuestion(this.text, this.yesMeans);

  final String text;
  final YesMeans yesMeans;
}

enum ScreeningOutcome { accepted, rejected, needsReview }

/// [answers] must hold every question.
ScreeningOutcome screeningOutcome(
  Map<ScreeningQuestion, bool> answers, {
  required bool reviewConfirmed,
}) {
  bool anyYes(YesMeans meaning) => ScreeningQuestion.values
      .any((item) => item.yesMeans == meaning && answers[item]!);

  if (anyYes(YesMeans.reject)) return ScreeningOutcome.rejected;
  if (anyYes(YesMeans.needsReview) && !reviewConfirmed) {
    return ScreeningOutcome.needsReview;
  }
  return ScreeningOutcome.accepted;
}
