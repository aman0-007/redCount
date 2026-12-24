import "maplibre-gl/dist/maplibre-gl.css";
import {LngLatBounds, Map, Marker, NavigationControl, setWorkerUrl} from "maplibre-gl";
import workerUrl from "maplibre-gl/dist/maplibre-gl-worker.mjs?worker&url";
import {icon} from "./icons.js";
import style from "./map-style.json";
import {here, places} from "./sample.js";

setWorkerUrl(workerUrl);

/** Great-circle distance between two [longitude, latitude] pairs. */
function distanceKm([lon1, lat1], [lon2, lat2]) {
  const rad = Math.PI / 180;
  const a = Math.sin((lat2 - lat1) * rad / 2) ** 2 +
    Math.cos(lat1 * rad) * Math.cos(lat2 * rad) * Math.sin((lon2 - lon1) * rad / 2) ** 2;
  return 12742 * Math.asin(Math.sqrt(a));
}

export function startMap(root) {
  const list = root.querySelector(".places");
  const canvas = root.querySelector(".map");
  canvas.textContent = "";
  const map = new Map({
    container: canvas, style, center: here, zoom: 11.5, cooperativeGestures: true,
  });
  map.addControl(new NavigationControl({showCompass: false}), "top-right");
  const dot = document.createElement("i");
  dot.className = "map-me";
  new Marker({element: dot}).setLngLat(here).addTo(map);

  const items = places.map((place) => ({...place, km: distanceKm(here, place.at)}))
    .sort((a, b) => a.km - b.km);
  for (const [index, item] of items.entries()) {
    item.pin = document.createElement("button");
    item.pin.className = `pin is-${item.kind}`;
    item.pin.setAttribute("aria-label", item.name);
    item.pin.innerHTML = `<span>${icon(item.kind === "bank" ? "add" : "drop")}</span>`;
    item.pin.firstChild.style.animationDelay = `${index * 70}ms`;
    item.pin.addEventListener("click", () => choose(item));
    new Marker({element: item.pin, anchor: "bottom"}).setLngLat(item.at).addTo(map);

    item.row = document.createElement("button");
    item.row.innerHTML = `<b>${item.name}</b><span>${item.text}</span><em>${item.km.toFixed(1)} km</em>`;
    item.row.addEventListener("click", () => choose(item));
    list.append(item.row);
  }

  function choose(chosen) {
    for (const item of items) {
      item.pin.classList.toggle("is-chosen", item === chosen);
      item.row.setAttribute("aria-pressed", item === chosen);
    }
    chosen.row.scrollIntoView({block: "nearest", inline: "nearest"});
    map.flyTo({center: chosen.at, zoom: 14});
  }

  function filter(kind) {
    const bounds = new LngLatBounds(here, here);
    for (const item of items) {
      const shown = kind === "all" || item.kind === kind;
      item.pin.hidden = item.row.hidden = !shown;
      item.pin.classList.remove("is-chosen");
      item.row.setAttribute("aria-pressed", false);
      if (shown) bounds.extend(item.at);
    }
    map.fitBounds(bounds, {padding: 60, maxZoom: 13});
    for (const button of root.querySelectorAll("[data-kind]")) {
      button.setAttribute("aria-pressed", button.dataset.kind === kind);
    }
  }
  root.addEventListener("click", ({target}) => {
    if (target.dataset.kind) filter(target.dataset.kind);
  });
  filter("all");
}
