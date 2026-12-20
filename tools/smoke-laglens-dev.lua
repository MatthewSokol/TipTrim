-- Test builds: LagLens.Mark also marks the experiments (/trim exp), and the pass log they write stays out of the time
-- TipTrim sends LagLens.Time, whether it's written inside another pass's Show or not.
local postCalls = {}
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) postCalls[#postCalls + 1] = fn end }
Enum = { TooltipDataType = { Item = 0 } }
local ticks = 0 -- a clock that moves 1 ms per read
debugprofilestop = function() ticks = ticks + 1; return ticks end
local timed, calls, marks = 0, 0, {}
LagLens = { Time = function(_, ms) timed, calls = timed + ms, calls + 1 end,
  Mark = function(_, text) marks[#marks + 1] = text end }
for _, tip in ipairs({ GameTooltip, ShoppingTooltip1 }) do -- the game's tooltips have it
  rawset(tip, "HasScript", function(_, script) return script == "OnTooltipCleared" end)
end
TipTrimDB = { exp = 1 } -- a broken settings file: dropped at load, or every pass and /trim exp would fail
LOGIN() -- the stub's version is a dev build
EXPECT("a saved exp that isn't a table is dropped at load", TipTrimDB.exp == nil, tostring(TipTrimDB.exp))
local OnItem = postCalls[1]

SAY("exp nofade")
SAY("exp nofade")
SAY("exp squeeze")
SAY("exp squeeze")
EXPECT("each experiment switched is a mark", table.concat(marks, ", ")
  == "exp nofade on, exp nofade off, exp squeeze on, exp squeeze off", table.concat(marks, ", "))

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

-- Writing a pass log line takes 60 ms here (it reads the tooltip's top). The comparison is rebuilt and tidied inside
-- GameTooltip's Show, so its line is written inside GameTooltip's pass.
for _, tip in ipairs({ GameTooltip, ShoppingTooltip1 }) do
  rawset(tip, "GetTop", function() ticks = ticks + 60; return 0 end)
end
local armed = true
hooksecurefunc(GameTooltip, "Show", function()
  if not armed then return end
  armed = false
  Refill(ShoppingTooltip1)
end)
NOW = 110
local logged = #(TipTrimDB.passLog or {})
local t0 = ticks
Refill(GameTooltip)
EXPECT("both passes wrote their line", #TipTrimDB.passLog == logged + 2 and ticks - t0 > 120, #TipTrimDB.passLog - logged)
EXPECT("a reset, a new item and GameTooltip's pass sent", calls == 3, calls)
EXPECT("none of the pass log's 120 ms in them", timed < 60, timed)

-- A saved exp that isn't a table (a broken settings file) is passed over: switching TipTrim still works and marks.
TipTrimDB.exp = "nofade"
local n0 = #marks
SAY("off")
SAY("on")
EXPECT("a broken exp in the saved settings is passed over", table.concat(marks, ", ", n0 + 1) == "trim off, trim on",
  table.concat(marks, ", ", n0 + 1))
TipTrimDB.exp = nil
