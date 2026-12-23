import {initializeApp} from "firebase-admin/app";
import {getAuth} from "firebase-admin/auth";
import {getFirestore} from "firebase-admin/firestore";
import {beforeEach, expect, it} from "vitest";
import {addAdmin, listAdmins, removeAdmin} from "../admin/admins.js";

if (!process.env.FIRESTORE_EMULATOR_HOST) {
  throw new Error("Run these tests with `npm test`, against the emulators");
}
const app = initializeApp({projectId: "demo-admins"});
const auth = getAuth(app);
const db = getFirestore(app);

beforeEach(async () => {
  await db.recursiveDelete(db.collection("admins"));
  const {users} = await auth.listUsers();
  await auth.deleteUsers(users.map((user) => user.uid));
});

it("makes an existing user an admin", async () => {
  const user = await auth.createUser({email: "a@gmail.com"});
  expect(await addAdmin(auth, db, "A@gmail.com"))
    .toEqual({created: false, verified: false});
  expect((await db.doc(`admins/${user.uid}`).get()).exists).toBe(true);
});

it("creates an account for someone new", async () => {
  expect(await addAdmin(auth, db, "b@gmail.com"))
    .toMatchObject({created: true});
  const user = await auth.getUserByEmail("b@gmail.com");
  expect((await db.doc(`admins/${user.uid}`).get()).exists).toBe(true);
});

it("lists and removes admins, and keeps their account", async () => {
  await addAdmin(auth, db, "b@gmail.com");
  await addAdmin(auth, db, "a@gmail.com");
  expect(await listAdmins(db)).toEqual(["a@gmail.com", "b@gmail.com"]);
  expect(await removeAdmin(db, "A@gmail.com")).toBe(true);
  expect(await removeAdmin(db, "a@gmail.com")).toBe(false);
  expect(await listAdmins(db)).toEqual(["b@gmail.com"]);
  await expect(auth.getUserByEmail("a@gmail.com")).resolves.toBeDefined();
});
