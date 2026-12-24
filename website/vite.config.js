import {existsSync, readFileSync} from "node:fs";
import {resolve} from "node:path";
import {marked} from "marked";
import QRCode from "qrcode";
import {defineConfig} from "vite";
import {describeReleases, newsHtml} from "./releases.js";

const repo = resolve(import.meta.dirname, "..");
const site = "https://aman0-007.github.io/redCount/";

/** Fills in what is known when the site is built, so there is only one copy. */
function fromRepository() {
  const legal = (name) =>
    marked.parse(readFileSync(`${repo}/frontend/assets/legal/${name}.md`, "utf8"));
  // Saved by the workflow after each release. Without it the page has no news.
  const releases = existsSync("releases.json") ?
    describeReleases(JSON.parse(readFileSync("releases.json", "utf8"))) : null;
  return {
    name: "from-repository",
    transformIndexHtml: {
      order: "pre",
      handler: async (html) => html
        .replace("<!-- privacy -->", () => legal("privacy"))
        .replace("<!-- terms -->", () => legal("terms"))
        .replace("<!-- qr -->", await QRCode.toString(`${site}#download`, {
          type: "svg", margin: 0, color: {dark: "#221417", light: "#0000"},
        }))
        .replaceAll("{{version}}", releases ? `Version ${releases.version}` : "Newest version")
        .replaceAll("{{size}}", releases?.size ?? "About 19 MB")
        .replaceAll("{{date}}", releases?.date ?? "")
        .replace("<!-- news -->", () => newsHtml(releases?.news ?? []))
        .replaceAll("{{site}}", site),
    },
    generateBundle() {
      // A fixed name, because other sites link to it.
      this.emitFile({
        type: "asset",
        fileName: "social-preview.png",
        source: readFileSync(`${repo}/docs/images/social-preview.png`),
      });
    },
  };
}

export default defineConfig({
  base: "/redCount/",
  plugins: [fromRepository()],
  server: {fs: {allow: [repo]}},
  build: {
    chunkSizeWarningLimit: 1200, // the map, which loads only when it is needed
    rollupOptions: {
      input: ["index.html", "privacy.html", "terms.html"],
    },
  },
});
