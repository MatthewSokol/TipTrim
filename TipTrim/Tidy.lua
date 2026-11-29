-- Tidy: after every addon has added its lines to an item tooltip, hide repeats, extra blank lines and the
-- groups whose key isn't held, then resize the tooltip. Lines are hidden the way ElvUI hides tooltip lines
-- (empty text, font string hidden); TipTrim never replaces a tooltip method or a Blizzard function.
-- The lines the game itself put there (the tooltip data's own lines) are never touched.
local _, ns = ...

local TIPS = { "GameTooltip", "ItemRefTooltip" }
local state = setmetatable({}, { __mode = "k" }) -- per tooltip: item, protected, hidden, hint, gen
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
-- Icons an addon attached to a hidden line (tip:AddTexture) are hidden with it.
local TINY = 1
local squeezed = {} -- font string -> { font, size, flags, points } as it was before the first squeeze

local function Textures(tip, L)
    local list, name = {}, tip:GetName()
    for k = 1, 30 do
        local t = _G[name .. "Texture" .. k]
        if not t then break end
        if t:IsShown() then
            for p = 1, t:GetNumPoints() do
                if select(2, t:GetPoint(p)) == L then list[#list + 1] = t; break end
            end
        end
    end
    return list
end

local function Squeeze(fs, isLeft)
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
    if not s.moved then return end
    for fs, points in pairs(s.moved) do
        fs:ClearAllPoints()
        for _, p in ipairs(points) do fs:SetPoint(unpack(p)) end
    end
    wipe(s.moved)
end

local function Relink(tip, s)
    s.moved = s.moved or {}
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

local function Reset(tip)
    local s = state[tip]
    if not s then return end
    Unlink(s)
    for i in pairs(s.hidden) do Unflatten(tip, i) end -- the lines get reused for the next tooltip
    for i in pairs(s.dead) do Unflatten(tip, i) end
    s.item, s.protected, s.sellPrice, s.hint, s.lastN, s.passes = nil, nil, nil, nil, nil, nil
    s.gen = (s.gen or 0) + 1
    wipe(s.hidden)
    wipe(s.dead)
end

-- Put back every line hidden on the last pass.
local function Restore(tip, s)
    Unlink(s)
    for i, saved in pairs(s.hidden) do
        local L, R = FS(tip, "Left", i), FS(tip, "Right", i)
        Unflatten(tip, i)
        if L then L:SetText(saved[1]); if saved[2] then L:Show() end end
        if R then R:SetText(saved[3]); if saved[4] then R:Show() end end
        for _, t in ipairs(saved[5]) do t:Show() end
    end
    wipe(s.hidden)
end

local function Flatten(tip, i)
    local L, R = FS(tip, "Left", i), FS(tip, "Right", i)
    if L then L:SetText(""); L:Hide(); Squeeze(L, true) end
    if R then R:SetText(""); R:Hide(); Squeeze(R, false) end
end

local function HideLine(tip, s, i)
    local L, R = FS(tip, "Left", i), FS(tip, "Right", i)
    local textures = L and Textures(tip, L) or {}
    s.hidden[i] = { L and L:GetText(), L and L:IsShown(), R and R:GetText(), R and R:IsShown(), textures }
    for _, t in ipairs(textures) do t:Hide() end
    Flatten(tip, i)
end

-- Read and classify the lines after the protected ones. Returns a list of entries in line order.
local function Classify(tip, s, db)
    local n = tip:NumLines()
    local seenText, seenKind = {}, {}
    if s.sellPrice then seenKind.vendor = true end
    for i = 1, math.min(s.protected or 1, n) do
        local L = FS(tip, "Left", i)
        local t = L and L:GetText()
        if Readable(t) then
            local _, kind, key = ns.Classify(t, nil)
            seenText[key] = true
            if kind then seenKind[kind] = true end
        end
    end
    local list = {}
    local section -- a heading such as "Can be made by" puts the unsorted lines under it in its group
    for i = (s.protected or 1) + 1, n do
        if not s.dead[i] then
            local L, R = FS(tip, "Left", i), FS(tip, "Right", i)
            local lt = L and L:IsShown() and L:GetText() or nil
            local rt = R and R:IsShown() and R:GetText() or nil
            local e = { i = i, text = "" }
            if Readable(lt) and Readable(rt) then
                local opens
                e.group, e.kind, e.text, opens = ns.Classify(lt, rt)
                e.blank, e.hasRight = e.text == "", rt ~= nil and rt ~= ""
                if e.blank then section = nil
                elseif opens then section = e.group
                elseif not e.group and section then e.group = section
                elseif e.group ~= section then section = nil
                end
                if not e.blank and e.group ~= "keep" then
                    if db.dedupe and (seenText[e.text] or (e.kind and ns.SINGLE[e.kind] and seenKind[e.kind])) then
                        e.why = "repeat"
                    end
                    seenText[e.text] = true
                    if e.kind then seenKind[e.kind] = true end
                    if not e.why and e.group and e.group ~= "keep" and not ns.ModeOpen(db.modes[e.group]) then
                        e.why = e.group
                    end
                end
            else
                e.text, e.locked = "(secret text)", true
            end
            list[#list + 1] = e
        end
    end
    -- Another addon's block that manages its own layout (ItemTree draws a divider over the blank line its block
    -- starts with, and keeps its "Use ... ItemTree" line last) is left exactly as it is: from the blank line above
    -- its marker line to the end of the tooltip.
    for k, e in ipairs(list) do
        if not e.locked and ns.IsForeignBlock(e.text) then
            local first = k -- no blank line above it: from the marker line on
            for j = k - 1, 1, -1 do
                if list[j].blank then first = j; break end
            end
            for j = first, #list do
                list[j].why, list[j].locked, list[j].blank, list[j].group = nil, true, false, "keep"
            end
            break
        end
    end
    return list
end

-- A short heading (no digits, no right text) whose whole section is hidden goes too, e.g. "AuctionDB".
local function HideOrphanHeaders(list)
    for k, e in ipairs(list) do
        if not e.why and not e.group and not e.blank and not e.locked and not e.hasRight
            and #e.text <= 32 and not e.text:find("%d") then
            local j, hidden, shown = k + 1, 0, false
            while list[j] and not list[j].blank do
                if list[j].why then hidden = hidden + 1 else shown = true; break end
                j = j + 1
            end
            if hidden > 0 and not shown then e.why = "heading" end
        end
    end
end

-- At most one blank line in a row, and none at the end.
local function MergeBlanks(list)
    local prevBlank = false
    for _, e in ipairs(list) do
        if not e.why then
            if e.blank then
                if prevBlank then e.why = "blank" end
                prevBlank = true
            else
                prevBlank = false
            end
        end
    end
    for k = #list, 1, -1 do
        local e = list[k]
        if not e.why then
            if e.blank then e.why = "blank" else break end
        end
    end
end

-- The hint is the keys that would show more ("Shift Alt"), in grey on the right of the item's name line. It is
-- never a line of its own: an added last line would fight addons that keep their own line last (ItemTree
-- rewrites the lines and shows the tooltip again whenever one comes after its hint), and they'd take turns.
local KEY_ORDER = { "shift", "alt", "ctrl" }
local KEY_LABEL = { shift = "Shift", alt = "Alt", ctrl = "Ctrl" }
local function HintText(db, gated)
    local keys = {}
    for _, g in ipairs(ns.GROUPS) do
        if gated[g] and KEY_LABEL[db.modes[g]] then keys[db.modes[g]] = true end
    end
    local parts = {}
    for _, k in ipairs(KEY_ORDER) do
        if keys[k] then parts[#parts + 1] = KEY_LABEL[k] end
    end
    return #parts > 0 and table.concat(parts, " ") or nil
end

local function SetHint(tip, s, text)
    local R = FS(tip, "Right", 1)
    if not R then return end
    if text and (s.hint or not R:IsShown() or (R:GetText() or "") == "") then -- never over another addon's text
        R:SetText(text)
        R:SetTextColor(0.5, 0.5, 0.5)
        R:Show()
        s.hint = true
    elseif s.hint then
        R:SetText("")
        R:Hide()
        s.hint = nil
    end
end

local function Remember(tip, s, list)
    local byLine = {}
    for _, e in ipairs(list) do byLine[e.i] = e end
    local lines = {}
    for i = 1, tip:NumLines() do
        local e = byLine[i]
        local text
        if s.hidden[i] then text = (s.hidden[i][1] or "") .. "  " .. (s.hidden[i][3] or "")
        else
            local L, R = FS(tip, "Left", i), FS(tip, "Right", i)
            local lt, rt = L and L:GetText(), R and R:IsShown() and R:GetText()
            text = (Readable(lt) and lt or "?") .. "  " .. (Readable(rt) and rt or "")
        end
        local tag
        if i <= (s.protected or 1) then tag = "game"
        elseif e then tag = (e.why and ("hidden: " .. e.why) or "shown") .. (e.group and (" [" .. e.group .. "]") or "")
        end
        lines[i] = { ns.Plain(text), tag or "?" }
    end
    ns.last = { lines = lines, protected = s.protected, passes = s.passes }
    ns.DB().lastDump = ns.last -- saved at logout or /reload, so it can be read from disk while tuning the rules
end

-- Where each line ended up once the client laid the tooltip out: anchor, top, bottom, height. Saved with the
-- dump, to see why a tooltip's box and its lines disagree.
local function Round(v) return type(v) == "number" and math.floor(v * 10 + 0.5) / 10 or v end
local function Geometry(tip, s, gen, moved)
    if not tip:IsShown() or s.gen ~= gen then return end
    local name = FS(tip, "Left", 1)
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
    table.insert(db.geoLog, 1, geo) -- the newest first, the last 5 tooltips
    for k = #db.geoLog, 6, -1 do db.geoLog[k] = nil end
end

function ns.Tidy(tip)
    local s, db = state[tip], ns.DB()
    if busy or not db or not s or not s.item or not tip:IsShown() then return end
    busy = true
    Restore(tip, s)
    local hiddenCount, gated = 0, {}
    if db.enabled then
        local list = Classify(tip, s, db)
        HideOrphanHeaders(list)
        if db.blanks then MergeBlanks(list) end
        for _, e in ipairs(list) do
            if e.why then
                HideLine(tip, s, e.i)
                hiddenCount = hiddenCount + 1
                if ns.GROUP_LABEL[e.why] then gated[e.why] = true end
            end
        end
        Relink(tip, s)
        SetHint(tip, s, db.hint and HintText(db, gated))
        s.passes = (s.passes or 0) + 1
        Remember(tip, s, list)
        ns.Log("verbose", ("tidied %s: %d line(s) hidden"):format(tip:GetName(), hiddenCount))
    else
        SetHint(tip, s, nil)
    end
    tip:Show() -- resize to the lines still shown
    local gen, moved = s.gen, 0
    for _ in pairs(s.moved or {}) do moved = moved + 1 end
    C_Timer.After(0.05, function() Geometry(tip, s, gen, moved) end)
    s.lastN = tip:NumLines()
    busy = false
end

-- Re-tidy every tooltip showing an item (a setting or a modifier key changed).
function ns.RefreshAll()
    for _, name in ipairs(TIPS) do
        local tip = _G[name]
        if tip and state[tip] and state[tip].item and tip:IsShown() then ns.Tidy(tip) end
    end
end

-- A new item went into the tooltip: note how many lines are the game's own, then tidy once this frame's
-- addons are done (and again on every tip:Show() an addon calls after adding lines).
local function OnItem(tip, data)
    local s = state[tip]
    if not s then return end
    Reset(tip) -- the tooltip was cleared and refilled: what we hid before is gone
    s.item = true
    local lines = data and data.lines
    if type(lines) == "table" then
        s.protected = #lines
        local sell = Enum and Enum.TooltipDataLineType and Enum.TooltipDataLineType.SellPrice
        for _, line in ipairs(lines) do
            if sell and line.type == sell then s.sellPrice = true end
        end
    else
        s.protected = s.protected or 1
    end
    -- Catch addons that add lines after the tooltip was shown, without redoing a pass that would change nothing
    -- (redoing it on every refresh made the tooltip's edge flicker).
    local gen = s.gen
    C_Timer.After(0, function()
        if s.gen == gen and tip:NumLines() ~= s.lastN then ns.Tidy(tip) end
    end)
end

local function Track(tip)
    state[tip] = { hidden = {}, dead = {}, gen = 0 }
    hooksecurefunc(tip, "Show", ns.Tidy)
    if tip:HasScript("OnTooltipCleared") then tip:HookScript("OnTooltipCleared", Reset) end
    tip:HookScript("OnHide", Reset)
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
    end
    local f = CreateFrame("Frame")
    f:RegisterEvent("MODIFIER_STATE_CHANGED")
    f:SetScript("OnEvent", ns.RefreshAll)
end)
