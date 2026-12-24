import {execFileSync} from "node:child_process";

const git = (...args) => execFileSync("git", args, {encoding: "utf8"}).trim();

/** Titles of the commits that changed the app between two releases. */
export function appChanges(from, to) {
  try {
    return git("log", "--no-merges", "--format=%s", `${from}..${to}`, "--", ":/frontend")
      .split("\n").filter(Boolean);
  } catch {
    console.warn(`No news for ${to}: run "git fetch --tags" first.`);
    return [];
  }
}

/**
 * Prepares GitHub's list of releases, newest first, for the page. Releases
 * that did not change the app are left out of the news.
 */
export function describeReleases(list, changesBetween = appChanges) {
  const releases = list.filter((item) => !item.draft && !item.prerelease);
  if (releases.length === 0) return null;
  const version = (release) => release.tag_name.replace(/^v/, "");
  const date = (release) => new Date(release.published_at).toLocaleDateString(
    "en-GB", {day: "numeric", month: "short", year: "numeric", timeZone: "Asia/Kolkata"});
  const [latest] = releases;
  const apk = latest.assets.find((item) => item.name.endsWith(".apk"));
  return {
    version: version(latest),
    date: date(latest),
    size: apk ? `${(apk.size / 1e6).toFixed(1)} MB` : "About 19 MB",
    news: releases.map((release, index) => ({
      version: version(release),
      date: date(release),
      changes: index === releases.length - 1 ? ["First release: blood requests, nearby donors, donation camps and maps"] :
        changesBetween(releases[index + 1].tag_name, release.tag_name),
    })).filter((item) => item.changes.length > 0).slice(0, 5),
  };
}

const escape = (text) =>
  text.replace(/[&<>]/g, (sign) => ({"&": "&amp;", "<": "&lt;", ">": "&gt;"})[sign]);

export const newsHtml = (news) => news.map((item, index) =>
  `<details${index === 0 ? " open" : ""}><summary><b>Version ${item.version}</b><span>${item.date}</span></summary><ul>${
    item.changes.map((change) => `<li>${escape(change)}</li>`).join("")}</ul></details>`).join("\n");
