import {readFileSync} from "node:fs";
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from "@firebase/rules-unit-testing";
import {
  arrayRemove, arrayUnion, collection, collectionGroup, deleteDoc, deleteField, doc,
  GeoPoint, getDoc, getDocs, limit, orderBy, query, serverTimestamp, setDoc,
  Timestamp, updateDoc, where, writeBatch,
} from "firebase/firestore";
import {afterAll, beforeAll, beforeEach, describe, it} from "vitest";

let env;
const as = (uid, verified = true) => env.authenticatedContext(
  uid, {email: `${uid}@gmail.com`, email_verified: verified},
).firestore();
const point = new GeoPoint(19.07609, 72.87743);
const inDays = (days) => new Date(Date.now() + days * 86_400_000);
const isoDate = (date) => date.toISOString().slice(0, 10);

const donor = (uid, more = {}) => ({
  name: "Asha", email: `${uid}@gmail.com`, phone: "9876543210",
  birthDate: "1995-04-12", gender: "Female", bloodGroup: "O+",
  location: point, address: "Chembur", eligibility: "pending",
  acceptedTermsAt: serverTimestamp(), ...more,
});
const fit = {eligibility: "eligible"};
const checked = (eligibility) => ({
  eligibility, eligibilityCheckedAt: serverTimestamp(),
});
const listing = {
  name: "Asha", bloodGroup: "O+", latitude: 19.08, longitude: 72.88,
};
const hospital = (uid, more = {}) => ({
  name: "City", email: `${uid}@gmail.com`, address: "Sion", location: point,
  status: "pending", acceptedTermsAt: serverTimestamp(), ...more,
});
const camp = (hospitalId, more = {}) => ({
  name: "Winter camp", hospitalId, hospitalName: "City",
  email: "camp@gmail.com", contact: "9876543210", address: "Main hall",
  landmark: "", location: point, startsAt: Timestamp.fromDate(inDays(1)),
  status: "open", ...more,
});
const applicant = (uid, more = {}) => ({
  donorId: uid, name: "Asha", email: `${uid}@gmail.com`, phone: "9876543210",
  birthDate: "1995-04-12", gender: "Female", bloodGroup: "O+",
  status: "pending", appliedAt: serverTimestamp(), ...more,
});
const walkIn = (more = {}) => applicant(null, {email: "", ...more});
const answers = (more = {}) => ({
  hasDiabetes: false, heartOrLungProblems: false, recentCovid19: false,
  hivPositive: false, hadCancer: false, recentVaccination: false, ...more,
});
const screening = (status, more = {}) => ({
  status, answers: answers(), reviewConfirmed: false,
  details: {vesAutonomous: "", bdcSource: "", reference: ""},
  screenedAt: serverTimestamp(), ...more,
});
const bloodRequest = (uid, more = {}) => ({
  requesterId: uid, bloodGroup: "O+", units: 2, unitsReceived: 0,
  latitude: 19.08, longitude: 72.88, requiredBy: isoDate(inDays(1)),
  status: "open", acceptedBy: [], createdAt: serverTimestamp(), slot: "0",
  ...more,
});
const patient = (more = {}) => ({
  patientName: "Ravi", gender: "Male", mobile: "9123456780",
  address: "Ward 3", location: point, ...more,
});
const response = (uid, more = {}) => ({
  donorId: uid, name: "Asha", phone: "9876543210", gender: "Female",
  bloodGroup: "O+", status: "accepted", acceptedAt: serverTimestamp(), ...more,
});

const CAMP = "hospitals/h1/camps/c1";
const REQUEST = "bloodRequests/r1";

/** Writes several documents at once: {path: data}. */
const create = (uid, documents, verified = true) => {
  const db = as(uid, verified);
  const batch = writeBatch(db);
  for (const [path, data] of Object.entries(documents)) {
    batch.set(doc(db, path), data);
  }
  return batch.commit();
};
/** Stores data without rules. */
const given = (documents) =>
  env.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    for (const [path, data] of Object.entries(documents)) {
      await setDoc(doc(db, path), data);
    }
  });

beforeAll(async () => {
  env = await initializeTestEnvironment({
    projectId: "demo-blood-donation",
    firestore: {rules: readFileSync("firestore.rules", "utf8")},
  });
});
afterAll(() => env.cleanup());
beforeEach(async () => {
  await env.clearFirestore();
  await given({
    "donors/d1": donor("d1", fit),
    "donors/d2": donor("d2", fit),
    "donors/unchecked": donor("unchecked"),
    "donors/unfit": donor("unfit", {eligibility: "notEligible"}),
    "donors/young": donor("young", {
      ...fit, birthDate: isoDate(inDays(-17 * 365)),
    }),
    "donors/p1": donor("p1"),
    "donorDirectory/d1": listing,
    "hospitals/h1": hospital("h1", {status: "approved"}),
    "hospitals/h2": hospital("h2", {status: "approved"}),
    "hospitals/waiting": hospital("waiting"),
    [CAMP]: camp("h1"),
    "hospitals/h1/camps/closed": camp("h1", {status: "closed"}),
    [REQUEST]: bloodRequest("p1"),
    [`${REQUEST}/private/contact`]: patient(),
  });
});

describe("donor profiles", () => {
  it("lets a new user register once, with a listing", async () => {
    await assertSucceeds(create("new", {
      "donors/new": donor("new"), "donorDirectory/new": listing,
    }));
    await assertFails(
      create("new", {"donors/new": donor("new", {name: "Someone else"})}),
    );
  });

  it("completes the empty profile of an old account", async () => {
    await given({"donors/old": {}});
    await assertSucceeds(create("old", {"donors/old": donor("old")}));
  });

  it.each([
    ["someone else's email", {email: "x@gmail.com"}],
    ["a chosen eligibility", {eligibility: "eligible"}],
    ["an unknown blood group", {bloodGroup: "Z"}],
    ["a bad birth date", {birthDate: "12/04/1995"}],
    ["extra fields", {admin: true}],
    ["an invented consent date", {
      acceptedTermsAt: Timestamp.fromDate(inDays(-1)),
    }],
  ])("refuses %s", async (_, change) => {
    await assertFails(create("new", {"donors/new": donor("new", change)}));
  });

  it("refuses to be a donor and a hospital", async () => {
    await assertFails(create("h1", {"donors/h1": donor("h1")}));
    await assertFails(create("d1", {"hospitals/d1": hospital("d1")}));
  });

  it("keeps profiles private", async () => {
    await assertSucceeds(getDoc(doc(as("d1"), "donors/d1")));
    await assertSucceeds(getDoc(doc(as("new"), "donors/new")));
    await assertFails(getDoc(doc(as("d2"), "donors/d1")));
    await assertFails(getDoc(doc(as("h1"), "donors/d1")));
    await assertFails(getDocs(collection(as("d2"), "donors")));
  });

  it("only changes location, phone or eligibility, by the owner", async () => {
    const ref = (uid) => doc(as(uid), "donors/d1");
    await assertSucceeds(updateDoc(ref("d1"), {location: point, address: "X"}));
    await assertFails(updateDoc(ref("d2"), checked("eligible")));
    await assertSucceeds(updateDoc(ref("d1"), checked("eligible")));
    await assertFails(updateDoc(ref("d1"), {bloodGroup: "A+"}));
    await assertSucceeds(updateDoc(ref("d1"), {phone: "9000000000"}));
    await assertFails(updateDoc(ref("d1"), {phone: "call me"}));
    await assertFails(updateDoc(ref("d2"), {phone: "9000000000"}));
  });

  it("allows one eligibility check a week", async () => {
    const ref = doc(as("d1"), "donors/d1");
    const lastCheck = (days) => given({
      "donors/d1": donor("d1", {
        eligibility: "eligible",
        eligibilityCheckedAt: Timestamp.fromDate(inDays(-days)),
      }),
    });
    await given({"donors/d1": donor("d1")});
    await assertFails(updateDoc(ref, {eligibility: "eligible"}));
    await assertFails(updateDoc(ref, {
      eligibility: "eligible",
      eligibilityCheckedAt: Timestamp.fromDate(inDays(-30)),
    }));
    await assertSucceeds(updateDoc(ref, checked("eligible")));
    await assertFails(updateDoc(ref, checked("eligible")));
    await assertFails(updateDoc(ref, {eligibilityCheckedAt: deleteField()}));
    await lastCheck(6.9);
    await assertFails(updateDoc(ref, checked("eligible")));
    await assertSucceeds(updateDoc(ref, {location: point, address: "Y"}));
    await lastCheck(7.1);
    await assertSucceeds(updateDoc(ref, checked("eligible")));
  });

  it("removes the listing of a donor who cannot donate", async () => {
    const db = as("d1");
    const unfit = checked("notEligible");
    await assertFails(updateDoc(doc(db, "donors/d1"), unfit));
    const batch = writeBatch(db);
    batch.update(doc(db, "donors/d1"), unfit);
    batch.delete(doc(db, "donorDirectory/d1"));
    await assertSucceeds(batch.commit());
    await assertFails(setDoc(doc(db, "donorDirectory/d1"), listing));
  });
});

describe("donor directory", () => {
  it("allows bounded searches for signed-in users", async () => {
    const search = (db) => query(
      collection(db, "donorDirectory"), where("bloodGroup", "==", "O+"),
      where("latitude", ">=", 18.5), where("latitude", "<=", 19.5),
      orderBy("latitude"), limit(100),
    );
    await assertSucceeds(getDocs(search(as("d2"))));
    await assertFails(getDocs(search(env.unauthenticatedContext().firestore())));
    await assertFails(getDocs(collection(as("d2"), "donorDirectory")));
  });

  it("only accepts the owner's real details", async () => {
    await assertFails(setDoc(doc(as("d2"), "donorDirectory/d1"), listing));
    await assertFails(deleteDoc(doc(as("d2"), "donorDirectory/d1")));
    await assertFails(setDoc(
      doc(as("d1"), "donorDirectory/d1"), {...listing, bloodGroup: "A+"},
    ));
    await assertFails(setDoc(
      doc(as("d1"), "donorDirectory/d1"), {...listing, phone: "1"},
    ));
  });
});

describe("hospitals", () => {
  it("start as pending and cannot approve themselves", async () => {
    await assertFails(
      create("new", {"hospitals/new": hospital("new")}, false),
    );
    await assertSucceeds(create("new", {"hospitals/new": hospital("new")}));
    await assertFails(create("new2", {
      "hospitals/new2": hospital("new2", {status: "approved"}),
    }));
    await assertFails(
      updateDoc(doc(as("waiting"), "hospitals/waiting"), {status: "approved"}),
    );
  });

  it("are hidden from others until approved", async () => {
    await assertSucceeds(getDocs(query(
      collection(as("d1"), "hospitals"), where("status", "==", "approved"),
      limit(200),
    )));
    await assertFails(getDocs(collection(as("d1"), "hospitals")));
    await assertFails(getDoc(doc(as("d1"), "hospitals/waiting")));
    await assertSucceeds(getDoc(doc(as("waiting"), "hospitals/waiting")));
  });
});

describe("camps", () => {
  const add = (uid, data) =>
    setDoc(doc(collection(as(uid), `hospitals/${uid}/camps`)), data);

  it("are created by approved hospitals only", async () => {
    await assertSucceeds(add("h1", camp("h1")));
    await assertFails(add("waiting", camp("waiting")));
    await assertFails(add("d1", camp("d1")));
    await assertFails(setDoc(doc(as("h2"), "hospitals/h1/camps/x"), camp("h1")));
    await assertFails(add("h1", camp("h1", {hospitalName: "Another"})));
    await assertFails(add("h1", camp("h1", {
      startsAt: Timestamp.fromDate(inDays(-1)),
    })));
  });

  it("can be closed but not reopened", async () => {
    await assertFails(updateDoc(doc(as("h2"), CAMP), {status: "closed"}));
    await assertSucceeds(updateDoc(doc(as("h1"), CAMP), {status: "closed"}));
    await assertFails(updateDoc(doc(as("h1"), CAMP), {status: "open"}));
  });

  it("can be listed across hospitals", async () => {
    await assertSucceeds(getDocs(query(
      collectionGroup(as("d1"), "camps"), where("status", "==", "open"),
      orderBy("startsAt"),
    )));
  });
});

describe("camp applicants", () => {
  const apply = (uid, more, campPath = CAMP, verified = true) =>
    setDoc(doc(as(uid, verified), `${campPath}/applicants/${uid}`), applicant(uid, more));

  it("lets fit adults apply once, with their real details", async () => {
    await assertFails(apply("d1", {bloodGroup: "A+"}));
    await assertFails(apply("d1", {status: "accepted"}));
    await assertFails(apply("d1", {}, "hospitals/h1/camps/closed"));
    await assertFails(apply("unfit"));
    await assertFails(apply("unchecked"));
    await assertFails(apply("d1", {}, CAMP, false));
    await assertFails(apply("young", {birthDate: isoDate(inDays(-17 * 365))}));
    await assertSucceeds(apply("d1"));
    await assertFails(apply("d1"));
  });

  it("lets donors cancel until they are screened", async () => {
    const cancel = (uid) =>
      deleteDoc(doc(as(uid), `${CAMP}/applicants/d1`));
    await given({[`${CAMP}/applicants/d1`]: applicant("d1")});
    await assertFails(cancel("d2"));
    await assertFails(cancel("h1"));
    await assertSucceeds(cancel("d1"));
    await given({
      [`${CAMP}/applicants/d1`]: applicant("d1", {status: "accepted"}),
    });
    await assertFails(cancel("d1"));
  });

  it("lets only the hospital add walk-in donors", async () => {
    const add = (uid, data) =>
      setDoc(doc(collection(as(uid), `${CAMP}/applicants`)), data);
    await assertSucceeds(add("h1", walkIn()));
    await assertFails(add("h2", walkIn()));
    await assertFails(add("d1", walkIn()));
    await assertFails(add("h1", applicant("d2")));
    await assertFails(add("h1", walkIn({birthDate: isoDate(inDays(-6000))})));
  });

  it("shows applicants to that hospital and the donor only", async () => {
    await given({[`${CAMP}/applicants/d1`]: applicant("d1")});
    const mine = (uid) => query(
      collectionGroup(as(uid), "applicants"), where("donorId", "==", "d1"),
    );
    await assertSucceeds(getDocs(collection(as("h1"), `${CAMP}/applicants`)));
    await assertFails(getDocs(collection(as("h2"), `${CAMP}/applicants`)));
    await assertSucceeds(getDocs(mine("d1")));
    await assertFails(getDocs(mine("d2")));
  });

  describe("screening", () => {
    const screen = (uid, data) =>
      updateDoc(doc(as(uid), `${CAMP}/applicants/d1`), data);
    beforeEach(() => given({[`${CAMP}/applicants/d1`]: applicant("d1")}));

    it("accepts a healthy donor, once, by the hospital only", async () => {
      await assertFails(screen("d1", screening("accepted")));
      await assertFails(screen("h2", screening("accepted")));
      await assertFails(screen("h1", screening("rejected")));
      await assertSucceeds(screen("h1", screening("accepted")));
      await assertFails(screen("h1", screening("accepted")));
    });

    it.each(["hivPositive", "hadCancer", "heartOrLungProblems", "recentCovid19"])(
      "can only reject %s", async (key) => {
        const more = {answers: answers({[key]: true}), reviewConfirmed: true};
        await assertFails(screen("h1", screening("accepted", more)));
        await assertSucceeds(screen("h1", screening("rejected", more)));
      },
    );

    it.each(["hasDiabetes", "recentVaccination"])(
      "needs a confirmed review for %s", async (key) => {
        const more = {answers: answers({[key]: true})};
        await assertFails(screen("h1", screening("accepted", more)));
        await assertSucceeds(screen(
          "h1", screening("accepted", {...more, reviewConfirmed: true}),
        ));
      },
    );

    it("needs every answer", async () => {
      await assertFails(screen("h1", screening("accepted", {
        answers: {hasDiabetes: false},
      })));
    });
  });
});

describe("blood requests", () => {
  const post = (uid, more = {}, {
    id = "new", contact = patient(), slot = {}, verified = true,
  } = {}) => {
    const request = bloodRequest(uid, more);
    return create(uid, {
      [`bloodRequests/${id}`]: request,
      [`bloodRequests/${id}/private/contact`]: contact,
      [`donors/${uid}/requestSlots/${request.slot}`]:
        {requestId: id, usedAt: serverTimestamp(), ...slot},
    }, verified);
  };
  const accept = (uid, more = {}, verified = true) => {
    const db = as(uid, verified);
    const batch = writeBatch(db);
    batch.update(doc(db, REQUEST), {acceptedBy: arrayUnion(uid)});
    batch.set(doc(db, `${REQUEST}/responses/${uid}`), response(uid, more));
    return batch.commit();
  };
  const withdraw = (uid) => {
    const db = as(uid);
    const batch = writeBatch(db);
    batch.update(doc(db, REQUEST), {acceptedBy: arrayRemove(uid)});
    batch.delete(doc(db, `${REQUEST}/responses/${uid}`));
    return batch.commit();
  };
  const confirmUnit = (uid, donorId, unitsReceived, status) => {
    const db = as(uid);
    const batch = writeBatch(db);
    batch.update(doc(db, REQUEST), {unitsReceived, status});
    batch.update(
      doc(db, `${REQUEST}/responses/${donorId}`),
      {status: "donated", donatedAt: serverTimestamp()},
    );
    return batch.commit();
  };

  it("are posted by donors, with a contact and a valid date", async () => {
    await assertFails(create("p1", {"bloodRequests/new": bloodRequest("p1")}));
    await assertFails(post("p1", {requiredBy: isoDate(inDays(-3))}));
    await assertFails(post("p1", {requesterId: "d1"}));
    await assertFails(post("p1", {units: 8}));
    await assertFails(post("h1"));
    await assertFails(post("p1", {}, {verified: false}));
    await assertFails(post("p1", {}, {contact: {mobile: "9123456780"}}));
    await assertFails(post("p1", {patientName: "Ravi"}));
    await assertSucceeds(post("p1"));
  });

  it("are limited to three a day", async () => {
    await assertFails(create("p1", {
      "bloodRequests/new": bloodRequest("p1"),
      "bloodRequests/new/private/contact": patient(),
    }));
    await assertFails(post("p1", {}, {slot: {requestId: "another"}}));
    await assertFails(post("p1", {}, {
      slot: {usedAt: Timestamp.fromDate(inDays(-2))},
    }));
    await assertFails(post("p1", {slot: "3"}));
    for (const slot of ["0", "1", "2"]) {
      await assertSucceeds(post("p1", {slot}, {id: `n${slot}`}));
    }
    for (const slot of ["0", "1", "2"]) {
      await assertFails(post("p1", {slot}, {id: "fourth"}));
      await assertFails(
        deleteDoc(doc(as("p1"), `donors/p1/requestSlots/${slot}`)),
      );
    }
    await given({"donors/p1/requestSlots/1": {
      requestId: "n1", usedAt: Timestamp.fromDate(inDays(-1.01)),
    }});
    await assertSucceeds(post("p1", {slot: "1"}, {id: "fourth"}));
  });

  it("can be cancelled by the requester only", async () => {
    await assertFails(updateDoc(doc(as("d1"), REQUEST), {status: "cancelled"}));
    await assertSucceeds(
      updateDoc(doc(as("p1"), REQUEST), {status: "cancelled"}),
    );
    await assertFails(accept("d1"));
  });

  it("can be accepted once by fit adults, not by the requester", async () => {
    await assertFails(accept("p1"));
    await assertFails(accept("unfit"));
    await assertFails(accept("unchecked"));
    await assertFails(accept("d1", {}, false));
    await assertFails(accept("young"));
    await assertFails(accept("d1", {phone: "0000000000"}));
    await assertSucceeds(accept("d1"));
    await assertFails(accept("d1"));
    await assertSucceeds(accept("d2"));
  });

  it("cannot be accepted without sharing contact details", async () => {
    await assertFails(
      updateDoc(doc(as("d1"), REQUEST), {acceptedBy: arrayUnion("d1")}),
    );
    await assertFails(
      setDoc(doc(as("d1"), `${REQUEST}/responses/d1`), response("d1")),
    );
  });

  it("can be withdrawn from until the donation", async () => {
    await accept("d1");
    await accept("d2");
    await assertFails(
      updateDoc(doc(as("d1"), REQUEST), {acceptedBy: arrayRemove("d1")}),
    );
    await assertFails(
      updateDoc(doc(as("d1"), REQUEST), {acceptedBy: arrayRemove("d2")}),
    );
    await assertSucceeds(withdraw("d1"));
    await assertFails(getDoc(doc(as("d1"), `${REQUEST}/private/contact`)));
    await assertSucceeds(accept("d1"));
    await assertSucceeds(confirmUnit("p1", "d1", 1, "open"));
    await assertFails(withdraw("d1"));
  });

  it("show who the patient is only after accepting", async () => {
    const contact = (uid) => getDoc(doc(as(uid), `${REQUEST}/private/contact`));
    await assertSucceeds(contact("p1"));
    await assertFails(contact("d1"));
    await assertSucceeds(accept("d1"));
    await assertSucceeds(contact("d1"));
    await assertFails(contact("d2"));
  });

  it("show responses to the requester and that donor only", async () => {
    await accept("d1");
    const all = (uid) => getDocs(collection(as(uid), `${REQUEST}/responses`));
    const mine = (uid) => getDocs(query(
      collectionGroup(as(uid), "responses"), where("donorId", "==", "d1"),
    ));
    await assertSucceeds(all("p1"));
    await assertFails(all("d2"));
    await assertSucceeds(mine("d1"));
    await assertFails(mine("d2"));
  });

  it("count each donation once, confirmed by the requester", async () => {
    await accept("d1");
    await accept("d2");
    await assertFails(confirmUnit("d1", "d1", 1, "open"));
    await assertFails(confirmUnit("p1", "d1", 2, "fulfilled"));
    await assertFails(updateDoc(
      doc(as("p1"), `${REQUEST}/responses/d1`),
      {status: "donated", donatedAt: serverTimestamp()},
    ));
    await assertSucceeds(confirmUnit("p1", "d1", 1, "open"));
    await assertFails(confirmUnit("p1", "d1", 2, "fulfilled"));
    await assertSucceeds(confirmUnit("p1", "d2", 2, "fulfilled"));
  });
});

describe("reports and blocking", () => {
  const report = (uid, more = {}, verified = true) => setDoc(
    doc(as(uid, verified), `reports/r1_${uid}`),
    {
      requestId: "r1", requesterId: "p1", reporterId: uid, reason: "fake",
      createdAt: serverTimestamp(), ...more,
    },
  );
  const block = (uid) => setDoc(doc(as(uid), "blockedUsers/d1"), {
    blockedBy: uid, blockedAt: serverTimestamp(),
  });
  beforeEach(() => given({"admins/boss": {}}));

  it("accepts one honest report per user", async () => {
    await assertFails(report("d1", {}, false));
    await assertFails(report("d1", {requesterId: "d2"}));
    await assertFails(report("d1", {reporterId: "d2"}));
    await assertFails(report("d1", {reason: "I do not like them"}));
    await assertFails(report("p1"));
    await assertSucceeds(report("d1"));
    await assertFails(report("d1"));
  });

  it("shows reports to admins only, who can remove the request", async () => {
    await report("d1");
    await assertFails(getDocs(collection(as("d1"), "reports")));
    await assertSucceeds(getDocs(collection(as("boss"), "reports")));
    await assertSucceeds(
      updateDoc(doc(as("boss"), REQUEST), {status: "cancelled"}),
    );
    await assertSucceeds(deleteDoc(doc(as("boss"), "reports/r1_d1")));
  });

  it("stops blocked users from contacting anyone", async () => {
    const apply = () =>
      setDoc(doc(as("d1"), `${CAMP}/applicants/d1`), applicant("d1"));
    await assertFails(block("d2"));
    await assertSucceeds(block("boss"));
    await assertFails(apply());
    await assertFails(report("d1"));
    await assertFails(deleteDoc(doc(as("d1"), "blockedUsers/d1")));
    await assertSucceeds(deleteDoc(doc(as("boss"), "blockedUsers/d1")));
    await assertSucceeds(apply());
  });
});

describe("deleting an account", () => {
  const remove = (uid, ...paths) => {
    const db = as(uid);
    const batch = writeBatch(db);
    for (const path of paths) batch.delete(doc(db, path));
    return batch.commit();
  };

  it("removes a donor's profile, history and requests", async () => {
    await given({
      [`${CAMP}/applicants/d1`]: applicant("d1", {status: "accepted"}),
      [REQUEST]: bloodRequest("p1", {status: "fulfilled", acceptedBy: ["d1"]}),
      [`${REQUEST}/responses/d1`]: response("d1", {status: "donated"}),
      "donors/d1/requestSlots/0": {requestId: "own", usedAt: Timestamp.now()},
      "bloodRequests/own": bloodRequest("d1", {acceptedBy: ["d2", "d3"]}),
      "bloodRequests/own/private/contact": patient(),
      "bloodRequests/own/responses/d2": response("d2"),
      "bloodRequests/own/responses/d3": response("d3", {status: "donated"}),
    });
    const own = [
      "bloodRequests/own/private/contact", "bloodRequests/own/responses/d2",
      "bloodRequests/own",
    ];
    await assertFails(remove("d1", ...own));
    await assertFails(remove("d1", `${CAMP}/applicants/d1`));
    await assertFails(remove("d1", "donors/d1"));
    await assertFails(remove("d2", "donors/d1", "donorDirectory/d1"));

    await assertSucceeds(remove("d1", "donors/d1", "donorDirectory/d1"));
    // Another donor's donation is theirs to keep.
    await assertFails(remove("d1", "bloodRequests/own/responses/d3"));
    await assertSucceeds(remove("d1", ...own));
    await assertSucceeds(remove("d1", `${CAMP}/applicants/d1`));
    await assertSucceeds(remove("d1", "donors/d1/requestSlots/0"));
    const db = as("d1");
    const batch = writeBatch(db);
    batch.delete(doc(db, `${REQUEST}/responses/d1`));
    batch.update(doc(db, REQUEST), {acceptedBy: arrayRemove("d1")});
    await assertSucceeds(batch.commit());
  });

  it("removes a hospital, but not its donors' donations", async () => {
    await given({
      [`${CAMP}/applicants/d1`]: applicant("d1", {status: "accepted"}),
      [`${CAMP}/applicants/d2`]: applicant("d2"),
      [`${CAMP}/applicants/w`]: walkIn({status: "accepted"}),
    });
    await assertFails(remove("h1", CAMP));
    await assertFails(remove("h2", "hospitals/h1"));
    await assertSucceeds(remove("h1", "hospitals/h1"));
    await assertFails(remove("h1", `${CAMP}/applicants/d1`));
    await assertFails(remove("h2", CAMP));
    await assertSucceeds(remove(
      "h1", `${CAMP}/applicants/d2`, `${CAMP}/applicants/w`, CAMP,
    ));
  });
});

it("denies the old collections", async () => {
  await assertFails(getDoc(doc(as("d1"), "users/d1")));
  await assertFails(getDocs(collection(as("d1"), "notifications")));
});
