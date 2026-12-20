-- Minimal WoW Forever (16001) API stubs: enough to load TipTrim and run its slash commands and settings logic.
-- Smoke scripts set STUB_VERSION and TipTrimDB as they need, call LOGIN(), then run slash commands with SAY().

-- Only events that exist on Forever: registering an unknown event throws in game and stops the file loading,
-- so the stub does the same.
KNOWN_EVENTS = { ADDON_LOADED = true, PLAYER_LOGIN = true, MODIFIER_STATE_CHANGED = true, PLAYER_LOGOUT = true,
  PLAYER_ENTERING_WORLD = true, PLAYER_REGEN_ENABLED = true }

-- Everything printed is kept in CHAT (one entry per print) as well as shown.
CHAT = {}
local realPrint = print
print = function(...)
  local parts = {}
  for i = 1, select("#", ...) do parts[#parts + 1] = tostring((select(i, ...))) end
  CHAT[#CHAT + 1] = table.concat(parts, " ")
  realPrint(...)
end

local frames = {}
local function stub(name)
  local o = { __name = name }
  return setmetatable(o, { __index = function(t, k)
    if k == "ProcessInfo" or k == "RefreshData" then return nil end -- the data system's fills: a test sets them
    return function(self, ...)
      local a = { ... }
      if k == "CreateTexture" or k == "CreateFontString" then return stub(name .. "." .. k) end
      if k == "GetText" then return rawget(t, "__text") end
      if k == "SetText" then rawset(t, "__text", a[1]); return end
      if k == "IsShown" or k == "IsVisible" then return rawget(t, "__shown") or false end
      if k == "Show" then rawset(t, "__shown", true); return end
      if k == "Hide" then rawset(t, "__shown", false); return end
      if k == "NumLines" then return rawget(t, "__lines") or 0 end
      if k == "GetName" then return name end
      if k == "GetNumPoints" then return rawget(t, "__points") or 0 end
      if k == "GetAnchorType" then return rawget(t, "__anchor") end
      if k == "SetScript" then rawset(t, "__s_" .. a[1], a[2]); return end
      if k == "HookScript" then
        local hooks = rawget(t, "__h_" .. a[1]) or {}
        hooks[#hooks + 1] = a[2]
        rawset(t, "__h_" .. a[1], hooks)
        return
      end
      if k == "GetScript" then return rawget(t, "__s_" .. a[1]) end
      if k == "RegisterEvent" then
        if not KNOWN_EVENTS[a[1]] then error("Frame:RegisterEvent(): Attempt to register unknown event \"" .. tostring(a[1]) .. "\"", 2) end
        local ev = rawget(t, "__ev") or {}; ev[a[1]] = true; rawset(t, "__ev", ev); return
      end
      if k == "UnregisterEvent" then local ev = rawget(t, "__ev"); if ev then ev[a[1]] = nil end return end
      return nil
    end
  end })
end

function CreateFrame(kind, name)
  local f = stub(name or kind)
  frames[#frames + 1] = f
  if name then _G[name] = f end
  return f
end

-- hooksecurefunc(table, "method", fn): fn runs after the method, with its arguments.
function hooksecurefunc(t, name, fn)
  if type(t) == "string" then -- hooksecurefunc("GlobalFunction", fn)
    local global, hook = t, name
    local orig = _G[global]
    if type(orig) ~= "function" then return end
    _G[global] = function(...)
      local r = { orig(...) }
      hook(...)
      return table.unpack(r)
    end
    return
  end
  local orig = t[name]
  rawset(t, name, function(...)
    local r = { orig(...) }
    fn(...)
    return table.unpack(r)
  end)
end

function FIRE(event, ...)
  for _, f in ipairs(frames) do
    local ev, fn = rawget(f, "__ev"), rawget(f, "__s_OnEvent")
    if ev and ev[event] and fn then
      local ok, err = xpcall(fn, debug.traceback, f, event, ...)
      if not ok then print("ERROR in " .. event .. ": " .. err) end
    end
  end
end

function CALL(label, fn, ...)
  if type(fn) ~= "function" then return print("ERROR " .. label .. ": not a function") end
  local ok, err = xpcall(fn, debug.traceback, ...)
  if not ok then print("ERROR " .. label .. ": " .. err) end
end
function EXPECT(label, cond, detail)
  print((cond and "ok    " or "FAIL  ") .. label .. ((not cond and detail) and (": " .. tostring(detail)) or ""))
end

-- C_Timer: callbacks queue up; RUN_TIMERS() drains them (including ones they add), like time passing.
local timers = {}
C_Timer = { After = function(_, fn) timers[#timers + 1] = fn end }
function RUN_TIMERS()
  local n = 0
  while #timers > 0 and n < 1000 do
    local fn = table.remove(timers, 1); n = n + 1
    local ok, err = xpcall(fn, debug.traceback)
    if not ok then print("ERROR in timer: " .. err) end
  end
end

-- The tooltips TipTrim tracks.
local TOOLTIPS = { "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2",
  "ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2" }
for _, name in ipairs(TOOLTIPS) do CreateFrame("GameTooltip", name) end
UIParent = CreateFrame("Frame", "UIParent")

-- The tooltip data system's fill, as the client runs it (SetBagItem, SetHyperlink, RefreshData...): ProcessInfo
-- clears the tooltip, adds the game's lines, runs the tooltip post calls (TipTrim's, then other addons', which add
-- lines and show it) and shows it. The stub's ProcessInfo does none of that itself: FILL(tip, fn) only runs fn inside
-- it, so whatever fn does (a post call, lines added, Shows) happens inside the fill, and TipTrim's hook on it runs as
-- fn returns. Lines a scenario adds before FILL are added outside the fill. Only a script that sets FILLS = true
-- before LOGIN() gives the tooltips a ProcessInfo (the smoke-*-fill.lua variants); without one FILL just runs fn, and
-- TipTrim tidies on each Show, as on a tooltip with no ProcessInfo.
FILLS = false
local function ProcessInfo(_, fn) fn() end
function FILL(tip, fn)
  if FILLS then tip:ProcessInfo(fn) else fn() end
end
-- Dev builds' pass log: the passes cause started (fill, show, later, refresh...), skips left out.
function PASSES(cause)
  local n = 0
  for _, line in ipairs(TipTrimDB and TipTrimDB.passLog or {}) do
    if line:find("^[%d.]+ %S+ " .. cause .. " %d") then n = n + 1 end
  end
  return n
end

local function no() return false end
IsControlKeyDown, IsAltKeyDown, IsShiftKeyDown = no, no, no
IsLeftControlKeyDown, IsRightControlKeyDown, IsLeftAltKeyDown, IsRightAltKeyDown = no, no, no, no
IsLeftShiftKeyDown, IsRightShiftKeyDown = no, no
NOW = 100 -- the frame's time: GetTime() is the same all through a frame
GetTime = function() return NOW end
GetFramerate = function() return 60 end
geterrorhandler = function() return function(err) print("ERROR " .. tostring(err)) end end
debugprofilestop = function() return os.clock() * 1000 end
StaticPopupDialogs = {}
StaticPopup_Show = function() end
SlashCmdList = {}
wipe = function(t) for k in pairs(t) do t[k] = nil end return t end
unpack = table.unpack

STUB_VERSION = "v0.2.0-1-gabc1234" -- a dev build (git describe output)
C_AddOns = {
  GetAddOnMetadata = function(_, key) return key == "Version" and STUB_VERSION or nil end,
  IsAddOnLoaded = function() return false end,
}

-- Globals TipTrim checks for on purpose; reading them while they're nil is fine.
local OPTIONAL = { TipTrimDB = true, canaccessvalue = true, issecretvalue = true, TooltipDataProcessor = true,
  Enum = true, debugstack = true, DELETE = true, CANCEL = true, MobInfoConfig = true,
  ITEM_DELTA_DESCRIPTION = true, ITEM_DELTA_MULTIPLE_COMPARISON_DESCRIPTION = true,
  ITEM_DELTA_DUAL_WIELD_COMPARISON_MAINHAND_DESCRIPTION = true,
  ITEM_DELTA_DUAL_WIELD_COMPARISON_OFFHAND_DESCRIPTION = true, PanelTemplates_SetTab = true,
  PanelTemplates_SetNumTabs = true, PanelTemplates_TabResize = true }
setmetatable(_G, { __index = function(_, k)
  if OPTIONAL[k] then return nil end
  if type(k) == "string" and k:find("Text[LR]%a+%d+$") then return nil end -- a tooltip line not made yet
  print("UNDEFINED global read: " .. tostring(k))
end })

function LOAD_ADDON()
  local ns = {}
  for _, f in ipairs(ADDON_FILES) do
    local chunk, err = load(f.src, "@" .. f.name)
    if not chunk then
      print("COMPILE ERROR " .. err)
    else
      local ok, e = xpcall(chunk, debug.traceback, ADDON_NAME, ns)
      if not ok then print("LOAD ERROR " .. f.name .. ": " .. e) end
    end
  end
  return ns
end

function LOGIN()
  if FILLS then -- before TipTrim hooks the tooltips
    for _, name in ipairs(TOOLTIPS) do rawset(_G[name], "ProcessInfo", ProcessInfo) end
  end
  local ns = LOAD_ADDON()
  FIRE("ADDON_LOADED", ADDON_NAME)
  FIRE("PLAYER_LOGIN")
  FIRE("PLAYER_ENTERING_WORLD")
  RUN_TIMERS()
  return ns
end

-- SAY("help"): runs /trim help and returns what it printed, one line per entry.
function SAY(msg)
  local before = #CHAT
  CALL("/trim " .. msg, SlashCmdList.TIPTRIM, msg)
  RUN_TIMERS()
  local said = {}
  for i = before + 1, #CHAT do said[#said + 1] = CHAT[i] end
  return said
end

-- SCRIPT(frame, "OnShow", ...): the frame's script runs, then the hooks added with HookScript, as the client does.
function SCRIPT(f, script, ...)
  local fns = { rawget(f, "__s_" .. script) }
  for _, hook in ipairs(rawget(f, "__h_" .. script) or {}) do fns[#fns + 1] = hook end
  for _, fn in ipairs(fns) do
    local ok, err = xpcall(fn, debug.traceback, f, ...)
    if not ok then print("ERROR in " .. script .. ": " .. err) end
  end
end

-- TICK(elapsed): every frame's OnUpdate script and hooks run once, as if one frame took that long.
function TICK(elapsed)
  for _, f in ipairs(frames) do SCRIPT(f, "OnUpdate", elapsed) end
end
