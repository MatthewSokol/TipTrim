-- TooltipTidy: shared namespace, saved settings and chat logging. The features live in the files the
-- .toc lists after this one.
local ADDON_NAME, ns = ...
ns.ADDON_NAME = ADDON_NAME

-- The groups of lines that can wait for a modifier key, and when each one shows.
ns.GROUPS = { "prices", "alts", "sources" }
ns.GROUP_LABEL = { prices = "Prices", alts = "Alt counts", sources = "Sources & IDs" }
ns.MODES = { "always", "shift", "alt", "ctrl", "never" }
ns.MODE_LABEL = {
    always = "Always show", shift = "Hold Shift", alt = "Hold Alt", ctrl = "Hold Ctrl", never = "Never show",
}
ns.DEFAULTS = {
    enabled = true, -- tidy tooltips at all
    dedupe = true,  -- hide repeated lines (same text, or a second vendor price / item ID)
    blanks = true,  -- merge blank spacer lines
    hint = true,    -- one grey line naming the keys that show hidden groups
    modes = { prices = "shift", alts = "alt", sources = "ctrl" },
    rules = {},     -- your own rules: { group = "prices", text = "lowercase words" }
}

function ns.Print(msg) print("|cff33ff99TooltipTidy|r: " .. msg) end

-- Chat logging: off, basic or verbose (/tidy log, the settings dropdown). It limits logging only: replies to
-- what you typed, warnings and errors always print through ns.Print. Only an explicit choice is saved, so the
-- default follows the build: basic for a dev build (a git describe version, or the unfilled token), off for
-- a release.
local LOG_LEVEL = { off = 0, basic = 1, verbose = 2 }
ns.LOG_NAMES = { "off", "basic", "verbose" }
local GetMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
function ns.Version() return (GetMeta and GetMeta(ADDON_NAME, "Version")) or "" end
function ns.IsDevBuild(v)
    v = v or ns.Version()
    return v == "" or v == "dev" or v:find("@project%-version@") ~= nil or v:find("%-g%x+") ~= nil
        or v:find("dirty", 1, true) ~= nil
        or v:match("^%x%x%x%x%x%x%x+$") ~= nil -- a bare commit hash (no tags yet)
        or v:find("^candidate/") ~= nil
end
function ns.ChatLevel()
    local v = TooltipTidyDB and TooltipTidyDB.chatLog
    if LOG_LEVEL[v] then return v end
    return ns.IsDevBuild() and "basic" or "off"
end
-- level: "off" | "basic" | "verbose", or nil for the build's default. Returns false for an unknown level.
function ns.SetChatLevel(level)
    if level ~= nil and not LOG_LEVEL[level] then return false end
    TooltipTidyDB.chatLog = level
    return true
end
function ns.Log(level, msg)
    if LOG_LEVEL[ns.ChatLevel()] >= LOG_LEVEL[level] then ns.Print(msg) end
end

function ns.DB() return TooltipTidyDB end

-- Is a group's mode open right now (its key held, or "always")?
function ns.ModeOpen(mode)
    if mode == "always" or mode == nil then return true end
    if mode == "shift" then return IsShiftKeyDown() end
    if mode == "alt" then return IsAltKeyDown() end
    if mode == "ctrl" then return IsControlKeyDown() end
    return false -- "never"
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

ns.onLoad = {} -- functions other files add, run once the saved settings are loaded
local loader = CreateFrame("Frame")
loader:RegisterEvent("ADDON_LOADED")
loader:SetScript("OnEvent", function(self, _, name)
    if name ~= ADDON_NAME then return end
    self:UnregisterEvent("ADDON_LOADED")
    TooltipTidyDB = TooltipTidyDB or {}
    Merge(TooltipTidyDB, ns.DEFAULTS)
    for _, fn in ipairs(ns.onLoad) do fn() end
    ns.Log("basic", "loaded " .. ns.Version() .. ". Type /tidy for commands.")
end)
