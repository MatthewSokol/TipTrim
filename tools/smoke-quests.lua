-- Quest lines show with no key held (Quest status starts always shown): Questie's titles carry a level tag with a
-- suffix ("[12D] ", "[12+] ") or none, and its objectives name no quest word, so its lines go to Quest status by the
-- addon that added them. MobInfo2's rows on the same mob tooltip still wait for Alt.
local postCalls = {}
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) postCalls[#postCalls + 1] = fn end }
Enum = { TooltipDataType = { Item = 0, Unit = 2 } }
STACK = "" -- who is adding the line now, as the call stack names it
debugstack = function() return STACK end
local ns = LOGIN()
local OnUnit = postCalls[2] -- a mob's tooltip comes through the Unit post call

local n = 0
local function Line(text, folder)
  n = n + 1
  local L = _G["GameTooltipTextLeft" .. n] or CreateFrame("Frame", "GameTooltipTextLeft" .. n)
  local R = _G["GameTooltipTextRight" .. n] or CreateFrame("Frame", "GameTooltipTextRight" .. n)
  L:SetText(text); L:Show()
  R:SetText(nil); R:Hide()
  rawset(GameTooltip, "__lines", n)
  if folder then
    STACK = "[Interface/AddOns/" .. folder .. "/Tooltip.lua]:12: in function <Interface/AddOns/" .. folder
      .. "/Tooltip.lua:10>\n"
    GameTooltip:AddLine(text)
    STACK = ""
  end
end
local function Hidden(i)
  local L = _G["GameTooltipTextLeft" .. i]
  return L:GetText() == "" and not L:IsShown()
end

Line("Defias Pillager")
Line("Level 14 Humanoid")
Line("[14D] The Defias Brotherhood", "Questie")    -- 3: a dungeon quest's level tag
Line("    Defias Pillager slain: 3/10", "Questie") -- 4: its objective
Line("Red Linen Goods", "Questie")                 -- 5: a title shown without its level
Line("    Red Linen Bandana: 2/6", "Questie")      -- 6
Line("Killed 3 times", "MobInfo2")                 -- 7: MobInfo2's row (Mob info, Alt)
Line("[60+] The Fallen Hero")                       -- 8: a tag with a suffix, whoever added it
rawset(GameTooltip, "__shown", true)
FILL(GameTooltip, function()
  OnUnit(GameTooltip, { lines = { { leftText = "Defias Pillager" }, { leftText = "Level 14 Humanoid" } } })
  GameTooltip:Show()
end)

EXPECT("a dungeon quest's title shows with no key", not Hidden(3))
EXPECT("and its objective", not Hidden(4))
EXPECT("Questie's title without a level shows too", not Hidden(5) and not Hidden(6))
EXPECT("a level tag with a suffix is a quest line whoever added it", not Hidden(8))
EXPECT("MobInfo2's row still waits for Alt", Hidden(7))
local dump = table.concat(SAY("dump"), "\n")
EXPECT("/trim dump puts Questie's lines in Quest status", select(2, dump:gsub("Quest status", "")) >= 4, dump)
