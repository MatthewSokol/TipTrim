-- Tooltip position: with /trim cursor set, the tooltip the game puts in its corner for what you point at in the
-- world shows at the cursor instead. Never over the interface, never where another addon already placed it, never
-- where an addon is set to place tooltips (ElvUI, Leatrix Plus, TipTac), and not while TipTrim is off.
local box = CreateFrame("Frame", "GameTooltipDefaultContainer")
local elsewhere = CreateFrame("Frame", "SomeAddonMover")
OTHER = false -- another addon placed the tooltip before TipTrim's hook
GameTooltip_SetDefaultAnchor = function(tip, parent)
  rawset(tip, "__anchor", "ANCHOR_NONE")
  rawset(tip, "__pt", { "BOTTOMRIGHT", OTHER and elsewhere or box, "BOTTOMRIGHT", 0, 0 })
end
FOCI = {}
GetMouseFoci = function() return FOCI end
CreateFrame("Frame", "WorldFrame")
MobInfoConfig = { ShowMobInfo = 1, UseGameTT = 0, MouseTooltip = 1, TooltipMode = 4 }
MI2_UpdateAnchor = function() end -- MobInfo2's own, which the advice calls
CreateFrame("Frame", "MI2_TooltipFrame")
local ns = LOGIN()

local placed
rawset(GameTooltip, "GetPoint", function(self, i)
  local p = rawget(self, "__pt")
  if p and i == 1 then return p[1], p[2], p[3], p[4], p[5] end
end)
rawset(GameTooltip, "SetOwner", function(self, owner, anchor)
  placed = anchor
  rawset(self, "__anchor", anchor)
  rawset(self, "__pt", nil)
end)
local function Point()
  placed = nil
  GameTooltip_SetDefaultAnchor(GameTooltip, UIParent)
  return placed
end

EXPECT("a new install keeps the game's corner", TipTrimDB.place == "corner" and Point() == nil, TipTrimDB.place)

local said = table.concat(SAY("cursor right"), "\n")
EXPECT("/trim cursor right: what you point at in the world shows right of the cursor",
  Point() == "ANCHOR_CURSOR_RIGHT", placed)
EXPECT("and it says so", said:find("right of the cursor", 1, true) ~= nil, said)
SAY("cursor left")
EXPECT("/trim cursor left", Point() == "ANCHOR_CURSOR_LEFT", placed)
SAY("cursor cursor")
EXPECT("/trim cursor cursor", Point() == "ANCHOR_CURSOR", placed)

FOCI = { CreateFrame("Frame") }
EXPECT("over the interface (a unit frame, a button) it stays where the game puts it", Point() == nil, placed)
FOCI = {}

OTHER = true
EXPECT("a tooltip another addon already placed stays there", Point() == nil, placed)
OTHER = false

ElvUI = { { private = { tooltip = { enable = true } } } }
EXPECT("with ElvUI's tooltip module on, ElvUI places it", Point() == nil, placed)
local note = table.concat(SAY("cursor right"), "\n")
EXPECT("and picking a cursor place says ElvUI places tooltips", note:find("ElvUI", 1, true) ~= nil, note)
ElvUI = nil

LeaPlusDB = { TipModEnable = "On", TooltipAnchorMenu = 2 }
EXPECT("with Leatrix Plus's tooltip anchor on, Leatrix places it", Point() == nil, placed)
LeaPlusDB.TooltipAnchorMenu = 1
EXPECT("Leatrix Plus with its anchor at None leaves it to TipTrim", Point() == "ANCHOR_CURSOR_RIGHT", placed)
LeaPlusDB = nil

SAY("off")
EXPECT("/trim off: TipTrim doesn't move tooltips either", Point() == nil, placed)
SAY("on")

local bad = table.concat(SAY("cursor sideways"), "\n")
EXPECT("an unknown place prints the usage", bad:find("usage", 1, true) ~= nil and TipTrimDB.place == "right", bad)
SAY("cursor corner")
EXPECT("/trim cursor corner: back in the game's corner", Point() == nil and TipTrimDB.place == "corner", placed)

-- MobInfo2's advice: its window followed the mouse at position 4 (left of it), so switching it to the game's
-- tooltip puts that tooltip left of the cursor too.
local advice
for _, a in ipairs(ns.ADVICE) do if a.id == "mobinfo2-gametooltip" then advice = a end end
local ok, extra = pcall(advice.fix)
EXPECT("the MobInfo2 advice switches MobInfo2 to the game's tooltip", ok and MobInfoConfig.UseGameTT == 1, extra)
EXPECT("and puts the tooltip where MobInfo2's window was", TipTrimDB.place == "left" and type(extra) == "string",
  TipTrimDB.place)
