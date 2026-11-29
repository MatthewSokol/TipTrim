-- Tidy: after every addon has added its lines to an item tooltip, sort each line into a block (Rules.lua), hide
-- the blocks whose key isn't held, then repeats and extra blank lines, and resize the tooltip. Lines are hidden
-- the way ElvUI hides tooltip lines (empty text, font string hidden); TipTrim never replaces a tooltip method or
-- a Blizzard function. The lines the game itself put there (the tooltip data's own lines) are never hidden; text
-- an addon added on their right side ("Collected") is sorted like any other line.
local _, ns = ...

local TIPS = { "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2",
    "ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2" }
local state = setmetatable({}, { __mode = "k" }) -- per tooltip: item, protected, hidden, right, faded, hint, gen
local busy = false
ns.last = nil -- the last item tooltip tidied, for /trim dump: { lines = { {text, tag}, ... } }

-- Secret values (combat-restricted text) can't be read or compared; such lines are left alone.
local function Readable(v)
    if v == nil then return true end
    if canaccessvalue and not canaccessvalue(v) then return false end
    if issecretvalue and issecretvalue(v) then return false end
    return true
end

local function FS(tip, side, i) return _G[tip:GetName() .. "Text" .. side .. i] end

-- On this client a hidden font string keeps its height, so each tooltip line below it stays where it was and
-- a gap is left. The client sizes each line from its font when the tooltip shows (SetHeight doesn't stick), so
-- a hidden line also gets a 1-pixel font (Relink closes the gap it leaves). The font is put back when the
-- line is restored or the tooltip clears: the client keeps a font string's font for every later tooltip.
local TINY = 1
local squeezed = {} -- font string -> { font, size, flags, points } as it was before the first squeeze

local function Squeeze(fs)
    if not fs or squeezed[fs] then return end
    local ok, font, size, flags = pcall(fs.GetFont, fs)
    if not (ok and type(font) == "string" and font ~= "" and tonumber(size)) then return end
    local saved = { font, size, flags, {} }
    for p = 1, fs:GetNumPoints() do saved[4][p] = { fs:GetPoint(p) } end
    local set_ok, set = pcall(fs.SetFont, fs, font, TINY, flags)
    if not set_ok or set == false then return end
    squeezed[fs] = saved
end

local function Unsqueeze(fs)
    local saved = fs and squeezed[fs]
    if not saved then return end
    squeezed[fs] = nil
    -- The exact font it had. Not SetFontObject: on this client, setting the font object it already has doesn't undo
    -- the squeeze, and the line came back 1 pixel tall.
    pcall(fs.SetFont, fs, saved[1], saved[2], saved[3])
    if #saved[4] > 0 then
        fs:ClearAllPoints()
        for _, p in ipairs(saved[4]) do fs:SetPoint(unpack(p)) end
    end
end

local function Unflatten(tip, i)
    Unsqueeze(FS(tip, "Left", i))
    Unsqueeze(FS(tip, "Right", i))
end

-- The box is sized from the lines still shown, but each line is drawn below the one before it, hidden or not,
-- so a run of hidden lines still pushes everything under it down. The first shown line after a run is
-- therefore anchored straight to the last shown line above it (same offsets), and put back afterwards.
local function Unlink(s)
    for fs, points in pairs(s.moved) do
        fs:ClearAllPoints()
        for _, p in ipairs(points) do fs:SetPoint(unpack(p)) end
    end
    wipe(s.moved)
end

local function Relink(tip, s)
    local last -- the last shown left text
    for i = 1, tip:NumLines() do
        local L = FS(tip, "Left", i)
        if L and not s.hidden[i] then
            local prev = FS(tip, "Left", i - 1)
            if last and prev ~= last then
                -- Lines here hang from two points: TOP from the line above's BOTTOM, and LEFT from the tooltip.
                local points, hit = {}, false
                for p = 1, L:GetNumPoints() do
                    points[p] = { L:GetPoint(p) }
                    if points[p][2] == prev then hit = true end
                end
                if hit then
                    s.moved[L] = points
                    L:ClearAllPoints()
                    for _, pt in ipairs(points) do
                        L:SetPoint(pt[1], pt[2] == prev and last or pt[2], pt[3], pt[4], pt[5])
                    end
                end
            end
            last = L
        end
    end
end

-- Anything hung from a hidden line (an addon's icon, ItemTree's divider and the icons in its own frame) would
-- float over the lines that moved up, so it is faded out. Faded (alpha 0), not hidden: an addon that shows its
-- texture again on the next frame (ItemTree redraws its divider after every resize) can't bring it back.
local function Unfade(s)
    for obj, alpha in pairs(s.faded) do obj:SetAlpha(alpha) end
    wipe(s.faded)
end

local function Fade(tip, s)
    local hidden, lines = {}, {}
    for i = 1, tip:NumLines() do
        local L, R = FS(tip, "Left", i), FS(tip, "Right", i)
        if L then lines[L] = true; if s.hidden[i] then hidden[L] = true end end
        if R then lines[R] = true; if s.hidden[i] then hidden[R] = true end end
    end
    if not next(hidden) then return end
    local regions, frames, inner, known, memo = { tip:GetRegions() }, { tip:GetChildren() }, {}, {}, {}
    for _, r in ipairs(regions) do known[r] = true end
    for _, f in ipairs(frames) do
        known[f] = true
        for _, r in ipairs({ f:GetRegions() }) do known[r] = true; inner[#inner + 1] = r end
    end
    local function Hangs(obj, depth) -- does obj hang from a hidden line, directly or through other regions?
        if hidden[obj] then return true end
        if memo[obj] ~= nil then return memo[obj] end
        memo[obj] = false
        if depth > 5 then return false end
        for p = 1, obj:GetNumPoints() do
            local _, rel = obj:GetPoint(p)
            if type(rel) == "table" and Readable(rel) and (hidden[rel] or (known[rel] and Hangs(rel, depth + 1))) then
                memo[obj] = true
                return true
            end
        end
        return false
    end
    local function Try(obj)
        if not lines[obj] and not s.faded[obj] and Hangs(obj, 0) then
            s.faded[obj] = obj:GetAlpha()
            obj:SetAlpha(0)
        end
    end
    for _, r in ipairs(regions) do Try(r) end
    for _, f in ipairs(frames) do Try(f) end
    for _, r in ipairs(inner) do Try(r) end
end

local function Reset(tip)
    local s = state[tip]
    if not s then return end
    Unlink(s)
    Unfade(s)
    for i in pairs(s.hidden) do Unflatten(tip, i) end -- the lines get reused for the next tooltip
    s.item, s.protected, s.sellPrice, s.gameRight, s.hint, s.lastN, s.passes = nil, nil, nil, nil, nil, nil, nil
    s.drawn, s.drawnRight, s.drawnSell, s.again, s.restored = nil, nil, nil, nil, nil
    s.gen = s.gen + 1
    wipe(s.hidden)
    wipe(s.right)
end

-- Put a hidden font string back: its text (unless another addon wrote new text there meanwhile), color, and
-- shown state.
local function Put(fs, text, shown, color)
    if not fs then return end
    local now = fs:GetText()
    if Readable(now) and (now == nil or now == "") then fs:SetText(text) end
    if color then fs:SetTextColor(unpack(color)) end
    if shown then fs:Show() end
end

-- Put back every line hidden on the last pass.
local function Restore(tip, s)
    Unlink(s)
    Unfade(s)
    for i, saved in pairs(s.hidden) do
        Unflatten(tip, i)
        Put(FS(tip, "Left", i), saved[1], saved[2])
        Put(FS(tip, "Right", i), saved[3], saved[4])
    end
    wipe(s.hidden)
    for i, saved in pairs(s.right) do Put(FS(tip, "Right", i), saved[1], saved[2], saved[3]) end
    wipe(s.right)
end

local function HideLine(tip, s, i)
    local L, R = FS(tip, "Left", i), FS(tip, "Right", i)
    s.hidden[i] = { L and L:GetText(), L and L:IsShown(), R and R:GetText(), R and R:IsShown() }
    if L then L:SetText(""); L:Hide(); Squeeze(L) end
    if R then R:SetText(""); R:Hide(); Squeeze(R) end
end

-- Only the right side of one of the game's own lines: text an addon put there.
local function HideRight(tip, s, i)
    local R = FS(tip, "Right", i)
    if not R or s.right[i] then return end
    s.right[i] = { R:GetText(), R:IsShown(), { R:GetTextColor() } }
    R:SetText("")
    R:Hide()
end

-- Is a line's left text indented: spaces before its words, after any color code?
local function Indented(t)
    if type(t) ~= "string" then return false end
    return (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")):find("^%s") ~= nil
end

-- Read and sort every line. Returns a list of entries in line order: the game's own lines (game = true), text
-- added on their right side (right = true), then the lines addons added.
local function Classify(tip, s)
    local n = tip:NumLines()
    local list = {}
    for i = 1, math.min(s.protected or 1, n) do
        local L, R = FS(tip, "Left", i), FS(tip, "Right", i)
        local lt = L and L:GetText()
        local e = { i = i, game = true, text = "" }
        if Readable(lt) then
            local _, kind, key = ns.Classify(lt, nil)
            e.text, e.kind = key, kind
        end
        e.blank = e.text == ""
        list[#list + 1] = e
        local mine = s.gameRight and s.gameRight[i] -- what the game put on the right of this line ("" for nothing)
        local rt = mine and R and R:IsShown() and R:GetText()
        if rt and Readable(rt) then
            local group, kind, key = ns.Classify(nil, rt)
            if key ~= "" and key ~= mine then
                list[#list + 1] = { i = i, right = true, group = group or "other", kind = kind, text = key }
            end
        end
    end
    -- A heading such as "Can be made by" puts the lines under it that nothing else claims, or that only show
    -- money, in its block (section), up to the next blank line. An indented row goes with the line above it that
    -- isn't indented (parent) the same way: addons indent the rows of a list.
    local section, parent
    for i = (s.protected or 1) + 1, n do
        local L, R = FS(tip, "Left", i), FS(tip, "Right", i)
        local lt = L and L:IsShown() and L:GetText() or nil
        local rt = R and R:IsShown() and R:GetText() or nil
        local e = { i = i, text = "" }
        if Readable(lt) and Readable(rt) then
            local opens, weak
            e.group, e.kind, e.text, opens, weak = ns.Classify(lt, rt)
            e.blank, e.hasRight = e.text == "", rt ~= nil and rt ~= ""
            local unclaimed = not e.group or weak
            if e.blank then
                section, parent = nil, nil
            elseif Indented(lt) and parent then
                if unclaimed then e.group = parent end
            else
                if opens then section = e.group
                elseif section and unclaimed then e.group = section
                elseif e.group ~= section then section = nil
                end
                if not e.group then e.group, e.unsorted = "other", true end
                parent = e.group
            end
            if not e.blank and not e.group then e.group, e.unsorted = "other", true end
        else
            e.text, e.locked, e.group = "(secret text)", true, "game"
        end
        list[#list + 1] = e
    end
    -- An addon's block that lays itself out (ItemTree draws a divider over the blank line its block starts with,
    -- and keeps its "Ctrl + right click" line last) is one block, shown or hidden whole: from the blank line above
    -- its marker line to the end of the tooltip, except the game's own lines there.
    for k, e in ipairs(list) do
        local id = not (e.game or e.right or e.locked) and ns.ForeignBlock(e.text)
        if id then
            local first = k -- no blank line above it: from the marker line on
            for j = k - 1, 1, -1 do
                if list[j].game or list[j].right then break end
                if list[j].blank then first = j; break end
            end
            for j = first, #list do
                local x = list[j]
                if not (x.game or x.right) and x.group ~= "game" then x.group, x.region, x.unsorted = id, true, nil end
            end
            break
        end
    end
    return list
end

-- Hide each block whose key isn't held. A blank line belongs to no block, except inside a block that lays
-- itself out.
local function Gate(list)
    for _, e in ipairs(list) do
        if not e.game and e.group ~= "game" and (e.region or not e.blank) and not ns.BlockOpen(e.group) then
            e.why = e.group
        end
    end
end

-- Of the lines still shown, the second with the same text, or a second vendor price or item ID worded
-- differently. The game's own lines count first; a block that lays itself out is left whole.
local function Dedupe(list, s)
    local seenText, seenKind = {}, {}
    if s.sellPrice then seenKind.vendor = true end
    for _, e in ipairs(list) do
        if not e.why and not e.blank and not e.region and not e.right and not e.locked then
            if not e.game and e.group ~= "game"
                and (seenText[e.text] or (e.kind and ns.SINGLE[e.kind] and seenKind[e.kind])) then
                e.why = "repeat"
            else
                seenText[e.text] = true
                if e.kind then seenKind[e.kind] = true end
            end
        end
    end
end

-- A short unsorted heading (no digits, no right text) whose whole section is hidden goes too, e.g. "AuctionDB".
local function HideOrphanHeaders(list)
    for k, e in ipairs(list) do
        if not e.why and e.unsorted and not e.hasRight and #e.text <= 32 and not e.text:find("%d") then
            local j, hidden, shown = k + 1, 0, false
            while list[j] and not list[j].blank and not list[j].game do
                if list[j].why then hidden = hidden + 1 else shown = true; break end
                j = j + 1
            end
            if hidden > 0 and not shown then e.why = "heading" end
        end
    end
end

-- At most one blank line in a row, and none at the end. The game's own blank lines, and those of a block that
-- lays itself out (ItemTree's divider sits on one), stay: the blank line next to them goes instead.
local function MergeBlanks(list)
    local prev -- the last line still shown
    for _, e in ipairs(list) do
        if not e.why and not e.right then
            if e.blank and prev and prev.blank then
                if not (e.game or e.region) then
                    e.why = "blank"
                elseif not (prev.game or prev.region) then
                    prev.why = "blank"
                    prev = e
                else
                    prev = e
                end
            else
                prev = e
            end
        end
    end
    for k = #list, 1, -1 do
        local e = list[k]
        if not e.why and not e.right then
            if e.blank and not (e.game or e.region) then e.why = "blank" else break end
        end
    end
end

-- The hint is the keys that would show more ("LCtrl RAlt"), in grey on the right of the item's name line, and
-- only where no addon has text there. It is never a line of its own: an added last line would fight addons
-- that keep their own line last (ItemTree rewrites the lines and shows the tooltip again whenever one comes
-- after its hint).
local function HintText(gated)
    local parts, seen = {}, {}
    for _, key in ipairs(ns.KEYS) do
        for _, slot in ipairs(ns.SIDES[key]) do
            local label = gated[slot] and ns.SlotKeys(slot, true)
            if label and not seen[label] then seen[label] = true; parts[#parts + 1] = label end
        end
    end
    return #parts > 0 and table.concat(parts, " ") or nil
end

local function ClearHint(tip, s)
    if not s.hint then return end
    local R = FS(tip, "Right", 1)
    if R then
        R:SetText("")
        R:Hide()
        if s.hintColor then R:SetTextColor(unpack(s.hintColor)) end
    end
    s.hint, s.hintColor = nil, nil
end

local function SetHint(tip, s, text)
    local R = FS(tip, "Right", 1)
    if not (text and R) then return end
    local t = R:GetText()
    if R:IsShown() and not (Readable(t) and (t or "") == "") then return end -- never over another addon's text
    s.hintColor = { R:GetTextColor() }
    R:SetText(text)
    R:SetTextColor(0.5, 0.5, 0.5)
    R:Show()
    s.hint = true
end

-- What /trim dump says about a line.
local function Tag(e)
    if e.game then return "game" end
    local block = e.group and ns.BlockLabel(e.group) or "?"
    local side = e.right and " (right side)" or ""
    if e.why == "blank" or e.why == "heading" then return "hidden: " .. e.why end
    if e.why == "repeat" then return "hidden: repeat [" .. block .. "]" .. side end
    if e.why then return ("hidden [%s: %s]%s"):format(block, ns.SlotKeys(ns.SlotOf(e.group)), side) end
    if e.blank and not e.region then return "shown" end
    return "shown [" .. block .. "]" .. side
end

local function Remember(tip, s, list)
    local lines = {}
    for _, e in ipairs(list) do
        local text
        if e.right then
            text = s.right[e.i] and s.right[e.i][1] or e.text
        elseif s.hidden[e.i] then
            text = (s.hidden[e.i][1] or "") .. "  " .. (s.hidden[e.i][3] or "")
        else
            local L, R = FS(tip, "Left", e.i), FS(tip, "Right", e.i)
            local lt, rt = L and L:GetText(), R and R:IsShown() and R:GetText()
            text = (Readable(lt) and lt or "?") .. "  " .. (Readable(rt) and rt or "")
        end
        lines[#lines + 1] = { ns.Plain(text), Tag(e) }
    end
    ns.last = { lines = lines, protected = s.protected, passes = s.passes }
    ns.DB().lastDump = ns.last -- saved at logout or /reload, so it can be read from disk while tuning the rules
end

-- Dev builds: where each line ended up once the client laid the tooltip out (anchor, top, bottom, height),
-- saved for the last 5 tooltips, to see why a tooltip's box and its lines disagree.
local function Round(v) return type(v) == "number" and math.floor(v * 10 + 0.5) / 10 or v end
local function Geometry(tip, s, gen)
    if not tip:IsShown() or s.gen ~= gen then return end
    local name = FS(tip, "Left", 1)
    local moved = 0
    for _ in pairs(s.moved) do moved = moved + 1 end
    local geo = { item = name and Readable(name:GetText()) and ns.Plain(name:GetText()) or "?", moved = moved,
        tip = { Round(tip:GetTop()), Round(tip:GetBottom()), Round(tip:GetHeight()) }, lines = {} }
    for i = 1, tip:NumLines() do
        local L = FS(tip, "Left", i)
        if L then
            local a = ""
            for p = 1, L:GetNumPoints() do
                local point, rel, relPoint, x, y = L:GetPoint(p)
                a = a .. ("%s>%s.%s %s,%s "):format(point, rel and rel.GetName and (rel:GetName() or "?") or "nil",
                    relPoint, Round(x), Round(y))
            end
            geo.lines[i] = ("%d %s top=%s bottom=%s h=%s %s"):format(i, L:IsShown() and "shown" or "hidden",
                tostring(Round(L:GetTop())), tostring(Round(L:GetBottom())), tostring(Round(L:GetHeight())), a)
        end
    end
    local db = ns.DB()
    db.geoLog = db.geoLog or {}
    table.insert(db.geoLog, 1, geo) -- the newest first
    for k = #db.geoLog, 6, -1 do db.geoLog[k] = nil end
end

local function Pass(tip, s, db)
    ClearHint(tip, s)
    Restore(tip, s)
    if not db.enabled then return end
    local list = Classify(tip, s)
    Gate(list)
    if db.dedupe then Dedupe(list, s) end
    HideOrphanHeaders(list)
    if db.blanks then MergeBlanks(list) end
    local hiddenCount, gated = 0, {}
    for _, e in ipairs(list) do
        if e.why then
            if e.right then HideRight(tip, s, e.i) else HideLine(tip, s, e.i) end
            hiddenCount = hiddenCount + 1
            if e.why == e.group then gated[ns.SlotOf(e.group)] = true end
        end
    end
    Relink(tip, s)
    local ok, err = pcall(Fade, tip, s)
    if not ok then ns.Log("verbose", "fading: " .. tostring(err)) end
    if db.hint then SetHint(tip, s, HintText(gated)) end
    s.passes = (s.passes or 0) + 1
    Remember(tip, s, list)
    ns.Log("verbose", ("tidied %s: %d line(s) hidden"):format(tip:GetName(), hiddenCount))
end

function ns.Tidy(tip)
    local s, db = state[tip], ns.DB()
    if busy or not db or not s or not s.item or not tip:IsShown() then return end
    busy = true
    local ok, err = pcall(Pass, tip, s, db)
    local n = tip:NumLines()
    pcall(tip.Show, tip) -- resize to the lines still shown
    busy = false
    if not ok then geterrorhandler()(err) end
    -- Lines another addon's Show hook added during that Show weren't sorted: one more pass, next frame.
    if tip:NumLines() ~= n and not s.again then
        s.again = true
        local gen = s.gen
        C_Timer.After(0, function()
            s.again = nil
            if s.gen == gen then ns.Tidy(tip) end
        end)
    end
    s.lastN = tip:NumLines()
    if ns.IsDevBuild() then
        local gen = s.gen
        C_Timer.After(0.05, function() Geometry(tip, s, gen) end)
    end
end

-- Re-tidy every tooltip showing an item (a setting or a modifier key changed).
function ns.RefreshAll()
    for _, name in ipairs(TIPS) do
        local tip = _G[name]
        if tip and state[tip] and state[tip].item and tip:IsShown() then ns.Tidy(tip) end
    end
end

-- Each line of the tooltip's data the game draws: how many tooltip lines there are once it's drawn (a sell price
-- with a minimum and a maximum takes three lines, a line another addon hides takes none), and what the game put
-- on that line's right side.
local function OnDataLine(tip, line)
    local s = state[tip]
    if not s or type(line) ~= "table" then return end
    local n = tip:NumLines()
    s.drawn = n
    s.drawnRight = s.drawnRight or {}
    local rt = line.rightText
    s.drawnRight[n] = (type(rt) == "string" and Readable(rt)) and string.lower(ns.Plain(rt)) or ""
    local sell = Enum.TooltipDataLineType and Enum.TooltipDataLineType.SellPrice
    if sell and line.type == sell then s.drawnSell = true end
end

-- A new item went into the tooltip: note how many lines are the game's own (and what the game put on their
-- right side), then tidy once this frame's addons are done (and again on every tip:Show() an addon calls after
-- adding lines).
local function OnItem(tip, data)
    local s = state[tip]
    if not s then return end
    local drawn, drawnRight, drawnSell = s.drawn, s.drawnRight, s.drawnSell
    Reset(tip) -- the tooltip was cleared and refilled: what we hid before is gone
    s.item = true
    local lines = data and data.lines
    if drawn then -- counted as the game drew them (OnDataLine)
        s.protected, s.gameRight, s.sellPrice = drawn, drawnRight, drawnSell
    elseif type(lines) == "table" then -- one tooltip line per data line
        s.protected = #lines
        local sell = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.SellPrice
        local right, shaped = {}, false
        for i, line in ipairs(lines) do
            if sell and line.type == sell then s.sellPrice = true end
            if type(line.leftText) == "string" then shaped = true end
            local rt = line.rightText
            right[i] = (type(rt) == "string" and Readable(rt)) and string.lower(ns.Plain(rt)) or ""
        end
        s.gameRight = shaped and right or nil -- unknown line data: leave the right side alone
    else -- an older client: every line there when the item was set is the game's
        s.protected = tip:NumLines()
    end
    -- Catch addons that add lines after the tooltip was shown, without redoing a pass that would change nothing
    -- (redoing it on every refresh made the tooltip's edge flicker).
    local gen = s.gen
    C_Timer.After(0, function()
        if s.gen == gen and tip:NumLines() ~= s.lastN then ns.Tidy(tip) end
    end)
end

-- Hidden (the mouse left, or the whole interface with Alt+Z): every line goes back as it was. A tooltip shown
-- again without being refilled (a pinned item link) is tidied again by OnShow; a refill starts over (Reset).
local function OnHide(tip)
    local s = state[tip]
    if not s then return end
    ClearHint(tip, s)
    Restore(tip, s)
    s.restored = s.item
end
local function OnShow(tip)
    local s = state[tip]
    if s and s.restored then
        s.restored = nil
        ns.Tidy(tip)
    end
end

local function Track(tip)
    state[tip] = { hidden = {}, right = {}, faded = {}, moved = {}, gen = 0 }
    hooksecurefunc(tip, "Show", ns.Tidy)
    if tip:HasScript("OnTooltipCleared") then tip:HookScript("OnTooltipCleared", Reset) end
    tip:HookScript("OnHide", OnHide)
    tip:HookScript("OnShow", OnShow)
    if not (TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall) and tip:HasScript("OnTooltipSetItem") then
        tip:HookScript("OnTooltipSetItem", function(t) OnItem(t, nil) end) -- older clients
    end
end

table.insert(ns.onLoad, function()
    for _, name in ipairs(TIPS) do
        if _G[name] then Track(_G[name]) end
    end
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, OnItem)
        if Enum.TooltipDataType.Unit then -- mob and player tooltips, sorted the same way
            TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, OnItem)
        end
        if TooltipDataProcessor.AddLinePostCall and Enum.TooltipDataLineType then
            for _, lineType in pairs(Enum.TooltipDataLineType) do
                TooltipDataProcessor.AddLinePostCall(lineType, OnDataLine)
            end
        end
    end
    local f = CreateFrame("Frame")
    f:RegisterEvent("MODIFIER_STATE_CHANGED")
    f:RegisterEvent("PLAYER_LOGIN")
    f:SetScript("OnEvent", function(_, event)
        if event == "PLAYER_LOGIN" then ns.HookMobInfo() return end
        ns.RefreshAll()
        ns.SyncMobInfo()
    end)
    ns.HookMobInfo()
end)

-- MobInfo2, in its default mode, draws its stats, drops and kill history in a window of its own under the mob
-- tooltip rather than in it. That window is part of the Mob info block: hidden while the block's key isn't held,
-- shown again (as MobInfo2 built it) when it is. Hidden, not faded: MobInfo2 fades it itself on a timer.
local function MobInfoClosed()
    local db = ns.DB()
    return db and db.enabled and not ns.BlockOpen("mobinfo")
end
function ns.HookMobInfo()
    local w = _G.MI2_TooltipFrame
    if not w or w.tipTrimHooked then return end
    w.tipTrimHooked = true
    w:HookScript("OnShow", function(self)
        if MobInfoClosed() then
            self.tipTrimHidden = true
            self:Hide()
        end
    end)
    GameTooltip:HookScript("OnHide", function() w.tipTrimHidden = nil end) -- its mob is gone: never bring it back
end
function ns.SyncMobInfo()
    local w = _G.MI2_TooltipFrame
    if not (w and w.tipTrimHooked) then return end
    if w:IsShown() and MobInfoClosed() then
        w.tipTrimHidden = true
        w:Hide()
    elseif w.tipTrimHidden and not MobInfoClosed() and GameTooltip:IsShown() then
        w.tipTrimHidden = nil
        w:Show()
    end
end
