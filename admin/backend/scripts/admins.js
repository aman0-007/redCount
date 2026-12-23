/**
 * Manages who can use the admin app.
 *
 *   npm run admins -- list
 *   npm run admins -- add someone@gmail.com
 *   npm run admins -- remove someone@gmail.com
 */
import {initializeApp} from "firebase-admin/app";
import {getAuth} from "firebase-admin/auth";
import {getFirestore} from "firebase-admin/firestore";
import {addAdmin, listAdmins, removeAdmin} from "../src/admins.js";

const [command, email] = process.argv.slice(2);
const app = initializeApp();
const db = getFirestore(app);

if (command === "list") {
  const emails = await listAdmins(db);
  console.log(emails.length > 0 ? emails.join("\n") : "There are no admins.");
} else if (command === "add" && email) {
  const {created, verified} = await addAdmin(getAuth(app), db, email);
  console.log(`${email} is now an admin.`);
  if (created) {
    console.log('Ask them to choose a password with "Forgot password?" in ' +
      "the admin app.");
  } else if (!verified) {
    console.log("They must confirm their email address when they first sign in.");
  }
} else if (command === "remove" && email) {
  console.log(await removeAdmin(db, email) ?
    `${email} is no longer an admin.` :
    `${email} is not an admin.`);
} else {
  console.error("Usage: npm run admins -- list | add <email> | remove <email>");
  process.exitCode = 1;
}
