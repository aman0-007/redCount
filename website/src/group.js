import {groups} from "./blood.js";

/** The visitor's blood group. The whole page follows it. */
let current = null;
const listeners = [];

export const getGroup = () => current;

export function setGroup(group) {
  if (!groups.includes(group) || group === current) return;
  current = group;
  try {
    localStorage.setItem("group", group);
  } catch {
    // Not allowed in some private windows. It is only a convenience.
  }
  for (const listener of listeners) listener(group);
}

export function onGroup(listener) {
  listeners.push(listener);
  if (current) listener(current);
}

export function savedGroup() {
  try {
    return localStorage.getItem("group");
  } catch {
    return null;
  }
}
