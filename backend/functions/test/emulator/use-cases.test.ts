import {beforeEach, describe, expect, it} from "vitest";
import {
  applicantRef,
  campDonationId,
  directoryRef,
  donationRef,
  donorRef,
  requestsRef,
} from "../../src/config/collections.js";
import {auth} from "../../src/config/firebase.js";
import {
  addWalkInDonor,
  applyToCamp,
  closeCamp,
  createCamp,
  screenDonor,
} from "../../src/modules/camps.js";
import {submitEligibility} from "../../src/modules/donors.js";
import {registerHospital} from "../../src/modules/hospitals.js";
import {
  acceptRequest,
  cancelRequest,
  confirmDonation,
  createRequest,
} from "../../src/modules/requests.js";
import {
  campInput,
  givenCamp,
  givenDonor,
  givenHospital,
  location,
  person,
  requestInput,
  reset,
} from "./helpers.js";

const healthy = {
  hasDiabetes: false,
  heartOrLungProblems: false,
  recentCovid19: false,
  hivPositive: false,
  hadCancer: false,
  recentVaccination: false,
};
const details = {vesAutonomous: "", bdcSource: "", reference: ""};
const allNo = {
  underweight: false,
  hasListedCondition: false,
  recentTattoo: false,
  recentImmunisation: false,
};

beforeEach(reset);

describe("donors", () => {
  it("lists donors with an approximate location and no contact details", async () => {
    await givenDonor("d1");
    expect((await directoryRef("d1").get()).data()).toEqual({
      name: "Asha", bloodGroup: "O+", latitude: 19.08, longitude: 72.88,
    });
  });

  it("cannot register the same account as a donor and a hospital", async () => {
    const donor = await givenDonor("d1");
    await expect(givenDonor("d1")).rejects.toThrow("already registered");
    await expect(registerHospital(donor, {name: "H", location, address: "A"}))
      .rejects.toThrow("already registered");
  });

  it("removes ineligible donors from the listing and allows a retake", async () => {
    const donor = await givenDonor("d1");
    await submitEligibility(donor, {...allNo, underweight: true});
    expect((await donorRef("d1").get()).get("eligibility")).toBe("notEligible");
    expect((await directoryRef("d1").get()).exists).toBe(false);

    await submitEligibility(donor, allNo);
    expect((await donorRef("d1").get()).get("eligibility")).toBe("eligible");
    expect((await directoryRef("d1").get()).exists).toBe(true);
  });
});

describe("camps", () => {
  it("only lets approved hospitals create camps", async () => {
    const pending = await givenHospital("h1", "pending");
    await expect(createCamp(pending, campInput())).rejects.toThrow("approved");
    await expect(createCamp(await givenDonor("d1"), campInput()))
      .rejects.toThrow("approved");
  });

  it("keeps camps with the same name separate", async () => {
    const hospital = await givenHospital("h1");
    expect(await givenCamp(hospital)).not.toBe(await givenCamp(hospital));
  });

  it("records a donation only when screening accepts the donor", async () => {
    const hospital = await givenHospital("h1");
    const campId = await givenCamp(hospital);
    const donor = await givenDonor("d1");
    await applyToCamp(donor, {hospitalId: "h1", campId});
    await expect(applyToCamp(donor, {hospitalId: "h1", campId}))
      .rejects.toThrow("already applied");

    const input = {campId, donorId: "d1", details, reviewConfirmed: false};
    const review = {...healthy, hasDiabetes: true};
    expect((await screenDonor(hospital, {...input, answers: review})).outcome)
      .toBe("needsReview");
    expect((await applicantRef("h1", campId, "d1").get()).get("status"))
      .toBe("pending");

    await screenDonor(hospital, {...input, answers: healthy});
    expect((await donorRef("d1").get()).get("livesSaved")).toBe(1);
    const donation = donationRef("d1", campDonationId("h1", campId));
    expect((await donation.get()).get("status")).toBe("donated");

    await expect(screenDonor(hospital, {...input, answers: healthy}))
      .rejects.toThrow("already been screened");
    expect((await donorRef("d1").get()).get("livesSaved")).toBe(1);
  });

  it("rejects a donor with HIV and records no donation", async () => {
    const hospital = await givenHospital("h1");
    const campId = await givenCamp(hospital);
    await applyToCamp(await givenDonor("d1"), {hospitalId: "h1", campId});
    await screenDonor(hospital, {
      campId, donorId: "d1", details, reviewConfirmed: true,
      answers: {...healthy, hivPositive: true},
    });
    expect((await applicantRef("h1", campId, "d1").get()).get("status"))
      .toBe("rejected");
    expect((await donorRef("d1").get()).get("livesSaved")).toBe(0);
  });

  it("blocks ineligible donors, under-18s and closed camps", async () => {
    const hospital = await givenHospital("h1");
    const campId = await givenCamp(hospital);
    const target = {hospitalId: "h1", campId};
    const unwell = await givenDonor("d1");
    await submitEligibility(unwell, {...allNo, recentTattoo: true});
    await expect(applyToCamp(unwell, target)).rejects.toThrow("self-check");

    const birthDate = `${new Date().getUTCFullYear() - 10}-01-01`;
    await expect(applyToCamp(await givenDonor("d2", {birthDate}), target))
      .rejects.toThrow("18");

    await closeCamp(hospital, {campId});
    await expect(applyToCamp(await givenDonor("d3"), target))
      .rejects.toThrow("closed");
  });

  it("adds a walk-in donor and refuses an email already in use", async () => {
    const hospital = await givenHospital("h1");
    const campId = await givenCamp(hospital);
    const walkIn = {...person, campId, email: "walkin@gmail.com"};
    const {donorId} = await addWalkInDonor(hospital, walkIn);
    expect((await auth.getUser(donorId)).email).toBe("walkin@gmail.com");
    expect((await applicantRef("h1", campId, donorId).get()).exists).toBe(true);
    expect((await directoryRef(donorId).get()).exists).toBe(false);
    await expect(addWalkInDonor(hospital, walkIn))
      .rejects.toThrow("already has an account");
  });

  it("creates no account when the hospital is not approved", async () => {
    const hospital = await givenHospital("h1", "pending");
    await expect(addWalkInDonor(hospital, {
      ...person, campId: "x", email: "walkin@gmail.com",
    })).rejects.toThrow("approved");
    expect((await auth.listUsers()).users).toHaveLength(0);
  });
});

describe("blood requests", () => {
  it("goes from request to fulfilled donation", async () => {
    const patient = await givenDonor("p1");
    const donor = await givenDonor("d1");
    const {requestId} = await createRequest(patient, requestInput());
    const stored = await requestsRef().doc(requestId).get();
    expect(stored.data()).not.toHaveProperty("mobile");

    await expect(acceptRequest(patient, {requestId})).rejects.toThrow("own");
    await expect(confirmDonation(patient, {requestId, donorId: "d1"}))
      .rejects.toThrow("not accepted");
    await acceptRequest(donor, {requestId});
    await expect(confirmDonation(donor, {requestId, donorId: "d1"}))
      .rejects.toThrow("Only the person");

    await confirmDonation(patient, {requestId, donorId: "d1"});
    expect((await stored.ref.get()).get("status")).toBe("fulfilled");
    expect((await donorRef("d1").get()).get("livesSaved")).toBe(1);
    await expect(confirmDonation(patient, {requestId, donorId: "d1"}))
      .rejects.toThrow("no longer open");
  });

  it("only lets the requester cancel", async () => {
    const patient = await givenDonor("p1");
    const {requestId} = await createRequest(patient, requestInput());
    await expect(cancelRequest(await givenDonor("d1"), {requestId}))
      .rejects.toThrow("Only the person");
    await cancelRequest(patient, {requestId});
    await expect(acceptRequest(await givenDonor("d2"), {requestId}))
      .rejects.toThrow("no longer open");
  });
});
