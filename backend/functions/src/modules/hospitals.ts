import {GeoPoint, type Transaction} from "firebase-admin/firestore";
import type {z} from "zod";
import {donorRef, hospitalRef} from "../config/collections.js";
import {db} from "../config/firebase.js";
import type {Hospital} from "../domain/types.js";
import {type Caller, fail} from "../shared/callable.js";
import type {registerHospitalSchema} from "../shared/schemas.js";

/** New hospitals start as "pending" and can do nothing until approved. */
export async function registerHospital(
  caller: Caller,
  input: z.output<typeof registerHospitalSchema>,
): Promise<void> {
  await db.runTransaction(async (tx) => {
    const [existing, donor] = await tx.getAll(
      hospitalRef(caller.uid),
      donorRef(caller.uid),
    );
    if (existing.exists || donor.data()?.name) {
      fail("already-exists", "This account is already registered.");
    }
    const hospital: Hospital = {
      ...input,
      location: new GeoPoint(input.location.latitude, input.location.longitude),
      email: caller.email,
      status: "pending",
    };
    tx.set(hospitalRef(caller.uid), hospital);
  });
}

export async function requireApprovedHospital(
  tx: Transaction,
  uid: string,
): Promise<Hospital> {
  const hospital = (await tx.get(hospitalRef(uid))).data() as
    Hospital | undefined;
  if (hospital?.status !== "approved") {
    return fail(
      "permission-denied",
      "Only approved hospitals and blood banks can do this.",
    );
  }
  return hospital;
}
