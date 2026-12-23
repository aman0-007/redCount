import {
  FieldValue,
  GeoPoint,
  Timestamp,
  type Transaction,
} from "firebase-admin/firestore";
import type {z} from "zod";
import {
  applicantRef,
  campDonationId,
  campsRef,
  donationRef,
  donorRef,
} from "../config/collections.js";
import {auth, db} from "../config/firebase.js";
import {
  evaluateScreening,
  isOldEnough,
  type ScreeningResult,
} from "../domain/medical-policy.js";
import type {Camp, Donor} from "../domain/types.js";
import {type Caller, fail} from "../shared/callable.js";
import type {
  addWalkInDonorSchema,
  applyToCampSchema,
  campSchema,
  createCampSchema,
  screenDonorSchema,
} from "../shared/schemas.js";
import {assertMayDonate, requireDonor} from "./donors.js";
import {requireApprovedHospital} from "./hospitals.js";

const HOUR_MS = 60 * 60 * 1000;

async function requireOpenCamp(
  tx: Transaction,
  hospitalId: string,
  campId: string,
): Promise<Camp> {
  const camp = (await tx.get(campsRef(hospitalId).doc(campId))).data() as
    Camp | undefined;
  if (!camp) return fail("not-found", "Camp not found.");
  if (camp.status !== "open") {
    return fail("failed-precondition", "This camp is closed.");
  }
  return camp;
}

function assertOldEnough(birthDate: string): void {
  if (!isOldEnough(birthDate)) {
    fail("failed-precondition", "Donors must be at least 18 years old.");
  }
}

/** Records the application on both the camp and the donor's own history. */
function writeApplication(
  tx: Transaction,
  camp: Camp,
  campId: string,
  donorId: string,
  donor: Donor,
): void {
  tx.set(applicantRef(camp.hospitalId, campId, donorId), {
    name: donor.name,
    email: donor.email,
    phone: donor.phone,
    birthDate: donor.birthDate,
    gender: donor.gender,
    bloodGroup: donor.bloodGroup,
    status: "pending",
    appliedAt: FieldValue.serverTimestamp(),
  });
  tx.set(donationRef(donorId, campDonationId(camp.hospitalId, campId)), {
    type: "camp",
    title: camp.name,
    status: "pending",
    updatedAt: FieldValue.serverTimestamp(),
  });
}

export async function createCamp(
  caller: Caller,
  input: z.output<typeof createCampSchema>,
): Promise<{campId: string}> {
  const startsAt = new Date(input.startsAt);
  if (startsAt.getTime() < Date.now() - HOUR_MS) {
    fail("failed-precondition", "The start time has already passed.");
  }
  // A generated id means two camps with the same name never collide.
  const ref = campsRef(caller.uid).doc();
  await db.runTransaction(async (tx) => {
    const hospital = await requireApprovedHospital(tx, caller.uid);
    const camp: Camp = {
      ...input,
      hospitalId: caller.uid,
      hospitalName: hospital.name,
      location: new GeoPoint(input.location.latitude, input.location.longitude),
      startsAt: Timestamp.fromDate(startsAt),
      status: "open",
    };
    tx.set(ref, camp);
  });
  return {campId: ref.id};
}

export async function closeCamp(
  caller: Caller,
  {campId}: z.output<typeof campSchema>,
): Promise<void> {
  await db.runTransaction(async (tx) => {
    await requireApprovedHospital(tx, caller.uid);
    await requireOpenCamp(tx, caller.uid, campId);
    tx.update(campsRef(caller.uid).doc(campId), {status: "closed"});
  });
}

export async function applyToCamp(
  caller: Caller,
  {hospitalId, campId}: z.output<typeof applyToCampSchema>,
): Promise<void> {
  await db.runTransaction(async (tx) => {
    const camp = await requireOpenCamp(tx, hospitalId, campId);
    const donor = await requireDonor(tx, caller.uid);
    const existing = await tx.get(applicantRef(hospitalId, campId, caller.uid));
    if (existing.exists) {
      fail("already-exists", "You have already applied to this camp.");
    }
    assertMayDonate(donor);
    assertOldEnough(donor.birthDate);
    writeApplication(tx, camp, campId, caller.uid, donor);
  });
}

/**
 * Registers someone who turned up without an account. The account is created
 * here, so the hospital stays signed in, and no password is ever typed on the
 * hospital's device: the app sends the donor a "set your password" email.
 */
export async function addWalkInDonor(
  caller: Caller,
  {campId, ...person}: z.output<typeof addWalkInDonorSchema>,
): Promise<{donorId: string}> {
  assertOldEnough(person.birthDate);
  // Check permission before creating an account; repeated in the write below.
  await db.runTransaction(async (tx) => {
    await requireApprovedHospital(tx, caller.uid);
    await requireOpenCamp(tx, caller.uid, campId);
  });

  const user = await auth
    .createUser({email: person.email, displayName: person.name})
    .catch((error: {code?: string}) => {
      if (error.code === "auth/email-already-exists") {
        return fail(
          "already-exists",
          "This email already has an account. " +
            "Ask the donor to sign in and apply to the camp.",
        );
      }
      throw error;
    });

  try {
    await db.runTransaction(async (tx) => {
      await requireApprovedHospital(tx, caller.uid);
      const camp = await requireOpenCamp(tx, caller.uid, campId);
      // No location yet, so the donor is not listed until they add one.
      const donor: Donor = {
        ...person,
        location: null,
        address: "",
        eligibility: "pending",
        livesSaved: 0,
        lastDonationAt: null,
      };
      tx.set(donorRef(user.uid), donor);
      writeApplication(tx, camp, campId, user.uid, donor);
    });
  } catch (error) {
    await auth.deleteUser(user.uid);
    throw error;
  }
  return {donorId: user.uid};
}

/** Decides an application and, only if accepted, records the donation. */
export async function screenDonor(
  caller: Caller,
  input: z.output<typeof screenDonorSchema>,
): Promise<ScreeningResult> {
  const {campId, donorId, answers, details, reviewConfirmed} = input;
  const result = evaluateScreening(answers, reviewConfirmed);

  await db.runTransaction(async (tx) => {
    await requireApprovedHospital(tx, caller.uid);
    await requireOpenCamp(tx, caller.uid, campId);
    const applicant = await tx.get(applicantRef(caller.uid, campId, donorId));
    if (!applicant.exists) fail("not-found", "Applicant not found.");
    if (applicant.get("status") !== "pending") {
      fail("failed-precondition", "This donor has already been screened.");
    }
    if (result.outcome === "needsReview") return;

    const accepted = result.outcome === "accepted";
    if (accepted) assertOldEnough(applicant.get("birthDate"));

    tx.update(applicant.ref, {
      status: result.outcome,
      reasons: result.reasons,
      answers,
      details,
      screenedAt: FieldValue.serverTimestamp(),
    });
    tx.set(
      donationRef(donorId, campDonationId(caller.uid, campId)),
      {
        status: accepted ? "donated" : "rejected",
        updatedAt: FieldValue.serverTimestamp(),
      },
      {merge: true},
    );
    if (accepted) {
      tx.update(donorRef(donorId), {
        livesSaved: FieldValue.increment(1),
        lastDonationAt: FieldValue.serverTimestamp(),
      });
    }
  });
  return result;
}
