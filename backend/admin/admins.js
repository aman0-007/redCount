import {FieldValue} from "firebase-admin/firestore";

/**
 * Makes a person an admin. Creates their account if they have none: they then
 * choose a password with "Forgot password?" on the login page.
 */
export async function addAdmin(auth, db, email) {
  let user = await findUser(auth, email);
  const created = !user;
  if (!user) user = await auth.createUser({email});
  await db.doc(`admins/${user.uid}`).set({
    email: user.email,
    addedAt: FieldValue.serverTimestamp(),
  });
  return {created, verified: user.emailVerified};
}

/** Takes admin access away at once. The account itself is kept. */
export async function removeAdmin(db, email) {
  const found = await db.collection("admins")
    .where("email", "==", email.toLowerCase()).get();
  await Promise.all(found.docs.map((doc) => doc.ref.delete()));
  return !found.empty;
}

export async function listAdmins(db) {
  const found = await db.collection("admins").orderBy("email").get();
  return found.docs.map((doc) => doc.data().email);
}

async function findUser(auth, email) {
  try {
    return await auth.getUserByEmail(email);
  } catch (error) {
    if (error.code === "auth/user-not-found") return null;
    throw error;
  }
}
