-- Fading: what hangs from a hidden line (an icon, a divider, an addon's frame and its textures, a chain of them) is
-- faded, and so are the lines left from a longer tooltip when the last line is hidden; nothing on a shown line or on
-- the tooltip is. Anchors and alpha are stubbed here: a line's TOP hangs from the line above, as on the client.
local postCalls = {}
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) postCalls[#postCalls + 1] = fn end }
Enum = { TooltipDataType = { Item = 0 } }
ALT = false -- the key tables keep the functions, so these read a flag
IsAltKeyDown, IsLeftAltKeyDown, IsRightAltKeyDown = function() return ALT end, function() return ALT end,
  function() return ALT end
LOGIN()
local OnItem = postCalls[1]

local function Obj(name)
  local o = rawget(_G, name) or CreateFrame("Frame", name)
  rawset(o, "__pts", {})
  rawset(o, "__alpha", 1)
  rawset(o, "GetNumPoints", function(self) return #rawget(self, "__pts") end)
  rawset(o, "GetPoint", function(self, p)
    local q = rawget(self, "__pts")[p]
    if q then return q[1], q[2], q[3], q[4], q[5] end
  end)
  rawset(o, "ClearAllPoints", function(self) rawset(self, "__pts", {}) end)
  rawset(o, "SetPoint", function(self, point, rel, relPoint, x, y)
    local list = rawget(self, "__pts")
    for k, q in ipairs(list) do
      if q[1] == point then list[k] = { point, rel, relPoint, x, y }; return end
    end
    list[#list + 1] = { point, rel, relPoint, x, y }
  end)
  rawset(o, "GetAlpha", function(self) return rawget(self, "__alpha") end)
  rawset(o, "SetAlpha", function(self, a) rawset(self, "__alpha", a) end)
  return o
end
local function Holds(f, list) -- f's regions (or the tooltip's children)
  rawset(f, "GetNumRegions", function() return #list.regions end)
  rawset(f, "GetRegions", function() return table.unpack(list.regions) end)
  rawset(f, "GetNumChildren", function() return #(list.children or {}) end)
  rawset(f, "GetChildren", function() return table.unpack(list.children or {}) end)
end

-- Ten lines made (an earlier, longer item), the tooltip's backdrop, an addon's divider on line 2, an icon on line 4
-- and a badge on that icon, a money frame on line 3 with two textures, a status bar on the tooltip with one.
local TEXTS = { "Test Sword", "Binds when picked up", "Killed 3 times", "Standing Orders: 2 open",
  "Disenchants into: Strange Dust", "Bags: 3", "Item Level 23", "Killed 5 times" }
local tipRegions, L, R = {}, {}, {}
local back = Obj("Backdrop"); back:SetPoint("TOPLEFT", GameTooltip, "TOPLEFT", 0, 0)
tipRegions[1] = back
for i = 1, 10 do
  L[i], R[i] = Obj("GameTooltipTextLeft" .. i), Obj("GameTooltipTextRight" .. i)
  if i > 1 then L[i]:SetPoint("TOP", L[i - 1], "BOTTOM", 0, -2) end
  L[i]:SetPoint("LEFT", GameTooltip, "LEFT", 10, 0)
  R[i]:SetPoint("RIGHT", L[i], "LEFT", 40, 0)
  tipRegions[#tipRegions + 1] = L[i]
  tipRegions[#tipRegions + 1] = R[i]
end
local divider = Obj("Divider"); divider:SetPoint("LEFT", L[2], "LEFT", 0, 0)
local icon = Obj("Icon"); icon:SetPoint("RIGHT", L[4], "LEFT", -2, 0)
local badge = Obj("Badge"); badge:SetPoint("CENTER", icon, "CENTER", 0, 0)
tipRegions[#tipRegions + 1] = divider
tipRegions[#tipRegions + 1] = icon
tipRegions[#tipRegions + 1] = badge
local money = Obj("Money"); money:SetPoint("LEFT", L[3], "LEFT", 4, 0)
local coinA, coinB = Obj("CoinA"), Obj("CoinB")
coinA:SetPoint("LEFT", money, "LEFT", 0, 0); coinB:SetPoint("LEFT", coinA, "RIGHT", 0, 0)
Holds(money, { regions = { coinA, coinB } })
local bar = Obj("Bar"); bar:SetPoint("TOPLEFT", GameTooltip, "BOTTOMLEFT", 0, 0)
local barTex = Obj("BarTexture"); barTex:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
Holds(bar, { regions = { barTex } })
Holds(GameTooltip, { regions = tipRegions, children = { money, bar } })

local function Fill(n)
  for i = 1, 10 do
    L[i]:SetText(i <= n and TEXTS[i] or nil); R[i]:SetText(nil); R[i]:Hide()
    if i <= n then L[i]:Show() else L[i]:Hide() end
  end
  rawset(GameTooltip, "__lines", n)
  rawset(GameTooltip, "__shown", true)
  SCRIPT(GameTooltip, "OnTooltipCleared")
  OnItem(GameTooltip, { lines = { { leftText = TEXTS[1] }, { leftText = TEXTS[2] } } })
  GameTooltip:Show()
end
local function Faded(o) return o:GetAlpha() == 0 end
local function Shown(o) return o:GetAlpha() == 1 end

NOW = 100
Fill(8) -- lines 3, 4, 5, 7 and 8 hidden; line 6 (the bag count) shown
EXPECT("the icon on a hidden line is faded, and the badge on the icon", Faded(icon) and Faded(badge))
EXPECT("the money frame on a hidden line is faded, and its textures", Faded(money) and Faded(coinA) and Faded(coinB))
EXPECT("the divider on a shown line, the backdrop and the status bar stay", Shown(divider) and Shown(back)
  and Shown(bar) and Shown(barTex))
EXPECT("the last line is hidden: the lines left from a longer tooltip are faded", Faded(L[9]) and Faded(R[9])
  and Faded(L[10]) and Faded(R[10]))
local lines = true
for i = 1, 8 do if not (Shown(L[i]) and Shown(R[i])) then lines = false end end
EXPECT("the current lines aren't faded (hiding them is what hides them)", lines)

NOW = 101
Fill(6) -- lines 3, 4 and 5 hidden; the last line (the bag count) shown
EXPECT("a refill: the icon on hidden line 4 is faded again", Faded(icon) and Faded(badge))
local left = true
for i = 7, 10 do if not (Shown(L[i]) and Shown(R[i])) then left = false end end
EXPECT("the last line is shown: the lines left past it are not faded", left)

-- Alt held shows lines 3 and 4 again (Mob info, Other): what hangs from them isn't faded any more. Let go: faded again.
NOW = 102
ALT = true
FIRE("MODIFIER_STATE_CHANGED")
EXPECT("Alt held: line 4 shows, and its icon and badge", L[4]:IsShown() and Shown(icon) and Shown(badge))
EXPECT("and line 3's money frame and its textures", L[3]:IsShown() and Shown(money) and Shown(coinA) and Shown(coinB))
ALT = false
FIRE("MODIFIER_STATE_CHANGED")
EXPECT("Alt let go: they fade again", not L[4]:IsShown() and Faded(icon) and Faded(badge) and Faded(money))

rawset(GameTooltip, "__shown", false)
SCRIPT(GameTooltip, "OnHide")
EXPECT("hidden: everything faded is shown again", Shown(icon) and Shown(badge) and Shown(money) and Shown(coinA))
