import {auth, db} from "../../src/config/firebase.js";
import {hospitalRef} from "../../src/config/collections.js";
import type {Caller} from "../../src/shared/callable.js";
import {createCamp} from "../../src/modules/camps.js";
import {registerDonor} from "../../src/modules/donors.js";
import {registerHospital} from "../../src/modules/hospitals.js";

export const location = {latitude: 19.07609, longitude: 72.87743};

export const person = {
  name: "Asha",
  phone: "9876543210",
  birthDate: "1995-04-12",
  gender: "Female" as const,
  bloodGroup: "O+" as const,
};

export const caller = (uid: string): Caller =>
  ({uid, email: `${uid}@gmail.com`});

export async function reset(): Promise<void> {
  if (!process.env.FIRESTORE_EMULATOR_HOST) {
    throw new Error("These tests must only run against the emulator");
  }
  for (const collection of await db.listCollections()) {
    await db.recursiveDelete(collection);
  }
  const {users} = await auth.listUsers();
  if (users.length) await auth.deleteUsers(users.map((user) => user.uid));
}

export async function givenDonor(uid: string, overrides = {}): Promise<Caller> {
  await registerDonor(
    caller(uid),
    {...person, location, address: "Chembur", ...overrides},
  );
  return caller(uid);
}

export async function givenHospital(
  uid: string,
  status: "approved" | "pending" = "approved",
): Promise<Caller> {
  await registerHospital(
    caller(uid),
    {name: `Hospital ${uid}`, location, address: "Sion"},
  );
  await hospitalRef(uid).update({status});
  return caller(uid);
}

export const campInput = () => ({
  name: "Winter camp",
  email: "camp@gmail.com",
  contact: "9876543210",
  location,
  address: "Main hall",
  landmark: "",
  startsAt: new Date(Date.now() + 86_400_000).toISOString(),
});

export const givenCamp = async (hospital: Caller): Promise<string> =>
  (await createCamp(hospital, campInput())).campId;

export const requestInput = () => ({
  patientName: "Ravi",
  mobile: "9123456780",
  gender: "Male" as const,
  bloodGroup: "O+" as const,
  units: 1,
  location,
  address: "Ward 3",
  requiredBy: new Date(Date.now() + 86_400_000).toISOString().slice(0, 10),
});
