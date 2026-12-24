import assert from "node:assert/strict";
import {readFileSync} from "node:fs";
import {test} from "node:test";
import {
  givers, nextDonation, questions, receivers, waitingDays,
} from "../src/blood.js";

const app = (path) =>
  readFileSync(new URL(`../../frontend/lib/${path}`, import.meta.url), "utf8");

test("who can give to whom", () => {
  assert.equal(receivers("O-").length, 8);
  assert.deepEqual(receivers("AB+"), ["AB+"]);
  assert.deepEqual(receivers("A-"), ["A-", "A+", "AB-", "AB+"]);
  assert.deepEqual(givers("O-"), ["O-"]);
  assert.deepEqual(givers("B+"), ["O-", "O+", "B-", "B+"]);
  assert.equal(givers("AB+").length, 8);
});

test("asks the same questions as the app", () => {
  const page = app("features/eligibility/presentation/eligibility_page.dart");
  assert.equal(page.match(/_Question\('/g).length, questions.length);
  for (const {text, items = []} of questions) {
    for (const part of [text, ...items]) assert.ok(page.includes(part), part);
  }
});

test("uses the same waiting time as the app", () => {
  const [, male, others] = app("core/medical/medical_policy.dart")
    .match(/gender == 'Male' \? (\d+) : (\d+)/);
  assert.equal(waitingDays("Male"), Number(male));
  assert.equal(waitingDays("Female"), Number(others));
  assert.equal(nextDonation("2026-11-15", "Male"), "2027-02-13");
});
