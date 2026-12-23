/**
 * Lists hospitals waiting for approval, or approves/rejects one.
 *
 *   npm run approve-hospital
 *   npm run approve-hospital -- <hospitalId> [approved|rejected]
 */
import {hospitalRef} from "../src/config/collections.js";
import {db} from "../src/config/firebase.js";

const [hospitalId, status = "approved"] = process.argv.slice(2);

if (!hospitalId) {
  const pending = await db
    .collection("hospitals").where("status", "==", "pending").get();
  console.log(`${pending.size} hospital(s) waiting for approval`);
  for (const doc of pending.docs) {
    console.log(`${doc.id}  ${doc.get("name")}  ${doc.get("email")}`);
  }
} else if (status !== "approved" && status !== "rejected") {
  console.error('Status must be "approved" or "rejected".');
  process.exitCode = 1;
} else {
  await hospitalRef(hospitalId).update({status});
  console.log(`${hospitalId} is now ${status}`);
}
