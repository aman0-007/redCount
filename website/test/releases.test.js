import assert from "node:assert/strict";
import {test} from "node:test";
import {describeReleases, newsHtml} from "../releases.js";

const release = (tag, more) => ({
  tag_name: tag, published_at: "2026-12-24T08:00:00Z",
  assets: [{name: "redcount.apk", size: 18861912}], ...more,
});

test("the news lists only releases that changed the app", () => {
  const changes = {"v1.0.1..v1.0.2": [], "v1.0.0..v1.0.1": ["Faster <b>lists</b>"]};
  const {version, size, date, news} = describeReleases(
    [release("v1.1.0", {draft: true}), release("v1.0.2"), release("v1.0.1"), release("v1.0.0")],
    (from, to) => changes[`${from}..${to}`],
  );
  assert.deepEqual([version, size, date], ["1.0.2", "18.9 MB", "24 Dec 2026"]);
  assert.deepEqual(news.map((item) => item.version), ["1.0.1", "1.0.0"]);
  assert.match(newsHtml(news), /Faster &lt;b&gt;lists/);
});

test("works before the first release", () => {
  assert.equal(describeReleases([]), null);
});
