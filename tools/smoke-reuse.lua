-- A refill with the same content reuses the last pass's decisions (no sorting); anything that could change them
-- (a line's text, the keys held, the settings, a secret value) sorts afresh. Secret values: hasanysecretvalues and
-- canaccessvalue are stubbed so the text SECRET counts as one.
SECRET = "<secret>"
hasanysecretvalues = function(...)
  for i = 1, select("#", ...) do if select(i, ...) == SECRET then return true end end
  return false
end
canaccessvalue = function(v) return v ~= SECRET end
local postCalls = {}
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) postCalls[#postCalls + 1] = fn end }
Enum = { TooltipDataType = { Item = 0 } }
ALT = false
IsAltKeyDown, IsLeftAltKeyDown = function() return ALT end, function() return ALT end
local ns = LOGIN()
local OnItem = postCalls[1]

local sorts = 0
local realClassify = ns.Classify
ns.Classify = function(...) sorts = sorts + 1; return realClassify(...) end

local function Fill(texts)
  NOW = NOW + 0.016 -- each fill in its own frame: three in one are a burst (CAP)
  for i, text in ipairs(texts) do
    local L = _G["GameTooltipTextLeft" .. i] or CreateFrame("Frame", "GameTooltipTextLeft" .. i)
    local R = _G["GameTooltipTextRight" .. i] or CreateFrame("Frame", "GameTooltipTextRight" .. i)
    L:SetText(text); L:Show()
    R:SetText(nil); R:Hide()
  end
  rawset(GameTooltip, "__lines", #texts)
  rawset(GameTooltip, "__shown", true)
  OnItem(GameTooltip, { lines = { { leftText = texts[1] }, { leftText = texts[2] } } })
  GameTooltip:Show()
end
local function Hidden(i)
  local L = _G["GameTooltipTextLeft" .. i]
  return L:GetText() == "" and not L:IsShown()
end
local function Text(i) return _G["GameTooltipTextLeft" .. i]:GetText() end

local ITEM = { "Test Sword", "Binds when picked up", "Killed 3 times", "Standing Orders: 2 open",
  "Disenchants into: Strange Dust" }

Fill(ITEM)
EXPECT("the first fill sorts its lines", sorts > 0, sorts)
EXPECT("and hides the addon lines", Hidden(3) and Hidden(4) and Hidden(5) and not Hidden(1))

sorts = 0
Fill(ITEM)
EXPECT("the same fill again sorts nothing", sorts == 0, sorts)
EXPECT("and hides the same lines", Hidden(3) and Hidden(4) and Hidden(5) and not Hidden(1) and not Hidden(2))
local dump = table.concat(SAY("dump"), "\n")
EXPECT("/trim dump still shows each hidden line's text and block",
  dump:find("Killed 3 times", 1, true) ~= nil and dump:find("Mob info", 1, true) ~= nil, dump)

-- Holding Alt: sorted afresh, and the Alt lines come back with their text (saved from this pass's reads).
ALT = true
FIRE("MODIFIER_STATE_CHANGED")
EXPECT("holding Alt shows the Alt lines with their text", not Hidden(3) and Text(3) == "Killed 3 times"
  and not Hidden(4) and Text(4) == "Standing Orders: 2 open", Text(3))
EXPECT("the Shift line stays hidden", Hidden(5))
sorts = 0
Fill(ITEM)
EXPECT("a refill with Alt still held reuses the Alt decisions", sorts == 0 and not Hidden(3) and Hidden(5), sorts)
ALT = false
FIRE("MODIFIER_STATE_CHANGED")
EXPECT("releasing Alt hides them again", Hidden(3) and Hidden(4))

-- A changed line: sorted afresh.
sorts = 0
local changed = { "Test Sword", "Binds when picked up", "Killed 4 times", "Standing Orders: 2 open",
  "Disenchants into: Strange Dust" }
Fill(changed)
EXPECT("a changed line sorts afresh", sorts > 0, sorts)
EXPECT("and is hidden like before", Hidden(3) and Text(3) == "")

-- A settings change: sorted afresh.
sorts = 0
SAY("hint off")
EXPECT("a settings change sorts afresh", sorts > 0, sorts)
SAY("hint on")

-- A secret line: never reused, never compared, and the pass still runs (the secret line is the game's).
sorts = 0
local secret = { "Test Sword", "Binds when picked up", SECRET, "Standing Orders: 2 open" }
Fill(secret)
EXPECT("a fill with a secret line sorts afresh", sorts > 0, sorts)
EXPECT("the secret line is left as the game drew it", not Hidden(3) and Text(3) == SECRET)
EXPECT("the other addon line is still hidden", Hidden(4))
sorts = 0
Fill(secret)
EXPECT("the same secret fill again still sorts afresh", sorts > 0, sorts)

-- A fill in batches with a pass after each (a loot roll's item): the decisions are kept per line count, so the next
-- fill in the same batches sorts nothing, and still hides the same lines and shows the same hint.
local function Add(texts)
  local n = rawget(GameTooltip, "__lines")
  for k, text in ipairs(texts) do
    local i = n + k
    local L = _G["GameTooltipTextLeft" .. i] or CreateFrame("Frame", "GameTooltipTextLeft" .. i)
    local R = _G["GameTooltipTextRight" .. i] or CreateFrame("Frame", "GameTooltipTextRight" .. i)
    L:SetText(text); L:Show()
    R:SetText(nil); R:Hide()
  end
  rawset(GameTooltip, "__lines", n + #texts)
  GameTooltip:Show()
end
local FIRST, MORE = { "Test Sword", "Binds when picked up", "Killed 3 times" },
  { "Standing Orders: 2 open", "Disenchants into: Strange Dust" }
Fill(FIRST); Add(MORE)
local hint = GameTooltipTextRight1:GetText()
EXPECT("the batched fill shows a hint", type(hint) == "string" and hint ~= "", hint)
sorts = 0
Fill(FIRST)
EXPECT("the next fill's first batch sorts nothing", sorts == 0 and Hidden(3), sorts)
Add(MORE)
EXPECT("nor does its second batch", sorts == 0, sorts)
EXPECT("and the same lines are hidden", Hidden(3) and Hidden(4) and Hidden(5) and not Hidden(2))
EXPECT("with the same hint", GameTooltipTextRight1:GetText() == hint, GameTooltipTextRight1:GetText(), hint)
