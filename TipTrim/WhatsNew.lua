-- Welcome and What's new: one small window, once, after a fresh install (Welcome) or an update with highlights
-- since the version you last saw (What's new), each with Take the tour (the demo, Demo.lua) and Close.
-- /trim whatsnew shows it again. The version seen is saved as lastSeenVersion when the window closes.
local _, ns = ...

-- Highlights, newest first: one short line in player words per changelog bullet worth telling (its bold lead),
-- at most three per version. A fix-only patch adds none. tools/smoke-whatsnew.lua checks the table.
ns.WhatsNew = {
    { v = "1.0.0",
        "/trim perf: the time TipTrim's work and the redraw it asks for took since login or reload.",
        "LagLens sees TipTrim: its timeline shows TipTrim's share (LagLens 1.0.0 or later).",
        "Smoother Shift sweeps: moving over bag gear with Shift held costs fewer frames.",
    },
    { v = "0.3.0",
        "A demo tour: /trim demo shows every feature in about two minutes.",
        "Tooltip position: mobs and players can show their tooltip at the cursor (settings).",
        "Fixed: small text on tooltip lines, and Questie quest lines waiting for Alt.",
    },
}
-- Installs from before this window existed saved no version: they've seen everything up to this one.
local BEFORE = "0.2.1"
local MAX_LINES = 8

-- "1.2.3" (also from v1.2.3, 1.2.3-beta or v1.2.3-4-gabc1234) as three numbers, or nil.
function ns.ParseVersion(v)
    local a, b, c = tostring(v or ""):match("(%d+)%.(%d+)%.(%d+)")
    if not a then return nil end
    return { tonumber(a), tonumber(b), tonumber(c) }
end
-- -1, 0 or 1; a version that can't be read counts as 0.0.0.
function ns.CompareVersions(x, y)
    local a, b = ns.ParseVersion(x) or { 0, 0, 0 }, ns.ParseVersion(y) or { 0, 0, 0 }
    for i = 1, 3 do
        if a[i] ~= b[i] then return a[i] < b[i] and -1 or 1 end
    end
    return 0
end

-- The entries newer than last. A release build shows none newer than itself; a dev build (git describe, its
-- X.Y.Z is the last tag) shows them all, so a test install sees the highlights it's testing.
function ns.WhatsNewSince(last)
    local running, list = ns.Version(), {}
    for _, e in ipairs(ns.WhatsNew) do
        if ns.CompareVersions(e.v, last) > 0 and (ns.IsDevBuild(running) or ns.CompareVersions(e.v, running) <= 0) then
            list[#list + 1] = e
        end
    end
    return list
end

-- The window's text for a list of entries: each version's lines, newest first, at most MAX_LINES in all.
function ns.WhatsNewText(list)
    local out, n, more = {}, 0, false
    for _, e in ipairs(list) do
        if n >= MAX_LINES then more = true; break end
        out[#out + 1] = "|cffffd100" .. e.v .. "|r"
        for _, line in ipairs(e) do
            if n >= MAX_LINES then more = true; break end
            out[#out + 1] = "- " .. line
            n = n + 1
        end
    end
    if more then out[#out + 1] = "and more: see the changelog." end
    return table.concat(out, "\n")
end

-- What to show at login: "welcome", "whatsnew" (with its entries), or nil (and the version is saved as seen).
local shownNewest
function ns.WhatsNewDue()
    local db = TipTrimDB
    if not db then return nil end
    if ns.freshInstall then return "welcome" end
    local list = ns.WhatsNewSince(db.lastSeenVersion or BEFORE)
    if #list > 0 then return "whatsnew", list end
    ns.WhatsNewSeen()
    return nil
end
-- Saved once the window closes: the running version, or the newest highlight shown if that's newer (dev builds).
function ns.WhatsNewSeen()
    local db = TipTrimDB
    if not db or ns.demo then return end -- the tour never writes saved data
    local seen = (ns.Version():match("%d+%.%d+%.%d+")) or BEFORE
    local newest = ns.WhatsNew[1] and ns.WhatsNew[1].v
    if newest and ns.CompareVersions(newest, seen) > 0 and ns.IsDevBuild() then seen = newest end
    if shownNewest and ns.CompareVersions(shownNewest, seen) > 0 then seen = shownNewest end
    if ns.CompareVersions(seen, db.lastSeenVersion) >= 0 then db.lastSeenVersion = seen end
end

-- The window, in the settings window's style.
local frame
local function Build()
    local f = CreateFrame("Frame", "TipTrimWhatsNewFrame", UIParent, "BackdropTemplate")
    f:SetSize(380, 200)
    f:SetPoint("CENTER", 0, 120)
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:SetClampedToScreen(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 14,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    f:SetBackdropColor(0.05, 0.05, 0.05, 0.97)
    f:SetBackdropBorderColor(0.7, 0.7, 0.7, 1)
    local special = rawget(_G, "UISpecialFrames")
    if type(special) == "table" then table.insert(special, "TipTrimWhatsNewFrame") end -- Esc closes it
    local icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetSize(28, 28)
    icon:SetPoint("TOPLEFT", 12, -10)
    icon:SetTexture("Interface\\AddOns\\TipTrim\\Media\\Icon")
    f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    f.title:SetPoint("LEFT", icon, "RIGHT", 8, 0)
    f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.text:SetPoint("TOPLEFT", 16, -48)
    f.text:SetWidth(348)
    f.text:SetJustifyH("LEFT")
    f.text:SetSpacing(3)
    local function Button(label, x, onClick)
        local b = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
        b:SetSize(120, 24)
        b:SetPoint("BOTTOMLEFT", x, 14)
        b:SetText(label)
        b:SetScript("OnClick", ns.OwnScript(onClick)) -- TipTrim's own frame: the profiler charges it, not LagLens.Time
        return b
    end
    Button("Take the tour", 16, function()
        f:Hide()
        ns.DemoStart()
    end)
    Button("Close", 144, function() f:Hide() end)
    f:SetScript("OnHide", function()
        ns.WhatsNewSeen()
        local after = ns.afterPopup
        ns.afterPopup = nil
        if after then C_Timer.After(1, after) end
    end)
    f:Hide()
    return f
end

function ns.PopupShown() return frame ~= nil and frame:IsShown() end

-- kind: "welcome" or "whatsnew" (with list).
function ns.ShowWhatsNew(kind, list)
    frame = frame or Build()
    local version = ns.Version():match("%d+%.%d+%.%d+") or ns.Version()
    -- Titled with the newest entry shown when that is newer: a dev build is named after its last tag, but shows the
    -- coming version's lines. A release keeps its own number (it never shows a newer entry). Welcome shows none, so a
    -- dev build names it after the newest entry it has.
    local ahead = list and list[1] and list[1].v
    if not ahead and ns.IsDevBuild() then ahead = ns.WhatsNew[1] and ns.WhatsNew[1].v end
    if ahead and ns.CompareVersions(ahead, version) > 0 then version = ahead end
    local text
    if kind == "welcome" then
        frame.title:SetText("Welcome to TipTrim " .. version)
        text = "TipTrim gives you back the game's own clean item tooltip: the lines your addons add wait for "
            .. "Ctrl, Alt or Shift.\n\nType /trim for the settings, or take the two-minute tour."
    else
        shownNewest = list[1] and list[1].v
        frame.title:SetText("What's new in TipTrim " .. version)
        text = ns.WhatsNewText(list)
    end
    frame.text:SetText(text)
    frame:SetHeight(math.max(160, (frame.text:GetStringHeight() or 0) + 100))
    frame:Show()
end

-- /trim whatsnew: the latest highlights, whatever you've seen.
function ns.WhatsNewCommand()
    if #ns.WhatsNew == 0 then ns.Print("nothing new to show."); return end
    ns.ShowWhatsNew("whatsnew", ns.WhatsNewSince("0.0.0"))
end

-- At login, once things settle; never in combat.
local function Offer()
    local kind, list = ns.WhatsNewDue()
    if kind then ns.ShowWhatsNew(kind, list) end
end
local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:SetScript("OnEvent", function(self, event)
    if event == "PLAYER_ENTERING_WORLD" then
        self:UnregisterEvent("PLAYER_ENTERING_WORLD")
        C_Timer.After(3, function()
            local combat = rawget(_G, "InCombatLockdown")
            if combat and combat() then self:RegisterEvent("PLAYER_REGEN_ENABLED") else Offer() end
        end)
    elseif event == "PLAYER_REGEN_ENABLED" then
        self:UnregisterEvent("PLAYER_REGEN_ENABLED")
        Offer()
    end
end)
