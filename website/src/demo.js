import {canGiveTo, groups, label} from "./blood.js";
import {getGroup, onGroup} from "./group.js";
import {icon} from "./icons.js";
import {donors, requests} from "./sample.js";

/** A small working copy of the app. Nothing leaves the page. */
export function startDemo(root) {
  const state = {
    tab: "home", filter: "All", accepted: new Set(), asking: null, mine: null,
    draft: {group: "A+", units: 2}, toast: "",
  };
  let timers = [];
  const later = (action, ms) => timers.push(setTimeout(action, ms));

  const me = () => getGroup() ?? "O-";
  const matches = () => requests.filter((r) => canGiveTo(me(), r.group));
  const due = (days) => new Date(Date.now() + days * 864e5)
    .toLocaleDateString("en-GB", {day: "numeric", month: "short"});
  const line = (name, text) => `<li>${icon(name)}<span>${text}</span></li>`;
  const badge = (group) => `<b class="badge">${label(group)}</b>`;

  function requestCard(request) {
    const {id, group, units, got, days, km, name, place} = request;
    const open = state.accepted.has(id);
    return `<article class="card ${open ? "is-open" : ""}">
      <header><h4>${open ? name : "Blood needed"}</h4>${badge(group)}</header>
      <ul>
        ${open ? line("phone", "98765 43210") + line("place", place) : ""}
        ${line("drop", `${got} of ${units} units received`)}
        ${line("date", `Needed by ${due(days)}`)}
        ${line("near", `About ${km} km away`)}
      </ul>
      ${open ?
        `<button class="app-button is-quiet" data-do="withdraw" data-id="${id}">Withdraw</button>` :
        `<button class="app-button" data-do="ask" data-id="${id}">Accept</button>`}
    </article>`;
  }

  const pages = {
    home() {
      const found = matches();
      return `<div class="app-head"><div><strong>Hello, Asha</strong><span>One donation can save a life</span></div>
          <i class="app-circle">${label(me())}</i></div>
        <div class="app-body">
          <p class="app-ok">${icon("check")} You can apply to donate blood</p>
          <h3>Patients you can help <small>${found.length}</small></h3>
          ${found.slice(0, 2).map(requestCard).join("")}
          ${found.length > 2 ? '<button class="app-link" data-do="all">See all</button>' : ""}
        </div>`;
    },
    all: () => `<div class="app-bar">Blood requests</div>
      <div class="app-body">${matches().map(requestCard).join("")}</div>`,
    search() {
      const shown = donors.filter((d) => state.filter === "All" || d.group === state.filter);
      return `<div class="app-bar">Find donors</div><div class="app-body">
        <div class="app-chips">${["All", ...groups].map((group) =>
          `<button data-do="filter" data-id="${group}" aria-pressed="${group === state.filter}">${label(group)}</button>`).join("")}</div>
        ${shown.map((d) => `<article class="card"><header><h4>${d.name}</h4>${badge(d.group)}</header>
          <ul>${line("near", `About ${d.km} km away`)}</ul></article>`).join("")}</div>`;
    },
    request() {
      const {group, units} = state.draft;
      if (state.mine) {
        return `<div class="app-bar">Your request</div><div class="app-body"><article class="card">
          <header><h4>Blood needed</h4>${badge(state.mine.group)}</header>
          <ul>${line("drop", `0 of ${state.mine.units} units received`)}${line("date", `Needed by ${due(2)}`)}</ul></article>
          ${state.mine.donor ?
            `<article class="card is-open"><header><h4>${state.mine.donor.name}</h4>${badge(state.mine.donor.group)}</header>
              <ul>${line("check", "Accepted your request")}${line("phone", "98765 43211")}</ul></article>` :
            `<p class="app-wait"><span></span>Waiting for donors nearby…</p>`}
          <button class="app-button is-quiet" data-do="cancel">Start again</button></div>`;
      }
      return `<div class="app-bar">Post a request</div><div class="app-body app-form">
        <h3>Blood group</h3><div class="app-chips">${groups.map((g) =>
          `<button data-do="need" data-id="${g}" aria-pressed="${g === group}">${label(g)}</button>`).join("")}</div>
        <h3>Units needed</h3><div class="app-stepper">
          <button data-do="units" data-id="-1" aria-label="One less">−</button><output>${units}</output>
          <button data-do="units" data-id="1" aria-label="One more">+</button></div>
        <p>Others see the blood group, units, date and rough place. Only donors who accept see who the patient is.</p>
        <button class="app-button" data-do="post">Submit</button></div>`;
    },
    profile: () => `<div class="app-head"><div><strong>Asha Patil</strong><span>Chembur, Mumbai</span></div><i class="app-circle">A</i></div>
      <div class="app-body"><div class="app-stats"><div><b>${1 + state.accepted.size}</b>Lives touched</div><div><b>${label(me())}</b>Blood group</div></div>
      <article class="card"><ul>${line("phone", "98765 43210")}${line("place", "Chembur, Mumbai")}${line("lock", "Shared only when you accept")}</ul></article></div>`,
  };

  function render({keepScroll = true} = {}) {
    const scrolled = root.querySelector(".app-page")?.scrollTop ?? 0;
    const focused = root.contains(document.activeElement) ? document.activeElement.dataset : null;
    const tab = state.tab === "all" ? "home" : state.tab;
    root.innerHTML = `<div class="app-page">${pages[state.tab]()}</div>
      <nav class="app-tabs" aria-label="Demo pages">${[["home", "Home"], ["search", "Search"], ["request", "Request", "add"], ["profile", "Profile", "person"]]
        .map(([id, text, name]) => `<button data-do="tab" data-id="${id}" ${id === tab ? 'aria-current="page"' : ""}><span>${icon(name ?? id)}</span>${text}</button>`).join("")}</nav>
      ${state.asking ? `<div class="app-dialog" role="dialog" aria-label="Accept this request?"><div>
        <h4>Accept this request?</h4><p>Your name and phone number will be shared with the requester, and you will see how to reach them.</p>
        <button data-do="back">Back</button><button data-do="accept">Accept</button></div></div>` : ""}
      <p class="app-toast ${state.toast ? "is-shown" : ""}" role="status">${state.toast}</p>`;
    if (keepScroll) root.querySelector(".app-page").scrollTop = scrolled;
    if (state.asking) root.querySelector('[data-do="accept"]').focus({preventScroll: true});
    else if (focused?.do) {
      root.querySelector(`[data-do="${focused.do}"][data-id="${focused.id}"]`)?.focus({preventScroll: true});
    }
  }

  function refresh() {
    root.classList.remove("is-turning");
    render();
  }

  function toast(text) {
    state.toast = text;
    later(() => {
      state.toast = "";
      refresh();
    }, 2600);
  }

  const actions = {
    tab: (id) => (state.tab = id),
    all: () => (state.tab = "all"),
    filter: (id) => (state.filter = id),
    ask: (id) => (state.asking = Number(id)),
    back: () => (state.asking = null),
    accept() {
      state.accepted.add(state.asking);
      state.asking = null;
      toast("Accepted. Now you can call them.");
    },
    withdraw: (id) => state.accepted.delete(Number(id)),
    need: (id) => (state.draft.group = id),
    units: (id) => (state.draft.units = Math.min(7, Math.max(1, state.draft.units + Number(id)))),
    post() {
      const mine = state.mine = {...state.draft};
      later(() => {
        if (state.mine !== mine) return;
        mine.donor = donors.find((d) => canGiveTo(d.group, mine.group));
        toast(`${mine.donor.name} accepted your request`);
        refresh();
      }, 2200);
    },
    cancel: () => (state.mine = null),
  };

  root.addEventListener("click", (event) => {
    const button = event.target.closest("[data-do]");
    if (!button) return;
    const before = state.tab;
    actions[button.dataset.do](button.dataset.id);
    root.classList.remove("is-new");
    root.classList.toggle("is-turning", before !== state.tab);
    render({keepScroll: before === state.tab});
  });
  root.addEventListener("keydown", (event) => {
    if (event.key !== "Escape" || !state.asking) return;
    state.asking = null;
    render();
  });
  onGroup(() => {
    timers.forEach(clearTimeout);
    timers = [];
    Object.assign(state, {accepted: new Set(), asking: null, toast: ""});
    if (state.mine && !state.mine.donor) state.mine = null;
    root.classList.add("is-turning");
    render({keepScroll: false});
  });
  if (!getGroup()) render();
  root.classList.add("is-new"); // Until the first tap, the Accept button draws attention.
}
