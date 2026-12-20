-- ItemTree's block (a block that lays itself out) runs from the blank line above its marker line to its own last
-- line ("... for the full tree"), shown or hidden whole with its key (Right Alt to start with). Lines other addons
-- add after it, or that ItemTree moves above its last line, keep their own blocks: the owned count shows with no
-- key, the price waits for Shift, the ID for Ctrl.
local postCalls = {}
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) postCalls[#postCalls + 1] = fn end }
Enum = { TooltipDataType = { Item = 0 } }
ALT = false
IsAltKeyDown, IsLeftAltKeyDown, IsRightAltKeyDown = function() return ALT end, function() return ALT end,
  function() return ALT end
STACK = "" -- who is adding the line now, as the call stack names it
debugstack = function() return STACK end
local ns = LOGIN()
local OnItem = postCalls[1]

local n = 0
local function Line(text, folder, right)
  n = n + 1
  local L = _G["GameTooltipTextLeft" .. n] or CreateFrame("Frame", "GameTooltipTextLeft" .. n)
  local R = _G["GameTooltipTextRight" .. n] or CreateFrame("Frame", "GameTooltipTextRight" .. n)
  L:SetText(text); L:Show()
  if right then R:SetText(right); R:Show() else R:SetText(nil); R:Hide() end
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

Line("Linen Cloth")
Line("Crafting Reagent")
Line(" ", "ItemTree")                                              -- 3: the blank line its divider sits on
Line("44/46 Bag", "ItemTree", "ItemTree")                          -- 4: its marker line
Line("3 x Blacksmithing", "ItemTree")                              -- 5
Line("Total owned: 12", "Altoholic")                               -- 6: another addon's line ItemTree moved up
Line("Ctrl + right click or ALT-I for the full tree", "ItemTree")  -- 7: its last line
Line("Total owned: 60", "SomeBags")                                -- 8: added after ItemTree's block
Line("Item ID: 2589", "SomeIDs")                                   -- 9
rawset(GameTooltip, "__shown", true)
FILL(GameTooltip, function()
  OnItem(GameTooltip, { lines = { { leftText = "Linen Cloth" }, { leftText = "Crafting Reagent" } } })
  GameTooltip:Show()
end)

EXPECT("ItemTree's block is hidden with no key", Hidden(4) and Hidden(5) and Hidden(7))
EXPECT("an owned count added after ItemTree's block shows with no key", not Hidden(8))
EXPECT("and one ItemTree moved above its last line, too", not Hidden(6))
EXPECT("an ID added after it still waits for Ctrl", Hidden(9))
local dump = table.concat(SAY("dump"), "\n")
EXPECT("/trim dump puts only ItemTree's own lines in its block", select(2, dump:gsub("ItemTree summary", "")) == 4,
  dump)

ALT = true
FIRE("MODIFIER_STATE_CHANGED")
EXPECT("holding Alt shows ItemTree's block", not Hidden(4) and not Hidden(5) and not Hidden(7))
EXPECT("but not the ID", Hidden(9))
ALT = false
FIRE("MODIFIER_STATE_CHANGED")
EXPECT("releasing Alt hides the block again, the owned counts stay", Hidden(4) and not Hidden(6) and not Hidden(8))

-- A line whose owner is set by number (the demo's made-up addons) keeps it, even when a real addon once added the
-- same text: "Sells for" here was first added by Blackthornes Butler.
GameTooltip:ClearLines()
local cleared = rawget(GameTooltip, "__h_OnTooltipCleared")
for _, hook in ipairs(cleared or {}) do hook(GameTooltip) end
n = 0
Line("Linen Cloth")
Line("Crafting Reagent")
Line("Sells for", "Blackthornes_Butler")
FILL(GameTooltip, function()
  OnItem(GameTooltip, { lines = { { leftText = "Linen Cloth" }, { leftText = "Crafting Reagent" } } })
  GameTooltip:Show()
end)
for _, hook in ipairs(cleared or {}) do hook(GameTooltip) end
n = 0
Line("Linen Cloth")
Line("Crafting Reagent")
Line("Sells for")
ns.SetLineOwner(GameTooltip, 3, "DemoAuctions")
FILL(GameTooltip, function()
  OnItem(GameTooltip, { lines = { { leftText = "Linen Cloth" }, { leftText = "Crafting Reagent" } } })
  GameTooltip:Show()
end)
local dump2 = table.concat(SAY("dump"), "\n")
EXPECT("an owner set by line number wins over one found by the text", dump2:find("DemoAuctions", 1, true) ~= nil
  and dump2:find("Blackthornes_Butler", 1, true) == nil, dump2)
