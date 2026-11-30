// Runs smoke scripts against the addon in a Lua 5.3 VM (fengari) with stubbed WoW API. Each script gets
// a fresh VM: tools/wowstub.lua runs first, then the script, which calls LOAD_ADDON() when its setup is
// done (saved variables, version...) and then fires events and slash commands.
//
//   node tools/harness.js tools/smoke.lua
//
// Exits 1 if any line starts with ERROR, FAIL, LOAD ERROR, COMPILE ERROR, UNDEFINED or HARNESS.
// Setup once: (cd tools && npm install)
const { lua, lauxlib, lualib, to_luastring, to_jsstring } = require("fengari");
const fs = require("fs"), path = require("path");

const root = path.join(__dirname, "..");
const addon = "TipTrim";
const dir = path.join(root, addon);
const files = fs.readFileSync(path.join(dir, addon + ".toc"), "utf8")
  .split(/\r?\n/).map((l) => l.trim()).filter((l) => l && !l.startsWith("#"));

const BAD = /^(ERROR|FAIL|LOAD ERROR|COMPILE ERROR|UNDEFINED|HARNESS)/;
let failures = 0, checks = 0;

// WoW chat treats "|" as an escape: a bare one ("off|junk") eats text ("|r" ends a color). Literal pipes
// must be written "||". Valid escapes: |cAARRGGBB |r || |T..|t |H..|h |A..|a |K..|k |n
const BARE_PIPE = /\|(?![cC][0-9a-fA-F]{8}|[rRTtHhAaKkn|])/;

function out(line) {
  if (BARE_PIPE.test(line.replace(/\|\|/g, ""))) { failures++; console.log("FAIL  bare | in chat text (write ||): " + line); }
  line = line.replace(/\|\|/g, "\u0001").replace(/\|c[0-9a-fA-F]{8}/g, "").replace(/\|r/g, "").replace(/\u0001/g, "|");
  if (BAD.test(line)) failures++;
  if (/^(ok|FAIL)/.test(line)) checks++;
  console.log(line);
}

function runScript(script) {
  console.log(`\n=== ${path.relative(root, script)}`);
  const L = lauxlib.luaL_newstate();
  lualib.luaL_openlibs(L);

  // print() goes through out() so failures are counted.
  lua.lua_pushjsfunction(L, (L) => {
    const n = lua.lua_gettop(L), parts = [];
    for (let i = 1; i <= n; i++) { parts.push(to_jsstring(lauxlib.luaL_tolstring(L, i))); lua.lua_pop(L, 1); }
    out(parts.join("\t"));
    return 0;
  });
  lua.lua_setglobal(L, to_luastring("print"));

  // ADDON_FILES = { { name = "TipTrim.lua", src = "..." }, ... } in .toc order
  lua.lua_newtable(L);
  files.forEach((f, i) => {
    lua.lua_newtable(L);
    lua.lua_pushstring(L, to_luastring(f)); lua.lua_setfield(L, -2, to_luastring("name"));
    lua.lua_pushstring(L, to_luastring(fs.readFileSync(path.join(dir, f), "utf8")));
    lua.lua_setfield(L, -2, to_luastring("src"));
    lua.lua_rawseti(L, -2, i + 1);
  });
  lua.lua_setglobal(L, to_luastring("ADDON_FILES"));
  lua.lua_pushstring(L, to_luastring(addon));
  lua.lua_setglobal(L, to_luastring("ADDON_NAME"));
  // BINDINGS_XML: the addon folder's Bindings.xml (the client loads it without a .toc line), or nil.
  const bindings = path.join(dir, "Bindings.xml");
  if (fs.existsSync(bindings)) {
    lua.lua_pushstring(L, to_luastring(fs.readFileSync(bindings, "utf8")));
    lua.lua_setglobal(L, to_luastring("BINDINGS_XML"));
  }

  for (const [file, name] of [[path.join(__dirname, "wowstub.lua"), "wowstub"], [script, path.basename(script)]]) {
    const src = fs.readFileSync(file, "utf8");
    if (lauxlib.luaL_loadbuffer(L, to_luastring(src), null, to_luastring("@" + name)) !== 0 || lua.lua_pcall(L, 0, 0, 0) !== 0) {
      out("HARNESS ERROR " + name + ": " + lua.lua_tojsstring(L, -1));
      lua.lua_pop(L, 1);
      return;
    }
  }
}

const scripts = process.argv.slice(2);
if (!scripts.length) { console.error("usage: node tools/harness.js <smoke script>..."); process.exit(2); }
scripts.forEach(runScript);
console.log(`\n${checks} checks, ${failures} failure(s)`);
process.exit(failures ? 1 : 0);
