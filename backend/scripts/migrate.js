/**
 * Copies data from the old collections (users, hospital, notifications) into
 * the new layout. Old documents are never changed or deleted.
 *
 *   npm run migrate               shows what would happen
 *   npm run migrate -- --commit   writes the new documents
 */
import {initializeApp} from "firebase-admin/app";
import {getFirestore} from "firebase-admin/firestore";
import {applyMigration, planMigration} from "./legacy.js";

const db = getFirestore(initializeApp());
const plan = await planMigration(db);

const counts = new Map();
for (const {path} of plan.writes) {
  // Collection path without ids, e.g. hospitals/camps/applicants.
  const key = path.split("/").filter((_, i) => i % 2 === 0).join("/");
  counts.set(key, (counts.get(key) ?? 0) + 1);
}
console.log("Documents to create:");
for (const [key, count] of counts) console.log(`  ${key}: ${count}`);
console.log(`Skipped: ${plan.skipped.length}`);
for (const reason of plan.skipped) console.log(`  ${reason}`);

if (process.argv.includes("--commit")) {
  await applyMigration(db, plan);
  console.log("Done.");
} else {
  console.log("Dry run only. Add --commit to write these documents.");
}
