-- The demo tooltip holds only made-up lines: it's filled with no real item, so no installed addon's item hook can
-- add its lines (prices, alts, mail notes naming your characters). TipTrim still tidies it as an item tooltip.
local itemSet = false
local realCreate = CreateFrame
CreateFrame = function(kind, name, ...)
  local f = realCreate(kind, name, ...)
  if name ~= "TipTrimDemoTooltip" then return f end
  local function Put(left, right)
    local n = (rawget(f, "__lines") or 0) + 1
    local L = _G[name .. "TextLeft" .. n] or realCreate("Frame", name .. "TextLeft" .. n)
    local R = _G[name .. "TextRight" .. n] or realCreate("Frame", name .. "TextRight" .. n)
    L:SetText(left); L:Show()
    R:SetText(right); if right then R:Show() else R:Hide() end
    rawset(f, "__lines", n)
  end
  rawset(f, "ClearLines", function() rawset(f, "__lines", 0) end)
  rawset(f, "AddLine", function(_, text) Put(text) end)
  rawset(f, "AddDoubleLine", function(_, l, r) Put(l, r) end)
  rawset(f, "SetItemByID", function() itemSet = true end)
  rawset(f, "SetHyperlink", function() itemSet = true end)
  return f
end
TipTrimDB = { version = 2, chatLog = "basic", chatLogMigrated = true }
local ns = LOGIN()
SAY("demo")
local tip = TipTrimDemoTooltip
EXPECT("the tour shows its tooltip", tip ~= nil and tip:IsShown())
EXPECT("no real item goes into it", not itemSet)
EXPECT("its lines: the made-up item and the made-up addons' lines", tip:NumLines() == 1 + #ns.DEMO_LINES, tip:NumLines())
EXPECT("its first line is the item's name", TipTrimDemoTooltipTextLeft1:GetText() == "Linen Cloth")
local function Shown(text)
  for i = 1, tip:NumLines() do
    local L = _G["TipTrimDemoTooltipTextLeft" .. i]
    if L:GetText() == text then return L:IsShown() end
  end
  return false
end
EXPECT("tidied: the item's name shows", Shown("Linen Cloth"))
EXPECT("tidied: how many you own shows with no key", Shown("Total owned: 60"))
EXPECT("tidied: the item ID waits for Ctrl", not Shown("Item ID: 2589"))
SAY("demo off")
