-- TipTrim's own work is counted from login in every build. The dev perf log reads each second's differences (it no
-- longer zeroes the counters), keeps a second with passes though no item tooltip shows at its end (quick hovers
-- across a bag), and has the second's worst frame. Work inside a pass's Show is counted once.
local postCalls = {}
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) postCalls[#postCalls + 1] = fn end }
Enum = { TooltipDataType = { Item = 0 } }
local ticks = 0 -- a clock that moves 1 ms per read
debugprofilestop = function() ticks = ticks + 1; return ticks end
for _, tip in ipairs({ GameTooltip, ShoppingTooltip1 }) do -- the game's tooltips have it
  rawset(tip, "HasScript", function(_, script) return script == "OnTooltipCleared" end)
end
LOGIN() -- the stub's version is a dev build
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
