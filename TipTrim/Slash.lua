-- Slash commands: /trim and /tiptrim.
local _, ns = ...
local Print = ns.Print

-- A bare | in chat text is an escape code; show it literally.
local function Esc(t) return (tostring(t):gsub("|", "||")) end

local function OnOff(v) return v and "on" or "off" end

function ns.SetEnabled(v)
    ns.DB().enabled = v
    ns.Changed() -- the tooltips showing, and an open settings window
    Print("tooltip tidying is " .. OnOff(v) .. ".")
end
function ns.Toggle() ns.SetEnabled(not ns.DB().enabled) end

-- Slot names you can type: lctrl ... rshift, always, never; ctrl, alt and shift mean the left key.
local SLOT_ALIAS = { ctrl = "lctrl", alt = "lalt", shift = "lshift", show = "always", hide = "never", off = "never" }
local function FindSlot(word)
    word = (word or ""):lower()
    word = SLOT_ALIAS[word] or word
    return ns.SLOT_LABEL[word] and word or nil
end

-- The layout, slot by slot: "Left Ctrl: System IDs (ids), Item details (details)".
local function Blocks()
    local db = ns.DB()
    Print(("tidying %s; repeats hidden %s; blank lines merged %s; key hint %s; chat log %s."):format(
        OnOff(db.enabled), OnOff(db.dedupe), OnOff(db.blanks), OnOff(db.hint), ns.ChatLevel()))
    for _, slot in ipairs(ns.SLOTS) do
        local names = {}
        for _, b in ipairs(ns.AllBlocks()) do
            if ns.SlotOf(b.id) == slot then names[#names + 1] = ("%s (%s)"):format(b.label, b.id) end
        end
        local key = ns.KEY_OF[slot]
        local linked = key and db.linked[key] and " |cff888888(linked: either side)|r" or ""
        print(("  %s%s: %s"):format(ns.SLOT_LABEL[slot], linked, #names > 0 and table.concat(names, ", ") or "-"))
    end
end

local function Dump()
    local last = ns.LastDump()
    if not last then Print("no item tooltip tidied yet: hover an item, then type /trim dump."); return end
    Print(("last item tooltip, %d line(s) (the first %d are the game's own), tidied %d time(s):"):format(
        #last.lines, last.protected or 1, last.passes or 0))
    for i, l in ipairs(last.lines) do
        print(("  %d. |cff888888%s|r  %s"):format(i, l[2], Esc(l[1])))
    end
end

-- /trim perf: what TipTrim's work and the redraw it asks for cost since login, or since /trim perf reset. A pass's
-- time takes in the Show it calls, so the game's relayout and other addons' Show hooks are in it; work nested in it
-- (a comparison refilled and tidied) counts as its own kind. The kinds add up to the time in all.
local function Ago(s)
    s = math.floor(s + 0.5)
    if s < 60 then return s .. " s" end
    if s < 3600 then return ("%d min %d s"):format(math.floor(s / 60), s % 60) end
    return ("%d h %d min"):format(math.floor(s / 3600), math.floor(s % 3600 / 60))
end
local function Each(ms, n)
    if n < 1 then return ms > 0 and ("%.2f ms"):format(ms) or "none" end -- a flush that found nothing to tidy has ms
    return n == 1 and ("%.2f ms"):format(ms) or ("%.2f ms each"):format(ms / n)
end
local function Count(n, one, many) return ("%d %s"):format(n, n == 1 and one or many) end
local function Times(n) return n == 1 and "once" or n == 2 and "twice" or n .. " times" end
-- The report's lines, its heading first, from d (what ns.PerfReport returns, Tidy.lua) and off (the tooltips tidied
-- on every Show again, ns.FillsOff; nil for none). It reads nothing else: the tour's perf step (Demo.lua) gives it
-- made-up numbers, so its sample is always what /trim perf prints.
function ns.PerfLines(d, off)
    local lines = {}
    local function Add(text) lines[#lines + 1] = text end
    Add(("TipTrim's work and the redraw it asks for (other addons' tooltip hooks run then too), in the last %s:"
        .. " %.1f ms in all, %.2f ms a second."):format(Ago(d.secs), d.ms, d.secs > 0 and d.ms / d.secs or 0))
    Add(("tooltips tidied %s: %s, and %s showing them again at their new size."):format(Times(d.passes),
        Each(d.passMs, d.passes), Each(d.showMs, d.passes)))
    Add(("%s (%s), %s (%s), %s (%s); %s (%.1f ms)."):format(Count(d.resets, "refill undone", "refills undone"),
        Each(d.resetMs, d.resets), Count(d.items, "new item read", "new items read"), Each(d.itemMs, d.items),
        Count(d.hides, "hidden tooltip put back", "hidden tooltips put back"), Each(d.hideMs, d.hides),
        Count(d.owners, "late line's addon found", "late lines' addons found"), d.ownerMs))
    Add(("a tooltip waited %s, to be tidied in one go; it was tidy already %s."):format(Times(d.deferred),
        Times(d.skips)))
    if (d.capped or 0) > 0 then -- a burst of refills in one frame: tidied once at its end
        Add(("%s waited for the frame's end: their tooltip was refilled more than 3 times in it."):format(
            Count(d.capped, "Show", "Shows")))
    end
    if d.held > 0 or d.unclosed > 0 then -- the waits inside an item fill, and fills that never reported their end
        Add(("%s inside item fills waited for the fill's end; %s never reported %s end."):format(
            Count(d.held, "Show", "Shows"), Count(d.unclosed, "fill", "fills"), d.unclosed == 1 and "its" or "their"))
    end
    if off and off ~= "" then Add("tidied on every Show again (3 fills in a row never ended): " .. off .. ".") end
    if d.passSecs == 1 then
        Add(("1 second had tidying in it: %.1f ms of tidying."):format(d.passMs + d.showMs))
    elseif d.passSecs > 1 then
        Add(("%d seconds had tidying in them: %.1f ms of tidying in each."):format(d.passSecs,
            (d.passMs + d.showMs) / d.passSecs))
    end
    if d.worstMs then
        Add(("worst frame: %.1f ms, tooltips tidied %s in it, %s ago."):format(d.worstMs, Times(d.worstPasses),
            Ago(d.worstAgo)))
    end
    Add("a frame at 60 fps is 16.7 ms. /trim perf reset counts afresh.")
    return lines
end
local function Perf(arg)
    if arg == "reset" then
        ns.PerfReport(true)
        Print("counting TipTrim's work and the redraw it asks for afresh from now.")
        return
    end
    local lines = ns.PerfLines(ns.PerfReport(), ns.FillsOff())
    Print(lines[1])
    for k = 2, #lines do print("  " .. lines[k]) end
end

local function NeedBlock(token, usage)
    local b = ns.FindBlock(token)
    if not b then Print(("no block '%s'. /trim blocks lists them. Usage: %s"):format(Esc(token or ""), usage)) end
    return b
end

local function Move(arg)
    local token, slotWord = arg:match("^(%S+)%s+(%S+)$")
    local usage = "/trim move <block> lctrl||rctrl||lalt||ralt||lshift||rshift||always||never"
    if not token then Print("usage: " .. usage); return end
    local b = NeedBlock(token, usage)
    if not b then return end
    local slot = FindSlot(slotWord)
    if not slot then Print("usage: " .. usage); return end
    ns.SetSlot(b.id, slot)
    Print(("%s: %s."):format(b.label, ns.SlotKeys(slot)))
end

local function Link(arg)
    local key, v = arg:lower():match("^(%a+)%s*(%a*)$")
    if not (key and ns.KEY_LABEL[key]) then Print("usage: /trim link ctrl||alt||shift on||off"); return end
    if v == "on" or v == "off" then ns.SetLinked(key, v == "on") end
    Print(("left and right %s are %s."):format(ns.KEY_LABEL[key],
        ns.DB().linked[key] and "linked (either one shows both lists)" or "separate"))
end

local function Words(arg)
    local token, rest = arg:match("^(%S+)%s*(.-)$")
    local usage = "/trim words <block> word, two words, ... (or clear)"
    local b = NeedBlock(token, usage)
    if not b then return end
    if rest:lower() == "clear" then ns.SetWords(b.id, nil)
    elseif rest ~= "" then ns.SetWords(b.id, ns.ParseWords(rest)) end
    local list = ns.DB().words[b.id]
    if list and #list > 0 then
        Print(("%s takes lines with: %s"):format(b.label, Esc(table.concat(list, ", "))))
    else
        Print(("%s has no words of yours. %s"):format(b.label, usage))
    end
end

-- Which addons add lines to which block (learned as you hover), and the ones you unticked.
local function Dupes()
    local list = ns.DuplicateBlocks and ns.DuplicateBlocks() or {}
    if #list == 0 then Print("nothing learned yet: hover a few items and mobs first."); return end
    local muted = ns.DB().muted
    Print("addons adding lines to each block (unticked ones hidden; /trim mute or unmute <block> <addon>):")
    for _, d in ipairs(list) do
        local names = {}
        for _, a in ipairs(d.addons) do
            local off = muted[d.block.id] and muted[d.block.id][a.addon]
            names[#names + 1] = off and ("|cff888888" .. a.addon .. " (hidden)|r") or a.addon
        end
        print(("  %s (%s): %s"):format(d.block.label, d.block.id, table.concat(names, ", ")))
    end
end

local function Mute(arg, on)
    local token, addon = arg:match("^(%S+)%s+(%S+)$")
    local usage = ("/trim %s <block> <addon folder>"):format(on and "mute" or "unmute")
    local b = token and ns.FindBlock(token)
    if not (b and addon) then Print("usage: " .. usage .. " (/trim dupes lists them)"); return end
    local seen = ns.DB().seen[b.id] or {}
    for name in pairs(seen) do
        if name:lower() == addon:lower() then addon = name end
    end
    ns.SetMuted(b.id, addon, on)
    Print(("%s's lines in %s are %s."):format(addon, b.label, on and "hidden" or "shown again"))
end

local function Help()
    Print("commands (/trim or /tiptrim; /trim alone opens the settings window):")
    print("  /trim settings  - the settings window: drag blocks between keys (also /trim options, Esc > Options >")
    print("    AddOns > TipTrim, or TipTrim in the minimap's addon menu)")
    print("  /trim blocks  - which block is on which key (also /trim status)")
    print("  /trim move <block> lctrl||rctrl||lalt||ralt||lshift||rshift||always||never  - move a block")
    print("  /trim link ctrl||alt||shift on||off  - left and right key act as one")
    print("  /trim words <block> word, two words, ...  - lines with these words join that block")
    print("  /trim new <name>  ||  /trim rename <block> <name>  ||  /trim delete <block>  - your own blocks")
    print("  /trim reset  - every block back where it starts (your words and blocks stay)")
    print("  /trim on || off || toggle  - tidy tooltips or leave them alone (also a key binding)")
    print("  /trim repeats || blanks || hint  on || off  - hide repeated lines, merge blank lines, show the key hint")
    print("  /trim cursor corner || cursor || left || right  - where the tooltip goes for what you point at in the world")
    print("  /trim addons  - the supported addons, and the blocks their lines go to")
    print("  /trim advice  - suggestions for other addons' settings (also the ones you said not to ask about)")
    print("  /trim dupes  ||  /trim mute <block> <addon>  ||  /trim unmute <block> <addon>  - hide one addon's lines in a block")
    print("  /trim dump  - how each line of the last item tooltip was sorted (what was hidden and why)")
    print("  /trim perf  - the time TipTrim's work and the redraw it asks for took since you logged in or reloaded (/trim perf reset counts afresh)")
    print("  /trim log off || basic || verbose  - chat logging; /trim log shows it")
    print("  /trim demo  - a two-minute tour of every feature (/trim demo next || back || off || list)")
    print("  /trim whatsnew  - what's new in this version (it also shows once after an update)")
    if ns.IsDevBuild() then
        print("  /trim stress  - test builds: a button whose item tooltip refills every frame, like a loot roll")
        print("  /trim exp squeeze || norelink || nofade || parkall || nofill || nocap  - test builds: switch one part of the tidying")
    end
end

local FLAGS = { repeats = "dedupe", blanks = "blanks", hint = "hint" }
local PLACE_WORDS = { corner = "corner", off = "corner", cursor = "cursor", on = "cursor", left = "left", right = "right" }
local PLACE_NAMES = { corner = "in the corner (where the game or another addon puts it)", cursor = "at the cursor",
    left = "left of the cursor", right = "right of the cursor" }

SLASH_TIPTRIM1 = "/trim"
SLASH_TIPTRIM2 = "/tiptrim"
SlashCmdList.TIPTRIM = function(msg)
    local db = ns.DB()
    if not db then return end
    local raw = (msg or ""):match("^%s*(.-)%s*$")
    local cmd, arg = raw:match("^(%S*)%s*(.-)$")
    cmd = cmd:lower()
    local larg = arg:lower()
    if cmd == "" then
        if ns.OpenOptions then ns.OpenOptions() else Help() end
    elseif cmd == "help" or cmd == "?" then Help()
    elseif cmd == "on" then ns.SetEnabled(true)
    elseif cmd == "off" then ns.SetEnabled(false)
    elseif cmd == "toggle" then ns.Toggle()
    elseif cmd == "blocks" or cmd == "status" then Blocks()
    elseif cmd == "move" then Move(arg)
    elseif cmd == "link" then Link(arg)
    elseif cmd == "words" then Words(arg)
    elseif cmd == "new" then
        local id, err = ns.NewBlock(arg)
        if id then
            Print(("new block '%s' (%s), in Never shown. Give it words (/trim words %s word, ...) and move it to a key."):format(
                Esc(arg), id, id))
        else
            Print(err .. ". Usage: /trim new <name>")
        end
    elseif cmd == "rename" then
        local token, name = arg:match("^(%S+)%s+(.+)$")
        local b = NeedBlock(token, "/trim rename <block> <new name>")
        if b and not b.custom then Print("only your own blocks can be renamed.")
        elseif b and ns.RenameBlock(b.id, name) then Print(("renamed to '%s'."):format(Esc(name))) end
    elseif cmd == "delete" then
        local b = NeedBlock(arg, "/trim delete <block>")
        if b and not b.custom then
            Print(("only your own blocks can be deleted; /trim move %s never hides it for good."):format(b.id))
        elseif b and ns.DeleteBlock(b.id) then
            Print(("deleted '%s'; its lines go back to the other blocks."):format(Esc(b.label)))
        end
    elseif cmd == "reset" then
        ns.ResetLayout()
        Print("every block is back where it starts, and every key linked again.")
    elseif FLAGS[cmd] then
        if larg == "on" or larg == "off" then
            db[FLAGS[cmd]] = larg == "on"
            ns.Changed()
        end
        Print(cmd .. " is " .. OnOff(db[FLAGS[cmd]]) .. ".")
    elseif cmd == "cursor" then
        local v = PLACE_WORDS[larg]
        if larg ~= "" and not v then
            Print("usage: /trim cursor corner || cursor || left || right")
        else
            if v then ns.SetPlace(v) end
            Print("the tooltip for what you point at in the world shows " .. (PLACE_NAMES[db.place] or db.place) .. ".")
        end
    elseif cmd == "dump" then Dump()
    elseif cmd == "perf" then Perf(larg)
    elseif cmd == "demo" or cmd == "tour" then ns.DemoCommand(arg)
    elseif cmd == "whatsnew" then ns.WhatsNewCommand()
    elseif cmd == "dupes" or cmd == "duplicates" then Dupes()
    elseif cmd == "mute" then Mute(arg, true)
    elseif cmd == "unmute" then Mute(arg, false)
    elseif cmd == "advice" then
        if not ns.ShowAdvice(true) then Print("no advice: your other addons' settings already suit TipTrim.") end
    elseif cmd == "addons" then
        Print("supported addons (TipTrim sorts any addon's lines; these are the ones its words were written for):")
        for _, l in ipairs(ns.SupportedLines()) do print("  " .. l) end
    elseif cmd == "settings" or cmd == "options" or cmd == "config" then
        if ns.OpenOptions then ns.OpenOptions() else Print("the settings window isn't in this build; /trim blocks shows the layout.") end
    elseif cmd == "stress" and ns.IsDevBuild() then ns.StressTest()
    elseif cmd == "exp" and ns.IsDevBuild() then
        local known = { squeeze = true, norelink = true, nofade = true, parkall = true, nofill = true, nocap = true }
        db.exp = db.exp or {}
        if known[larg] then db.exp[larg] = not db.exp[larg] or nil; ns.Changed() end
        local on = {}
        for k in pairs(known) do if db.exp[k] then on[#on + 1] = k end end
        table.sort(on)
        Print("experiments on: " .. (#on > 0 and table.concat(on, ", ") or "none")
            .. " (toggle: /trim exp squeeze || norelink || nofade || parkall || nofill || nocap)")
    elseif cmd == "log" then
        if larg == "" then Print("chat log: " .. ns.ChatLevel() .. ".")
        elseif ns.SetChatLevel(larg) then ns.Changed(); Print("chat log: " .. ns.ChatLevel() .. ".")
        else Print("usage: /trim log off || basic || verbose") end
    else
        Print("Unknown command '" .. Esc(cmd) .. "': /trim help lists them.")
    end
end

-- Key bindings (Bindings.xml; the game loads it by itself, it isn't in the .toc).
BINDING_HEADER_TIPTRIM = "TipTrim"
BINDING_NAME_TIPTRIM_TOGGLE = "Trim tooltips on / off"
BINDING_NAME_TIPTRIM_DUMP = "Show how the last item tooltip was sorted (in chat)"
function TipTrim_Toggle() if ns.DB() then ns.Toggle() end end
function TipTrim_Dump() if ns.DB() then Dump() end end
