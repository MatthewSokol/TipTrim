-- TipTrim: shared namespace, saved settings, the key layout and chat logging. The features live in the files
-- the .toc lists after this one.
local ADDON_NAME, ns = ...
ns.ADDON_NAME = ADDON_NAME

-- Where a block of lines lives: under one of six modifier keys (each side of Ctrl, Alt and Shift on its own),
-- always shown, or never shown. Rules.lua lists the blocks and the slot each one starts in.
ns.KEYS = { "ctrl", "alt", "shift" } -- the layout window's rows, top to bottom
ns.KEY_LABEL = { ctrl = "Ctrl", alt = "Alt", shift = "Shift" }
ns.SIDES = { ctrl = { "lctrl", "rctrl" }, alt = { "lalt", "ralt" }, shift = { "lshift", "rshift" } }
ns.SLOTS = { "lctrl", "rctrl", "lalt", "ralt", "lshift", "rshift", "always", "never" }
ns.SLOT_LABEL = {
    lctrl = "Left Ctrl", rctrl = "Right Ctrl", lalt = "Left Alt", ralt = "Right Alt",
    lshift = "Left Shift", rshift = "Right Shift", always = "Always shown", never = "Never shown",
}
ns.SLOT_SHORT = { lctrl = "LCtrl", rctrl = "RCtrl", lalt = "LAlt", ralt = "RAlt", lshift = "LShift", rshift = "RShift" }
ns.KEY_OF = { lctrl = "ctrl", rctrl = "ctrl", lalt = "alt", ralt = "alt", lshift = "shift", rshift = "shift" }

ns.DB_VERSION = 2
ns.DEFAULTS = {
    enabled = true, -- tidy tooltips at all
    dedupe = true,  -- hide repeated lines (same text, or a second vendor price / item ID)
    blanks = true,  -- merge blank spacer lines
    hint = true,    -- grey key names beside the item's name: the keys that would show more
    place = "corner", -- the tooltip for what you point at in the world: corner (the game's place), cursor, left, right
    layout = {},    -- block id -> slot, for each block moved from the slot it starts in
    linked = { ctrl = true, alt = true, shift = true }, -- the left and right key act as one
    words = {},     -- block id -> { your own words, lowercase }, checked before TipTrim's own words
    custom = {},    -- your own blocks, in the order made: { id = "notes", label = "Notes", slot = "never" }
    ignoredAdvice = {}, -- advice id -> true: "Don't ask again" on a suggestion about another addon's settings
    muted = {},     -- block id -> { addon folder = true }: that addon's lines in that block are never shown
    seen = {},      -- block id -> { addon folder = { sample = "a line" } }: who adds lines where (Duplicates tab)
}

function ns.Print(msg) print("|cff33ff99TipTrim|r: " .. msg) end

-- Chat logging: off, basic or verbose (/trim log, the settings dropdown). It limits logging only: replies to
-- what you typed, warnings and errors always print through ns.Print. Off unless you choose otherwise, on every
-- build; your choice is saved and never reset.
local LOG_LEVEL = { off = 0, basic = 1, verbose = 2 }
ns.LOG_NAMES = { "off", "basic", "verbose" }
local GetMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
function ns.Version() return (GetMeta and GetMeta(ADDON_NAME, "Version")) or "" end
-- Only a clean release tag is a release: 1.2.0 or v1.2.0. Anything else (git describe output, a bare hash,
-- candidate/..., dev, "", the unfilled @project-version@, or a -beta suffix) is a dev build.
function ns.IsDevBuild(v)
    v = v or ns.Version()
    return v:match("^v?%d+%.%d+%.%d+$") == nil
end

-- Once: an existing dev install with no saved choice keeps the basic it showed under the old dev-build
-- default. fresh: the saved settings were nil at load (a new install), which starts at off.
local function MigrateChatLevel(db, fresh)
    if db.chatLogMigrated then return end
    if not fresh and db.chatLog == nil and ns.IsDevBuild() then db.chatLog = "basic" end
    db.chatLogMigrated = true
end
function ns.ChatLevel()
    local db = ns.DB()
    local v = db and db.chatLog
    if LOG_LEVEL[v] then return v end
    return "off"
end
-- level: "off" | "basic" | "verbose", or nil for the build's default. Returns false for an unknown level.
function ns.SetChatLevel(level)
    if level ~= nil and not LOG_LEVEL[level] then return false end
    ns.DB().chatLog = level
    return true
end
function ns.Log(level, msg)
    if LOG_LEVEL[ns.ChatLevel()] >= LOG_LEVEL[level] then ns.Print(msg) end
end

-- The settings every file reads and writes. During the demo tour (Demo.lua) they're an in-memory copy, so
-- nothing the tour or the player changes then is saved; ending the tour puts the real ones back.
function ns.DB() return ns.demoDB or TipTrimDB end

-- The one guard for anything that acts outside TipTrim's own tooltips and window (changing another addon's
-- settings): refused while the demo tour runs. TipTrim never spends gold or acts on the world.
function ns.CanAct(what)
    if ns.demo then
        ns.Print("Not in demo mode: " .. what .. ". End the tour first (/trim demo off).")
        return false
    end
    return true
end

-- Is the key for a slot held right now? A linked key counts either side. Where the client can't tell the
-- sides apart, either side counts too.
local KEY_DOWN = { ctrl = IsControlKeyDown, alt = IsAltKeyDown, shift = IsShiftKeyDown }
local SIDE_DOWN = {
    lctrl = IsLeftControlKeyDown, rctrl = IsRightControlKeyDown,
    lalt = IsLeftAltKeyDown, ralt = IsRightAltKeyDown,
    lshift = IsLeftShiftKeyDown, rshift = IsRightShiftKeyDown,
}
function ns.SlotDown(slot)
    if slot == "always" then return true end
    local key = ns.KEY_OF[slot]
    if not key then return false end -- "never"
    if ns.DB().linked[key] or not SIDE_DOWN[slot] then return KEY_DOWN[key]() and true or false end
    return SIDE_DOWN[slot]() and true or false
end

-- The keys that show a slot's blocks, for tooltips and the hint: "Left Ctrl", or "Left or Right Ctrl" when the
-- two are linked.
function ns.SlotKeys(slot, short)
    local key = ns.KEY_OF[slot]
    if not key then return ns.SLOT_LABEL[slot] end
    if ns.DB().linked[key] then return short and ns.KEY_LABEL[key] or ("Left or Right " .. ns.KEY_LABEL[key]) end
    return short and ns.SLOT_SHORT[slot] or ns.SLOT_LABEL[slot]
end

-- Fill in missing settings without touching the ones already saved.
local function Merge(dst, src)
    for k, v in pairs(src) do
        if type(v) == "table" then
            if type(dst[k]) ~= "table" then dst[k] = {} end
            Merge(dst[k], v)
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
end

-- Version 1 had three groups on Shift, Alt and Ctrl. Version 2 sorts lines into finer
-- blocks on six keys and starts with every block hidden, like the game's own tooltip: the old group settings
-- are dropped, and your own words move to the block that took over their group.
local V1_GROUP = { prices = "auction", alts = "owned", sources = "sources" }
local function Migrate(db)
    if (db.version or 1) >= ns.DB_VERSION then return end
    if type(db.rules) == "table" then
        db.words = type(db.words) == "table" and db.words or {}
        for _, r in ipairs(db.rules) do
            local id = V1_GROUP[r.group]
            if r.group == "keep" then -- words you never wanted hidden: a block of their own, always shown
                db.custom = type(db.custom) == "table" and db.custom or {}
                if not db.keptMade then
                    table.insert(db.custom, { id = "kept", label = "Kept lines", slot = "always" })
                    db.keptMade = true
                end
                id = "kept"
            end
            if id and type(r.text) == "string" then
                db.words[id] = db.words[id] or {}
                table.insert(db.words[id], r.text)
            end
        end
    end
    db.rules, db.modes, db.hint, db.keptMade = nil, nil, nil, nil
    db.version = ns.DB_VERSION
end

ns.onLoad = {} -- functions other files add, run once the saved settings are loaded
local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, name)
    if name ~= ADDON_NAME then return end
    self:UnregisterEvent("ADDON_LOADED")
    local fresh = TipTrimDB == nil
    ns.freshInstall = fresh -- the welcome popup (WhatsNew.lua)
    TipTrimDB = TipTrimDB or {}
    MigrateChatLevel(TipTrimDB, fresh)
    Migrate(TipTrimDB)
    Merge(TipTrimDB, ns.DEFAULTS)
    TipTrimDB.geoLog = nil -- an old dev diagnostic
    if type(TipTrimDB.exp) ~= "table" then TipTrimDB.exp = nil end -- test builds' /trim exp: a broken value is dropped
    for _, fn in ipairs(ns.onLoad) do fn() end
    ns.Log("basic", "loaded " .. ns.Version() .. ". Type /trim for commands.")
end)
