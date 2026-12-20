-- Welcome and What's new (WhatsNew.lua): the highlights table is well formed, and the window shows once: Welcome
-- on a fresh install, What's new after an update, nothing when there's nothing new. The version seen is saved.

-- The table: newest first, valid X.Y.Z versions, short lines, at most three per version.
-- Each run loads the addon again; a loaded copy keeps its event frames, so the fresh install runs first.
local function Run(db, version)
  STUB_VERSION = version
  TipTrimDB = db
  local n = LOAD_ADDON()
  local shown
  n.RealShowWhatsNew = n.RealShowWhatsNew or n.ShowWhatsNew
  n.ShowWhatsNew = function(kind, list) shown = { kind = kind, list = list } end
  FIRE("ADDON_LOADED", ADDON_NAME)
  FIRE("PLAYER_ENTERING_WORLD")
  RUN_TIMERS()
  return shown, n
end
-- The release of the newest highlight: its version, read from WhatsNew.lua (the table is newest first).
local release
for _, f in ipairs(ADDON_FILES) do
  if f.name:match("WhatsNew%.lua$") then release = f.src:match('{ v = "(%d+%.%d+%.%d+)"') end
end
local firstShown, ns = Run(nil, "v" .. (release or "0.0.0"))
EXPECT("the newest highlight's version is read from WhatsNew.lua", release ~= nil and release == ns.WhatsNew[1].v,
  release)
local prev
for i, e in ipairs(ns.WhatsNew) do
  EXPECT(("entry %d's version %s is X.Y.Z"):format(i, tostring(e.v)), type(e.v) == "string" and e.v:match("^%d+%.%d+%.%d+$") ~= nil)
  if prev then EXPECT(("entry %d is older than the one before"):format(i), ns.CompareVersions(e.v, prev) < 0, e.v) end
  prev = e.v
  EXPECT(("entry %s has one to three lines"):format(e.v), #e >= 1 and #e <= 3, #e)
  for k, line in ipairs(e) do
    EXPECT(("entry %s line %d is at most 90 characters"):format(e.v, k), #line <= 90, #line)
  end
end
EXPECT("versions compare as numbers", ns.CompareVersions("0.10.0", "0.9.9") == 1 and ns.CompareVersions("v1.2.3-4-gabc", "1.2.3") == 0)
local newest = ns.WhatsNew[1].v

-- A fresh install: Welcome.
local shown, n = firstShown, ns
EXPECT("fresh install: Welcome", shown and shown.kind == "welcome", shown and shown.kind)
n.WhatsNewSeen()
EXPECT("closing it saves the version", TipTrimDB.lastSeenVersion == newest, TipTrimDB.lastSeenVersion)

-- An install from before the window (no version saved) updated to the newest: What's new with its lines.
shown = Run({ version = 2, chatLogMigrated = true }, "v" .. newest)
EXPECT("update: What's new", shown and shown.kind == "whatsnew", shown and shown.kind)
EXPECT("with the newest version's lines", shown and shown.list and shown.list[1] and shown.list[1].v == newest)

-- Already seen: nothing, and nothing changes.
shown = Run({ version = 2, chatLogMigrated = true, lastSeenVersion = newest }, "v" .. newest)
EXPECT("seen already: nothing shows", shown == nil)
EXPECT("still saved as seen", TipTrimDB.lastSeenVersion == newest)

-- A release older than the newest highlight (it can't show what it doesn't have).
shown = Run({ version = 2, chatLogMigrated = true, lastSeenVersion = "0.2.1" }, "v0.2.1")
EXPECT("no highlights newer than a release build", shown == nil)

-- A dev build (git describe from the last tag): shows the highlights it's testing, then saves the newest.
shown, n = Run({ version = 2, chatLogMigrated = true }, "v0.2.1-7-gabc1234")
EXPECT("dev build: What's new", shown and shown.kind == "whatsnew")
n.WhatsNewSeen()
EXPECT("dev build saves the newest highlight", TipTrimDB.lastSeenVersion == newest, TipTrimDB.lastSeenVersion)
shown = Run(TipTrimDB, "v0.2.1-7-gabc1234")
EXPECT("dev build: once only", shown == nil)
-- Its title names the version it will be, not its last tag.
n.RealShowWhatsNew("whatsnew", n.WhatsNew)
local title = TipTrimWhatsNewFrame and TipTrimWhatsNewFrame.title:GetText()
EXPECT("dev build: titled with the newest highlight", title == "What's new in TipTrim " .. newest, title)
TipTrimWhatsNewFrame:Hide()

-- A release keeps its own number, also a fix-only patch that shows the previous version's lines.
STUB_VERSION = "v9.9.9"
n.RealShowWhatsNew("whatsnew", { n.WhatsNew[1] })
title = TipTrimWhatsNewFrame.title:GetText()
EXPECT("release build: titled with its own version", title == "What's new in TipTrim 9.9.9", title)
TipTrimWhatsNewFrame:Hide()

-- The tour never writes the version seen.
shown, n = Run({ version = 2, chatLogMigrated = true }, "v" .. newest)
n.demo = true
n.WhatsNewSeen()
EXPECT("no write during the tour", TipTrimDB.lastSeenVersion == nil, TipTrimDB.lastSeenVersion)

-- The text: a heading per version and its lines; more than eight lines end with a pointer to the changelog.
local many = {}
for i = 1, 4 do many[i] = { v = "0." .. (9 - i) .. ".0", "a", "b", "c" } end
local text = n.WhatsNewText(many)
local _, bullets = text:gsub("\n%- ", "")
EXPECT("at most eight lines", bullets <= 8, bullets)
EXPECT("the rest: see the changelog", text:find("see the changelog") ~= nil)

-- /trim whatsnew shows it again; help lists it.
local again
n.ShowWhatsNew = function(kind) again = kind end
SAY("whatsnew")
EXPECT("/trim whatsnew shows What's new", again == "whatsnew", again)
local said, found = SAY("help"), false
for _, l in ipairs(said) do if l:find("/trim whatsnew") then found = true end end
EXPECT("help lists /trim whatsnew", found)
