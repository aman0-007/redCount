import {givers, groups, label, receivers} from "./blood.js";
import {getGroup, onGroup, setGroup} from "./group.js";

/** The ring of blood groups: lines run to everyone who matches. */
export function startMatch(root) {
  let gives = true;
  const ring = root.querySelector(".ring");
  const text = root.querySelector(".match-text");
  const spot = (index) => {
    const angle = (index / groups.length) * 2 * Math.PI - Math.PI / 2;
    return [50 + 39 * Math.cos(angle), 50 + 39 * Math.sin(angle)];
  };

  ring.innerHTML = `<svg viewBox="0 0 100 100" aria-hidden="true">${groups.map((group, i) => {
    const [x, y] = spot(i);
    return `<line data-group="${group}" x1="50" y1="50" x2="${x}" y2="${y}" pathLength="100"/>`;
  }).join("")}</svg>
  <strong class="ring-me"></strong>${groups.map((group, i) => {
    const [x, y] = spot(i);
    return `<button data-group="${group}" style="left:${x}%;top:${y}%">${label(group)}</button>`;
  }).join("")}`;

  function render() {
    const me = getGroup() ?? "O-";
    const found = gives ? receivers(me) : givers(me);
    ring.classList.toggle("is-receiving", !gives);
    ring.querySelector(".ring-me").textContent = label(me);
    for (const item of ring.querySelectorAll("[data-group]")) {
      item.classList.toggle("is-match", found.includes(item.dataset.group));
      if (item.matches("button")) {
        item.setAttribute("aria-label", `${label(item.dataset.group)}${found.includes(item.dataset.group) ? ", matches" : ""}. Choose this group`);
      }
    }
    for (const button of root.querySelectorAll("[data-way]")) {
      button.setAttribute("aria-pressed", (button.dataset.way === "give") === gives);
    }
    text.innerHTML = `<b>${found.length} of 8</b> ${gives ?
      `groups can receive red cells from <b>${label(me)}</b>` :
      `groups can give red cells to <b>${label(me)}</b>`}: ${found.map(label).join(", ")}.`;
  }

  root.addEventListener("click", ({target}) => {
    const {way} = target.dataset;
    if (way) {
      gives = way === "give";
      render();
    } else if (target.matches(".ring button")) {
      setGroup(target.dataset.group);
    }
  });
  onGroup(render);
  if (!getGroup()) render();
}
