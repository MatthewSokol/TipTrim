// Checks that every .lua/.xml file in the addon folder is listed in its .toc, and every listed file exists.
// A file that isn't listed never loads, and the game says nothing about it.
const fs = require("fs");
const path = require("path");
const dir = process.argv[2] || "TooltipTidy";
const tocs = fs.readdirSync(dir).filter((f) => f.endsWith(".toc"));
let bad = 0;
if (tocs.length === 0) { console.error(`no .toc in ${dir}`); process.exit(1); }
const files = fs.readdirSync(dir).filter((f) => /\.(lua|xml)$/i.test(f) && f !== "Bindings.xml"); // the game loads Bindings.xml by itself
for (const toc of tocs) {
  const listed = fs.readFileSync(path.join(dir, toc), "utf8").split(/\r?\n/)
    .map((l) => l.trim()).filter((l) => l && !l.startsWith("#"));
  for (const f of listed) if (!fs.existsSync(path.join(dir, f))) { console.error(`${toc}: lists missing file ${f}`); bad++; }
  for (const f of files) if (!listed.includes(f)) { console.error(`${toc}: does not list ${f}`); bad++; }
  if (!/^## Interface:\s*\d+/m.test(fs.readFileSync(path.join(dir, toc), "utf8"))) { console.error(`${toc}: no ## Interface line`); bad++; }
}
console.log(bad ? `FAIL: ${bad} problem(s)` : `OK: ${tocs.join(", ")} list ${files.length} file(s)`);
process.exit(bad ? 1 : 0);
