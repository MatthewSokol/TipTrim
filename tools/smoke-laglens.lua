-- LagLens (an optional dependency) sees TipTrim's own work, in every build: LagLens.Time once per outermost piece of
-- work, right after it (work nested in a pass's Show counted once), LagLens.Provide with counters since login and the
-- worst frame of the last 30 to 60 seconds (reading it changes nothing: /laglens api reads it too), LagLens.Mark when
-- TipTrim is switched on or off. A release build here: the dev logs are off, the counters still run.
local postCalls = {}
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) postCalls[#postCalls + 1] = fn end }
Enum = { TooltipDataType = { Item = 0 } }
TooltipComparisonManager = { AnchorShoppingTooltips = function() end }
STUB_VERSION = "v1.0.0"
local stackReads = 0 -- test builds read the call stack for a frame's 3rd to 6th pass (burstLog); release builds don't
debugstack = function() stackReads = stackReads + 1; return "" end
local ticks = 0 -- a clock that moves 1 ms per read: a pass reads it 3 times (1 ms pass, 1 ms Show), a reset or an item twice
debugprofilestop = function() ticks = ticks + 1; return ticks end
SHIFT = false -- the key tables keep the functions, so these read a flag
IsShiftKeyDown, IsLeftShiftKeyDown = function() return SHIFT end, function() return SHIFT end
local provided, timed, calls, marks = {}, 0, 0, {}
LagLens = { Provide = function(addon, fn) provided[addon] = fn end,
  Time = function(addon, ms) if addon == "TipTrim" then timed, calls = timed + ms, calls + 1 end end,
  Mark = function(addon, text) marks[#marks + 1] = addon .. ": " .. text end }
for _, tip in ipairs({ GameTooltip, ShoppingTooltip1, ShoppingTooltip2 }) do -- the game's tooltips have it
  rawset(tip, "HasScript", function(_, script) return script == "OnTooltipCleared" end)
end
local ns = LOGIN()
local OnItem = postCalls[1]
EXPECT("TipTrim registers with LagLens", type(provided.TipTrim) == "function")

local TEXTS = { "Test Sword", "Binds when picked up", "Killed 3 times", "Standing Orders: 2 open" }
local function Refill(tip)
  SCRIPT(tip, "OnTooltipCleared")
  local name = tip:GetName()
  for i, text in ipairs(TEXTS) do
    local L = _G[name .. "TextLeft" .. i] or CreateFrame("Frame", name .. "TextLeft" .. i)
    local R = _G[name .. "TextRight" .. i] or CreateFrame("Frame", name .. "TextRight" .. i)
    L:SetText(text); L:Show()
    R:SetText(nil); R:Hide()
  end
  rawset(tip, "__lines", #TEXTS)
  rawset(tip, "__shown", true)
  OnItem(tip, { lines = { { leftText = TEXTS[1] }, { leftText = TEXTS[2] } } })
  tip:Show()
end
local function Keys(t) local n = 0 for _ in pairs(t) do n = n + 1 end return n end
local function Show(r) return ("ms=%s passes=%s worst=%s"):format(tostring(r.ms), tostring(r.passes), tostring(r.worst)) end

-- One frame with three refills (each: a reset, a new item, a pass), the next frame with one.
NOW = 100
for _ = 1, 3 do Refill(GameTooltip) end
NOW = 100.5
Refill(GameTooltip)
NOW = 101 -- LagLens reads in a later frame
local r = provided.TipTrim()
EXPECT("passes, resets and fills since login", r.passes == 4 and r.resets == 4 and r.fills == 4, Show(r))
EXPECT("pass and Show milliseconds apart", r.passMs == 4 and r.showMs == 4, tostring(r.passMs) .. " " .. tostring(r.showMs))
EXPECT("ms: all of it", r.ms == 16, r.ms)
EXPECT("LagLens.Time: once per reset, new item and pass, 16 ms", timed == 16 and calls == 12, timed .. " in " .. calls)
EXPECT("the worst frame: 12 ms, 3 passes on GameTooltip, 4 lines, 1 s before", r.worst == "12.0ms 3p GT3 4l f1 n4 s2.0 1s", r.worst)
EXPECT("lines per pass (average/most) and what started the passes", r.lines == "4.0/4" and r.causes == "sh4",
  tostring(r.lines) .. " " .. tostring(r.causes))
EXPECT("the version, the switch and the time since load", r.ver == "v1.0.0" and r.on == true and r.up == 1 and r.offSecs == 0)
EXPECT("at most 19 keys (LagLens keeps 20)", Keys(r) <= 19, Keys(r))
local clean = true
for k, v in pairs(r) do
  if type(k) ~= "string" or #k > 40 or not (type(v) == "number" or type(v) == "boolean" or (type(v) == "string" and #v <= 80)) then
    clean = false
  end
end
EXPECT("only short keys, numbers, booleans and strings of 80 characters at most", clean)
NOW = 102
r = provided.TipTrim()
EXPECT("reading changes nothing: the counters count from login, the same worst frame", r.passes == 4 and r.ms == 16
  and r.worst == "12.0ms 3p GT3 4l f1 n4 s2.0 2s", Show(r))
EXPECT("a release build keeps no burst log: no call stack read for the frame's 3rd pass", TipTrimDB.burstLog == nil
  and stackReads == 0, stackReads)

-- Another addon's Show hook rebuilds the comparison inside the Show TipTrim calls after its pass: counted once.
local armed = true
hooksecurefunc(GameTooltip, "Show", function()
  if not armed then return end
  armed = false
  Refill(ShoppingTooltip1)
end)
NOW = 106
timed, calls = 0, 0
Refill(GameTooltip)
NOW = 107
r = provided.TipTrim()
-- GameTooltip: reset, item and pass 1 ms each; its Show 8 ms, with ShoppingTooltip1's reset, item, pass and Show in it
-- (1 ms each): its own 4 ms are its Show's, the rest the comparison's.
EXPECT("both passes counted, each step's own time", r.passes == 6 and r.passMs == 6 and r.showMs == 9, Show(r)
  .. " showMs=" .. tostring(r.showMs))
EXPECT("ms counts the nested work once", r.ms == 27, r.ms)
local d = ns.PerfReport()
EXPECT("each kind's own ms adds up to ms", d.passMs + d.showMs + d.resetMs + d.itemMs + d.hideMs + d.ownerMs == d.ms,
  ("%s+%s+%s+%s+%s+%s ~= %s"):format(d.passMs, d.showMs, d.resetMs, d.itemMs, d.hideMs, d.ownerMs, d.ms))
EXPECT("so does LagLens.Time: the outer pieces only, right after each", timed == 11 and calls == 3, timed .. " in " .. calls)
EXPECT("the worst frame of the last 30 to 60 s is still the 12 ms one", r.worst == "12.0ms 3p GT3 4l f1 n4 s2.0 7s", r.worst)

-- /trim perf: TipTrim's work since login with its worst frame, and /trim perf reset.
NOW = 108
local chat = table.concat(SAY("perf"), "\n")
EXPECT("/trim perf names what it counts", chat:find("TipTrim's work and the redraw it asks for", 1, true) ~= nil, chat)
EXPECT("all of it since login (16 + 11 ms)", chat:find("in the last 8 s: 27.0 ms in all", 1, true) ~= nil, chat)
EXPECT("passes with ms each", chat:find("tooltips tidied 6 times: 1.00 ms each", 1, true) ~= nil, chat)
EXPECT("the worst frame since login", chat:find("worst frame: 12.0 ms, tooltips tidied 3 times in it, 8 s ago", 1, true)
  ~= nil, chat)
EXPECT("the seconds with tidying: only the passes' ms",
  chat:find("2 seconds had tidying in them: 7.5 ms of tidying in each", 1, true) ~= nil, chat)
SAY("perf reset")
NOW = 109
chat = table.concat(SAY("perf"), "\n")
EXPECT("/trim perf reset counts afresh", chat:find("in the last 1 s: 0.0 ms in all", 1, true) ~= nil
  and chat:find("worst frame", 1, true) == nil, chat)
r = provided.TipTrim()
EXPECT("LagLens's counts aren't reset by it", r.passes == 6 and r.ms == 27, Show(r))
EXPECT("/trim help lists /trim perf: counted since you logged in or reloaded (a /reload starts it again too)",
  table.concat(SAY("help"), "\n"):find("/trim perf  - the time TipTrim's work and the redraw it asks for took since "
  .. "you logged in or reloaded", 1, true) ~= nil)

-- A pass that waits for the end of GameTooltip's update runs in that update's flush: one piece, its pass inside.
NOW = 110
TICK(0.016) -- GameTooltip's update ran this frame
NOW = 110.016
Refill(GameTooltip) -- refilled inside the next update: its pass waits
timed, calls = 0, 0
TICK(0.016) -- the end of that update: TipTrim's hook flushes it
r = provided.TipTrim()
EXPECT("a flush is one piece with its pass inside: 4 ms, one call", timed == 4 and calls == 1, timed .. " in " .. calls)
EXPECT("the pass waited, then ran", r.deferred == 1 and r.passes == 7 and r.causes == "sh6 lt1",
  tostring(r.deferred) .. " " .. Show(r) .. " " .. tostring(r.causes))
d = ns.PerfReport()
EXPECT("its own time is tidying: the kinds still add up to ms",
  d.passMs + d.showMs + d.resetMs + d.itemMs + d.hideMs + d.ownerMs == d.ms, d.ms)
RUN_TIMERS() -- the end of the frame: the new item's own check finds nothing to do

-- Another addon adds a line from its own hook, outside TipTrim's work: finding which addon (from the call stack,
-- once per new line text) is a piece of work of its own.
NOW = 110.5
debugstack = function()
  return "[Interface/AddOns/MadeUpPrices/Tooltip.lua]:12: in function <Interface/AddOns/MadeUpPrices/Tooltip.lua:10>\n"
end
local L5 = _G.GameTooltipTextLeft5 or CreateFrame("Frame", "GameTooltipTextLeft5")
L5:SetText("Sells for 3 gold")
if not _G.GameTooltipTextRight5 then CreateFrame("Frame", "GameTooltipTextRight5") end
rawset(GameTooltip, "__lines", 5)
local o0 = provided.TipTrim()
timed, calls = 0, 0
GameTooltip:AddLine("Sells for 3 gold")
r = provided.TipTrim()
EXPECT("an owner look-up outside TipTrim's work: one piece, one call", timed == 1 and calls == 1
  and r.owners == o0.owners + 1, timed .. " in " .. calls)
d = ns.PerfReport()
EXPECT("in ms as its own kind", d.ownerMs == 1 and d.passMs + d.showMs + d.resetMs + d.itemMs + d.hideMs + d.ownerMs
  == d.ms, d.ownerMs)
debugstack = nil
RUN_TIMERS() -- the end of the frame: the pass for that line
r = provided.TipTrim()
EXPECT("the late line's own pass, at the end of its frame", r.passes == 8 and r.causes == "sh6 lt2",
  Show(r) .. " " .. tostring(r.causes))

-- The other flushes are one piece each too: the next frame's timer, and the game placing the comparison tooltips.
-- Passes wait while a comparison tooltip isn't placed yet (ANCHOR_NONE, no points).
local COMPARE = { ShoppingTooltip1, ShoppingTooltip2 }
local function Unplace()
  for _, tip in ipairs(COMPARE) do rawset(tip, "__anchor", "ANCHOR_NONE"); rawset(tip, "__points", 0) end
end
local function Place() for _, tip in ipairs(COMPARE) do rawset(tip, "__points", 2) end end
NOW = 111
for _, tip in ipairs(COMPARE) do Refill(tip) end -- shown where they are: tidied at once
RUN_TIMERS()
Unplace()
local d0 = provided.TipTrim().deferred
ns.Changed() -- a setting changes while the game moves them: their passes wait (GameTooltip's runs at once)
local r0 = provided.TipTrim()
Place() -- placed without the game's AnchorShoppingTooltips (another addon): the next frame's timer tidies them
timed, calls = 0, 0
RUN_TIMERS()
r = provided.TipTrim()
EXPECT("the timer's flush is one piece, both passes in it: 7 ms, one call", timed == 7 and calls == 1,
  timed .. " in " .. calls)
EXPECT("both waited, then ran there", r0.deferred == d0 + 2 and r.passes == r0.passes + 2,
  r0.deferred - d0 .. " " .. Show(r))
NOW = 111.5
Unplace()
for _, tip in ipairs(COMPARE) do Refill(tip) end -- filled again before they're placed: their passes wait
r0 = provided.TipTrim()
Place()
timed, calls = 0, 0
TooltipComparisonManager:AnchorShoppingTooltips()
r = provided.TipTrim()
EXPECT("placing them (TipTrim's hook) is one piece: 7 ms, one call", timed == 7 and calls == 1,
  timed .. " in " .. calls)
EXPECT("both tidied there", r.passes == r0.passes + 2, Show(r))
timed, calls = 0, 0
RUN_TIMERS()
EXPECT("the timer set while they waited has nothing left: nothing sent", calls == 0, timed .. " in " .. calls)
-- Nor do GameTooltip's update and the game placing the comparison when nothing waits: they run every frame.
TICK(0.016)
TooltipComparisonManager:AnchorShoppingTooltips()
EXPECT("with nothing waiting, GameTooltip's update and placing the comparison send nothing", calls == 0,
  timed .. " in " .. calls)
ShoppingTooltip2:Hide()
-- The mouse leaves: putting the lines back as they were (OnHide) is one piece.
r0 = provided.TipTrim()
timed, calls = 0, 0
SCRIPT(GameTooltip, "OnHide")
r = provided.TipTrim()
EXPECT("hiding a tidied tooltip: one piece, one call", timed == 1 and calls == 1 and r.hides == r0.hides + 1,
  timed .. " in " .. calls .. ", hides " .. r.hides - r0.hides)
Refill(GameTooltip) -- shown again for what follows

-- Shift pressed: TipTrim's own MODIFIER_STATE_CHANGED handler tidies both tooltips again. The game's profiler charges
-- TipTrim's own frames to TipTrim already: no LagLens.Time for it, but it counts in TipTrim's own totals.
NOW = 112
timed, calls = 0, 0
local before = provided.TipTrim()
SAY("perf reset")
SHIFT = true
FIRE("MODIFIER_STATE_CHANGED")
r = provided.TipTrim()
EXPECT("Shift held: both tooltips tidied again", r.passes == before.passes + 2, Show(r))
EXPECT("no LagLens.Time for TipTrim's own event handler", calls == 0, timed .. " in " .. calls)
EXPECT("but its 4 ms are in TipTrim's own totals", r.ms == before.ms + 4, r.ms - before.ms)
chat = table.concat(SAY("perf"), "\n")
EXPECT("and in /trim perf's", chat:find("in the last 0 s: 4.0 ms in all", 1, true) ~= nil
  and chat:find("  tooltips tidied twice: 1.00 ms each", 1, true) ~= nil, chat)
EXPECT("one of a kind is said so", chat:find("0 refills undone (none), 0 new items read (none)", 1, true) ~= nil
  and chat:find("  1 second had tidying in it: 4.0 ms of tidying.", 1, true) ~= nil, chat)
Refill(GameTooltip) -- the same frame, after the handler
EXPECT("work after the handler, in the same frame, goes to LagLens.Time again", timed == 4 and calls == 3,
  timed .. " in " .. calls)
chat = table.concat(SAY("perf"), "\n")
EXPECT("/trim perf: one refill, one new item", chat:find("1 refill undone (1.00 ms), 1 new item read (1.00 ms), "
  .. "0 hidden tooltips put back (none); 0 late lines' addons found (0.0 ms).", 1, true) ~= nil, chat)

-- An error inside a piece of work (another addon's hook can raise in one) still ends it, and is reported once: the
-- rest of that frame is timed and sent, and the kinds still add up to ms.
NOW = 120
timed, calls = 0, 0
before = provided.TipTrim()
local caught, reports, raiser, inPlace
local handler = geterrorhandler
local function Catch() -- the error handler, counting what reaches it, and whether the raising code is still running
  caught, reports, inPlace = nil, 0, false
  geterrorhandler = function() return function(err)
    caught, reports = err, reports + 1
    for level = 2, 80 do
      local info = debug.getinfo(level, "f")
      if not info then break end
      if info.func == raiser then inPlace = true end
    end
  end end
end
local function Kinds()
  d = ns.PerfReport()
  return d.passMs + d.showMs + d.resetMs + d.itemMs + d.hideMs + d.ownerMs == d.ms
end
Catch()
OnItem(GameTooltip, { lines = { 5 } }) -- a line that isn't a table: reading the item stops halfway
geterrorhandler = handler
EXPECT("the error is reported, once", reports == 1 and tostring(caught):find("attempt to index") ~= nil,
  reports .. ": " .. tostring(caught))
Refill(GameTooltip)
r = provided.TipTrim()
EXPECT("the rest of that frame is sent: 1 ms for the broken item, 4 for the refill", timed == 5 and calls == 4,
  timed .. " in " .. calls)
EXPECT("and counted", r.ms == before.ms + 5 and r.passes == before.passes + 1 and r.fills == before.fills + 2, Show(r))
EXPECT("the kinds still add up to ms", Kinds(), d.ms)

-- The other pieces end on an error too, each reported once: a refill undone (OnTooltipCleared), a hidden tooltip put
-- back (OnHide), and a flush, here the timer's, whose timer is set again for the next late line. In each, wipe raises
-- once, as something inside it can; more work follows in that frame.
local function RaiseOnce(name) -- the next call of a global function (wipe unless named) raises, once
  name = name or "wipe"
  local real = _G[name]
  raiser = function() _G[name] = real; error("raised inside the piece") end
  _G[name] = raiser
end
NOW = 121
RUN_TIMERS() -- the refill's own check, done
Catch(); RaiseOnce()
SCRIPT(GameTooltip, "OnTooltipCleared")
geterrorhandler = handler
Refill(GameTooltip)
EXPECT("an error in a refill undone: reported once, and the kinds add up", reports == 1 and Kinds(), reports)
EXPECT("the error handler runs where it was raised, so BugSack gets that code's stack and locals", inPlace)
Catch(); RaiseOnce()
SCRIPT(GameTooltip, "OnHide")
geterrorhandler = handler
Refill(GameTooltip)
EXPECT("an error in a hidden tooltip put back: reported once, and the kinds add up", reports == 1 and Kinds(), reports)
RUN_TIMERS()
local L5 = _G.GameTooltipTextLeft5 -- a late line (the owner look-up's), at the end of the tooltip
L5:SetText("Sells for 3 gold"); L5:Show()
rawset(GameTooltip, "__lines", 5)
GameTooltip:AddLine("Sells for 3 gold") -- GameTooltip's update hasn't run lately: the next frame's timer flushes it
timed, calls = 0, 0
Catch(); RaiseOnce("pairs") -- the flush's first step
RUN_TIMERS()
geterrorhandler = handler
EXPECT("an error in the timer's flush: reported once, the flush still sent, and the kinds add up", reports == 1
  and calls == 1 and Kinds(), reports .. " " .. calls)
NOW = 122
before = provided.TipTrim()
GameTooltip:AddLine("Sells for 3 gold") -- the next late line
RUN_TIMERS()
r = provided.TipTrim()
EXPECT("the timer is set again: the next late line is tidied by it", r.passes == before.passes + 1, Show(r))
-- A pass that raises (ns.Tidy runs Pass protected, as Timed runs a piece): reported once, where it was raised; the
-- pass still counts, and the kinds add up.
NOW = 123
before = provided.TipTrim()
SCRIPT(GameTooltip, "OnTooltipCleared")
OnItem(GameTooltip, { lines = { { leftText = TEXTS[1] }, { leftText = TEXTS[2] } } })
Catch(); RaiseOnce()
GameTooltip:Show() -- its pass: the first wipe in it raises
geterrorhandler = handler
r = provided.TipTrim()
EXPECT("an error in a pass: reported once, where it was raised, the pass counted, and the kinds add up", reports == 1
  and inPlace and tostring(caught):find("raised inside the piece", 1, true) ~= nil and r.passes == before.passes + 1
  and Kinds(), reports .. " " .. tostring(inPlace) .. " " .. tostring(caught))

-- /trim perf reset in the middle of a frame: the frame's work before it stays out of the worst frame after it, and that
-- second still counts as one with tidying.
NOW = 125
RUN_TIMERS() -- nothing left waiting from before
Refill(GameTooltip) -- 4 ms with its pass, before the reset
SAY("perf reset")
Refill(GameTooltip) -- the same frame, after it
chat = table.concat(SAY("perf"), "\n")
EXPECT("the worst frame after a reset is only what came after it",
  chat:find("worst frame: 4.0 ms, tooltips tidied once in it", 1, true) ~= nil, chat)
EXPECT("its second had tidying in it", chat:find("1 second had tidying in it: 2.0 ms of tidying.", 1, true) ~= nil,
  chat)
-- A flush that finds the tooltip tidy already: its own time is tidying, with no pass.
NOW = 126
SAY("perf reset")
GameTooltip:AddLine("Standing Orders: 2 open") -- the line count is the same: the flush finds nothing to do
RUN_TIMERS()
chat = table.concat(SAY("perf"), "\n")
EXPECT("tidying with no pass still shows its ms", chat:find("tooltips tidied 0 times: 1.00 ms, and none", 1, true)
  ~= nil and chat:find("it was tidy already once", 1, true) ~= nil, chat)

-- A LagLens.Mark when TipTrim is switched on or off, whichever way: /trim off, on and toggle, the key binding, the
-- settings window's checkbox. And the seconds it was off.
NOW = 130
local n0 = #marks
local ons = {} -- LagLens's on after each switch
local function On() ons[#ons + 1] = tostring(provided.TipTrim().on) end
SAY("off"); On()
NOW = 135
SAY("on"); On()
SAY("toggle"); On()
NOW = 136
TipTrim_Toggle(); On() -- the key binding
ns.DB().enabled = false; ns.Changed(); On() -- what the settings window's checkbox does
ns.DB().enabled = true; ns.Changed(); On()
SAY("on"); On() -- already on: no mark
local said = table.concat(marks, ", ", n0 + 1)
EXPECT("a mark each time it changes", said == "TipTrim: trim off, TipTrim: trim on, TipTrim: trim off, TipTrim: trim on, "
  .. "TipTrim: trim off, TipTrim: trim on", said)
EXPECT("and LagLens's on follows each switch", table.concat(ons, " ") == "false true false true false true true",
  table.concat(ons, " "))
r = provided.TipTrim()
EXPECT("the seconds it was off", r.offSecs == 6 and r.on == true, r.offSecs)

-- The demo tour switches its own copy of the settings: no marks, and LagLens still gets your own switch.
n0 = #marks
SAY("demo")
SAY("demo before") -- its tooltip with nothing trimmed
SAY("off")
r = provided.TipTrim()
EXPECT("during the tour LagLens gets your own switch", r.on == true)
SAY("demo stop")
EXPECT("no marks for the tour", #marks == n0, table.concat(marks, ", ", n0 + 1))

-- LagLens 0.2.0 has no LagLens.Time: looked up again at login, TipTrim sends its counts and marks only.
local last = provided.TipTrim()
local provided2, marks2 = {}, {}
LagLens = { Provide = function(addon, fn) provided2[addon] = fn end,
  Mark = function(_, text) marks2[#marks2 + 1] = text end }
FIRE("PLAYER_LOGIN")
NOW = 140
timed, calls = 0, 0
Refill(GameTooltip)
SAY("off")
SAY("on")
r = provided2.TipTrim and provided2.TipTrim()
EXPECT("a LagLens without Time: nothing timed", calls == 0, calls)
EXPECT("its counts arrive, counted from login", r and r.passes > last.passes and r.ms > last.ms, r and Show(r))
EXPECT("and its marks", table.concat(marks2, ", ") == "trim off, trim on", table.concat(marks2, ", "))

-- No LagLens at all (most players): nothing to call, and TipTrim's own counting goes on.
LagLens = nil
FIRE("PLAYER_LOGIN")
NOW = 150
Refill(GameTooltip)
SAY("off")
SAY("on")
local r2 = provided2.TipTrim()
EXPECT("no LagLens: nothing timed or marked", calls == 0 and #marks2 == 2, calls .. " " .. #marks2)
EXPECT("TipTrim's own counters still run", r2.passes > r.passes and r2.ms > r.ms, Show(r2))

-- The worst frame LagLens reads is the worst of the last 30 to 60 seconds: the 12 ms frame has gone, and the nested one
-- (another addon rebuilds the comparison inside GameTooltip's Show) has one pass per tooltip. Reading it twice, a
-- snapshot then /laglens api, changes nothing; in the next 30-second window it is the window before's worst frame; a
-- minute later it has gone too.
NOW = 200
armed = true
Refill(GameTooltip)
NOW = 201
r = provided2.TipTrim()
EXPECT("the nested frame: 11 ms in 2 passes, one per tooltip", r.worst == "11.0ms 2p GT1 ST1 4l f0 n0 s1.0 1s", r.worst)
NOW = 202
r = provided2.TipTrim()
EXPECT("read again: the same frame, a second older", r.worst == "11.0ms 2p GT1 ST1 4l f0 n0 s1.0 2s", r.worst)
NOW = 215 -- the next 30-second window
r = provided2.TipTrim()
EXPECT("in the next 30-second window it is still the worst frame", r.worst == "11.0ms 2p GT1 ST1 4l f0 n0 s1.0 15s", r.worst)
NOW = 261
r = provided2.TipTrim()
EXPECT("over a minute later it has gone", r.worst == nil, r.worst)

-- Which addon added a line (/trim dump names it): Caller reads the 20 frames above the code that called it. A made-up
-- addon that adds its line through 17 frames of a library kept in another addon's folder is still found there; that
-- folder is only the library's host. Each frame between the hook and Caller would push the addon out of reach.
debugstack = function(start, count) -- as WoW's: level 1 is the function that called it
  local lines = {}
  for level = start, start + count - 1 do
    local info = debug.getinfo(level + 1, "Sl")
    if not info then break end
    lines[#lines + 1] = ("%s:%d: in function"):format(info.short_src, info.currentline)
  end
  return table.concat(lines, "\n")
end
local Lib = load("local function Lib(tip, text, n) if n > 0 then Lib(tip, text, n - 1) else tip:AddLine(text) end end"
  .. " return Lib", "@Interface/AddOns/MadeUpHost/Libs/LibTip.lua")()
local AddIt = load("local Lib = ... return function(tip, text) Lib(tip, text, 16) end",
  "@Interface/AddOns/MadeUpDeep/Deep.lua")(Lib)
NOW = 300
Refill(GameTooltip)
RUN_TIMERS()
L5:SetText("Market value: 1g 20s"); L5:Show()
rawset(GameTooltip, "__lines", 5)
AddIt(GameTooltip, "Market value: 1g 20s")
RUN_TIMERS() -- the late line's pass
local dump = table.concat(SAY("dump"), "\n")
EXPECT("the addon that added a line through a deep library is found, not the library's host",
  dump:find("MadeUpDeep", 1, true) ~= nil and dump:find("MadeUpHost", 1, true) == nil, dump)
debugstack = nil
