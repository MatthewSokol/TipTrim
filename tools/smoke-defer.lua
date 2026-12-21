-- One pass per tooltip per frame: a pass waits for the end of GameTooltip's per-frame update (TipTrim's hook there),
-- and a comparison tooltip waits until AnchorShoppingTooltips places it. Anything else is tidied at once.
local postCalls = {}
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) postCalls[#postCalls + 1] = fn end }
Enum = { TooltipDataType = { Item = 0 } }
TooltipComparisonManager = { AnchorShoppingTooltips = function() end }
local ns = LOGIN()
local OnItem = postCalls[1]
EXPECT("the item post call is registered", OnItem ~= nil)

-- The game's two lines, then two lines addons added: MobInfo2's kills (Mob info, Alt) and one for Other (Alt). Then
-- the tooltip is shown; between: what else happens after the item post call, before that Show.
local TEXTS = { "Test Sword", "Binds when picked up", "Killed 3 times", "Standing Orders: 2 open" }
local function Fill(tip, between)
  local name = tip:GetName()
  for i, text in ipairs(TEXTS) do
    local L = _G[name .. "TextLeft" .. i] or CreateFrame("Frame", name .. "TextLeft" .. i)
    local R = _G[name .. "TextRight" .. i] or CreateFrame("Frame", name .. "TextRight" .. i)
    L:SetText(text); L:Show()
    R:SetText(nil); R:Hide()
  end
  rawset(tip, "__lines", #TEXTS)
  rawset(tip, "__shown", true)
  FILL(tip, function()
    OnItem(tip, { lines = { { leftText = TEXTS[1] }, { leftText = TEXTS[2] } } })
    if between then between() end
    tip:Show()
  end)
end
local function Hidden(tip, i)
  local L = _G[tip:GetName() .. "TextLeft" .. i]
  return L:GetText() == "" and not L:IsShown()
end
local function Tidied(tip) return Hidden(tip, 3) and Hidden(tip, 4) and not Hidden(tip, 1) and not Hidden(tip, 2) end
local function Passes(tip)
  local n = 0
  for _, line in ipairs(TipTrimDB.passLog or {}) do
    if line:find(" " .. tip:GetName() .. " ", 1, true) and not line:find(" skip ", 1, true) then n = n + 1 end
  end
  return n
end

-- First frame: GameTooltip's update hasn't run yet (just shown, nothing to wait for), so the Show tidies at once.
Fill(GameTooltip)
EXPECT("a tooltip shown before the update ever ran is tidied at once", Tidied(GameTooltip))

-- Its update ran this frame; next frame the game refills it twice inside that update.
TICK(0.016)
NOW = 100.016
local before = Passes(GameTooltip)
for _ = 1, 2 do Fill(GameTooltip) end
EXPECT("refills inside GameTooltip's update wait", not Hidden(GameTooltip, 3) and Passes(GameTooltip) == before)
TICK(0.016) -- the end of that update: TipTrim's hook
EXPECT("the end of the update tidies it", Tidied(GameTooltip))
EXPECT("once for the two refills", Passes(GameTooltip) == before + 1, Passes(GameTooltip) - before)

-- After the update in that frame (an event, another addon's update): tidied at once.
Fill(GameTooltip)
EXPECT("a refill after the update in the same frame is tidied at once", Tidied(GameTooltip))

-- A comparison tooltip filled before the game places it (ANCHOR_NONE, no points) waits for AnchorShoppingTooltips.
rawset(ShoppingTooltip1, "__anchor", "ANCHOR_NONE")
rawset(ShoppingTooltip1, "__points", 0)
Fill(ShoppingTooltip1)
EXPECT("an unplaced comparison tooltip waits", not Hidden(ShoppingTooltip1, 3))
rawset(ShoppingTooltip1, "__points", 2)
TooltipComparisonManager:AnchorShoppingTooltips()
EXPECT("placing it tidies it", Tidied(ShoppingTooltip1))

-- A tooltip anchored some other way (no points, but not ANCHOR_NONE) is tidied at once.
rawset(ShoppingTooltip2, "__anchor", "ANCHOR_CURSOR")
Fill(ShoppingTooltip2)
EXPECT("a tooltip with another anchor type is tidied at once", Tidied(ShoppingTooltip2))

-- GameTooltip's update hook gone quiet (another addon replaced its script): nothing waits on it.
NOW = 101
Fill(GameTooltip)
EXPECT("with no recent update, a refill is tidied at once", Tidied(GameTooltip))

-- A pass deferred while the update is pending sets no timer; one deferred because the tooltip is unplaced sets one,
-- and that timer's own flush never sets another (zero-delay timers set from a timer run in the same frame: the
-- stress test showed that chain running about 49,000 times a second).
local scheduled = 0
local realAfter = C_Timer.After
C_Timer.After = function(d, fn) scheduled = scheduled + 1; realAfter(d, fn) end
RUN_TIMERS()
scheduled = 0
NOW = 102
TICK(0.016) -- GameTooltip's update ran this frame
NOW = 102.016 -- next frame: its update is pending
Fill(GameTooltip, function() scheduled = 0 end) -- after the item post call, which sets its own next-frame check
EXPECT("a pass deferred while the update is pending sets no timer", scheduled == 0, scheduled)
TICK(0.016) -- the update ran this frame: no longer pending
rawset(ShoppingTooltip1, "__points", 0)
Fill(ShoppingTooltip1, function() scheduled = 0 end)
EXPECT("an unplaced comparison sets one timer", scheduled == 1, scheduled)
scheduled = 0
RUN_TIMERS()
EXPECT("its flush sets no further timer", scheduled == 0, scheduled)
C_Timer.After = realAfter

-- /trim dump builds its lines from the last pass when asked.
local dump = SAY("dump")
local joined = table.concat(dump, "\n")
EXPECT("/trim dump lists the last tooltip's lines", #dump >= 5, #dump)
EXPECT("it says how a hidden line was sorted", joined:find("Killed 3 times", 1, true) ~= nil and joined:find("hidden [", 1, true) ~= nil, joined)
FIRE("PLAYER_LOGOUT")
EXPECT("logging out saves the dump to disk", TipTrimDB.lastDump ~= nil and #TipTrimDB.lastDump.lines >= 4)

-- A burst: an addon reads 20 vendor items through GameTooltip in one frame, hiding it again after each. The first 3
-- refills are tidied at once; the other Shows wait for the frame's end, and a tooltip hidden by then isn't tidied.
RUN_TIMERS()
NOW = 110 -- no recent update: without the cap, every refill would be tidied at once
local d0 = ns.PerfReport()
for _ = 1, 20 do Fill(GameTooltip) end
local d1 = ns.PerfReport()
EXPECT("a burst of 20 refills in one frame: 3 passes", d1.passes - d0.passes == 3, d1.passes - d0.passes)
EXPECT("the other 17 Shows wait for the frame's end", d1.capped - d0.capped == 17, d1.capped - d0.capped)
GameTooltip:Hide()
RUN_TIMERS() -- the next frame's flush
local d2 = ns.PerfReport()
EXPECT("hidden by then: no more passes", d2.passes == d1.passes, d2.passes - d1.passes)

-- The same burst on a tooltip still shown at the frame's end: the last refill is tidied there, once.
NOW = 111
for _ = 1, 20 do Fill(GameTooltip) end
local d3 = ns.PerfReport()
EXPECT("not tidied after the 3rd refill", not Hidden(GameTooltip, 3) and d3.passes - d2.passes == 3,
  d3.passes - d2.passes)
RUN_TIMERS()
local d4 = ns.PerfReport()
EXPECT("the frame's end tidies the last refill once", Tidied(GameTooltip) and d4.passes - d3.passes == 1,
  d4.passes - d3.passes)

-- The next frame starts afresh: its refill is tidied at once.
NOW = 112
Fill(GameTooltip)
EXPECT("the next frame's refill is tidied at once", Tidied(GameTooltip) and ns.PerfReport().passes == d4.passes + 1)
local perfText = table.concat(SAY("perf"), "\n")
EXPECT("/trim perf counts the Shows that waited", perfText:find("34 Shows waited for the frame's end", 1, true) ~= nil,
  perfText)

-- A comparison burst: ShoppingTooltip1 refilled 6 times in one frame, the game placing it after each. From its 4th
-- refill its Shows wait (the cap); each placing tidies it, as the frame's end would (that flush is final): the frame
-- is never drawn with an untidied comparison, even with no GameTooltip update or timer after it.
RUN_TIMERS()
rawset(ShoppingTooltip1, "__points", 2)
NOW = 113
local c0 = ns.PerfReport()
for _ = 1, 6 do
  Fill(ShoppingTooltip1)
  TooltipComparisonManager:AnchorShoppingTooltips()
end
local c1 = ns.PerfReport()
-- Read before any TICK or RUN_TIMERS: what the frame shows if nothing else runs in it.
EXPECT("a comparison refilled 6 times and placed after each is tidy before any update or timer",
  Tidied(ShoppingTooltip1), c1.passes - c0.passes)
EXPECT("6 passes, as before 1.0.0: 3 at its Shows, 3 when placed", c1.passes - c0.passes == 6, c1.passes - c0.passes)
EXPECT("its 4th to 6th Shows waited for their placing", c1.capped - c0.capped == 3, c1.capped - c0.capped)
TICK(0.016) -- the end of GameTooltip's update
RUN_TIMERS() -- the next frame's timers
local c2 = ns.PerfReport()
EXPECT("nothing left for the frame's end or the next frame", c2.passes == c1.passes and Tidied(ShoppingTooltip1),
  c2.passes - c1.passes)
