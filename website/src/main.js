import {groups, label, receivers} from "./blood.js";
import {startCheck} from "./check.js";
import {startDemo} from "./demo.js";
import {onGroup, savedGroup, setGroup} from "./group.js";
import {startMatch} from "./match.js";
import {startPrivacy} from "./privacy.js";
import {startRelease} from "./release.js";

const find = (selector) => document.querySelector(selector);

startDemo(find("#demo"));
startMatch(find("#match"));
startCheck(find("#check"));
startPrivacy(find("#privacy"));
startRelease();

const picker = find(".pick");
picker.addEventListener("click", ({target}) => {
  if (target.dataset.pick) setGroup(target.dataset.pick);
});
onGroup((group) => {
  for (const button of picker.querySelectorAll("button")) {
    button.setAttribute("aria-pressed", button.dataset.pick === group);
  }
  const count = receivers(group).length;
  find(".pick-result").textContent = count === groups.length ?
    `${label(group)} can help patients of every blood group.` :
    `${label(group)} can help patients of ${count} blood group${count === 1 ? "" : "s"}: ${receivers(group).map(label).join(", ")}.`;
});
setGroup(savedGroup());

const share = find(".share");
share.hidden = !navigator.share;
share.addEventListener("click", () => {
  navigator.share({
    title: "RedCount",
    text: "RedCount: find blood donors and donation camps nearby",
    url: document.querySelector("link[rel=canonical]").href,
  }).catch(() => {}); // Closed without sharing.
});

// The map is the largest part of the page, so it waits until it is needed.
const map = find("#map");
new IntersectionObserver(async ([entry], observer) => {
  if (!entry.isIntersecting) return;
  observer.disconnect();
  try {
    (await import("./map.js")).startMap(map);
  } catch {
    map.querySelector(".map").textContent = "The map could not be loaded.";
  }
}, {rootMargin: "400px"}).observe(map);
