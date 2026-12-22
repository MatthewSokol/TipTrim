-- The counters behind backlog 12's measurements: frames GameTooltip was shown in, and those where its per-frame update
-- ran after that in the same frame (the dev perf log's gtupd=); passes that sorted their lines afresh and lines sorted
-- afresh in the worst frame (f and n in the worst-frame text LagLens reads), counted once when one pass runs inside
-- another.
local postCalls = {}
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) postCalls[#postCalls + 1] = fn end }
Enum = { TooltipDataType = { Item = 0 } }
local provided
LagLens = { Provide = function(addon, fn) provided = fn end }
local ns = LOGIN()
local OnItem = postCalls[1]

local function Fill(tip, texts, between)
  local name = tip:GetName()
  for i, text in ipairs(texts) do
    local L = _G[name .. "TextLeft" .. i] or CreateFrame("Frame", name .. "TextLeft" .. i)
    local R = _G[name .. "TextRight" .. i] or CreateFrame("Frame", name .. "TextRight" .. i)
    L:SetText(text); L:Show()
    R:SetText(nil); R:Hide()
  end
  rawset(tip, "__lines", #texts)
  rawset(tip, "__shown", true)
  FILL(tip, function()
    OnItem(tip, { lines = { { leftText = texts[1] }, { leftText = texts[2] } } })
    if between then between() end
    tip:Show()
  end)
end

-- Shown twice in one frame, then its update runs: one frame, updated. Shown in the next frame with no update after.
NOW = 300
local p0 = ns.PerfReport()
Fill(GameTooltip, { "Test Sword", "Binds when picked up", "Killed 3 times" }, function()
  SCRIPT(GameTooltip, "OnShow"); SCRIPT(GameTooltip, "OnShow")
end)
TICK(0.016)
NOW = 301
SCRIPT(GameTooltip, "OnShow")
local p1 = ns.PerfReport()
EXPECT("two frames GameTooltip was shown in, one of them updated after", p1.gtShows - p0.gtShows == 2
  and p1.gtShowsUpdated - p0.gtShowsUpdated == 1, (p1.gtShows - p0.gtShows) .. "/" .. (p1.gtShowsUpdated - p0.gtShowsUpdated))

-- New lines, and a comparison filled with new lines inside GameTooltip's pass: each pass sorted afresh once, and each
-- new line counted once (the comparison's pass runs inside GameTooltip's).
NOW = 400
TICK(0.016)
NOW = 460 -- a new LagLens window: only this frame is in it
local nested = true
hooksecurefunc(GameTooltip, "Show", function()
  if not nested then return end
  nested = false
  Fill(ShoppingTooltip1, { "Old Axe", "Soulbound", "Sold by Unique Vendor" })
end)
Fill(GameTooltip, { "New Mace", "Binds when equipped", "Looted 9 times", "Rare Drop Line" })
local worst = provided and provided().worst or ""
EXPECT("the worst frame: 2 passes sorted afresh", worst:find(" f2 ", 1, true) ~= nil, worst)
local n = tonumber(worst:match(" n(%d+) "))
EXPECT("each new line sorted once, the nested pass's not counted twice", n == 7, worst) -- 4 + 3; counted twice it would be 10
