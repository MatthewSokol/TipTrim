-- TipTrim's clock is GetTimePreciseSec where the client has it. Another addon's debugprofilestart (raid addons call it
-- to time their own code) resets debugprofilestop's count, which made a piece of TipTrim's work timed across it about
-- minus an hour long. Where only debugprofilestop exists, such a piece counts 0 ms, never less.
local postCalls = {}
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) postCalls[#postCalls + 1] = fn end }
Enum = { TooltipDataType = { Item = 0 } }
STUB_VERSION = "v1.0.0"
local secs, profiled = 3600, 3600000 -- an hour into the game: GetTimePreciseSec's seconds, debugprofilestop's ms
GetTimePreciseSec = function() secs = secs + 0.001; return secs end -- 1 ms a read
debugprofilestop = function() profiled = profiled + 1; return profiled end
local sent, provided = {}, {}
LagLens = { Provide = function(_, fn) provided.TipTrim = fn end, Time = function(_, ms) sent[#sent + 1] = ms end }
rawset(GameTooltip, "HasScript", function(_, script) return script == "OnTooltipCleared" end)
LOGIN()
local OnItem = postCalls[1]

local TEXTS = { "Test Sword", "Binds when picked up", "Killed 3 times" }
local function Refill(tip)
  SCRIPT(tip, "OnTooltipCleared")
  for i, text in ipairs(TEXTS) do
    local L = _G["GameTooltipTextLeft" .. i] or CreateFrame("Frame", "GameTooltipTextLeft" .. i)
    if not _G["GameTooltipTextRight" .. i] then CreateFrame("Frame", "GameTooltipTextRight" .. i) end
    L:SetText(text); L:Show()
  end
  rawset(tip, "__lines", #TEXTS)
  rawset(tip, "__shown", true)
  OnItem(tip, { lines = { { leftText = TEXTS[1] }, { leftText = TEXTS[2] } } })
  tip:Show()
end
local reset -- run by another addon's Show hook, inside the Show TipTrim's pass calls
hooksecurefunc(GameTooltip, "Show", function() if reset then reset() end end)
local function Near(a, b) return math.abs(a - b) < 0.001 end
local function Text(d) return ("ms=%s pass=%s show=%s"):format(d.ms, d.passMs, d.showMs) end

-- debugprofilestart in that hook: TipTrim's own clock goes on. Reset, new item, pass and its Show: 1 ms each.
NOW = 100
reset = function() profiled = 0 end
Refill(GameTooltip)
local d = provided.TipTrim()
EXPECT("another addon's debugprofilestart leaves TipTrim's time right", Near(d.ms, 4) and Near(d.passMs, 1)
  and Near(d.showMs, 1), Text(d))
EXPECT("LagLens.Time gets each piece's ms", #sent == 3 and Near(sent[1], 1) and Near(sent[2], 1) and Near(sent[3], 2),
  table.concat(sent, " "))

-- A clock that goes back inside the Show, as debugprofilestop does after another addon's debugprofilestart on a client
-- without GetTimePreciseSec (here GetTimePreciseSec, the clock in use, goes back): that piece counts 0 ms, and so does
-- its pass, so the pass and its Show still add up to the piece; nothing goes below 0.
NOW = 101
reset = function() secs = secs - 10 end
Refill(GameTooltip)
local d2 = provided.TipTrim()
EXPECT("a piece timed across a clock reset counts 0 ms", Near(d2.ms - d.ms, 2) and Near(d2.showMs, d.showMs), Text(d2))
EXPECT("and so does its pass: no more than the piece", Near(d2.passMs, d.passMs), Text(d2))
local negative = false
for _, ms in ipairs(sent) do if ms <= 0 then negative = true end end
EXPECT("and nothing below 0 reaches LagLens.Time", #sent == 5 and not negative, table.concat(sent, " "))
