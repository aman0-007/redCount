import {
  FieldValue,
  GeoPoint,
  type Transaction,
} from "firebase-admin/firestore";
import type {z} from "zod";
import {
  donationRef,
  donorRef,
  requestContactRef,
  requestDonorRef,
  requestsRef,
} from "../config/collections.js";
import {db} from "../config/firebase.js";
import {isOldEnough} from "../domain/medical-policy.js";
import type {BloodRequest} from "../domain/types.js";
import {type Caller, fail} from "../shared/callable.js";
import type {
  confirmDonationSchema,
  createRequestSchema,
  requestSchema,
} from "../shared/schemas.js";
import {assertMayDonate, requireDonor} from "./donors.js";

async function requireOpenRequest(
  tx: Transaction,
  requestId: string,
): Promise<BloodRequest> {
  const request = (await tx.get(requestsRef().doc(requestId))).data() as
    BloodRequest | undefined;
  if (!request) return fail("not-found", "Request not found.");
  if (request.status !== "open") {
    return fail("failed-precondition", "This request is no longer open.");
  }
  return request;
}

function assertRequester(request: BloodRequest, uid: string): void {
  if (request.requesterId !== uid) {
    fail("permission-denied", "Only the person who asked can do this.");
  }
}

export async function createRequest(
  caller: Caller,
  {mobile, ...input}: z.output<typeof createRequestSchema>,
): Promise<{requestId: string}> {
  const ref = requestsRef().doc();
  await db.runTransaction(async (tx) => {
    await requireDonor(tx, caller.uid);
    const request: BloodRequest = {
      ...input,
      requesterId: caller.uid,
      location: new GeoPoint(input.location.latitude, input.location.longitude),
      unitsReceived: 0,
      status: "open",
      acceptedBy: [],
    };
    tx.set(ref, {...request, createdAt: FieldValue.serverTimestamp()});
    tx.set(requestContactRef(ref.id), {mobile});
  });
  return {requestId: ref.id};
}

export async function cancelRequest(
  caller: Caller,
  {requestId}: z.output<typeof requestSchema>,
): Promise<void> {
  await db.runTransaction(async (tx) => {
    const request = await requireOpenRequest(tx, requestId);
    assertRequester(request, caller.uid);
    tx.update(requestsRef().doc(requestId), {status: "cancelled"});
  });
}

/** Accepting shares the donor's phone number with the requester only. */
export async function acceptRequest(
  caller: Caller,
  {requestId}: z.output<typeof requestSchema>,
): Promise<void> {
  await db.runTransaction(async (tx) => {
    const request = await requireOpenRequest(tx, requestId);
    const donor = await requireDonor(tx, caller.uid);
    if (request.requesterId === caller.uid) {
      fail("failed-precondition", "You cannot accept your own request.");
    }
    if (request.acceptedBy.includes(caller.uid)) {
      fail("already-exists", "You have already accepted this request.");
    }
    assertMayDonate(donor);
    if (!isOldEnough(donor.birthDate)) {
      fail("failed-precondition", "Donors must be at least 18 years old.");
    }
    tx.update(requestsRef().doc(requestId), {
      acceptedBy: FieldValue.arrayUnion(caller.uid),
    });
    tx.set(requestDonorRef(requestId, caller.uid), {
      name: donor.name,
      phone: donor.phone,
      gender: donor.gender,
      bloodGroup: donor.bloodGroup,
      status: "accepted",
      acceptedAt: FieldValue.serverTimestamp(),
    });
  });
}

/** The requester confirms one unit received from a donor who accepted. */
export async function confirmDonation(
  caller: Caller,
  {requestId, donorId}: z.output<typeof confirmDonationSchema>,
): Promise<void> {
  await db.runTransaction(async (tx) => {
    const request = await requireOpenRequest(tx, requestId);
    assertRequester(request, caller.uid);
    const donor = await tx.get(requestDonorRef(requestId, donorId));
    if (!donor.exists) fail("not-found", "This donor has not accepted.");
    if (donor.get("status") === "donated") {
      fail("already-exists", "This donation is already recorded.");
    }

    const unitsReceived = request.unitsReceived + 1;
    tx.update(requestsRef().doc(requestId), {
      unitsReceived,
      status: unitsReceived >= request.units ? "fulfilled" : "open",
    });
    tx.update(donor.ref, {status: "donated"});
    tx.update(donorRef(donorId), {
      livesSaved: FieldValue.increment(1),
      lastDonationAt: FieldValue.serverTimestamp(),
    });
    tx.set(donationRef(donorId, requestId), {
      type: "request",
      title: `Donation for ${request.patientName}`,
      status: "donated",
      updatedAt: FieldValue.serverTimestamp(),
    });
  });
}
