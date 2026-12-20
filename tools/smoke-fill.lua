-- One pass per item fill: inside the game's fill (ProcessInfo) each addon's post call shows the tooltip, then the
-- game does; those Shows wait and the fill's end tidies once. A fill that never ends (an error inside it) is tidied
-- by the end of GameTooltip's update in the same frame, and that tooltip's Shows are tidied at once from then on.
local postCalls = {}
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) postCalls[#postCalls + 1] = fn end }
Enum = { TooltipDataType = { Item = 0, Unit = 2 } }
TooltipComparisonManager = { AnchorShoppingTooltips = function() end }
local provided = {}
LagLens = { Provide = function(addon, fn) provided[addon] = fn end } -- LagLens 0.2.0: no LagLens.Time
local GAME = { "Test Sword", "Binds when picked up" }
local ADDONS = { "Killed 3 times", "Standing Orders: 2 open" } -- Mob info and Other: hidden with no key held
local inside, boom -- passes counted inside the fill after its first Show; a fill that errors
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
  if boom then error("an addon's post call failed") end
  tip:Show()
end
for _, tip in ipairs({ GameTooltip, ShoppingTooltip1 }) do
  rawset(tip, "HasScript", function(_, script) return script == "OnTooltipCleared" end)
  rawset(tip, "ProcessInfo", ProcessInfo)
end
LOGIN()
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
EXPECT("placing it tidies it, once", Passes(ShoppingTooltip1) == 1 and Tidied(ShoppingTooltip1), Passes(ShoppingTooltip1))

-- A fill that errors never reports its end: its Shows are tidied at the end of GameTooltip's update, that frame.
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
EXPECT("from then on that tooltip's Shows are tidied at once", inside == before + 1, inside - before)
