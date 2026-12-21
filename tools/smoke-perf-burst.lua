-- TipTrim's own work is counted from login in every build. The dev perf log reads each second's differences (it no
-- longer zeroes the counters), keeps a second with passes though no item tooltip shows at its end (quick hovers
-- across a bag), and has the second's worst frame. Work inside a pass's Show is counted once. The pass log says why
-- a pass ran at once, and the burst log keeps who called a frame's 3rd to 6th pass.
local postCalls = {}
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) postCalls[#postCalls + 1] = fn end }
Enum = { TooltipDataType = { Item = 0 } }
local stack, stacks = "in some addon's Show hook", 0 -- the call stack debugstack gives, and how often it ran
debugstack = function() stacks = stacks + 1; return stack end
local ticks = 0 -- a clock that moves 1 ms per read
debugprofilestop = function() ticks = ticks + 1; return ticks end
for _, tip in ipairs({ GameTooltip, ShoppingTooltip1 }) do -- the game's tooltips have it
  rawset(tip, "HasScript", function(_, script) return script == "OnTooltipCleared" end)
end
local ns = LOGIN() -- the stub's version is a dev build
local OnItem = postCalls[1]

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
local function Field(line, pattern) return tonumber((line or ""):match(pattern)) end

NOW = 100
for _ = 1, 3 do Refill(GameTooltip) end -- three refills in one frame, a pass each
NOW = 100.5
Refill(GameTooltip)
rawset(GameTooltip, "__shown", false) -- a quick hover: hidden again before the second ends
NOW = 101
TICK(1.1)
local log = TipTrimDB.perfLog or {}
EXPECT("a second with passes is logged though no item tooltip shows at its end", #log == 1, #log)
EXPECT("its line counts that second's passes", (log[1] or ""):find("pass=4/", 1, true) ~= nil, log[1])
EXPECT("it has that second's worst frame: the one with three passes", (log[1] or ""):find("worst=[%d.]+/3") ~= nil, log[1])
NOW = 102
TICK(1.1)
EXPECT("a quiet second with no item tooltip still has no line", #(TipTrimDB.perfLog or {}) == 1, #(TipTrimDB.perfLog or {}))

-- The next second counts only its own passes: the log takes differences, the counters run on.
NOW = 103
Refill(GameTooltip)
NOW = 104
TICK(1.1)
log = TipTrimDB.perfLog or {}
EXPECT("the next line counts only its own second", (log[1] or ""):find("pass=1/", 1, true) ~= nil, log[1])

-- Another addon's Show hook rebuilds the comparison inside the Show TipTrim calls after its pass: the comparison's
-- reset, pass and Show run inside that Show, and ms counts them once: each in its own kind, not in that Show's.
local armed = true
hooksecurefunc(GameTooltip, "Show", function()
  if not armed then return end
  armed = false
  Refill(ShoppingTooltip1)
end)
NOW = 105
Refill(GameTooltip)
armed = false
NOW = 106
TICK(1.1)
local line = (TipTrimDB.perfLog or {})[1]
local ms, pass, show, reset, items = Field(line, " ms=([%d.]+)"), Field(line, "pass=%d+/([%d.]+)"),
  Field(line, "pass=%d+/[%d.]+%+([%d.]+)ms"), Field(line, "resets=%d+/([%d.]+)ms"), Field(line, "items=%d+/([%d.]+)ms")
EXPECT("both passes and both resets are counted", (line or ""):find("pass=2/", 1, true) ~= nil
  and (line or ""):find("resets=2/", 1, true) ~= nil, line)
EXPECT("ms counts the nested work once: the kinds' own ms add up to it", ms and pass and show and reset and items
  and math.abs(ms - (pass + show + reset + items)) < 0.25, line)

-- Each pass says why it ran at once; a frame's 3rd to 6th pass keep their call stack (burstLog).
local passLog = TipTrimDB.passLog or {}
EXPECT("the pass log says why a pass didn't wait (GameTooltip's update hasn't run lately)",
  (passLog[1] or ""):find("ms stale lines=", 1, true) ~= nil, passLog[1])
local bursts = TipTrimDB.burstLog or {}
EXPECT("only the three-pass frame's third pass is in the burst log", #bursts == 1 and bursts[1].pass == 3
  and bursts[1].time == 100 and bursts[1].tip == "GameTooltip" and bursts[1].cause == "show", #bursts)
EXPECT("with its call stack", bursts[1] and bursts[1].stack == "in some addon's Show hook", bursts[1] and bursts[1].stack)

-- Eight passes in a frame, each called from somewhere else: only the 3rd to the 6th are noted. (/trim exp nocap:
-- a pass for each refill, past the 3 a frame that are tidied at once.)
SAY("exp nocap")
NOW = 107
stacks = 0
for i = 1, 8 do stack = "caller " .. i; Refill(GameTooltip) end
bursts = TipTrimDB.burstLog
EXPECT("a frame's 3rd to 6th pass are noted, no more", #bursts == 5 and bursts[1].pass == 6 and bursts[4].pass == 3
  and bursts[1].stack == "caller 6" and bursts[1].why == "stale", #bursts)
EXPECT("so debugstack ran 4 times in that frame", stacks == 4, stacks)
-- One caller showing the tooltip six times in a frame: its stack is noted once.
NOW = 108
stack = "the same addon's hook"
for _ = 1, 6 do Refill(GameTooltip) end
bursts = TipTrimDB.burstLog
EXPECT("a stack already noted in the frame isn't noted again", #bursts == 6 and bursts[1].pass == 3
  and bursts[2].time == 107, #bursts)
-- Six bursty frames: the last 20 entries, from the last five of them.
for f = 1, 6 do
  NOW = 110 + f
  for i = 1, 6 do stack = ("frame %d, caller %d"):format(f, i); Refill(GameTooltip) end
end
bursts = TipTrimDB.burstLog
EXPECT("the burst log keeps 20 entries, spanning several frames", #bursts == 20 and bursts[1].time == 116
  and bursts[20].time == 112, #bursts)

SAY("exp nocap")
-- Reading the call stack is slow (1000 ms here) and stays out of TipTrim's time, also when the frame's 3rd pass is a
-- comparison tidied inside GameTooltip's pass's Show: its note is taken inside that pass's time.
debugstack = function() stacks = stacks + 1; ticks = ticks + 1000; return stack end
local inShow = false
hooksecurefunc(GameTooltip, "Show", function()
  if not inShow then return end
  inShow = false
  Refill(ShoppingTooltip1)
end)
NOW = 120
local ms0 = ns.PerfReport().ms
Refill(GameTooltip)
Refill(GameTooltip)
stacks, inShow = 0, true
Refill(GameTooltip)
local spent = ns.PerfReport().ms - ms0
EXPECT("both passes after the 2nd read the call stack; the comparison's is noted", stacks == 2
  and TipTrimDB.burstLog[1].tip == "ShoppingTooltip1" and TipTrimDB.burstLog[1].pass == 3, stacks)
EXPECT("and that time isn't TipTrim's", spent < 1000, spent)
