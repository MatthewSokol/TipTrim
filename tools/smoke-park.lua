-- Parking: only the tooltip's last line is parked when it is hidden; each shown line after a hidden run is anchored
-- to the last shown line; the other hidden lines stay where they are. When a line can't be placed that way (secret
-- anchors), every hidden line is parked as before. /trim exp parkall parks them all. Line anchors are stubbed here:
-- TOP from the line above's BOTTOM, LEFT from the tooltip, as on the client.
SECRET = "<secret>"
canaccessvalue = function(v) return v ~= SECRET end
local postCalls = {}
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) postCalls[#postCalls + 1] = fn end }
Enum = { TooltipDataType = { Item = 0 } }
local ns = LOGIN()
local OnItem = postCalls[1]

local function Anchors(fs)
  rawset(fs, "__pts", {})
  rawset(fs, "GetNumPoints", function(self) return #rawget(self, "__pts") end)
  rawset(fs, "GetPoint", function(self, p)
    local q = rawget(self, "__pts")[p]
    if not q then return nil end
    if rawget(self, "__secret") then return q[1], q[2], q[3], SECRET, q[5] end
    return q[1], q[2], q[3], q[4], q[5]
  end)
  rawset(fs, "ClearAllPoints", function(self) rawset(self, "__pts", {}) end)
  rawset(fs, "SetPoint", function(self, point, rel, relPoint, x, y)
    local list = rawget(self, "__pts")
    for k, q in ipairs(list) do
      if q[1] == point then list[k] = { point, rel, relPoint, x, y }; return end
    end
    list[#list + 1] = { point, rel, relPoint, x, y }
  end)
end

local TEXTS = { "Test Sword", "Binds when picked up", "Killed 3 times", "Standing Orders: 2 open",
  "Disenchants into: Strange Dust", "Bags: 3", "Item Level 23", "Killed 5 times" }
local L = {}
for i, text in ipairs(TEXTS) do
  L[i] = _G["GameTooltipTextLeft" .. i] or CreateFrame("Frame", "GameTooltipTextLeft" .. i)
  local R = _G["GameTooltipTextRight" .. i] or CreateFrame("Frame", "GameTooltipTextRight" .. i)
  Anchors(L[i])
  if i > 1 then L[i]:SetPoint("TOP", L[i - 1], "BOTTOM", 0, -2) end
  L[i]:SetPoint("LEFT", GameTooltip, "LEFT", 10, 0)
  R:SetText(nil); R:Hide()
end
local function Fill()
  NOW = NOW + 0.016 -- each fill in its own frame: three in one are a burst (CAP)
  for i, text in ipairs(TEXTS) do L[i]:SetText(text); L[i]:Show() end
  rawset(GameTooltip, "__lines", #TEXTS)
  rawset(GameTooltip, "__shown", true)
  FILL(GameTooltip, function()
    OnItem(GameTooltip, { lines = { { leftText = TEXTS[1] }, { leftText = TEXTS[2] } } })
    GameTooltip:Show()
  end)
end
-- What line i's TOP hangs from (a line number, or "?"), and its y offset.
local function Top(i)
  for _, q in ipairs(rawget(L[i], "__pts")) do
    if q[1] == "TOP" then
      for j, other in ipairs(L) do if q[2] == other then return j, q[5] end end
      return "?", q[5]
    end
  end
end
-- What line i's BOTTOM sits on (a line number), and its y offset: a parked line.
local function Bottom(i)
  for _, q in ipairs(rawget(L[i], "__pts")) do
    if q[1] == "BOTTOM" then
      for j, other in ipairs(L) do if q[2] == other then return j, q[5] end end
      return "?", q[5]
    end
  end
end
local function Hidden(i) return L[i]:GetText() == "" and not L[i]:IsShown() end

Fill()
EXPECT("the addon lines but the bag count are hidden", Hidden(3) and Hidden(4) and Hidden(5) and not Hidden(6)
  and Hidden(7) and Hidden(8))
local top6, bottom8, y8 = Top(6), Bottom(8)
EXPECT("the shown line after the hidden run hangs from the last shown line", top6 == 2, top6)
EXPECT("the last line sits by its bottom on the last shown line's bottom", bottom8 == 6 and y8 == 0 and Top(8) == nil,
  bottom8, y8)
EXPECT("the other hidden lines stay where they are", Top(4) == 3 and Top(5) == 4 and Top(7) == 6,
  Top(4), Top(5), Top(7))

-- Another pass puts every moved line back first (Unlink), then moves the same ones again.
SAY("hint off")
EXPECT("a second pass moves the same lines", Top(6) == 2 and Bottom(8) == 6 and Top(5) == 4, Top(6), Bottom(8), Top(5))
SAY("hint on")

-- /trim exp parkall (dev builds): every hidden line after a shown one is parked, as before.
SAY("exp parkall")
Fill()
EXPECT("parkall parks every hidden line on the last shown line", Bottom(4) == 2 and Bottom(5) == 2 and Bottom(8) == 6,
  Bottom(4), Bottom(5), Bottom(8))
EXPECT("parkall: a hidden line right under the last shown line is parked too", Bottom(3) == 2 and Bottom(7) == 6,
  Bottom(3), Bottom(7))
SAY("exp parkall")

-- A shown line whose anchors are secret can't be anchored to the last shown line: every hidden line is parked.
rawset(L[6], "__secret", true)
Fill()
rawset(L[6], "__secret", nil)
EXPECT("secret anchors on a shown line: every hidden line is parked, as before",
  Bottom(4) == 2 and Bottom(5) == 2 and Bottom(8) == 6, Bottom(4), Bottom(5), Bottom(8))
EXPECT("and that line is left where it is", Top(6) == 5, Top(6))

-- Back to normal on the next fill: the parked lines are put back where they were.
Fill()
EXPECT("the next fill parks only the last line again", Top(4) == 3 and Top(5) == 4 and Bottom(8) == 6 and Top(6) == 2,
  Top(4), Top(5), Bottom(8), Top(6))

-- Hidden lines keep their font: a 1-pixel font mixed with other addons that shrink tooltip lines (ItemTree, Forever
-- Leveling BiS) and left later lines small. /trim exp squeeze (dev builds) brings it back to compare.
local fontSets = 0
rawset(L[4], "GetFont", function() return "Fonts\\FRIZQT__.TTF", 12, "" end)
rawset(L[4], "SetFont", function(self, font, size) fontSets = fontSets + 1; rawset(self, "__size", size) end)
Fill()
EXPECT("a hidden line keeps its font", Hidden(4) and fontSets == 0, fontSets)
SAY("exp squeeze")
Fill()
EXPECT("/trim exp squeeze gives it the 1-pixel font, as before", rawget(L[4], "__size") == 1, rawget(L[4], "__size"))
SAY("exp squeeze")
Fill()
EXPECT("and the next fill puts its font back", rawget(L[4], "__size") == 12, rawget(L[4], "__size"))
