import {GeoPoint, Timestamp} from "firebase-admin/firestore";
import {beforeEach, expect, it} from "vitest";
import {db} from "../../src/config/firebase.js";
import {applyMigration, planMigration} from "../../src/shared/legacy.js";
import {reset} from "./helpers.js";

beforeEach(async () => {
  await reset();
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
    userId: "d1", patientName: "Ravi", mobile: "912", date: "1/9/2024",
    gender: "Male", selectedBloodGroup: "A+", numberOfUnits: 2, solved: "No",
    currentPosition: {latitude: 19, longitude: 72},
  });
});

it("copies old data into the new layout and is safe to repeat", async () => {
  const plan = await planMigration(db);
  expect(plan.skipped).toHaveLength(1);
  await applyMigration(db, plan);

  expect((await db.doc("donors/d1").get()).data()).toMatchObject({
    birthDate: "2001-03-05", eligibility: "pending", livesSaved: 2,
  });
  expect((await db.doc("hospitals/h1").get()).get("status")).toBe("pending");
  expect((await db.doc("hospitals/h1/camps/Camp A").get()).get("status"))
    .toBe("closed");
  expect((await db.doc("donors/d1/donations/h1_Camp A").get()).get("status"))
    .toBe("donated");
  expect((await db.doc("bloodRequests/n1").get()).data())
    .not.toHaveProperty("mobile");
  expect((await db.doc("bloodRequests/n1/private/contact").get()).get("mobile"))
    .toBe("912");
  expect((await db.doc("users/d1").get()).exists).toBe(true);

  expect((await planMigration(db)).writes).toEqual([]);
});
