import {icon} from "./icons.js";

/** Shows what others see of a request before and after a donor accepts. */
export function startPrivacy(root) {
  const card = root.querySelector(".secret");
  const rows = [
    ["drop", "Blood needed", "B+, 3 units, by tomorrow"],
    ["near", "Rough place", "About 1 km away"],
    ["person", "Patient", "Kabir Shah, male", true],
    ["phone", "Contact number", "98765 43210", true],
    ["place", "Address", "Ward 3, City Care Hospital", true],
  ];
  function render(accepted) {
    card.innerHTML = rows.map(([name, title, value, secret]) => {
      const hidden = secret && !accepted;
      return `<li class="${hidden ? "is-hidden" : secret ? "is-new" : ""}">${icon(hidden ? "lock" : name)}
        <span>${title}</span><b>${hidden ? "Hidden" : value}</b></li>`;
    }).join("");
    for (const button of root.querySelectorAll("[data-accepted]")) {
      button.setAttribute("aria-pressed", (button.dataset.accepted === "yes") === accepted);
    }
  }
  root.addEventListener("click", ({target}) => {
    if (target.dataset.accepted) render(target.dataset.accepted === "yes");
  });
  render(false);
}
