import assert from "node:assert/strict";
import {test} from "node:test";
import {changes} from "../src/release.js";

test("reads the changes from the text of a release", () => {
  assert.deepEqual(
    changes("## What's new\n\n- Ask for location\r\n- Faster lists\n\nFull list: x"),
    ["Ask for location", "Faster lists"],
  );
  assert.deepEqual(changes(null), []);
});
