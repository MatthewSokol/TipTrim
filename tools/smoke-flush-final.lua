-- Every flush is final, including the one when the game places a comparison: a comparison refilled more than 3 times
-- in a frame (the cap) is tidied by its placing, so the frame is never drawn with it untidied, even when nothing else
-- runs in that frame (GameTooltip just shown or hidden). Read before any TICK or RUN_TIMERS: that's what is drawn.
-- Also: a flush inside another tooltip's pass keeps what it can't do yet, and an error in one tooltip's pass leaves
-- the rest of the flush to that flush.
local postCalls = {}
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) postCalls[#postCalls + 1] = fn end }
Enum = { TooltipDataType = { Item = 0 } }
TooltipComparisonManager = { AnchorShoppingTooltips = function() end }
local ns = LOGIN()
local OnItem = postCalls[1]

local TEXTS = { "Test Sword", "Binds when picked up", "Killed 3 times", "Standing Orders: 2 open" }
local function Fill(tip, between)
  local name = tip:GetName()
  for i, text in ipairs(TEXTS) do
    local L = _G[name .. "TextLeft" .. i] or CreateFrame("Frame", name .. "TextLeft" .. i)
    local R = _G[name .. "TextRight" .. i] or CreateFrame("Frame", name .. "TextRight" .. i)
    L:SetText(text); L:Show()
    R:SetText(nil); R:Hide()
  end
  rawset(tip, "__lines", #TEXTS)
  rawset(tip, "__shown", true)
  FILL(tip, function()
    OnItem(tip, { lines = { { leftText = TEXTS[1] }, { leftText = TEXTS[2] } } })
    if between then between() end
    tip:Show()
  end)
end
local function Hidden(tip, i)
  local L = _G[tip:GetName() .. "TextLeft" .. i]
  return L:GetText() == "" and not L:IsShown()
end
local function Tidied(tip) return Hidden(tip, 3) and Hidden(tip, 4) and not Hidden(tip, 1) and not Hidden(tip, 2) end
local function Burst(tip, n)
  for _ = 1, n do
    Fill(tip)
    TooltipComparisonManager:AnchorShoppingTooltips()
  end
end
for _, name in ipairs({ "ShoppingTooltip1", "ShoppingTooltip2", "ItemRefShoppingTooltip1" }) do
  rawset(_G[name], "__points", 2)
end

-- Hover: GameTooltip shown this frame (its OnShow), then its comparison refilled 6 times, placed after each.
NOW = 200
Fill(GameTooltip, function() SCRIPT(GameTooltip, "OnShow") end)
local h0 = ns.PerfReport()
Burst(ShoppingTooltip1, 6)
local h1 = ns.PerfReport()
EXPECT("hover: the comparison refilled 6 times is tidy before any update or timer", Tidied(ShoppingTooltip1),
  h1.passes - h0.passes)
TICK(0.016)
RUN_TIMERS()

-- Chat link: GameTooltip hidden (its update never runs), the pinned link's comparison refilled 6 times.
rawset(GameTooltip, "__shown", false)
NOW = 201
local l0 = ns.PerfReport()
Burst(ItemRefShoppingTooltip1, 6)
local l1 = ns.PerfReport()
EXPECT("chat link: the comparison refilled 6 times is tidy before any timer", Tidied(ItemRefShoppingTooltip1),
  l1.passes - l0.passes)
EXPECT("chat link: its 4th to 6th Shows waited for their placing", l1.capped - l0.capped == 3, l1.capped - l0.capped)
for frame = 1, 3 do -- the same burst every frame, as a link refreshed each frame
  NOW = 201 + frame * 0.016
  RUN_TIMERS()
  Burst(ItemRefShoppingTooltip1, 6)
  EXPECT("chat link: tidy at the end of burst frame " .. frame, Tidied(ItemRefShoppingTooltip1))
end
RUN_TIMERS()
rawset(GameTooltip, "__shown", true)

-- Nested: both comparisons wait for GameTooltip's update. In the update's flush, A's pass Show makes another addon
-- place the comparison (a flush inside A's pass), and B's pass Show makes one refill A. A is still tidy at the end.
local armed, roles = false, {}
for _, tip in ipairs({ ShoppingTooltip1, ShoppingTooltip2 }) do
  hooksecurefunc(tip, "Show", function(self)
    if not armed then return end
    if self == roles.A and not roles.anchored then
      roles.anchored = true
      TooltipComparisonManager:AnchorShoppingTooltips()
    elseif self == roles.B and not roles.refilled then
      roles.refilled = true
      Fill(roles.A)
    end
  end)
end
for i, pair in ipairs({ { ShoppingTooltip1, ShoppingTooltip2 }, { ShoppingTooltip2, ShoppingTooltip1 } }) do
  NOW = 300 + i
  Fill(GameTooltip)
  TICK(0.016) -- GameTooltip's update ran: the next frame's refills wait for it
  NOW = NOW + 0.016
  Fill(GameTooltip)
  Fill(ShoppingTooltip1); Fill(ShoppingTooltip2)
  roles = { A = pair[1], B = pair[2] }
  armed = true
  TICK(0.016) -- the update's flush: both passes, and the hooks inside them
  armed = false
  EXPECT(("nested %d: the refill from inside the other pass is tidy at the frame's end"):format(i),
    roles.refilled and Tidied(roles.A) and Tidied(roles.B), tostring(roles.refilled) .. " " .. tostring(roles.anchored))
  RUN_TIMERS()
end

-- Error: one tooltip's tidy raises in the timer's flush. The error reaches the handler once, and the other tooltip
-- in that flush is still tidied by it.
local errors = 0
local handler = geterrorhandler
geterrorhandler = function() return function() errors = errors + 1 end end
local A, B = ItemRefTooltip, ShoppingTooltip2
local raising = 0
rawset(A, "NumLines", function(self)
  if raising > 0 then raising = raising - 1; error("raised in the flush") end
  return rawget(self, "__lines") or 0
end)
local function Late(tip, text)
  local name = tip:GetName()
  local L = _G[name .. "TextLeft5"] or CreateFrame("Frame", name .. "TextLeft5")
  local R = _G[name .. "TextRight5"] or CreateFrame("Frame", name .. "TextRight5")
  L:SetText(text); L:Show(); R:SetText(nil); R:Hide()
  rawset(tip, "__lines", 5)
  tip:AddLine(text) -- another addon's late line: TipTrim marks the tooltip for the next flush
end
rawset(GameTooltip, "__shown", false) -- the timer is the frame-end flush
NOW = 400
Fill(A); Fill(B)
RUN_TIMERS()
NOW = 401
Late(A, "Killed 9 times"); Late(B, "Killed 9 times")
raising = 1
NOW = 401.016
RUN_TIMERS()
EXPECT("error: it reaches the error handler once", errors == 1, errors)
EXPECT("error: the other tooltip's late line is hidden by the same flush", Hidden(B, 5))
geterrorhandler = handler
rawset(A, "NumLines", nil)
rawset(GameTooltip, "__shown", true)
