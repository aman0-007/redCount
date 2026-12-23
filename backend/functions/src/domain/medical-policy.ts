/**
 * All medical decisions live in this file.
 *
 * The criteria come from the questions the app already asked. They have not
 * been reviewed by a medical professional and must be before real use.
 */

export const MINIMUM_DONOR_AGE = 18;

/** Donor self-check. Each question is phrased so that "yes" is a risk. */
export interface EligibilityAnswers {
  underweight: boolean;
  hasListedCondition: boolean;
  recentTattoo: boolean;
  recentImmunisation: boolean;
}

export function evaluateEligibility(
  answers: EligibilityAnswers,
): "eligible" | "notEligible" {
  return Object.values(answers).some((yes) => yes) ? "notEligible" : "eligible";
}

/** Questionnaire filled in by hospital staff at a camp. */
export interface ScreeningAnswers {
  hasDiabetes: boolean;
  heartOrLungProblems: boolean;
  recentCovid19: boolean;
  hivPositive: boolean;
  hadCancer: boolean;
  recentVaccination: boolean;
}

/** A "yes" to any of these always rejects the donor. */
const REJECTING: ReadonlyArray<keyof ScreeningAnswers> = [
  "heartOrLungProblems", "recentCovid19", "hivPositive", "hadCancer",
];

/** A "yes" to any of these needs a member of staff to confirm explicitly. */
const NEEDS_REVIEW: ReadonlyArray<keyof ScreeningAnswers> = [
  "hasDiabetes", "recentVaccination",
];

export interface ScreeningResult {
  outcome: "accepted" | "rejected" | "needsReview";
  reasons: Array<keyof ScreeningAnswers>;
}

export function evaluateScreening(
  answers: ScreeningAnswers,
  reviewConfirmed: boolean,
): ScreeningResult {
  const rejecting = REJECTING.filter((key) => answers[key]);
  if (rejecting.length > 0) return {outcome: "rejected", reasons: rejecting};

  const review = NEEDS_REVIEW.filter((key) => answers[key]);
  if (review.length > 0 && !reviewConfirmed) {
    return {outcome: "needsReview", reasons: review};
  }
  return {outcome: "accepted", reasons: review};
}

/** Age in whole years. `birthDate` is YYYY-MM-DD. */
export function ageOn(birthDate: string, today: Date): number {
  const [year, month, day] = birthDate.split("-").map(Number);
  const hadBirthday =
    today.getUTCMonth() + 1 > month ||
    (today.getUTCMonth() + 1 === month && today.getUTCDate() >= day);
  return today.getUTCFullYear() - year - (hadBirthday ? 0 : 1);
}

export function isOldEnough(birthDate: string, today = new Date()): boolean {
  return ageOn(birthDate, today) >= MINIMUM_DONOR_AGE;
}
