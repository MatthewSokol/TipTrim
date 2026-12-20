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

-- Every listing screenshot can be staged. before-after.png's left half: the same tooltip with nothing trimmed.
local said = SAY("demo before")
EXPECT("the before scene says what it shows", said[1] and said[1]:find("tour before:") ~= nil, said[1])
EXPECT("before: the item ID shows", Shown("Item ID: 2589"))
EXPECT("before: the prices show", Shown("Market value"))
SAY("demo item")
EXPECT("leaving it trims again", not Shown("Item ID: 2589"))

-- mob.png: a mob tooltip, quest progress shown, MobInfo2-style rows waiting for Alt.
SAY("demo mobs")
EXPECT("the mobs step shows a mob", TipTrimDemoTooltipTextLeft1:GetText() == "Defias Pillager")
EXPECT("its lines: two of the game's and the made-up ones", tip:NumLines() == 2 + #ns.DEMO_MOB_LINES, tip:NumLines())
EXPECT("mob: its level line shows", Shown("Level 14 Humanoid"))
EXPECT("mob: the quest title shows", Shown("[14D] The Defias Brotherhood"))
EXPECT("mob: its progress shows", Shown("    Defias Pillager slain: 3/10"))
EXPECT("mob: kill counts wait for Alt", not Shown("Kills: 3"))

-- supported.png: the Supported addons tab. Next from a scene starts the tour.
local tab
ns.ShowTab = function(i) tab = i end
ns.OpenOptions = function() end
SAY("demo supported")
EXPECT("the supported scene shows tab 2", tab == 2, tab)
said = SAY("demo next")
EXPECT("next from a scene: the tour's first step", said[1] and said[1]:find("tour 1/9") ~= nil, said[1])
said = SAY("demo list")
EXPECT("list names the scenes", said[2] and said[2]:find("before, supported") ~= nil, said[2])

-- /trim off during the tour stays off after the before scene.
SAY("off")
SAY("demo before")
SAY("demo item")
EXPECT("the tour's own off stays off", ns.DB().enabled == false)
SAY("demo off")
