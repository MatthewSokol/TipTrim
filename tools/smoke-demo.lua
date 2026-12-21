-- The demo tour: its made-up lines land in the blocks the tour talks about, it runs on an in-memory copy of the
-- settings (nothing saved changes), and the one guard refuses changing another addon's settings while it runs. Its
-- perf step prints a made-up /trim perf report and leaves the real one alone.
TipTrimDB = { version = 2, chatLog = "basic", chatLogMigrated = true, layout = { vendor = "never" },
  words = { owned = { "satchel" } } }
local ns = LOGIN()
local opened, tab = false, nil
ns.OpenOptions = function() opened = true end
ns.ShowTab = function(i) tab = i end

local function Dump(t, out, prefix)
  out, prefix = out or {}, prefix or ""
  local keys = {}
  for k in pairs(t) do keys[#keys + 1] = tostring(k) end
  table.sort(keys)
  for _, k in ipairs(keys) do
    local v = t[k] == nil and t[tonumber(k)] or t[k]
    if type(v) == "table" then Dump(v, out, prefix .. k .. ".") else out[#out + 1] = prefix .. k .. "=" .. tostring(v) end
  end
  return table.concat(out, ";")
end
local before = Dump(TipTrimDB)

-- Each made-up line goes where the tour says: owned counts always shown, IDs on Ctrl, sources on Alt, prices on
-- Shift, two vendor prices (one a repeat), crafting uses on Shift.
local want = { "owned", "owned", "ids", "sources", "blank", "auction", "auction", "vendor", "vendor", "blank", "professions" }
for i, l in ipairs(ns.DEMO_LINES) do
  local group, kind, key = ns.Classify(l[2], l[3])
  local got = key == "" and "blank" or group
  EXPECT(("demo line %d (%s) is in %s"):format(i, l[2], want[i]), got == want[i], got)
  EXPECT(("demo line %d's owner is a made-up Demo addon"):format(i), l[1]:find("^Demo") ~= nil, l[1])
end
EXPECT("two vendor prices, the second a repeat", select(2, ns.Classify("Vendor sell price", "13c")) == "vendor")

-- Start: the starting layout, in memory, with your chat-logging choice.
local said = SAY("demo")
EXPECT("the tour starts", ns.demo == true)
EXPECT("the tour's settings are a copy", ns.DB() ~= TipTrimDB)
EXPECT("the tour starts from the starting layout", ns.SlotOf("vendor") ~= "never", ns.SlotOf("vendor"))
EXPECT("chat logging as you chose it", ns.ChatLevel() == "basic", ns.ChatLevel())
EXPECT("step 1 prints its lines", said[1] and said[1]:find("tour 1/9") ~= nil, said[1])

-- Changes during the tour stay in the copy.
SAY("move auction never")
SAY("log verbose")
SAY("off")
SAY("new Demo notes")
EXPECT("a change in the tour shows in the tour", ns.SlotOf("auction") == "never")
EXPECT("saved settings unchanged during the tour", Dump(TipTrimDB) == before)

-- Steps: next and back, the window on the settings steps, a step by name, list.
SAY("demo next")
SAY("demo next")
EXPECT("step 3 opens the settings window", opened and tab == 1, tab)
said = SAY("demo dupes")
EXPECT("a step by name", said[1] and said[1]:find("tour 5/9") ~= nil, said[1])
EXPECT("the Duplicates tab", tab == 3, tab)
said = SAY("demo back")
EXPECT("back", said[1] and said[1]:find("tour 4/9") ~= nil, said[1])

-- The perf step, between mobs and start: what /trim perf shows, in the panel and in chat, then a made-up report made
-- by /trim perf's own lines (ns.PerfLines) from made-up numbers (ns.DEMO_PERF), each line marked DEMO. It reads and
-- changes nothing real: the counters, /trim perf's next report (no reset) and the saved settings stay as they were.
local DEMO, PREFIX = "|cffff4040DEMO|r", "|cff33ff99TipTrim|r: "
local function Has(text, ...)
  for i = 1, select("#", ...) do if not text:find((select(i, ...)), 1, true) then return false end end
  return true
end
local function Counts() -- every real counter, as /trim perf reads them (reading resets nothing)
  local parts = {}
  for k, v in pairs(ns.PerfReport()) do parts[#parts + 1] = k .. "=" .. tostring(v) end
  table.sort(parts)
  return table.concat(parts, " ")
end
local names, perfStep = {}, nil
for i, s in ipairs(ns.DEMO_STEPS) do names[i] = s.name; if s.name == "perf" then perfStep = s end end
EXPECT("the perf step comes after mobs, before start", table.concat(names, " "):find("mobs perf start$") ~= nil,
  table.concat(names, " "))
NOW = 160 -- a minute after login: a reset would show in /trim perf
local report, counts, saved = table.concat(SAY("perf"), "\n"), Counts(), Dump(TipTrimDB)
local reads, PerfReport, FillsOff = 0, ns.PerfReport, ns.FillsOff
ns.PerfReport = function(...) reads = reads + 1; return PerfReport(...) end
ns.FillsOff = function(...) reads = reads + 1; return FillsOff(...) end
said = SAY("demo perf")
ns.PerfReport, ns.FillsOff = PerfReport, FillsOff
local ran = said[1] ~= nil and said[1]:find("tour 8/9: /trim perf", 1, true) ~= nil
EXPECT("/trim demo perf jumps to it", ran, said[1])
local panel = rawget(_G, "TipTrimTourPanel") and TipTrimTourPanel.text:GetText() or ""
EXPECT("its panel says what /trim perf shows and how to count afresh", Has(panel, "since you logged in or reloaded",
  "per second", "per tooltip", "the most it took in one frame", "/trim perf reset counts afresh", "marked DEMO"), panel)
local sample, expected = {}, ns.PerfLines and ns.DEMO_PERF and ns.PerfLines(ns.DEMO_PERF) or {}
for k = (perfStep and #perfStep.lines or #said) + 1, #said do sample[#sample + 1] = said[k] end
local same, marked = #expected > 0 and #sample == #expected, #sample > 0
for k, line in ipairs(expected) do
  if sample[k] ~= (k == 1 and PREFIX .. DEMO .. " " .. line or "  " .. DEMO .. " " .. line) then same = false end
end
for _, line in ipairs(sample) do if not line:find(DEMO, 1, true) then marked = false end end
EXPECT("its sample is /trim perf's own lines for the made-up numbers", same, table.concat(sample, " / "))
EXPECT("every line of the sample says DEMO", marked, #sample)
EXPECT("the sample shows what the panel names", Has(table.concat(sample, "\n"), "ms in all", "ms a second", "ms each",
  "worst frame:", "/trim perf reset counts afresh"), table.concat(sample, " / "))
local missing = {}
for k in pairs(ns.PerfReport()) do
  if not (ns.DEMO_PERF and ns.DEMO_PERF[k] ~= nil) then missing[#missing + 1] = k end
end
EXPECT("the made-up numbers have each one a real report has", ns.DEMO_PERF ~= nil and #missing == 0,
  table.concat(missing, ", "))
-- They hang together as a real report's do: the kinds' ms add up to ms; each Show was tidied, tidy already or waited
-- (nothing was off), and the ones held in a fill waited; the busiest frame and the seconds fit in the hour.
local P = ns.DEMO_PERF or {}
local kinds = (P.passMs or 0) + (P.showMs or 0) + (P.resetMs or 0) + (P.itemMs or 0) + (P.hideMs or 0) + (P.ownerMs or 0)
EXPECT("the made-up kinds' ms add up to its ms", math.abs(kinds - (P.ms or -1)) < 0.05, kinds)
EXPECT("each made-up Show was tidied, tidy already or waited", P.calls == (P.passes or 0) + (P.skips or 0)
  + (P.deferred or 0) and (P.held or 0) <= (P.deferred or 0))
EXPECT("its busiest frame and seconds fit in it", ns.DEMO_PERF ~= nil and P.passSecs <= P.passes
  and P.passSecs <= P.secs and P.worstPasses <= P.passes and P.worstMs <= P.ms and P.worstAgo <= P.secs)
local real, printed = ns.PerfLines and ns.PerfLines(ns.PerfReport(), ns.FillsOff()) or {}, SAY("perf")
local alike = #real > 0 and #printed == #real
for k, line in ipairs(real) do if printed[k] ~= (k == 1 and PREFIX .. line or "  " .. line) then alike = false end end
EXPECT("/trim perf prints the same lines for the real numbers", alike, table.concat(printed, " / "))
EXPECT("the step reads no real numbers", ran and reads == 0, reads)
EXPECT("the real counters are as they were", ran and Counts() == counts, Counts())
EXPECT("/trim perf's next report is as it was: nothing reset", ran and table.concat(SAY("perf"), "\n") == report)
EXPECT("saved settings unchanged by it", ran and Dump(TipTrimDB) == saved)
-- Back and Next around it, with the panel's buttons.
local function Click(button)
  local n = #CHAT
  SCRIPT(button, "OnClick")
  return CHAT[n + 1]
end
local buttons = rawget(_G, "TipTrimTourPanel") or {}
EXPECT("Back from it: mobs", (Click(buttons.back) or ""):find("tour 7/9") ~= nil)
EXPECT("Next: the perf step again", (Click(buttons.next) or ""):find("tour 8/9") ~= nil)
EXPECT("Next from it: start, the last step", (Click(buttons.next) or ""):find("tour 9/9") ~= nil)
said = SAY("demo list")
EXPECT("list names the steps", said[1] and said[1]:find("item, keys, layout") ~= nil, said[1])
EXPECT("list names perf between mobs and start", said[1] and said[1]:find("mobs, perf, start", 1, true) ~= nil, said[1])
said = SAY("demo nosuch")
EXPECT("an unknown step says so", said[1] and said[1]:find("no tour step 'nosuch'") ~= nil, said[1])

-- The guard: switching another addon's setting is refused during the tour, and works after it.
local fixed = 0
local advice = { id = "test", addon = "MobInfo2", fix = function() fixed = fixed + 1 end, done = "done", short = "x" }
said = {}
local n0 = #CHAT
EXPECT("the guard refuses during the tour", ns.ApplyAdvice(advice) == false and fixed == 0)
EXPECT("the guard says why", (CHAT[n0 + 1] or ""):find("Not in demo mode") ~= nil, CHAT[n0 + 1])
EXPECT("CanAct is false during the tour", ns.CanAct("test") == false)

-- End: your own settings back, untouched.
said = SAY("demo off")
EXPECT("the tour ends", ns.demo == nil)
EXPECT("your settings are back", ns.DB() == TipTrimDB)
EXPECT("saved settings unchanged after the tour", Dump(TipTrimDB) == before)
EXPECT("chat logging as before", ns.ChatLevel() == "basic", ns.ChatLevel())
EXPECT("your layout as before", ns.SlotOf("vendor") == "never" and ns.SlotOf("auction") ~= "never")
EXPECT("tidying on again", ns.DB().enabled == true)
EXPECT("the guard lets it through after the tour", ns.ApplyAdvice(advice) == true and fixed == 1)
said = SAY("demo next")
EXPECT("next with no tour says so", said[1] and said[1]:find("isn't running") ~= nil, said[1])

-- /trim demo perf with the tour off starts it there; ending it leaves nothing behind (row 2.53.9): the panel gone,
-- your settings back, and /trim perf, the counters and the saved settings as before.
NOW = 220
report, counts, saved = table.concat(SAY("perf"), "\n"), Counts(), Dump(TipTrimDB)
said = SAY("demo perf")
ran = ns.demo == true and said[1] ~= nil and said[1]:find("tour 8/9: /trim perf", 1, true) ~= nil
EXPECT("/trim demo perf starts the tour at it", ran, said[1])
SAY("demo off")
EXPECT("ending it there leaves nothing behind", ran and ns.demo == nil and ns.DB() == TipTrimDB
  and not TipTrimTourPanel:IsShown() and table.concat(SAY("perf"), "\n") == report and Counts() == counts
  and Dump(TipTrimDB) == saved)

-- Screenshot mode exists only in dev builds (DemoShots.lua, never packaged).
EXPECT("screenshot mode is in this test build", type(ns.DemoShots) == "function")
SAY("demo")
SAY("demo shots")
EXPECT("screenshot mode hides the markers", ns.demoShots == true)
said = SAY("demo perf") -- its made-up report is chat, which can't be unmarked later: it keeps DEMO
local kept = perfStep ~= nil and #said > #perfStep.lines
for k = (perfStep and #perfStep.lines or 0) + 1, #said do if not said[k]:find(DEMO, 1, true) then kept = false end end
EXPECT("screenshot mode leaves DEMO on every line of the perf step's report", kept, table.concat(said, " / "))
SAY("demo off")
EXPECT("ending the tour ends screenshot mode", ns.demoShots == nil)

-- Help lists the tour.
said = SAY("help")
local found = false
for _, l in ipairs(said) do if l:find("/trim demo") then found = true end end
EXPECT("help lists /trim demo", found)
