import {GeoPoint, type Transaction} from "firebase-admin/firestore";
import type {z} from "zod";
import {directoryRef, donorRef, hospitalRef} from "../config/collections.js";
import {db} from "../config/firebase.js";
import {evaluateEligibility} from "../domain/medical-policy.js";
import type {Donor, Eligibility} from "../domain/types.js";
import {type Caller, fail} from "../shared/callable.js";
import type {
  registerDonorSchema,
  submitEligibilitySchema,
  updateDonorLocationSchema,
} from "../shared/schemas.js";

/** Two decimals is roughly one kilometre: enough to sort by, not to locate. */
const approximate = (degrees: number) => Math.round(degrees * 100) / 100;

/**
 * Keeps the public listing in step with the private profile. Donors without a
 * location, or who are not eligible, are not listed at all, so that nobody can
 * read a health result from the directory.
 */
export function syncDirectory(
  tx: Transaction,
  uid: string,
  donor: Pick<Donor, "name" | "bloodGroup" | "location" | "eligibility">,
): void {
  const ref = directoryRef(uid);
  if (!donor.location || donor.eligibility === "notEligible") {
    tx.delete(ref);
    return;
  }
  tx.set(ref, {
    name: donor.name,
    bloodGroup: donor.bloodGroup,
    latitude: approximate(donor.location.latitude),
    longitude: approximate(donor.location.longitude),
  });
}

/** Reads a complete donor profile, or fails with a message for the user. */
export async function requireDonor(
  tx: Transaction,
  uid: string,
): Promise<Donor> {
  const donor = (await tx.get(donorRef(uid))).data() as Donor | undefined;
  // Old accounts have an empty donors/{uid} marker, which is not a profile.
  if (!donor?.name) return fail("not-found", "Donor profile not found.");
  return donor;
}

export function assertMayDonate(donor: Donor): void {
  if (donor.eligibility === "notEligible") {
    fail(
      "failed-precondition",
      "Your last self-check says you cannot donate right now. " +
        "Retake it if your situation has changed.",
    );
  }
}

export async function registerDonor(
  caller: Caller,
  input: z.output<typeof registerDonorSchema>,
): Promise<void> {
  await db.runTransaction(async (tx) => {
    const [existing, hospital] = await tx.getAll(
      donorRef(caller.uid),
      hospitalRef(caller.uid),
    );
    if (existing.data()?.name || hospital.exists) {
      fail("already-exists", "This account is already registered.");
    }
    const donor: Donor = {
      ...input,
      location: new GeoPoint(input.location.latitude, input.location.longitude),
      email: caller.email,
      eligibility: "pending",
      livesSaved: 0,
      lastDonationAt: null,
    };
    tx.set(donorRef(caller.uid), donor);
    syncDirectory(tx, caller.uid, donor);
  });
}

export async function updateDonorLocation(
  caller: Caller,
  input: z.output<typeof updateDonorLocationSchema>,
): Promise<void> {
  await db.runTransaction(async (tx) => {
    const donor = await requireDonor(tx, caller.uid);
    const location = new GeoPoint(
      input.location.latitude,
      input.location.longitude,
    );
    tx.update(donorRef(caller.uid), {location, address: input.address});
    syncDirectory(tx, caller.uid, {...donor, location});
  });
}

export async function submitEligibility(
  caller: Caller,
  answers: z.output<typeof submitEligibilitySchema>,
): Promise<{eligibility: Eligibility}> {
  const eligibility = evaluateEligibility(answers);
  await db.runTransaction(async (tx) => {
    const donor = await requireDonor(tx, caller.uid);
    tx.update(donorRef(caller.uid), {eligibility});
    syncDirectory(tx, caller.uid, {...donor, eligibility});
  });
  return {eligibility};
}
