import {readFileSync} from "node:fs";
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
  type RulesTestEnvironment,
} from "@firebase/rules-unit-testing";
import {
  collection,
  collectionGroup,
  doc,
  getDoc,
  getDocs,
  limit,
  orderBy,
  query,
  setDoc,
  updateDoc,
  where,
} from "firebase/firestore";
import {afterAll, beforeAll, describe, it} from "vitest";
import {applyToCamp} from "../../src/modules/camps.js";
import {acceptRequest, createRequest} from "../../src/modules/requests.js";
import {
  givenCamp,
  givenDonor,
  givenHospital,
  requestInput,
  reset,
} from "./helpers.js";

let env: RulesTestEnvironment;
let campId: string;
let requestId: string;
const as = (uid: string) => env.authenticatedContext(uid).firestore();
const anonymous = () => env.unauthenticatedContext().firestore();

beforeAll(async () => {
  await reset();
  env = await initializeTestEnvironment({
    projectId: "demo-blood-donation",
    firestore: {rules: readFileSync("../firestore.rules", "utf8")},
  });
  const [patient, donor] = [await givenDonor("p1"), await givenDonor("d1")];
  await givenDonor("other");
  const hospital = await givenHospital("h1");
  await givenHospital("h2");
  await givenHospital("hPending", "pending");
  campId = await givenCamp(hospital);
  await applyToCamp(donor, {hospitalId: "h1", campId});
  requestId = (await createRequest(patient, requestInput())).requestId;
  await acceptRequest(donor, {requestId});
});
afterAll(() => env.cleanup());

describe("donor data", () => {
  it("shows a full profile to its owner only", async () => {
    await assertSucceeds(getDoc(doc(as("d1"), "donors/d1")));
    await assertSucceeds(getDoc(doc(as("newUser"), "donors/newUser")));
    await assertFails(getDoc(doc(as("other"), "donors/d1")));
    await assertFails(getDoc(doc(as("h1"), "donors/d1")));
    await assertFails(getDocs(collection(as("other"), "donors")));
  });

  it("allows bounded directory searches for signed-in users", async () => {
    const search = (db: ReturnType<typeof as>) => query(
      collection(db, "donorDirectory"),
      where("bloodGroup", "==", "O+"),
      where("latitude", ">=", 18.5),
      where("latitude", "<=", 19.5),
      orderBy("latitude"),
      limit(100),
    );
    await assertSucceeds(getDocs(search(as("other"))));
    await assertFails(getDocs(search(anonymous())));
    await assertFails(getDocs(collection(as("other"), "donorDirectory")));
  });

  it("does not let clients write", async () => {
    await assertFails(updateDoc(doc(as("d1"), "donors/d1"), {livesSaved: 99}));
    await assertFails(setDoc(doc(as("x"), "hospitals/x"), {status: "approved"}));
    await assertFails(
      updateDoc(doc(as("hPending"), "hospitals/hPending"), {status: "approved"}),
    );
  });

  it("denies the old collections", async () => {
    await assertFails(getDoc(doc(as("d1"), "users/d1")));
    await assertFails(getDocs(collection(as("d1"), "notifications")));
  });
});

describe("hospitals and camps", () => {
  it("hides unapproved hospitals from everyone else", async () => {
    await assertSucceeds(getDocs(query(
      collection(as("d1"), "hospitals"), where("status", "==", "approved"),
    )));
    await assertFails(getDocs(collection(as("d1"), "hospitals")));
    await assertFails(getDoc(doc(as("d1"), "hospitals/hPending")));
    await assertSucceeds(getDoc(doc(as("hPending"), "hospitals/hPending")));
  });

  it("lists open camps across hospitals", async () => {
    await assertSucceeds(getDocs(query(
      collectionGroup(as("d1"), "camps"),
      where("status", "==", "open"),
      orderBy("startsAt"),
    )));
  });

  it("shows applicants only to that hospital and the applicant", async () => {
    const path = `hospitals/h1/camps/${campId}/applicants`;
    await assertSucceeds(getDocs(collection(as("h1"), path)));
    await assertSucceeds(getDoc(doc(as("d1"), `${path}/d1`)));
    await assertFails(getDocs(collection(as("h2"), path)));
    await assertFails(getDoc(doc(as("other"), `${path}/d1`)));
  });
});

describe("blood requests", () => {
  it("shows the patient's number only after a donor accepts", async () => {
    const path = `bloodRequests/${requestId}/private/contact`;
    await assertSucceeds(getDoc(doc(as("p1"), path)));
    await assertSucceeds(getDoc(doc(as("d1"), path)));
    await assertFails(getDoc(doc(as("other"), path)));
  });

  it("shows accepted donors to the requester only", async () => {
    const path = `bloodRequests/${requestId}/donors`;
    await assertSucceeds(getDocs(collection(as("p1"), path)));
    await assertFails(getDocs(collection(as("other"), path)));
    await assertFails(getDocs(collection(as("d1"), path)));
  });
});
