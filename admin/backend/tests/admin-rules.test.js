import {readFileSync} from "node:fs";
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from "@firebase/rules-unit-testing";
import {
  collection, collectionGroup, deleteDoc, doc, getCountFromServer, getDoc,
  getDocs, orderBy, query, setDoc, updateDoc, where,
} from "firebase/firestore";
import {afterAll, beforeAll, beforeEach, describe, it} from "vitest";

const CAMP = "hospitals/h1/camps/c1";
let env;
const as = (uid, verified = true) => env.authenticatedContext(
  uid, {email: `${uid}@gmail.com`, email_verified: verified},
).firestore();

beforeAll(async () => {
  env = await initializeTestEnvironment({
    projectId: "demo-blood-donation",
    firestore: {
      rules: readFileSync("../../backend/firestore.rules", "utf8"),
    },
  });
});
afterAll(() => env.cleanup());
beforeEach(async () => {
  await env.clearFirestore();
  await env.withSecurityRulesDisabled(async (context) => {
    const documents = {
      "admins/boss": {email: "boss@gmail.com"},
      "donors/d1": {name: "Asha", eligibility: "pending"},
      "hospitals/h1": {name: "City", status: "pending"},
      [CAMP]: {hospitalId: "h1", status: "open"},
      [`${CAMP}/applicants/d1`]: {donorId: "d1", status: "accepted"},
      "bloodRequests/r1": {requesterId: "p1", status: "open"},
      "bloodRequests/r1/responses/d1": {donorId: "d1", status: "donated"},
    };
    for (const [path, data] of Object.entries(documents)) {
      await setDoc(doc(context.firestore(), path), data);
    }
  });
});

/** Everything the admin app reads. */
const reads = {
  "all donors": (db) => getDocs(collection(db, "donors")),
  "the number of donors": (db) => getCountFromServer(
    query(collection(db, "donors"), orderBy("name")),
  ),
  "all hospitals": (db) => getDocs(collection(db, "hospitals")),
  "camp applicants": (db) => getDocs(collection(db, `${CAMP}/applicants`)),
  "camp donations": (db) => getDocs(query(
    collectionGroup(db, "applicants"), where("status", "==", "accepted"),
  )),
  "request donations": (db) => getDocs(query(
    collectionGroup(db, "responses"), where("status", "==", "donated"),
  )),
};

describe.each(Object.entries(reads))("reading %s", (_, read) => {
  it("is for admins with a verified email only", async () => {
    await assertSucceeds(read(as("boss")));
    await assertFails(read(as("boss", false)));
    await assertFails(read(as("stranger")));
    await assertFails(read(env.unauthenticatedContext().firestore()));
  });
});

it("lets only admins approve or reject hospitals", async () => {
  const set = (db, data) => updateDoc(doc(db, "hospitals/h1"), data);
  await assertFails(set(as("h1"), {status: "approved"}));
  await assertFails(set(as("stranger"), {status: "approved"}));
  await assertFails(set(as("boss", false), {status: "approved"}));
  await assertSucceeds(set(as("boss"), {status: "approved"}));
  await assertSucceeds(set(as("boss"), {status: "rejected"}));
  await assertFails(set(as("boss"), {status: "other"}));
  await assertFails(set(as("boss"), {name: "Renamed"}));
});

it("lets nobody make themselves or others an admin", async () => {
  for (const uid of ["boss", "stranger"]) {
    await assertFails(setDoc(doc(as(uid), "admins/stranger"), {email: "x"}));
    await assertFails(deleteDoc(doc(as(uid), "admins/boss")));
    await assertFails(getDocs(collection(as(uid), "admins")));
  }
  await assertSucceeds(getDoc(doc(as("stranger"), "admins/stranger")));
  await assertFails(getDoc(doc(as("stranger"), "admins/boss")));
});

it("does not let admins change donors or donation records", async () => {
  const db = as("boss");
  await assertFails(updateDoc(doc(db, "donors/d1"), {name: "X"}));
  await assertFails(deleteDoc(doc(db, "donors/d1")));
  await assertFails(
    updateDoc(doc(db, `${CAMP}/applicants/d1`), {status: "rejected"}),
  );
});
