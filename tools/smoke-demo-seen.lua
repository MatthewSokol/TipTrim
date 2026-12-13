-- The demo tour's Duplicates tab lists only its made-up addons: while the tour runs, the lines real addons add to the
-- game's tooltips aren't learned (a real sample line can name your characters). After the tour they are again.
local postCalls = {}
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) postCalls[#postCalls + 1] = fn end }
Enum = { TooltipDataType = { Item = 0 } }
STACK = ""
debugstack = function() return STACK end
TipTrimDB = { version = 2, chatLog = "basic", chatLogMigrated = true }
local ns = LOGIN()
local OnItem = postCalls[1]

local function Hover(lines)
  for i, l in ipairs(lines) do
    local L = _G["GameTooltipTextLeft" .. i] or CreateFrame("Frame", "GameTooltipTextLeft" .. i)
    local R = _G["GameTooltipTextRight" .. i] or CreateFrame("Frame", "GameTooltipTextRight" .. i)
    L:SetText(l[1]); L:Show()
    R:SetText(nil); R:Hide()
    rawset(GameTooltip, "__lines", i)
    if l[2] then
      STACK = "[Interface/AddOns/" .. l[2] .. "/Tooltip.lua]:12: in function <Interface/AddOns/" .. l[2]
        .. "/Tooltip.lua:10>\n"
      GameTooltip:AddLine(l[1])
      STACK = ""
    end
  end
  rawset(GameTooltip, "__shown", true)
  OnItem(GameTooltip, { lines = { { leftText = lines[1][1] } } })
  GameTooltip:Show()
end
local function Learned(db, folder)
  for _, owners in pairs(db.seen) do if owners[folder] then return true end end
  return false
end
local item = { { "Linen Cloth" }, { "Total owned: 60 (Somealt 40)", "RealAlts" }, { "Total owned: 60", "DemoAltCount" } }

SAY("demo")
EXPECT("the tour starts", ns.demo == true)
Hover(item)
EXPECT("during the tour a real addon isn't learned", not Learned(ns.DB(), "RealAlts"))
EXPECT("its made-up addons are", Learned(ns.DB(), "DemoAltCount"))
EXPECT("nothing is learned into your saved settings", not Learned(TipTrimDB, "RealAlts") and not Learned(TipTrimDB, "DemoAltCount"))

SAY("demo off")
Hover(item)
EXPECT("after the tour real addons are learned again", Learned(TipTrimDB, "RealAlts"))
