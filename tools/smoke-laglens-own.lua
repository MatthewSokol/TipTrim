-- Scripts of TipTrim's own frames (the settings window, the tour panel, the What's new window): the game's profiler
-- charges them to TipTrim already, so the tooltip work they cause isn't sent to LagLens.Time, while it still counts in
-- TipTrim's own totals. The real windows are built here; as on the client, SetOwner clears the tooltip and Hide runs
-- its OnHide.
local made = {} -- every frame made, in order: { kind, frame }
local function Sized(o) -- what the windows' layout reads from their frames and texts
  rawset(o, "Text", false)
  for _, k in ipairs({ "GetWidth", "GetHeight", "GetStringWidth", "GetStringHeight", "GetFrameLevel" }) do
    rawset(o, k, function() return 10 end)
  end
  local font = o.CreateFontString
  rawset(o, "CreateFontString", function(self, ...) return Sized(font(self, ...)) end)
  return o
end
local realCreate = CreateFrame
CreateFrame = function(kind, ...)
  local f = Sized(realCreate(kind, ...))
  made[#made + 1] = { kind = kind, f = f }
  return f
end
local function Find(kind, test)
  for _, m in ipairs(made) do if m.kind == kind and test(m.f) then return m.f end end
end
UISpecialFrames, tinsert, GetCursorPosition = {}, table.insert, function() return 0, 0 end
local function nop() end
UIDropDownMenu_Initialize, UIDropDownMenu_SetWidth, UIDropDownMenu_SetText = nop, nop, nop
UIDropDownMenu_CreateInfo, UIDropDownMenu_AddButton, ToggleDropDownMenu = function() return {} end, nop, nop
PanelTemplates_SetNumTabs, PanelTemplates_SetTab, PanelTemplates_TabResize = nop, nop, nop
local postCalls = {}
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) postCalls[#postCalls + 1] = fn end }
Enum = { TooltipDataType = { Item = 0 } }
STUB_VERSION = "v1.0.0"
local ticks = 0 -- a clock that moves 1 ms per read
debugprofilestop = function() ticks = ticks + 1; return ticks end
local provided, calls = {}, 0
LagLens = { Provide = function(addon, fn) provided[addon] = fn end, Mark = function() end,
  Time = function(addon) if addon == "TipTrim" then calls = calls + 1 end end }
for _, tip in ipairs({ GameTooltip, ShoppingTooltip1 }) do
  rawset(tip, "HasScript", function(_, script) return script == "OnTooltipCleared" end)
end
rawset(GameTooltip, "SetOwner", function(self) SCRIPT(self, "OnTooltipCleared") end)
rawset(GameTooltip, "Hide", function(self)
  if not self:IsShown() then return end
  rawset(self, "__shown", false)
  SCRIPT(self, "OnHide")
end)
-- The game's options page (a button there opens the window), and a bag with gear for test builds' /trim stress.
Settings = { RegisterCanvasLayoutCategory = function() return {} end, RegisterAddOnCategory = nop }
C_Container = { GetContainerNumSlots = function(bag) return bag == 0 and 1 or 0 end,
  GetContainerItemLink = function() return "|Hitem:2488|h[Gladius]|h" end }
C_Item = { GetItemInfoInstant = function() return 2488, "Weapon", "Swords", "INVTYPE_WEAPON", 135321 end }
rawset(GameTooltip, "SetBagItem", function(self) SCRIPT(self, "OnTooltipCleared") end) -- a refill
rawset(GameTooltip, "IsOwned", function(_, f) return f == rawget(_G, "TipTrimStressButton") end)
local ns = LOGIN()

-- An item tooltip stays up, so a setting changed in the window tidies it again.
local TEXTS = { "Test Sword", "Binds when picked up", "Killed 3 times", "Standing Orders: 2 open" }
for i, text in ipairs(TEXTS) do
  CreateFrame("Frame", "ShoppingTooltip1TextLeft" .. i):SetText(text)
  CreateFrame("Frame", "ShoppingTooltip1TextRight" .. i)
end
rawset(ShoppingTooltip1, "__lines", #TEXTS)
rawset(ShoppingTooltip1, "__shown", true)
postCalls[1](ShoppingTooltip1, { lines = { { leftText = TEXTS[1] }, { leftText = TEXTS[2] } } })
ShoppingTooltip1:Show()

-- Each case in a frame of its own: no LagLens.Time, while TipTrim's own counters move.
local function Own(label, fn, counted)
  NOW = NOW + 1
  local c0, before = calls, provided.TipTrim()
  fn()
  local after = provided.TipTrim()
  EXPECT(label .. ": no LagLens.Time", calls == c0, calls - c0)
  EXPECT(label .. ": counted in TipTrim's own totals", after[counted] > before[counted] and after.ms > before.ms,
    ("%s %s -> %s"):format(counted, tostring(before[counted]), tostring(after[counted])))
end

ns.OpenOptions()
local checks = {}
for _, m in ipairs(made) do
  if m.kind == "CheckButton" and rawget(m.f, "__s_OnEnter") then checks[#checks + 1] = m.f end
end
local hint = checks[2] -- Trim item tooltips, Show the key hint, Hide repeated lines, Merge blank lines
Own("a setting's help tooltip shown", function() SCRIPT(hint, "OnEnter") end, "resets")
Own("and hidden", function() SCRIPT(hint, "OnLeave") end, "hides")
Own("a setting clicked: the item tooltip tidied again", function() SCRIPT(hint, "OnClick") end, "passes")
EXPECT("that click switched the key hint off", ns.DB().hint == false, ns.DB().hint)
local box = Find("Frame", function(f) return rawget(f, "head") ~= nil and rawget(f, "__s_OnEnter") ~= nil end)
Own("a key box's tooltip shown", function() SCRIPT(box, "OnEnter") end, "resets")
Own("and hidden", function() SCRIPT(box, "OnLeave") end, "hides")
local chip = Find("Button", function(f) return rawget(f, "__s_OnDragStart") ~= nil and f.id ~= nil end)
Own("a block's tooltip shown", function() SCRIPT(chip, "OnEnter") end, "resets")
Own("a block dragged: its tooltip hidden", function() SCRIPT(chip, "OnDragStart") end, "hides")
SCRIPT(TipTrimOptionsFrame, "OnHide") -- closed mid-drag: the drag is dropped
-- Dragged again and dropped on another key's box: the block moves there, and the item tooltip is tidied again.
local id = chip.id -- the chips are dealt out again after the move
local target = ns.SlotOf(id) == "never" and "Always shown" or "Never shown"
local drop = Find("Frame", function(f) return rawget(f, "head") ~= nil and f.head:GetText() == target end)
MouseIsOver = function(f) return f == drop end
SCRIPT(chip, "OnDragStart")
Own("a block dropped on another key", function() SCRIPT(chip, "OnDragStop") end, "passes")
EXPECT("it moved there", ns.SlotOf(id) == (target == "Never shown" and "never" or "always"), ns.SlotOf(id))
local link = Find("CheckButton", function(f) return rawget(f, "label") ~= nil and f.label:GetText() == "link" end)
Own("a key's link box clicked", function() SCRIPT(link, "OnClick") end, "passes")
-- The Duplicates tab: an addon's row, its tooltip and its tick box.
ns.DB().seen = { auction = { MadeUpPricesA = { sample = "Auction: 3g" }, MadeUpPricesB = { sample = "AH: 3g" } } }
-- Its pages aren't made yet: say so (the stub's frames answer any field with a function).
for _, page in ipairs({ "supported", "dupes" }) do rawset(TipTrimOptionsFrame, page, false) end
SCRIPT(TipTrimOptionsFrameTab3, "OnClick")
local row = Find("Frame", function(f) return rawget(f, "check") ~= nil and f.addon ~= nil end)
Own("a duplicates row's tooltip shown", function() SCRIPT(row, "OnEnter") end, "resets")
Own("its tick box: that addon's lines hidden there", function() SCRIPT(row.check, "OnClick") end, "passes")
-- The game's options page: its button's tooltip.
local open = Find("Button", function(f) return f:GetText() == "Open TipTrim settings" end)
Own("the options page button's tooltip shown", function() SCRIPT(open, "OnEnter") end, "resets")
-- Test builds' /trim stress button: its tooltip, refilled every frame.
ns.StressTest()
Own("the stress button's tooltip shown", function() SCRIPT(TipTrimStressButton, "OnEnter") end, "resets")
Own("and refilled each frame", function() SCRIPT(TipTrimStressButton, "OnUpdate", 0.016) end, "resets")
SCRIPT(TipTrimStressButton, "OnClick")

-- The tour panel's buttons (a slash command starts it: that runs in the game's chat code, which LagLens times).
SAY("demo")
local nextButton = Find("Button", function(f) return f:GetText() == "Next" end)
Own("the tour panel's Next", function() SCRIPT(nextButton, "OnClick") end, "passes")
local endButton = Find("Button", function(f) return f:GetText() == "End tour" end)
SCRIPT(endButton, "OnClick")
EXPECT("its End tour button ends the tour", not ns.demo)
-- The What's new window's Take the tour.
ns.ShowWhatsNew("whatsnew", ns.WhatsNew)
local tour = Find("Button", function(f) return f:GetText() == "Take the tour" end)
Own("What's new's Take the tour", function() SCRIPT(tour, "OnClick") end, "passes")
SCRIPT(endButton, "OnClick")

-- The same tooltip work from the game's own frames is timed: the stub's LagLens.Time is listening.
NOW = NOW + 1
local c0 = calls
GameTooltip:SetOwner(UIParent, "ANCHOR_NONE")
GameTooltip:Show()
GameTooltip:Hide()
EXPECT("outside TipTrim's own frames, the same work goes to LagLens.Time", calls == c0 + 2, calls - c0)
