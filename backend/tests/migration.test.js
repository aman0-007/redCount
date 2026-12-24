import {initializeApp} from "firebase-admin/app";
import {GeoPoint, getFirestore, Timestamp} from "firebase-admin/firestore";
import {beforeEach, expect, it} from "vitest";
import {
  applyMigration,
  legacyDateToIso,
  planMigration,
} from "../scripts/legacy.js";

if (!process.env.FIRESTORE_EMULATOR_HOST) {
  throw new Error("Run these tests with `npm test`, against the emulator");
}
const db = getFirestore(initializeApp({projectId: "demo-migration"}));

beforeEach(async () => {
  for (const collection of await db.listCollections()) {
    await db.recursiveDelete(collection);
  }
  await db.doc("users/d1").set({
    name: "Asha", email: "a@gmail.com", phone: "98", dob: "5/3/2001",
    gender: "Female", BloodGroup: "O+", lifeSaved: 2,
    currentPosition: new GeoPoint(19.0761, 72.8774),
    "full address": "Chembur", eligibilityToDonate: "notEligible",
  });
  await db.doc("donors/d1").set({});
  await db.doc("users/broken").set({name: "No details"});
  await db.doc("hospital/h1").set({
    name: "City", email: "c@gmail.com", currentPosition: new GeoPoint(19, 72),
  });
  await db.doc("hospital/h1/sessions/Camp A").set({
    name: "Camp A", status: "closed", currentPosition: new GeoPoint(19, 72),
    date: Timestamp.fromDate(new Date("2024-10-20T00:00:00+05:30")),
    startTime: Timestamp.fromDate(new Date("2024-09-01T09:30:00+05:30")),
    donors: {d1: {
      name: "Asha", dob: "5/3/2001", status: "accepted", bloodGroup: "O+",
    }},
  });
  await db.doc("notifications/n1").set({
    userId: "p1", patientName: "Ravi", mobile: "912", date: "1/9/2024",
    gender: "Male", selectedBloodGroup: "A+", numberOfUnits: 2,
    solved: "Yes", solvedBy: "d1", donors: {d1: {name: "Asha"}},
    currentPosition: {latitude: 19, longitude: 72},
  });
});

it("copies old data into the new layout and is safe to repeat", async () => {
  const get = async (path) => (await db.doc(path).get()).data();
  const plan = await planMigration(db);
  expect(plan.skipped).toHaveLength(1);
  await applyMigration(db, plan);

  expect(await get("donors/d1"))
    .toMatchObject({birthDate: "2001-03-05", eligibility: "pending"});
  expect(await get("hospitals/h1")).toMatchObject({status: "pending"});
  const camp = await get("hospitals/h1/camps/Camp A");
  expect(camp.status).toBe("closed");
  // Date from one field, time of day from the other.
  expect(camp.startsAt.toDate()).toEqual(new Date("2024-10-20T09:30:00+05:30"));
  expect(await get("hospitals/h1/camps/Camp A/applicants/d1"))
    .toMatchObject({donorId: "d1", status: "accepted"});
  const request = await get("bloodRequests/n1");
  expect(request).toMatchObject({latitude: 19, longitude: 72});
  expect(request).not.toHaveProperty("mobile");
  expect(request).not.toHaveProperty("patientName");
  expect(await get("bloodRequests/n1/private/contact"))
    .toMatchObject({mobile: "912", patientName: "Ravi"});
  expect(await get("bloodRequests/n1/responses/d1"))
    .toMatchObject({donorId: "d1", status: "donated"});
  expect(await get("users/d1")).toMatchObject({lifeSaved: 2});

  expect((await planMigration(db)).writes).toEqual([]);
});

it("ignores old dates that do not exist", () => {
  expect(legacyDateToIso("5/3/2001")).toBe("2001-03-05");
  expect(legacyDateToIso("31/2/2001")).toBeNull();
  expect(legacyDateToIso(undefined)).toBeNull();
});
