// Writes docs/curseforge-description.md: the README as CurseForge's description editor wants it.
//   node tools/cf-description.js [--images <base url>]
//   node tools/cf-description.js --check   (exit 1 if the file is out of date with the README; the Checks workflow)
// Repo paths for images and files become absolute GitHub URLs (CurseForge shows external images; if one doesn't
// show, upload it on the project's Images tab and swap in its CurseForge URL). The Developer notes section is dropped:
// it's for people working on the repo. The logo is dropped too: CurseForge shows the project's own avatar.
// docs/cf-images.json maps each image's repo path to its CurseForge gallery URL (Images tab, after upload);
// an image with no URL there falls back to GitHub, which doesn't load while the repo is private.
const fs = require("fs"), path = require("path");
const A = require("./addon.json"); // folder, displayName, repo
const root = path.join(__dirname, "..");
const args = process.argv.slice(2);
const at = args.indexOf("--images");
const RAW = at >= 0 ? args[at + 1].replace(/\/$/, "")
  : `https://raw.githubusercontent.com/${A.repo}/main`;
const BLOB = `https://github.com/${A.repo}/blob/main`;
const project = (fs.readFileSync(path.join(root, A.folder, A.folder + ".toc"), "utf8").match(/^## X-Curse-Project-ID:\s*(\d+)/m) || [])[1] || "?";

let md = fs.readFileSync(path.join(root, "README.md"), "utf8").replace(/\r\n/g, "\n");
md = md.replace(/^# .*\n+/, "");                                  // CurseForge shows the name as the page title
md = md.replace(/^(?:<img src="docs\/logo\.png"[^>]*>|!\[[^\]]*\]\(docs\/logo\.png\))\n+/m, ""); // and the logo as the avatar
md = md.replace(/\n## Developer notes\n[\s\S]*?(?=\n## |$)/, "\n");   // repo-only
const mapFile = path.join(root, "docs", "cf-images.json");
const CF = fs.existsSync(mapFile) ? JSON.parse(fs.readFileSync(mapFile, "utf8")) : {};
const missing = [];
md = md.replace(/(!\[[^\]]*\]\()(docs\/[^)\s]+)\)/g, (m, a, p) => {
  if (CF[p]) return `${a}${CF[p]})`;
  missing.push(p);
  return `${a}${RAW}/${p})`;
});
md = md.replace(/(\]\()((?:RELEASING|TESTING|CHANGELOG|LICENSE)[^)\s]*)\)/g, (m, a, p) => `${a}${BLOB}/${p})`);
md = md.replace(/\[([^\]]+)\]\(#[a-z0-9-]+\)/g, "$1");                // in-page links may not work there
md = md.replace(/\n{3,}/g, "\n\n").trim() + "\n";

const header = "<!-- Generated from README.md by tools/cf-description.js: paste everything below this line into CurseForge\n"
  + `     (project ${project}, Description, Markdown). Regenerate after a README change; don't edit by hand. -->\n\n`;
const out = path.join(root, "docs", "curseforge-description.md");
if (args.includes("--check")) {
  const now = fs.existsSync(out) ? fs.readFileSync(out, "utf8").replace(/\r\n/g, "\n") : "";
  if (now === header + md) { console.log("docs/curseforge-description.md is up to date with the README"); process.exit(0); }
  console.log("docs/curseforge-description.md is out of date with the README: run node tools/cf-description.js and commit it");
  process.exit(1);
}
fs.writeFileSync(out, header + md);
const imgs = [...md.matchAll(/!\[[^\]]*\]\(([^)\s]+)\)/g)].map((m) => m[1]);
console.log(`docs/curseforge-description.md: ${md.length} characters, ${imgs.length} images`);
for (const u of new Set(imgs)) console.log("  image " + u);
for (const p of new Set(missing)) console.log(`  not on CurseForge yet: ${p} (upload it on the Images tab, put its URL in docs/cf-images.json, rerun)`);
