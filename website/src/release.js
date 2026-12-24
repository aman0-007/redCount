const api = "https://api.github.com/repos/aman0-007/redCount/releases?per_page=5";

/** The lines that start with "- " are what changed. */
export const changes = (body) => (body ?? "").split(/\r?\n/)
  .filter((line) => /^[-*] /.test(line)).map((line) => line.slice(2).trim());

/**
 * Keeps the version, size and news up to date by itself. The download button
 * does not need this: its address always leads to the newest release.
 */
export async function startRelease() {
  let releases;
  try {
    const answer = await fetch(api, {signal: AbortSignal.timeout(8000)});
    if (!answer.ok) return;
    releases = (await answer.json()).filter((item) => !item.draft && !item.prerelease);
  } catch {
    return;
  }
  if (releases.length === 0) return;

  const [latest] = releases;
  const apk = latest.assets.find((item) => item.name.endsWith(".apk"));
  const date = (text) => new Date(text)
    .toLocaleDateString("en-GB", {day: "numeric", month: "long", year: "numeric"});
  const show = (name, text) => {
    for (const element of document.querySelectorAll(`[data-release="${name}"]`)) {
      element.textContent = text;
    }
  };
  show("version", `Version ${latest.tag_name.replace(/^v/, "")}`);
  if (apk) show("size", `${(apk.size / 1e6).toFixed(1)} MB`);
  show("date", date(latest.published_at));

  const news = document.querySelector(".news");
  news.replaceChildren(...releases.map((release, index) => {
    const item = document.createElement("details");
    item.open = index === 0;
    const title = document.createElement("summary");
    const name = document.createElement("b");
    name.textContent = release.tag_name.replace(/^v/, "");
    title.append(name, date(release.published_at));
    const list = document.createElement("ul");
    const lines = changes(release.body);
    list.append(...(lines.length > 0 ? lines : ["First release"]).map((line) => {
      const row = document.createElement("li");
      row.textContent = line;
      return row;
    }));
    item.append(title, list);
    return item;
  }));
  news.closest("[hidden]")?.removeAttribute("hidden");
}
