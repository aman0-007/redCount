import {describe, expect, it} from "vitest";
import {
  ageOn,
  evaluateEligibility,
  evaluateScreening,
  isOldEnough,
} from "../../src/domain/medical-policy.js";

const noRisks = {
  underweight: false,
  hasListedCondition: false,
  recentTattoo: false,
  recentImmunisation: false,
};
const healthy = {
  hasDiabetes: false,
  heartOrLungProblems: false,
  recentCovid19: false,
  hivPositive: false,
  hadCancer: false,
  recentVaccination: false,
};

describe("donor self-check", () => {
  it("is eligible when every answer is no", () => {
    expect(evaluateEligibility(noRisks)).toBe("eligible");
  });

  it.each(Object.keys(noRisks))("is not eligible when %s is yes", (key) => {
    expect(evaluateEligibility({...noRisks, [key]: true})).toBe("notEligible");
  });
});

describe("hospital screening", () => {
  it("accepts a donor with no risks", () => {
    expect(evaluateScreening(healthy, false).outcome).toBe("accepted");
  });

  it.each(["hivPositive", "hadCancer", "heartOrLungProblems", "recentCovid19"])(
    "rejects %s even if staff confirmed a review",
    (key) => {
      expect(evaluateScreening({...healthy, [key]: true}, true))
        .toEqual({outcome: "rejected", reasons: [key]});
    },
  );

  it.each(["hasDiabetes", "recentVaccination"])(
    "needs staff confirmation for %s",
    (key) => {
      const answers = {...healthy, [key]: true};
      expect(evaluateScreening(answers, false).outcome).toBe("needsReview");
      expect(evaluateScreening(answers, true).outcome).toBe("accepted");
    },
  );
});

describe("age", () => {
  it("counts whole years around the birthday", () => {
    expect(ageOn("2000-06-15", new Date("2018-06-14T12:00:00Z"))).toBe(17);
    expect(ageOn("2000-06-15", new Date("2018-06-15T12:00:00Z"))).toBe(18);
  });

  it("requires donors to be 18", () => {
    const today = new Date("2020-01-10T00:00:00Z");
    expect(isOldEnough("2002-01-10", today)).toBe(true);
    expect(isOldEnough("2002-01-11", today)).toBe(false);
  });
});
