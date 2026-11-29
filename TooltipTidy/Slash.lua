-- Slash commands: /tidy and /tooltiptidy.
local _, ns = ...
local Print = ns.Print

-- A bare | in chat text is an escape code; show it literally.
local function Esc(t) return (tostring(t):gsub("|", "||")) end

local function OnOff(v) return v and "on" or "off" end

function ns.SetEnabled(v)
    ns.DB().enabled = v
    ns.RefreshAll()
    Print("tooltip tidying is " .. OnOff(v) .. ".")
end
function ns.Toggle() ns.SetEnabled(not ns.DB().enabled) end

local function Status()
    local db = ns.DB()
    Print(("tidying %s; repeats hidden %s; blank lines merged %s; key hint %s; chat log %s."):format(
        OnOff(db.enabled), OnOff(db.dedupe), OnOff(db.blanks), OnOff(db.hint), ns.ChatLevel()))
    for _, g in ipairs(ns.GROUPS) do
        print(("  %s: %s"):format(ns.GROUP_LABEL[g], ns.MODE_LABEL[db.modes[g]] or "?"))
    end
end

local function Dump()
    local last = ns.last
    if not last then Print("no item tooltip tidied yet: hover an item, then type /tidy dump."); return end
    Print(("last item tooltip, %d line(s) (the first %d are the game's own):"):format(#last.lines, last.protected or 1))
    for i, l in ipairs(last.lines) do
        print(("  %d. |cff888888%s|r  %s"):format(i, l[2], Esc(l[1])))
    end
end

local function Rules(arg)
    local db = ns.DB()
    local sub, rest = arg:match("^(%S*)%s*(.-)$")
    if sub == "add" then
        local group, text = rest:match("^(%S+)%s+(.+)$")
        if not (group and (ns.GROUP_LABEL[group] or group == "keep")) then
            Print("usage: /tidy rule add prices||alts||sources||keep <words in the line>"); return
        end
        db.rules[#db.rules + 1] = { group = group, text = text:lower() }
        Print(('rule %d: lines with "%s" are %s.'):format(#db.rules, Esc(text:lower()), group))
        ns.RefreshAll()
    elseif sub == "remove" then
        local n = tonumber(rest)
        if not (n and db.rules[n]) then Print("usage: /tidy rule remove <number from /tidy rules>"); return end
        table.remove(db.rules, n)
        Print("rule " .. n .. " removed.")
        ns.RefreshAll()
    else
        if #db.rules == 0 then Print("no rules of your own. /tidy rule add <group> <words> adds one."); return end
        Print("your rules (checked before the built-in ones):")
        for i, r in ipairs(db.rules) do print(('  %d. "%s" -> %s'):format(i, Esc(r.text), r.group)) end
    end
end

local function Help()
    Print("commands (/tidy or /tooltiptidy):")
    print("  /tidy on || off || toggle  - tidy tooltips or leave them alone (also a key binding)")
    print("  /tidy prices || alts || sources  always || shift || alt || ctrl || never  - when a group shows")
    print("  /tidy repeats || blanks || hint  on || off  - hide repeated lines, merge blank lines, show the key hint")
    print("  /tidy dump  - how each line of the last item tooltip was sorted (what was hidden and why)")
    print("  /tidy rules  ||  /tidy rule add <group> <words>  ||  /tidy rule remove <n>  - your own rules")
    print("  /tidy status  - the current settings")
    print("  /tidy settings  - open the settings window (also /tidy options)")
    print("  /tidy log off || basic || verbose  - chat logging; /tidy log shows it")
end

local FLAGS = { repeats = "dedupe", blanks = "blanks", hint = "hint" }

SLASH_TOOLTIPTIDY1 = "/tidy"
SLASH_TOOLTIPTIDY2 = "/tooltiptidy"
SlashCmdList.TOOLTIPTIDY = function(msg)
    local db = ns.DB()
    if not db then return end
    local raw = (msg or ""):match("^%s*(.-)%s*$")
    local cmd, arg = raw:match("^(%S*)%s*(.-)$")
    cmd = cmd:lower()
    local larg = arg:lower()
    if cmd == "" or cmd == "help" then Help()
    elseif cmd == "on" then ns.SetEnabled(true)
    elseif cmd == "off" then ns.SetEnabled(false)
    elseif cmd == "toggle" then ns.Toggle()
    elseif ns.GROUP_LABEL[cmd] then
        if ns.MODE_LABEL[larg] then
            db.modes[cmd] = larg
            ns.RefreshAll()
            Print(("%s: %s."):format(ns.GROUP_LABEL[cmd], ns.MODE_LABEL[larg]))
        else
            Print(("%s: %s. Choose always, shift, alt, ctrl or never."):format(ns.GROUP_LABEL[cmd], ns.MODE_LABEL[db.modes[cmd]]))
        end
    elseif FLAGS[cmd] then
        if larg == "on" or larg == "off" then
            db[FLAGS[cmd]] = larg == "on"
            ns.RefreshAll()
        end
        Print(cmd .. " is " .. OnOff(db[FLAGS[cmd]]) .. ".")
    elseif cmd == "dump" then Dump()
    elseif cmd == "rules" then Rules("")
    elseif cmd == "rule" then Rules(arg)
    elseif cmd == "status" then Status()
    elseif cmd == "settings" or cmd == "options" or cmd == "config" then
        if ns.OpenOptions then ns.OpenOptions() else Print("the settings window isn't in this build yet; /tidy status shows the settings.") end
    elseif cmd == "log" then
        if larg == "" then Print("chat log: " .. ns.ChatLevel() .. ".")
        elseif ns.SetChatLevel(larg) then Print("chat log: " .. ns.ChatLevel() .. ".")
        else Print("usage: /tidy log off || basic || verbose") end
    else
        Print("unknown command '" .. Esc(cmd) .. "'. /tidy help lists them.")
    end
end

-- Key bindings (Bindings.xml; the game loads it by itself, it isn't in the .toc).
BINDING_HEADER_TOOLTIPTIDY = "TooltipTidy"
BINDING_NAME_TOOLTIPTIDY_TOGGLE = "Tidy tooltips on / off"
BINDING_NAME_TOOLTIPTIDY_DUMP = "Show how the last item tooltip was sorted (in chat)"
function TooltipTidy_Toggle() if ns.DB() then ns.Toggle() end end
function TooltipTidy_Dump() if ns.DB() then Dump() end end
