-- Incremental passes: a line hidden on the last pass that stays hidden isn't touched again; lines added since are
-- sorted and hidden; a line that is to show now comes back with its text; a hidden line another addon wrote to is
-- sorted afresh.
local postCalls = {}
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) postCalls[#postCalls + 1] = fn end }
Enum = { TooltipDataType = { Item = 0 } }
ALT = false -- the key tables keep the functions, so these read a flag
IsAltKeyDown, IsLeftAltKeyDown = function() return ALT end, function() return ALT end
LOGIN()
local OnItem = postCalls[1]

local function Line(i, text)
  local L = _G["GameTooltipTextLeft" .. i] or CreateFrame("Frame", "GameTooltipTextLeft" .. i)
  local R = _G["GameTooltipTextRight" .. i] or CreateFrame("Frame", "GameTooltipTextRight" .. i)
  L:SetText(text); L:Show()
  R:SetText(nil); R:Hide()
  return L
end
local function Hidden(i)
  local L = _G["GameTooltipTextLeft" .. i]
  return L:GetText() == "" and not L:IsShown()
end

-- The game's two lines, then MobInfo2's kills (Mob info, Alt) and an Other line (Alt).
local TEXTS = { "Test Sword", "Binds when picked up", "Killed 3 times", "Standing Orders: 2 open" }
for i, t in ipairs(TEXTS) do Line(i, t) end
rawset(GameTooltip, "__lines", 4)
rawset(GameTooltip, "__shown", true)
OnItem(GameTooltip, { lines = { { leftText = TEXTS[1] }, { leftText = TEXTS[2] } } })
GameTooltip:Show()
EXPECT("the first pass hides the addon lines", Hidden(3) and Hidden(4) and not Hidden(1))

-- An addon adds a line and shows the tooltip again: the kept lines aren't written to again.
local writes = 0
local L3 = _G.GameTooltipTextLeft3
rawset(L3, "SetText", function(self, t) writes = writes + 1; rawset(self, "__text", t) end)
Line(5, "Disenchants into: Strange Dust")
rawset(GameTooltip, "__lines", 5)
GameTooltip:Show()
EXPECT("the new line is hidden", Hidden(5))
EXPECT("the lines kept hidden stay hidden", Hidden(3) and Hidden(4))
EXPECT("a line kept hidden isn't written to again", writes == 0, writes)
local dump = table.concat(SAY("dump"), "\n")
EXPECT("/trim dump still shows a kept line's text", dump:find("Killed 3 times", 1, true) ~= nil, dump)

-- Alt held: Mob info and Other lines show again, with their text.
ALT = true
FIRE("MODIFIER_STATE_CHANGED")
EXPECT("holding Alt brings the kills line back", not Hidden(3) and L3:GetText() == "Killed 3 times", L3:GetText())
EXPECT("and the Other line", not Hidden(4))
EXPECT("the disenchant line stays hidden (Shift)", Hidden(5))
ALT = false
FIRE("MODIFIER_STATE_CHANGED")
EXPECT("releasing Alt hides them again", Hidden(3) and Hidden(4))

-- Another addon writes new text into a hidden line (and adds one): that line is sorted afresh.
L3:SetText("Item Level 23")
L3:Show()
Line(6, "Standing Orders: 3 open")
rawset(GameTooltip, "__lines", 6)
GameTooltip:Show()
local d2 = table.concat(SAY("dump"), "\n")
EXPECT("a hidden line another addon rewrote is sorted afresh by its new text (Item details: Ctrl)",
  Hidden(3) and d2:find("Item details", 1, true) ~= nil and d2:find("Item Level 23", 1, true) ~= nil, d2)
EXPECT("the line added with it is hidden", Hidden(6))
