-- One pass per item fill: inside the game's fill (ProcessInfo) each addon's post call shows the tooltip, then the
-- game does; those Shows wait and the fill's end tidies once. A fill that never reports its end (the game's fill
-- code, or a Show or ProcessInfo hook, raised after TipTrim's post call) is tidied by the end of GameTooltip's update
-- in the same frame, or by the tooltip's next-frame check; after 3 in a row, that tooltip's Shows are tidied at once.
-- A refill that ends inside TipTrim's own pass is tidied by a later pass. /trim off holds nothing.
local postCalls = {}
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) postCalls[#postCalls + 1] = fn end }
Enum = { TooltipDataType = { Item = 0, Unit = 2 } }
TooltipComparisonManager = { AnchorShoppingTooltips = function() end }
local provided = {}
LagLens = { Provide = function(addon, fn) provided[addon] = fn end } -- LagLens 0.2.0: no LagLens.Time
local GAME = { "Test Sword", "Binds when picked up" }
local ADDONS = { "Killed 3 times", "Standing Orders: 2 open" } -- Mob info and Other: hidden with no key held
local inside, boom -- passes counted inside the fill after its first Show; a fill that raises after TipTrim's post call
local refillAfter, refillNow -- a tooltip another addon refills from the Show after its fill (TipTrim's pass)
local function Line(tip, n, text)
  local name = tip:GetName()
  local L = _G[name .. "TextLeft" .. n] or CreateFrame("Frame", name .. "TextLeft" .. n)
  local R = _G[name .. "TextRight" .. n] or CreateFrame("Frame", name .. "TextRight" .. n)
  L:SetText(text); L:Show()
  R:SetText(nil); R:Hide()
  rawset(tip, "__lines", n)
end
local function Passes(tip, cause)
  local n = 0
  for _, line in ipairs(TipTrimDB.passLog or {}) do
    if line:find(" " .. tip:GetName() .. " " .. (cause or ""), 1, true) and not line:find(" skip ", 1, true)
      and not line:find(" unclosed ", 1, true) then n = n + 1 end
  end
  return n
end
-- The game's fill: cleared, its own lines, the post calls (TipTrim's; then each addon adds a line and shows the
-- tooltip), then the game shows it.
local function ProcessInfo(tip, info)
  SCRIPT(tip, "OnTooltipCleared")
  for i, text in ipairs(GAME) do Line(tip, i, text) end
  rawset(tip, "__shown", true)
  postCalls[info.unit and 2 or 1](tip, { lines = { { leftText = GAME[1] }, { leftText = GAME[2] } } })
  for i, text in ipairs(ADDONS) do
    Line(tip, #GAME + i, text)
    tip:AddLine(text)
    tip:Show()
    if i == 1 then inside = Passes(tip) end
  end
  if boom then error("the game's fill code, or a Show or ProcessInfo hook, raised after TipTrim's post call") end
  tip:Show()
  if refillAfter == tip then refillAfter, refillNow = nil, tip end -- the next Show is TipTrim's pass, as it returns
end
for _, tip in ipairs({ GameTooltip, ShoppingTooltip1, ShoppingTooltip2, ItemRefTooltip }) do
  rawset(tip, "HasScript", function(_, script) return script == "OnTooltipCleared" end)
  rawset(tip, "ProcessInfo", ProcessInfo)
end
rawset(ShoppingTooltip2, "RefreshData", function(tip) ProcessInfo(tip, {}) end) -- the game's other fill
LOGIN()
hooksecurefunc(GameTooltip, "Show", function(t) if refillNow == t then refillNow = nil; t:ProcessInfo({}) end end)
local function Hidden(tip, i)
  local L = _G[tip:GetName() .. "TextLeft" .. i]
  return L:GetText() == "" and not L:IsShown()
end
local function Tidied(tip) return Hidden(tip, 3) and Hidden(tip, 4) and not Hidden(tip, 1) and not Hidden(tip, 2) end

-- The frame GameTooltip is shown in (its update can't be waited for): today each addon's Show is a pass.
NOW = 100
SCRIPT(GameTooltip, "OnShow")
local before = Passes(GameTooltip)
GameTooltip:ProcessInfo({})
EXPECT("no pass inside the fill", inside == before, inside - before)
EXPECT("one pass when it returns", Passes(GameTooltip) == before + 1 and Passes(GameTooltip, "fill") == 1,
  Passes(GameTooltip) - before)
EXPECT("the fill is tidied", Tidied(GameTooltip))
local r = provided.TipTrim()
EXPECT("LagLens without LagLens.Time still gets the counts: three Shows held", r.held == 3 and r.unclosed == 0,
  tostring(r.held) .. " " .. tostring(r.unclosed))

-- /trim exp nofill (dev builds): a pass per Show again, to measure the difference in game.
local said = SAY("exp nofill")
EXPECT("/trim exp nofill switches it on", (said[1] or ""):find("experiments on: nofill", 1, true) ~= nil, said[1])
before = Passes(GameTooltip)
GameTooltip:ProcessInfo({})
EXPECT("/trim exp nofill: a pass for each addon's Show (the game's own Show changes nothing)",
  Passes(GameTooltip) == before + 2, Passes(GameTooltip) - before)
SAY("exp nofill")

-- A mob tooltip's fill isn't held.
before = Passes(GameTooltip)
GameTooltip:ProcessInfo({ unit = true })
EXPECT("a mob tooltip's Shows are tidied at once", inside == before + 1, inside - before)

-- A comparison tooltip: its fill's end waits for AnchorShoppingTooltips to place it, then one pass.
rawset(ShoppingTooltip1, "__anchor", "ANCHOR_NONE")
rawset(ShoppingTooltip1, "__points", 0)
ShoppingTooltip1:ProcessInfo({})
EXPECT("an unplaced comparison waits after its fill", Passes(ShoppingTooltip1) == 0 and not Hidden(ShoppingTooltip1, 3))
rawset(ShoppingTooltip1, "__points", 2)
TooltipComparisonManager:AnchorShoppingTooltips()
EXPECT("placing it tidies it, once, as its fill's pass", Passes(ShoppingTooltip1) == 1
  and Passes(ShoppingTooltip1, "fill") == 1 and Tidied(ShoppingTooltip1), Passes(ShoppingTooltip1))

-- Another addon's Show hook refills the tooltip as TipTrim's pass shows it after a fill: that refill ends inside
-- TipTrim's pass, so a later pass tidies it, that frame.
NOW = 100.5
refillAfter = GameTooltip
GameTooltip:ProcessInfo({})
EXPECT("refilled inside TipTrim's pass: not tidied by it", not Hidden(GameTooltip, 3) and refillNow == nil)
RUN_TIMERS() -- the end of the frame
EXPECT("a later pass tidies the refill", Tidied(GameTooltip) and Passes(GameTooltip, "later") == 1,
  Passes(GameTooltip, "later"))

-- A fill that raises after TipTrim's post call never reports its end: its Shows are tidied at the end of GameTooltip's
-- update, that frame.
NOW = 101
boom = true
before = Passes(GameTooltip)
local ok = pcall(GameTooltip.ProcessInfo, GameTooltip, {})
boom = false
EXPECT("the failed fill's Shows waited", not ok and Passes(GameTooltip) == before and not Hidden(GameTooltip, 3))
TICK(0.016)
EXPECT("the end of GameTooltip's update tidies it, in the same frame", Tidied(GameTooltip) and Passes(GameTooltip) == before + 1)
r = provided.TipTrim()
EXPECT("counted as unclosed", r.unclosed == 1, r.unclosed)
NOW = 102
before = Passes(GameTooltip)
GameTooltip:ProcessInfo({})
EXPECT("one fill that never ended is not enough: the next one is held again", inside == before
  and Passes(GameTooltip) == before + 1, inside - before)

-- A chat link's fill that raises while GameTooltip is hidden (its update, and TipTrim's hook there, don't run): the
-- link's next-frame check finds the fill never ended, even when it runs at the end of that same frame.
NOW = 103
rawset(GameTooltip, "__shown", false)
local unclosed = provided.TipTrim().unclosed
boom = true
ok = pcall(ItemRefTooltip.ProcessInfo, ItemRefTooltip, {})
boom = false
EXPECT("the link's failed fill waits", not ok and not Hidden(ItemRefTooltip, 3))
RUN_TIMERS() -- the end of the same frame
r = provided.TipTrim()
EXPECT("its next-frame check tidies it, counted as unclosed", Tidied(ItemRefTooltip) and r.unclosed == unclosed + 1,
  r.unclosed - unclosed)

-- RefreshData (the game refreshing a tooltip's data in place) is a fill too: its Shows wait, one pass at its end.
NOW = 104
local held = provided.TipTrim().held
ShoppingTooltip2:RefreshData()
EXPECT("RefreshData: its three Shows held, one pass at its end", provided.TipTrim().held == held + 3
  and Passes(ShoppingTooltip2) == 1 and Passes(ShoppingTooltip2, "fill") == 1 and Tidied(ShoppingTooltip2),
  Passes(ShoppingTooltip2))

-- A fill that raises, then nothing until the next frame (no timer, no GameTooltip update): the tooltip's next Show
-- finds the fill never ended, and tidies at once.
NOW = 105
unclosed = provided.TipTrim().unclosed
boom = true
ok = pcall(ShoppingTooltip1.ProcessInfo, ShoppingTooltip1, {})
boom = false
NOW = 105.016
ShoppingTooltip1:Show()
EXPECT("the next frame's Show closes the failed fill and tidies", not ok and Tidied(ShoppingTooltip1)
  and provided.TipTrim().unclosed == unclosed + 1)
-- The same, and the next frame fills that tooltip again: that fill closes the last one, and is held itself.
NOW = 106
unclosed = provided.TipTrim().unclosed
boom = true
ok = pcall(ShoppingTooltip2.ProcessInfo, ShoppingTooltip2, {})
boom = false
NOW = 106.016
before = Passes(ShoppingTooltip2)
ShoppingTooltip2:ProcessInfo({})
EXPECT("the next frame's fill closes the failed one, and is held itself", not ok
  and provided.TipTrim().unclosed == unclosed + 1 and inside == before and Passes(ShoppingTooltip2) == before + 1,
  inside - before)

-- 3 fills in a row on one tooltip that never report their end (one that ends starts the count again): from then on
-- its Shows are tidied at once, and /trim perf says so.
local function Fail(tip) -- a fill that raises after TipTrim's post call, then the end of GameTooltip's update
  boom = true
  pcall(tip.ProcessInfo, tip, {})
  boom = false
  TICK(0.016)
end
local function Held(tip) -- a fill that ends: were its Shows held?
  before = Passes(tip)
  tip:ProcessInfo({})
  return inside == before and Passes(tip) == before + 1
end
NOW = 107
Fail(GameTooltip); Fail(GameTooltip)
EXPECT("2 in a row: still held", Held(GameTooltip))
Fail(GameTooltip); Fail(GameTooltip)
EXPECT("2 more after one that ended: still held", Held(GameTooltip))
Fail(GameTooltip); Fail(GameTooltip); Fail(GameTooltip)
EXPECT("3 in a row: that tooltip's Shows are tidied at once", not Held(GameTooltip) and inside == before + 1)
local chat = table.concat(SAY("perf"), "\n")
EXPECT("/trim perf: Shows held, fills that never ended, and the tooltip that stopped waiting",
  chat:find("Shows inside item fills waited for the fill's end; 11 fills never reported their end.", 1, true) ~= nil
  and chat:find("tidied on every Show again (3 fills in a row never ended): GameTooltip.", 1, true) ~= nil, chat)
-- It heals: 3 of its item fills in a row that report their end (one that doesn't starts the count again) hold it
-- again. One broken item trips it in 0.4 s (its fill, then the game's refreshes, 5 a second, all raise); the next
-- items are held once 3 fills have ended. The fill just above ended: one.
Fail(GameTooltip)
EXPECT("after one that never ended, 2 that end: still tidied at once", not Held(GameTooltip) and not Held(GameTooltip))
EXPECT("the 3rd that ends: still tidied at once itself", not Held(GameTooltip))
-- Healing starts both counts afresh: the next fill is held, and one that never ends doesn't stop it again.
local h0 = provided.TipTrim().held
Fail(GameTooltip) -- the next fill: held, and it never ends
EXPECT("held again from the next fill; one that never ends after healing doesn't stop it",
  provided.TipTrim().held > h0 and Held(GameTooltip))
chat = table.concat(SAY("perf"), "\n")
EXPECT("/trim perf no longer names it", chat:find("tidied on every Show again", 1, true) == nil, chat)
-- 3 more in a row stop it again, and it takes 3 that end to heal it again.
Fail(GameTooltip); Fail(GameTooltip); Fail(GameTooltip)
EXPECT("stopped again; 2 that end aren't enough to heal it again", not Held(GameTooltip) and not Held(GameTooltip))
EXPECT("the 3rd heals it again", not Held(GameTooltip) and Held(GameTooltip))

-- /trim off: a fill holds nothing, and its lines stay as the game and addons put them.
NOW = 108
SAY("off")
held = provided.TipTrim().held
ShoppingTooltip2:RefreshData()
EXPECT("/trim off: nothing held, nothing hidden", provided.TipTrim().held == held and not Hidden(ShoppingTooltip2, 3),
  provided.TipTrim().held - held)
SAY("on")
