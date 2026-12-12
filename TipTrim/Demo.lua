-- The demo tour: /trim demo walks through each feature in the real tooltip and settings window, with made-up
-- lines from made-up addons on a real item. While it runs, the settings are an in-memory copy of the starting
-- layout (ns.DB in Core.lua): nothing the tour or the player changes is saved, and the one thing TipTrim does
-- outside itself (switching another addon's setting) is refused (ns.CanAct). /reload or logging out ends it.
local _, ns = ...
local Print = ns.Print

local ITEM = 2589 -- Linen Cloth: a real item everyone knows; its lines below are made up
local OPTIONS = "TipTrimOptionsFrame"

-- The made-up addons' lines: { owner folder, left, right }. Each lands in the block its words say (Rules.lua).
local LINES = {
    { "DemoBags", "Sample Rogue", "Bags: 20" },
    { "DemoAltCount", "Total owned: 60" },
    { "DemoIDs", "Item ID: 2589" },
    { "DemoSources", "Dropped by: Demo Bandit" },
    { "DemoIDs", " " },
    { "DemoAuctions", "Market value", "1s 20c" },
    { "DemoPrices", "Min buyout", "1s 5c" },
    { "DemoPrices", "Vendor sell price", "13c" },
    { "DemoAuctions", "Sells for", "13c" },
    { "DemoAuctions", " " },
    { "DemoCrafts", "Used in: Linen Bandage, Brown Linen Vest" },
}
ns.DEMO_LINES = LINES

-- One step per feature, in the README's order. at: the frame the step shows ("tip", "options", both, or none).
local STEPS = {
    { name = "item", at = "tip", lines = {
        "A real item tooltip, filled by made-up addons. With no key held you see the game's own lines and how many you own.",
        "The grey keys beside the item's name are the ones that show more.",
    } },
    { name = "keys", at = "tip", lines = {
        "Hold Ctrl for IDs, Alt for drop sources, Shift for prices; let go and they hide again.",
        "Left and right keys start linked: either side shows both lists.",
    } },
    { name = "layout", at = "options", tab = 1, lines = {
        "The settings window (/trim): 16 blocks of lines, each on a key. Drag a block to another key, or onto Always shown or Never shown.",
        "Untick a key's link box to give its left and right side their own blocks. Nothing you change in the tour is saved.",
    } },
    { name = "custom", at = "options", tab = 1, lines = {
        "Right-click a block to edit its words: a line containing any of them joins that block.",
        "New block makes a block of your own; give it a few words and drag it to a key.",
    } },
    { name = "dupes", at = "options", tip = true, tab = 3, lines = {
        "The Duplicates tab: which addons add lines to each block. Two made-up addons both add Auction prices here.",
        "Untick one, then hold Shift over the demo tooltip: its lines are gone, the other's stay.",
    } },
    { name = "repeats", at = "tip", lines = {
        "Hold Shift: two addons' vendor prices show once, and the blank lines between addons are merged.",
        "Hidden lines leave no gaps, whatever key you hold.",
    } },
    { name = "mobs", lines = {
        "Mob tooltips too: point at a mob and its kill counts, XP and drops (MobInfo2) wait for Alt; your quest progress stays.",
        "Comparison tooltips of the gear you wear are trimmed the same way; the game's stat changes always stay.",
    } },
    { name = "start", lines = {
        "That's the tour. Hover any item: your own tooltips are trimmed. /trim opens the settings, /trim help lists the commands.",
        "Type /trim demo to see this tour again.",
    } },
}
ns.DEMO_STEPS = STEPS

local current, panel, tip, openedOptions = 0, nil, nil, false
local markers = {}

-- A red DEMO label, shown while the tour runs (hidden in the dev-only screenshot mode, DemoShots.lua).
local function Marker(parent, point, relPoint, x, y)
    local fs = parent:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    fs:SetPoint(point, parent, relPoint, x, y)
    fs:SetText("|cffff4040DEMO|r")
    markers[#markers + 1] = fs
    fs:SetShown(ns.demo and not ns.demoShots)
    return fs
end
function ns.DemoMarkers()
    for _, m in ipairs(markers) do m:SetShown(ns.demo and not ns.demoShots) end
end
ns.onBuild = ns.onBuild or {}
table.insert(ns.onBuild, function(f) Marker(f, "TOP", "TOP", 0, -14) end)

-- The settings the tour uses: the starting layout, in memory only, with your chat-logging choice.
local function Copy(t)
    local c = {}
    for k, v in pairs(t) do c[k] = type(v) == "table" and Copy(v) or v end
    return c
end
local function DemoSettings()
    local db = Copy(ns.DEFAULTS)
    db.version, db.chatLogMigrated, db.chatLog = ns.DB_VERSION, true, TipTrimDB and TipTrimDB.chatLog
    return db
end

local function Tooltip()
    if tip then return tip end
    tip = CreateFrame("GameTooltip", "TipTrimDemoTooltip", UIParent, "GameTooltipTemplate")
    ns.TrackTooltip(tip)
    local tag = CreateFrame("Frame", nil, tip) -- a child frame, so the marker isn't one of the tooltip's own regions
    tag:SetSize(1, 1)
    tag:SetPoint("BOTTOMLEFT", tip, "TOPLEFT", 6, 4)
    Marker(tag, "BOTTOMLEFT", "BOTTOMLEFT", 0, 0)
    return tip
end

-- The item, then the made-up lines, each owned by its made-up addon, then Show: TipTrim tidies it as any tooltip.
local function Fill()
    local t = Tooltip()
    t:SetOwner(UIParent, "ANCHOR_NONE")
    t:ClearAllPoints()
    t:SetPoint("LEFT", UIParent, "LEFT", 60, 80)
    t:SetItemByID(ITEM)
    for _, l in ipairs(LINES) do
        if l[3] then t:AddDoubleLine(l[2], l[3], 0.6, 0.8, 1, 1, 1, 1) else t:AddLine(l[2], 0.6, 0.8, 1) end
        ns.SetLineOwner(t, t:NumLines(), l[1])
    end
    t:Show()
end
local function ShowTooltip()
    local ItemMixin = rawget(_G, "Item")
    if ItemMixin and ItemMixin.CreateFromItemID then -- the item may not be in the cache yet
        local item = ItemMixin:CreateFromItemID(ITEM)
        item:ContinueOnItemLoad(function() if ns.demo then Fill() end end)
    else
        Fill()
    end
end

-- The tour panel, in the settings window's style: the step's lines, Back, Next, End tour and the step count.
-- It sits beside the right edge of the frame the step shows (top center for none) until you drag it.
local function Panel()
    if panel then return panel end
    local p = CreateFrame("Frame", "TipTrimTourPanel", UIParent, "BackdropTemplate")
    p:SetSize(300, 150)
    p:SetFrameStrata("FULLSCREEN_DIALOG")
    p:SetMovable(true)
    p:EnableMouse(true)
    p:SetClampedToScreen(true)
    p:RegisterForDrag("LeftButton")
    p:SetScript("OnDragStart", p.StartMoving)
    p:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); self.moved = true end)
    p:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 14,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    p:SetBackdropColor(0.05, 0.05, 0.05, 0.97)
    p:SetBackdropBorderColor(0.7, 0.7, 0.7, 1)
    local title = p:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    title:SetPoint("TOPLEFT", 12, -10)
    title:SetText("TipTrim tour")
    Marker(p, "TOP", "TOP", 0, -8)
    p.count = p:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    p.count:SetPoint("TOPRIGHT", -12, -10)
    p.text = p:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    p.text:SetPoint("TOPLEFT", 12, -32)
    p.text:SetWidth(276)
    p.text:SetJustifyH("LEFT")
    p.text:SetSpacing(2)
    local function Button(label, x, onClick)
        local b = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
        b:SetSize(84, 22)
        b:SetPoint("BOTTOMLEFT", x, 10)
        b:SetText(label)
        b:SetScript("OnClick", onClick)
        return b
    end
    p.back = Button("Back", 12, function() ns.DemoGo(current - 1) end)
    p.next = Button("Next", 108, function() ns.DemoGo(current + 1) end)
    Button("End tour", 204, function() ns.DemoStop() end)
    panel = p
    return p
end

local function Place(p, anchor)
    if p.moved then return end -- you dragged it: it stays where you put it
    p:ClearAllPoints()
    if anchor then
        p:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 8, 0)
    else
        p:SetPoint("TOP", UIParent, "TOP", 0, -120)
    end
end

-- Show step i: its frames, the panel beside them, and its lines in the panel and in chat (always printed:
-- you asked for the tour).
function ns.DemoGo(i)
    if not ns.demo then return end
    if i < 1 or i > #STEPS then return end
    current = i
    local step = STEPS[i]
    local wantTip = step.at == "tip" or step.tip
    if wantTip then ShowTooltip() elseif tip then tip:Hide() end
    local options = rawget(_G, OPTIONS)
    if step.at == "options" then
        if not (options and options:IsShown()) then ns.OpenOptions(); openedOptions = true end
        options = rawget(_G, OPTIONS)
        ns.ShowTab(step.tab or 1)
    elseif options and options:IsShown() and openedOptions then
        options:Hide()
    end
    local p = Panel()
    Place(p, step.at == "tip" and Tooltip() or step.at == "options" and options or nil)
    p.count:SetText(("%d/%d"):format(i, #STEPS))
    p.text:SetText(table.concat(step.lines, "\n\n"))
    p:SetHeight(math.max(120, (p.text:GetStringHeight() or 0) + 76))
    p.back:SetEnabled(i > 1)
    p.next:SetEnabled(i < #STEPS)
    p:Show()
    ns.DemoMarkers()
    for k, line in ipairs(step.lines) do
        Print((k == 1 and ("tour %d/%d: "):format(i, #STEPS) or "") .. line)
    end
end

function ns.DemoStart(name)
    local first = 1
    if name then
        first = nil
        for i, s in ipairs(STEPS) do if s.name == name then first = i end end
        if not first then
            Print(("no tour step '%s'. /trim demo list names them."):format(name))
            return
        end
    end
    if not ns.demo then
        ns.demo, ns.demoDB = true, DemoSettings()
        openedOptions = false
        if panel then panel.moved = nil end
        ns.Changed() -- the tooltips and an open settings window show the tour's settings
    end
    ns.DemoGo(first)
end

function ns.DemoStop()
    if not ns.demo then Print("the tour isn't running. /trim demo starts it."); return end
    ns.demo, ns.demoDB, ns.demoShots = nil, nil, nil
    if tip then tip:Hide() end
    if panel then panel:Hide() end
    local options = rawget(_G, OPTIONS)
    if options and options:IsShown() and openedOptions then options:Hide() end
    ns.DemoMarkers()
    ns.Changed() -- your own settings again
    Print("tour ended; your own settings are back, as they were. /trim demo runs it again.")
end

-- /trim demo [next || back || off || list || <step>]
function ns.DemoCommand(arg)
    arg = (arg or ""):lower()
    if arg == "" then ns.DemoStart()
    elseif arg == "next" or arg == "back" then
        if not ns.demo then Print("the tour isn't running. /trim demo starts it."); return end
        ns.DemoGo(current + (arg == "next" and 1 or -1))
    elseif arg == "off" or arg == "end" or arg == "stop" then ns.DemoStop()
    elseif arg == "list" then
        local names = {}
        for _, s in ipairs(STEPS) do names[#names + 1] = s.name end
        Print("tour steps: " .. table.concat(names, ", ") .. " (/trim demo <step> jumps to one).")
    elseif arg == "shots" and ns.DemoShots then ns.DemoShots()
    else ns.DemoStart(arg) end
end
