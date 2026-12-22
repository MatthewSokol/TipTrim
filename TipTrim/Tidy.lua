-- Tidy: after every addon has added its lines to an item tooltip, sort each line into a block (Rules.lua), hide
-- the blocks whose key isn't held, then repeats and extra blank lines, and resize the tooltip. Lines are hidden
-- the way ElvUI hides tooltip lines (empty text, font string hidden); TipTrim never replaces a tooltip method or
-- a Blizzard function. The lines the game itself put there (the tooltip data's own lines) are never hidden; text
-- an addon added on their right side ("Collected") is sorted like any other line.
local _, ns = ...

local TIPS = { "GameTooltip", "ItemRefTooltip", "ShoppingTooltip1", "ShoppingTooltip2",
    "ItemRefShoppingTooltip1", "ItemRefShoppingTooltip2" }
local state = setmetatable({}, { __mode = "k" }) -- per tooltip: item, protected, hidden, right, faded, hint, gen
-- Each line text's owner (the addon that added it), found once by its text (Added). By text, not by line number:
-- an addon that moves lines (ItemTree keeps its last line last) moves their texts, not who added them.
local ownerOf, ownerCount = {}, 0
-- /trim dump reads the last pass through ns.LastDump (built when asked: see Remember).

-- Secret values (combat-restricted text) can't be read or compared; such lines are left alone.
local canaccess, issecret = rawget(_G, "canaccessvalue"), rawget(_G, "issecretvalue")
local function Readable(v)
    if v == nil then return true end
    if canaccess then return canaccess(v) and true or false end -- one call: a pass makes thousands
    if issecret and issecret(v) then return false end
    return true
end
-- Several values at once: one call where the client has hasanysecretvalues (secret means unreadable to an addon).
local AnySecret = rawget(_G, "hasanysecretvalues")
local function AllReadable(a, b, c, d, e)
    if AnySecret then return not AnySecret(a, b, c, d, e) end
    return Readable(a) and Readable(b) and Readable(c) and Readable(d) and Readable(e)
end

-- Each tooltip's line font strings, found once by name: a pass reads every line several times.
local lineCache = setmetatable({}, { __mode = "k" })
local function FS(tip, side, i)
    local c = lineCache[tip]
    if not c then
        c = { Left = {}, Right = {}, name = tip:GetName() }
        lineCache[tip] = c
    end
    local fs = c[side][i]
    if fs == nil and c.name then
        fs = _G[c.name .. "Text" .. side .. i]
        c[side][i] = fs
    end
    return fs
end

-- Hidden lines keep their font. Giving them a 1-pixel font fought other addons that shrink tooltip lines too
-- (ItemTree's gap lines, Forever Leveling BiS's spacers): each puts back the size it saw, and the game reuses a line
-- for later text, which then came out small or tiny. A hidden line's height doesn't show anyway: each shown line
-- after a hidden run is anchored to the last shown line (Relink), and the tooltip's last line, which lines added
-- later hang from, sits by its bottom on the last shown line (Park). Dev builds: /trim exp squeeze brings the
-- 1-pixel font back, to compare; it is put back when the line is restored or the tooltip clears.
local TINY = 1
local squeezed = {} -- font string -> { font, size, flags } as it was before the first squeeze
local fontRec = {} -- font string -> its record, reused: every refill squeezes the same font strings again
local squeezeOn = false -- dev builds' /trim exp squeeze, read once per pass

-- A font string's anchors, or nil when any of them is secret (inside the game's secure tooltip code): such a line
-- is left where it is. Kept as five explicit values, so a nil "relative to" doesn't cut the list short.
local function ReadPoints(fs)
    local n = fs:GetNumPoints()
    if not Readable(n) then return nil end
    local list = {}
    for p = 1, n do
        local point, rel, relPoint, x, y = fs:GetPoint(p)
        if not AllReadable(point, rel, relPoint, x, y) then return nil end
        list[p] = { point, rel, relPoint, x, y }
    end
    return list
end
local function SetPoints(fs, list)
    fs:ClearAllPoints()
    for _, p in ipairs(list) do pcall(fs.SetPoint, fs, p[1], p[2], p[3], p[4], p[5]) end
end

-- Dev builds' experiments (/trim exp <name>): one part of the tidying switched off, to measure what it costs with
-- /trim stress. squeeze: hidden lines get a 1-pixel font (as before); norelink: no re-anchoring; nofade: no fading; parkall: every
-- hidden line parked under the last shown line (as before 0.2.1), not just the tooltip's last line; nofill: a pass on
-- each Show inside an item fill (as before 1.0.0), not one at its end; nocap: every refill in a frame tidied at once
-- (as before 1.0.0), not only the first 3 (CAP).
local function Exp(name)
    local db = ns.DB()
    return db and db.exp and db.exp[name] or false
end

-- Only the font: anchors are moved by Relink and Park alone (recorded in s.moved) and put back by Unlink, which runs
-- before every Unflatten. (The squeeze once moved the anchor too and saved it here; it no longer does.)
local function Squeeze(fs)
    if not fs or squeezed[fs] or not squeezeOn then return end
    local ok, font, size, flags = pcall(fs.GetFont, fs)
    -- Inside the game's secure tooltip code a line's font can be secret: never compared, the line left as it is.
    if not (ok and AllReadable(font, size, flags)) then return end
    if not (type(font) == "string" and font ~= "" and tonumber(size)) then return end
    local set_ok, set = pcall(fs.SetFont, fs, font, TINY, flags)
    if not set_ok or set == false then return end
    local rec = fontRec[fs]
    if not rec then rec = {}; fontRec[fs] = rec end
    rec[1], rec[2], rec[3] = font, size, flags
    squeezed[fs] = rec
end

local function Unsqueeze(fs)
    local saved = fs and squeezed[fs]
    if not saved then return end
    squeezed[fs] = nil
    -- The exact font it had. Not SetFontObject: on this client, setting the font object it already has doesn't undo
    -- the squeeze, and the line came back 1 pixel tall.
    pcall(fs.SetFont, fs, saved[1], saved[2], saved[3])
end

local function Unflatten(tip, i)
    Unsqueeze(FS(tip, "Left", i))
    Unsqueeze(FS(tip, "Right", i))
end

-- The box is sized from the lines still shown, but each line is drawn below the one before it, hidden or not,
-- so a run of hidden lines still pushes everything under it down. The first shown line after a run is
-- therefore anchored straight to the last shown line above it (same offsets), and put back afterwards.
local function Unlink(s)
    for fs, points in pairs(s.moved) do SetPoints(fs, points) end
    wipe(s.moved)
end

-- A hidden line is parked by its bottom on the last shown line's bottom, taking no room whatever its height: a line
-- the game adds after the pass (the comparison's stat changes, added with no Show after them) hangs from the
-- tooltip's last line, so it lands in place at once. Only that line needs parking (Relink). false: its anchors can't
-- be read (secret).
local function Park(L, last, s)
    local points = ReadPoints(L)
    if not points then return false end
    local hit = false
    for _, pt in ipairs(points) do
        if type(pt[2]) == "table" and pt[1] == "TOP" then hit = true end
    end
    if not hit then return true end
    s.moved[L] = points
    L:ClearAllPoints()
    for _, pt in ipairs(points) do
        if pt[1] == "TOP" then
            pcall(L.SetPoint, L, "BOTTOM", last, "BOTTOM", pt[4], 0)
        else
            pcall(L.SetPoint, L, pt[1], pt[2], pt[3], pt[4], pt[5])
        end
    end
    return true
end

-- Only the tooltip's last line is parked: where the other hidden lines sit shows nowhere (the box is sized from the
-- shown lines, each shown line after a hidden run is anchored to the last shown one, and what hangs from a hidden line
-- is faded). When a line can't be placed that way (secret anchors, or a shown line that doesn't hang from the line
-- above it), every hidden line is parked, as before. Dev builds: /trim exp parkall always parks them all.
local NONE = {}
local function Relink(tip, s, n)
    local all = Exp("parkall")
    local last, missed -- the last shown left text; a line that couldn't be placed
    for i = 1, n do
        local L = FS(tip, "Left", i)
        if L and s.hidden[i] and last then
            if (all or i == n) and not Park(L, last, s) then missed = true end
        elseif L and not s.hidden[i] then
            local prev = FS(tip, "Left", i - 1)
            if last and prev ~= last then
                -- Lines here hang from two points: TOP from the line above's BOTTOM, and LEFT from the tooltip.
                local points, hit = ReadPoints(L) or NONE, false
                for _, pt in ipairs(points) do
                    if pt[2] == prev then hit = true end
                end
                if hit then
                    s.moved[L] = points
                    L:ClearAllPoints()
                    for _, pt in ipairs(points) do
                        pcall(L.SetPoint, L, pt[1], pt[2] == prev and last or pt[2], pt[3], pt[4], pt[5])
                    end
                else
                    missed = true
                end
            end
            last = L
        end
    end
    if all or not missed then return end
    last = nil
    for i = 1, n do
        local L = FS(tip, "Left", i)
        if L and s.hidden[i] and last then
            if not s.moved[L] then Park(L, last, s) end
        elseif L and not s.hidden[i] then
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

-- The tooltip's regions and child frames (and theirs), listed again only when one of the counts changes: a tooltip
-- refilled every frame (a loot roll) would otherwise build these lists on every pass.
local regionCache = setmetatable({}, { __mode = "k" })
local function Regions(tip)
    local nr, nc = tip:GetNumRegions(), tip:GetNumChildren()
    local c = regionCache[tip]
    if c and c.nr == nr and c.nc == nc then
        local same = true
        for i, f in ipairs(c.frames) do
            if f:GetNumRegions() ~= c.inner[i] then same = false; break end
        end
        if same then return c end
    end
    c = { nr = nr, nc = nc, regions = { tip:GetRegions() }, frames = { tip:GetChildren() }, inner = {}, all = {},
        known = {}, others = {}, made = 0 }
    -- others: the regions that aren't lines; made: how many lines the tooltip has ever made (all of them stay among
    -- its regions: 200 font strings after one 100-line item). Fade deals with the lines itself.
    local line = {}
    for i = 1, nr or 0 do
        local L, R = FS(tip, "Left", i), FS(tip, "Right", i)
        if not (L or R) then break end
        c.made = i
        if L then line[L] = true end
        if R then line[R] = true end
    end
    for _, r in ipairs(c.regions) do
        c.known[r] = true
        if not line[r] then c.others[#c.others + 1] = r end
    end
    for i, f in ipairs(c.frames) do
        c.known[f] = true
        c.inner[i] = f:GetNumRegions()
        for _, r in ipairs({ f:GetRegions() }) do c.known[r] = true; c.all[#c.all + 1] = r end
    end
    regionCache[tip] = c
    return c
end

local fadeHidden, fadeMemo = {}, {} -- reused: a pass every frame would otherwise make them anew each time
local function Fade(tip, s, n)
    local hidden, memo = fadeHidden, fadeMemo -- the hidden lines' font strings; what Hangs found
    wipe(hidden)
    wipe(memo)
    for i in pairs(s.hidden) do
        if i <= n then
            local L, R = FS(tip, "Left", i), FS(tip, "Right", i)
            if L then hidden[L] = true end
            if R then hidden[R] = true end
        end
    end
    if not next(hidden) then return end
    local c = Regions(tip)
    -- The lines past the current ones (left from a longer tooltip, empty and hidden) hang from the last line: when
    -- it is hidden they are faded as before (a line added after the pass stays unseen until the next one), without
    -- reading each one's anchors. When it is shown they hang from shown lines and are left as they are.
    if s.hidden[n] then
        for i = n + 1, c.made do
            local L, R = FS(tip, "Left", i), FS(tip, "Right", i)
            if L then hidden[L] = true; if not s.faded[L] then s.faded[L] = L:GetAlpha(); L:SetAlpha(0) end end
            if R then hidden[R] = true; if not s.faded[R] then s.faded[R] = R:GetAlpha(); R:SetAlpha(0) end end
        end
    end
    local frames, inner, known = c.frames, c.all, c.known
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
        if not s.faded[obj] and Hangs(obj, 0) then
            s.faded[obj] = obj:GetAlpha()
            obj:SetAlpha(0)
        end
    end
    for _, r in ipairs(c.others) do Try(r) end
    for _, f in ipairs(frames) do Try(f) end
    for _, r in ipairs(inner) do Try(r) end
end

-- keepOwners: the post call (OnItem) resets after other addons' post calls added their lines; who added them stays.
local function Reset(tip, keepOwners)
    local s = state[tip]
    if not s then return end
    if keepOwners ~= true then wipe(s.owner); wipe(s.pinned) end
    Unlink(s)
    Unfade(s)
    for i in pairs(s.hidden) do Unflatten(tip, i) end -- the lines get reused for the next tooltip
    s.item, s.protected, s.sellPrice, s.gameRight, s.hint, s.lastN, s.passes = nil, nil, nil, nil, nil, nil, nil
    s.drawn, s.drawnRight, s.drawnSell, s.again, s.restored = nil, nil, nil, nil, nil
    s.later, s.sigGen, s.fillWait = nil, nil, nil
    if s.probe then s.probe, s.clean = nil, 0 end -- the last fill tried while not held never reported its end (Filled)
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
    if color then pcall(fs.SetTextColor, fs, unpack(color)) end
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
    local raw, lt, ls, rt, rs = s.raw
    if raw.pass[i] == s.passId then -- read by this pass's Snapshot, and nothing has touched the line since
        lt, ls, rt, rs = raw.lt[i], raw.ls[i], raw.rt[i], raw.rs[i]
    else
        lt, ls, rt, rs = L and L:GetText(), L and L:IsShown(), R and R:GetText(), R and R:IsShown()
    end
    local t = s.tuples[i] -- reused: every refill hides the same lines again
    if not t then t = {}; s.tuples[i] = t end
    t[1], t[2], t[3], t[4] = lt, ls, rt, rs
    -- A side that isn't shown wasn't sorted, so its text wasn't checked: kept (to put back, and for /trim dump) only
    -- when it is readable.
    if not ls and not Readable(lt) then t[1] = nil end
    if not rs and not Readable(rt) then t[3] = nil end
    s.hidden[i] = t
    -- A side with no text that isn't shown has nothing to blank or hide: it is only squeezed.
    if L then
        if ls or lt ~= nil then L:SetText(""); L:Hide() end
        Squeeze(L)
    end
    if R then
        if rs or rt ~= nil then R:SetText(""); R:Hide() end
        Squeeze(R)
    end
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
local indentMemo, indentCount = {}, 0
local function Indented(t)
    if type(t) ~= "string" then return false end
    local m = indentMemo[t]
    if m == nil then
        m = (t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")):find("^%s") ~= nil
        if indentCount > 4000 then wipe(indentMemo); indentCount = 0; ns.memoWipes = (ns.memoWipes or 0) + 1 end
        indentMemo[t], indentCount = m, indentCount + 1
    end
    return m
end

-- Every line's text as Classify sees it, read once per pass into the tooltip's own reused tables (b): a line hidden
-- on the last pass that stays hidden gives the texts saved then; the game's lines give their left text and the text
-- an addon put on their right. The font strings' own texts and shown states go in s.raw, for HideLine. b.ok: no
-- value Classify reads is secret.
local function Snapshot(tip, s, b, n)
    local prot = math.min(s.protected or 1, n)
    local lt, rt, gr, own = b.lt, b.rt, b.gr, b.own
    local raw = s.raw
    local ok = true
    for i = 1, n do
        local L, R = FS(tip, "Left", i), FS(tip, "Right", i)
        if i <= prot then
            local mine = s.gameRight and s.gameRight[i] -- what the game put on the right of this line ("" for nothing)
            local kept = s.right[i] -- its right side, hidden on the last pass and still blank: as it was then
            local r
            if kept then r = mine and kept[2] and kept[1] else r = mine and R and R:IsShown() and R:GetText() end
            lt[i], rt[i], gr[i], own[i] = L and L:GetText(), r, mine, nil
        else
            local saved = s.hidden[i] -- hidden on the last pass and still blank: the texts as they were then
            if saved then
                lt[i], rt[i] = saved[2] and saved[1] or nil, saved[4] and saved[3] or nil
            else
                local a, sa = L and L:GetText(), L and L:IsShown()
                local c, sc = R and R:GetText(), R and R:IsShown()
                raw.lt[i], raw.ls[i], raw.rt[i], raw.rs[i], raw.pass[i] = a, sa, c, sc, s.passId
                lt[i], rt[i] = sa and a or nil, sc and c or nil
            end
        end
        local fine = AllReadable(lt[i], rt[i])
        if not fine then ok = false end
        if i > prot then -- who added it: by its text where known (ownerOf), else by the line it was added on
            local t, o = lt[i], s.owner[i]
            if fine and t and t ~= "" and not s.pinned[i] then o = ownerOf[t] or o end
            gr[i], own[i] = nil, o
        end
    end
    b.n, b.prot, b.ok = n, prot, ok
    return b
end

-- The last pass's decisions stand when nothing they depend on changed: the same lines (texts as Classify reads them,
-- the game's right-side texts, who added each line), the same settings (ns.version covers the layout, words, blocks,
-- links, muted addons and switches), the same keys held and the same sell price. A tooltip refilled with the same
-- item every frame (a loot roll) is then only re-hidden, not sorted again.
local function SameAs(m, b, s, db)
    if not (m and m.ok and b.ok) then return false end
    if m.n ~= b.n or m.prot ~= b.prot or m.version ~= ns.version or m.keys ~= s.keys or m.sell ~= s.sellPrice
        or m.dedupe ~= db.dedupe or m.blanks ~= db.blanks then
        return false
    end
    local mlt, mrt, mgr, mown, blt, brt, bgr, bown = m.lt, m.rt, m.gr, m.own, b.lt, b.rt, b.gr, b.own
    for i = 1, b.n do
        if mlt[i] ~= blt[i] or mrt[i] ~= brt[i] or mgr[i] ~= bgr[i] or mown[i] ~= bown[i] then return false end
    end
    return true
end

-- Read and sort every line. Returns a list of entries in line order: the game's own lines (game = true), text
-- added on their right side (right = true), then the lines addons added.
local function Classify(tip, s, b)
    local n = b.n
    local list = {}
    for i = 1, b.prot do
        local lt = b.lt[i]
        local e = { i = i, game = true, text = "" }
        if Readable(lt) then
            local _, kind, key = ns.Classify(lt, nil)
            e.text, e.kind = key, kind
        end
        e.blank = e.text == ""
        list[#list + 1] = e
        local mine, rt = b.gr[i], b.rt[i] -- what the game put on the right of this line, and what is there (Snapshot)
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
        local lt, rt = b.lt[i], b.rt[i]
        local e = { i = i, text = "", owner = b.own[i] }
        if Readable(lt) and Readable(rt) then
            local opens, weak
            e.group, e.kind, e.text, opens, weak = ns.Classify(lt, rt)
            local own = e.owner and ns.OWNER_BLOCK[e.owner]
            if own and e.text ~= "" then e.group, opens, weak = own, false, false end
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
    -- its marker line to its own last line (or the tooltip's end), except the game's own lines there and the lines
    -- another addon added (they keep their own block: ItemTree moves lines added after it above its last line).
    for k, e in ipairs(list) do
        local id = not (e.game or e.right or e.locked) and ns.ForeignBlock(e.text)
        if id then
            local first = k -- no blank line above it: from the marker line on
            for j = k - 1, 1, -1 do
                if list[j].game or list[j].right then break end
                if list[j].blank then first = j; break end
            end
            local last = #list
            for j = k, #list do
                if ns.ForeignEnd(id, list[j].text) then last = j; break end
            end
            for j = first, last do
                local x = list[j]
                if not (x.game or x.right) and x.group ~= "game" and (x.blank or not ns.OwnedElsewhere(id, x.owner)) then
                    x.group, x.region, x.unsorted = id, true, nil
                end
            end
            break
        end
    end
    return list
end

-- Hide each block whose key isn't held. A blank line belongs to no block, except inside a block that lays
-- itself out.
-- An addon you unticked for a block (the Duplicates tab) has its lines in that block hidden whatever key is held.
local openNow = {} -- per pass: is each block's key held (the keys can't change during a pass)
local function Gate(list, db)
    wipe(openNow)
    for _, e in ipairs(list) do
        if not e.game and e.group ~= "game" and (e.region or not e.blank) then
            local muted = e.owner and not e.region and db.muted[e.group]
            if muted and muted[e.owner] then
                e.why = "muted"
            else
                local g = e.group
                local open
                if g == nil then open = true else
                    open = openNow[g]
                    if open == nil then open = ns.BlockOpen(g); openNow[g] = open end
                end
                if not open then e.why = g end
            end
        end
    end
end

-- Which addons add lines to which block, for the Duplicates tab: one sample line each, kept in the settings.
-- During the demo tour only its made-up addons are learned: a real addon's sample can name your characters.
local function Learn(list, db)
    for _, e in ipairs(list) do
        if e.owner and e.group and e.group ~= "game" and not e.game and not e.blank and not e.locked
            and not (ns.demo and not e.owner:find("^Demo")) then
            local seen = db.seen[e.group]
            if not seen then seen = {}; db.seen[e.group] = seen end
            if not seen[e.owner] then seen[e.owner] = { sample = e.text:sub(1, 80) } end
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
        if s.hintColor then pcall(R.SetTextColor, R, unpack(s.hintColor)) end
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
    local block = (e.group and ns.BlockLabel(e.group) or "?") .. (e.owner and (", " .. e.owner) or "")
    if e.why == "muted" then return "hidden: unticked [" .. block .. "]" end
    local side = e.right and " (right side)" or ""
    if e.why == "blank" or e.why == "heading" then return "hidden: " .. e.why end
    if e.why == "repeat" then return "hidden: repeat [" .. block .. "]" .. side end
    if e.why then return ("hidden [%s: %s]%s"):format(block, ns.SlotKeys(ns.SlotOf(e.group)), side) end
    if e.blank and not e.region then return "shown" end
    return "shown [" .. block .. "]" .. side
end

-- The last pass's lines, kept raw (texts and entries); /trim dump and the copy saved at logout (lastDump, to read
-- from disk while tuning the rules) build their lines from them when asked, not on every pass.
local lastRaw = { raw = {}, n = 0 } -- reused: a pass every frame would otherwise make a table per line
local function Remember(tip, s, list)
    local raw = lastRaw.raw
    for k, e in ipairs(list) do
        local a, b
        if e.right then
            a = s.right[e.i] and s.right[e.i][1] or e.text
        elseif s.hidden[e.i] then
            a, b = s.hidden[e.i][1], s.hidden[e.i][3]
        else
            local L, R = FS(tip, "Left", e.i), FS(tip, "Right", e.i)
            local lt, rt = L and L:GetText(), R and R:IsShown() and R:GetText()
            a, b = Readable(lt) and lt or "?", Readable(rt) and rt or nil
        end
        local r = raw[k]
        if not r then r = {}; raw[k] = r end
        r.e, r.a, r.b = e, a, b
    end
    lastRaw.n, lastRaw.protected, lastRaw.passes, lastRaw.set = #list, s.protected, s.passes, true
end
function ns.LastDump()
    if not lastRaw.set then return nil end
    local lines = {}
    for k = 1, lastRaw.n do
        local r = lastRaw.raw[k]
        local text = r.e.right and (r.a or "") or ((r.a or "") .. "  " .. (r.b or ""))
        lines[k] = { ns.Plain(text), Tag(r.e) }
    end
    return { lines = lines, protected = lastRaw.protected, passes = lastRaw.passes }
end
local logoutFrame = CreateFrame("Frame")
logoutFrame:RegisterEvent("PLAYER_LOGOUT")
logoutFrame:SetScript("OnEvent", function()
    local db = ns.DB()
    if db then db.lastDump = ns.LastDump() end
end)

-- Dev builds: the last 80 passes (tooltip, what started it, lines, lines hidden), saved with the settings, to see a
-- tooltip being tidied over and over (flicker) from disk.
-- Each line: time, tooltip, what happened (a pass with its cause and milliseconds, "skip" for a Show that changed
-- nothing), its lines, lines hidden, and the tooltip's height and top left (to see it move).
-- TipTrim's own work since login, in every build and never reset (each reader keeps its own starting copy: Since):
-- passes with the milliseconds of the pass and of the Show after it (other addons' Show hooks run in it), skipped
-- Shows, lines added late, owner look-ups, refills undone (resets), new items read (OnItem), hidden tooltips put back
-- (hides), the seconds with a pass in them, the passes' lines, Shows held inside an item fill (held, also counted in
-- deferred), fills that never reported their end (unclosed), Shows that waited for the frame's end because their
-- tooltip was refilled more than 3 times in it (capped, also counted in deferred), and ms: the timed work counted
-- once. Each kind's ms is its own (a comparison tidied, or a refill undone, inside the main tooltip's Show is that
-- pass's or reset's, not the Show's; a flush's own time is in passMs), so passMs, showMs, resetMs, itemMs, hideMs and
-- ownerMs add up to ms.
local perf = { calls = 0, deferred = 0, passes = 0, passMs = 0, showMs = 0, skips = 0, adds = 0, owners = 0,
    ownerMs = 0, resets = 0, resetMs = 0, items = 0, itemMs = 0, hides = 0, hideMs = 0, passSecs = 0, lines = 0,
    held = 0, unclosed = 0, capped = 0, ms = 0, gtShows = 0, gtShowsUpdated = 0 }
-- gtShows: frames GameTooltip was shown in (OnShow); gtShowsUpdated: those where its per-frame update ran after that,
-- in the same frame. Backlog 12 asks whether a hover's passes can always wait for that update's end.
-- TipTrim's clock, in ms: GetTimePreciseSec where the client has it (no addon can reset it), else debugprofilestop,
-- which another addon's debugprofilestart resets: a piece of work timed across that counts only the pieces nested in
-- it (0 ms when there are none), never less (Done).
local precise = rawget(_G, "GetTimePreciseSec")
local clock = type(precise) == "function" and function() return precise() * 1000 end or debugprofilestop
local function Clock() return clock and clock() or 0 end
local devBuild = false -- set at login: the version can't change while playing

-- Per frame (GetTime is the same all through one): TipTrim's milliseconds, its passes on each tooltip and the most
-- lines one had. The game's addon profiler counts TipTrim's tooltip hooks for the tooltip's owner, not for TipTrim,
-- so only these numbers show what TipTrim costs. Each reader (the dev perf log, /trim perf) keeps the worst frame since
-- it started over; LagLens's is the worst of the last 30 to 60 seconds (LensWindow).
local frameAt, frameMs, framePasses, frameLines, passSec = -1, 0, 0, 0, -1
local frameTips = {} -- passes this frame per tooltip, by short name (SHORT)
-- Also per frame: passes that sorted their lines again (not the last pass's decisions: SameAs), lines sorted afresh
-- (not in the rules' memo: a cold memo after a login or reload) and the ms of the Shows after the passes.
local frameFresh, frameSorted, frameShow = 0, 0, 0
local SHORT = { GameTooltip = "GT", ShoppingTooltip1 = "ST", ShoppingTooltip2 = "ST", ItemRefTooltip = "IR",
    ItemRefShoppingTooltip1 = "IS", ItemRefShoppingTooltip2 = "IS", TipTrimDemoTooltip = "DT" }
local readers = {}
local function NoWorst(r)
    r.worstMs, r.worstPasses, r.worstLines, r.worstAt = 0, 0, 0, -1
    r.worstFresh, r.worstSorted, r.worstShow = 0, 0, 0
    wipe(r.worstTips)
end
local function Reader()
    local r = { base = {}, at = 0, worstTips = {}, cutAt = -1, cutMs = 0, cutPasses = 0 }
    NoWorst(r)
    readers[#readers + 1] = r
    return r
end
-- LagLens reads the worst frame at each snapshot and for /laglens api, so reading it changes nothing: it is the worst
-- of two 30-second windows, the one going on (forLens, a reader) and the one before (lensPrev).
local LENS_WINDOW = 30
local forLens, lensPrev, lensWin = nil, { worstTips = {} }, -1
NoWorst(lensPrev)
local function LensWindow(now)
    local w = math.floor(now / LENS_WINDOW)
    if not forLens or w == lensWin then return end
    if w == lensWin + 1 then -- the window going on becomes the one before
        lensPrev.worstMs, lensPrev.worstPasses, lensPrev.worstLines, lensPrev.worstAt =
            forLens.worstMs, forLens.worstPasses, forLens.worstLines, forLens.worstAt
        lensPrev.worstFresh, lensPrev.worstSorted, lensPrev.worstShow =
            forLens.worstFresh, forLens.worstSorted, forLens.worstShow
        wipe(lensPrev.worstTips)
        for k, v in pairs(forLens.worstTips) do lensPrev.worstTips[k] = v end
    else -- a quiet window between: nothing in the one before
        NoWorst(lensPrev)
    end
    NoWorst(forLens)
    lensWin = w
end
local function NewFrame(now)
    frameAt, frameMs, framePasses, frameLines = now, 0, 0, 0
    frameFresh, frameSorted, frameShow = 0, 0, 0
    wipe(frameTips)
end

-- Timed work comes in regions: a pass with its Show, a refill undone (reset), a new item read, a hidden tooltip put
-- back, a flush of the tooltips waiting to be tidied. One can run inside another (a comparison refilled and tidied
-- inside the main tooltip's Show, a flush's passes): only the outermost one adds its time, so nothing counts twice.
-- The depth is kept per frame: a region an error stopped is closed when the next frame starts (Timed's regions always
-- end).
local depth, depthAt = 0, -1
local inner = {} -- per depth: the ms of the regions nested in the open one (Done leaves them out of its own ms)
local logMs = 0 -- dev builds: time spent writing the pass log (LogPass), left out of the regions it ran in
-- A script of one of TipTrim's own frames runs (ns.OwnScript): the frame it runs in.
local ownAt = -1
local lensTime, lensMark -- LagLens.Time and LagLens.Mark, when LagLens is installed and has them

-- The outermost region's ms: into TipTrim's totals, its frame and each reader's worst frame, and to LagLens.Time,
-- once and in the frame it ran in.
local function Spent(ms)
    local now = GetTime()
    if now ~= frameAt then NewFrame(now) end
    LensWindow(now)
    perf.ms, frameMs = perf.ms + ms, frameMs + ms
    if lensTime and ms > 0 and ownAt ~= now then pcall(lensTime, ns.ADDON_NAME, ms) end
    for _, r in ipairs(readers) do
        local fMs, fPasses = frameMs, framePasses
        if r.cutAt == now then fMs, fPasses = fMs - r.cutMs, fPasses - r.cutPasses end -- it started over in this frame
        if fMs > r.worstMs then
            r.worstMs, r.worstPasses, r.worstLines, r.worstAt = fMs, fPasses, frameLines, now
            r.worstFresh, r.worstSorted, r.worstShow = frameFresh, frameSorted, frameShow
            wipe(r.worstTips)
            for k, v in pairs(frameTips) do r.worstTips[k] = v end
        end
    end
end
-- A region starts: returns the clock and the pass log's time so far, for Done.
local function Begin()
    local now = GetTime()
    if now ~= depthAt then depth, depthAt = 0, now end
    depth = depth + 1
    inner[depth] = 0
    return Clock(), logMs
end
-- A region ends: its own ms, for its kind's total: without the pass log written in it or the regions nested in it.
-- Its whole ms goes to the region it's in, or to Spent when it's the outermost.
local function Done(t0, log0)
    local ms = Clock() - t0 - (logMs - log0)
    local nested = inner[depth] or 0
    if ms < nested then ms = nested end -- the clock was reset in it (debugprofilestart): only the nested ms is known
    local own = ms - nested
    depth = depth - 1
    if depth <= 0 then
        depth = 0
        Spent(ms)
    else
        inner[depth] = (inner[depth] or 0) + ms
    end
    return own
end
-- fn(...) as one region that always ends, even when fn fails (another addon's hook can error inside it): otherwise the
-- rest of its frame's regions would count in their kinds but not in ms, and a flush's timer would never be set again.
-- The error goes to the error handler where it was raised (xpcall, inside the region), so BugSack keeps that code's
-- stack and locals. Returns the region's own ms and fn's first result: add that ms to its kind after the call (work
-- inside it adds to the same totals).
local function Timed(fn, ...)
    local t0, log0 = Begin()
    local ok, res = xpcall(fn, geterrorhandler(), ...)
    local own = Done(t0, log0)
    if not ok then res = nil end
    return own, res
end

-- Each pass, nested ones too: its frame's passes, tooltips and lines, and since login its lines and cause.
local CAUSE = { show = "sh", later = "lt", again = "ag", defer = "df", refresh = "rf", onshow = "os", fill = "fl" }
local causes, maxLines = {}, 0
local function Passed(s, lines, cause)
    local now = GetTime()
    if now ~= frameAt then NewFrame(now) end
    framePasses = framePasses + 1
    frameTips[s.short] = (frameTips[s.short] or 0) + 1
    if lines > frameLines then frameLines = lines end
    if lines > maxLines then maxLines = lines end
    perf.lines = perf.lines + lines
    local c = CAUSE[cause] or "ot"
    causes[c] = (causes[c] or 0) + 1
    local sec = math.floor(now)
    if sec ~= passSec then passSec, perf.passSecs = sec, perf.passSecs + 1 end
end

-- A script of one of TipTrim's own frames (its MODIFIER_STATE_CHANGED handler, its settings window): the game's
-- profiler charges it to TipTrim already, so the work it runs isn't sent to LagLens.Time. It still counts in TipTrim's
-- own totals. Kept per frame: a script an error stopped doesn't leave it on.
function ns.OwnScript(fn)
    return function(...)
        local was = ownAt
        ownAt = GetTime()
        fn(...)
        ownAt = was
    end
end
-- What happened since the reader last started over: each counter's difference, the seconds, the worst frame.
local function Since(r, now)
    local d = {}
    for k, v in pairs(perf) do d[k] = v - (r.base[k] or 0) end
    d.secs = now - r.at
    if r.worstAt >= 0 then d.worstMs, d.worstPasses, d.worstAgo = r.worstMs, r.worstPasses, now - r.worstAt end
    return d
end
-- In the middle of a frame (/trim perf reset, the dev perf log's second), the frame's work so far was before it: Spent
-- leaves that out of this reader's worst frame.
local function StartOver(r, now)
    for k, v in pairs(perf) do r.base[k] = v end
    r.at = now
    NoWorst(r)
    r.cutAt, r.cutMs, r.cutPasses = frameAt, frameMs, framePasses
end

-- LagLens, an optional dependency (it loads first). LagLens.Time came in LagLens 1.0.0; 0.2.0 has Provide and Mark;
-- most players have no LagLens. Each function is looked up on its own, at load and again at login.
local loadAt, lastOn, offSince, offSecs = 0, nil, nil, 0
local lastExp = {}
local function Round(v) return math.floor(v * 10 + 0.5) / 10 end
-- "43.9ms 21p GT18 ST3 103l f4 n60 s2.1 12s": the worst frame's ms, passes, passes per tooltip, most lines, passes
-- that sorted afresh (f), lines sorted afresh (n), ms of the Shows after the passes (s) and seconds ago.
local TIP_ORDER = { "GT", "ST", "IR", "IS", "DT", "OT" }
local function WorstText(r, now)
    if r.worstAt < 0 then return nil end
    local parts = { ("%.1fms %dp"):format(r.worstMs, r.worstPasses) }
    for _, k in ipairs(TIP_ORDER) do
        if r.worstTips[k] then parts[#parts + 1] = k .. r.worstTips[k] end
    end
    parts[#parts + 1] = ("%dl f%d n%d s%.1f %ds"):format(r.worstLines, r.worstFresh or 0, r.worstSorted or 0,
        r.worstShow or 0, math.floor(now - r.worstAt + 0.5))
    return table.concat(parts, " "):sub(1, 80)
end
-- "sh12 lt4": passes since login by what started them (show, later, again, defer, refresh, onshow, fill, other);
-- left out when there are none yet or it wouldn't fit in 80 characters.
local CAUSE_ORDER = { "sh", "lt", "ag", "df", "rf", "os", "fl", "ot" }
local function CauseText()
    local parts = {}
    for _, c in ipairs(CAUSE_ORDER) do
        if causes[c] then parts[#parts + 1] = c .. causes[c] end
    end
    local text = table.concat(parts, " ")
    return (text ~= "" and #text <= 80) and text or nil
end
-- Read at each LagLens snapshot and by /laglens api, changing nothing: counters since login (a reader diffs two
-- snapshots; up gives rates from one) and the worst frame of the last 30 to 60 seconds, with its age. ms is TipTrim's
-- work and the redraw it asks for (other addons' Show hooks run then too): passes and their Shows (passMs, showMs),
-- refills undone, new items read, hidden tooltips put back and owner look-ups. held: Shows inside an item fill that
-- waited for its end; unclosed: fills that never reported their end. 19 keys at most (LagLens keeps 20), strings of
-- 80 characters at most.
local function ForLagLens()
    local now = GetTime()
    LensWindow(now)
    local worst = lensPrev.worstMs > forLens.worstMs and lensPrev or forLens
    local out = { ver = tostring(ns.Version()):sub(1, 80), on = lastOn ~= false, up = Round(now - loadAt),
        offSecs = Round(offSecs + (offSince and now - offSince or 0)), ms = Round(perf.ms), passes = perf.passes,
        passMs = Round(perf.passMs), showMs = Round(perf.showMs), resets = perf.resets, fills = perf.items,
        deferred = perf.deferred, hides = perf.hides, owners = perf.owners, adds = perf.adds, held = perf.held,
        unclosed = perf.unclosed, worst = WorstText(worst, now), causes = CauseText(),
        lines = perf.passes > 0 and ("%.1f/%d"):format(perf.lines / perf.passes, maxLines) or "0/0" }
    return out
end
local function LensMark(text)
    if lensMark then pcall(lensMark, ns.ADDON_NAME, text) end
end
-- TipTrim switched on or off (/trim on, off or toggle, the key binding, the settings window) is a LagLens mark, and
-- counts the seconds it was off; dev builds also mark the experiments (/trim exp). Not during the demo tour: its
-- settings are a copy that's thrown away.
local function Switches()
    local db = ns.DB()
    if ns.demo or not db then return end
    local now, on = GetTime(), db.enabled and true or false
    local exp = type(db.exp) == "table" and db.exp or {} -- a saved value that isn't a table is passed over
    if lastOn == nil then -- the first look, at load: nothing to compare with yet
        lastOn, offSince = on, not on and now or nil
        for flag, v in pairs(exp) do lastExp[flag] = v and true or false end
        return
    end
    if on ~= lastOn then
        lastOn = on
        LensMark(on and "trim on" or "trim off")
        if not on then offSince = now
        elseif offSince then offSecs, offSince = offSecs + now - offSince, nil end
    end
    if not devBuild then return end
    for flag in pairs(exp) do lastExp[flag] = lastExp[flag] or false end
    for flag, was in pairs(lastExp) do
        local is = exp[flag] and true or false
        if is ~= was then
            lastExp[flag] = is
            LensMark(("exp %s %s"):format(flag, is and "on" or "off"))
        end
    end
end
table.insert(ns.listeners, Switches)
local function FindLagLens()
    local lens = rawget(_G, "LagLens")
    if type(lens) ~= "table" then lens = {} end
    lensTime = type(lens.Time) == "function" and lens.Time or nil
    lensMark = type(lens.Mark) == "function" and lens.Mark or nil
    if type(lens.Provide) == "function" then
        forLens = forLens or Reader()
        pcall(lens.Provide, ns.ADDON_NAME, ForLagLens)
    end
end
-- /trim perf (Slash.lua): TipTrim's work since login or the last /trim perf reset, with the worst frame in it.
local forChat = Reader()
-- /trim perf: the tooltips whose Shows no longer wait for a fill's end (3 fills in a row never reported it).
function ns.FillsOff()
    local names = {}
    for tip, s in pairs(state) do
        if s.fillsOff then names[#names + 1] = tip:GetName() or "?" end
    end
    table.sort(names)
    return table.concat(names, ", ")
end
function ns.PerfReport(reset)
    local now = GetTime()
    local d = Since(forChat, now)
    if reset then
        StartOver(forChat, now)
        passSec = -1 -- this second counts again if it has tidying after the reset (only /trim perf reads passSecs)
    end
    return d
end

local function Num(v) return (Readable(v) and type(v) == "number") and ("%.1f"):format(v) or "?" end
local function LogPass(tip, what, hidden)
    local t0 = Clock() -- its own time stays out of TipTrim's timed regions (logMs)
    local db = ns.DB()
    db.passLog = db.passLog or {}
    local ok, h, l, t = pcall(function() return tip:GetHeight(), tip:GetLeft(), tip:GetTop() end)
    table.insert(db.passLog, 1, ("%.3f %s %s lines=%d hidden=%s h=%s at=%s,%s"):format(GetTime(), tip:GetName(),
        what or "show", tip:NumLines(), tostring(hidden or "-"), ok and Num(h) or "?", ok and Num(l) or "?",
        ok and Num(t) or "?"))
    for k = #db.passLog, 151, -1 do db.passLog[k] = nil end
    logMs = logMs + Clock() - t0
end
ns.LogPass = LogPass

-- A pass changes only what changed. A line hidden on the last pass stays as it was (blank, squeezed) while it is to
-- stay hidden; it is put back only if it is to show now, or if another addon wrote to it meanwhile (then it is that
-- addon's, sorted afresh). Lines added since are sorted and hidden as usual. A refill still puts everything back
-- (Reset), so the first pass after it starts clean. On a tooltip that gets its lines in three batches every frame
-- (a loot roll's item), each batch after the first costs only its own lines.
local function Written(fs)
    if not fs then return false end
    local t = fs:GetText()
    return not (Readable(t) and (t == nil or t == ""))
end
local function Reconcile(tip, s, n)
    for i, saved in pairs(s.hidden) do
        local L, R = FS(tip, "Left", i), FS(tip, "Right", i)
        if i > n or Written(L) or Written(R) then
            Unflatten(tip, i)
            Put(L, saved[1], saved[2])
            Put(R, saved[3], saved[4])
            s.hidden[i] = nil
        end
    end
    for i in pairs(s.right) do
        if i > n or Written(FS(tip, "Right", i)) then s.right[i] = nil end -- that addon's text and colour now
    end
end
-- A line kept hidden: hidden again if an addon showed it, and squeezed again if one set its font.
local function Rehide(fs)
    if not fs then return end
    if fs:IsShown() then fs:Hide() end
    local saved = squeezed[fs]
    if saved then
        local ok, _, size = pcall(fs.GetFont, fs)
        if ok and Readable(size) and type(size) == "number" and size > TINY + 0.5 then
            pcall(fs.SetFont, fs, saved[1], TINY, saved[3])
        end
    end
end

-- Dev builds: milliseconds per step of the pass, summed for the perf log (steps=...).
local steps, stepAt = {}, 0
local function Step(name)
    if not (devBuild and clock) then return end
    local now = clock()
    if name then steps[name] = (steps[name] or 0) + now - stepAt end
    stepAt = now
end

-- Each tooltip keeps the decisions for a few line counts: a fill that arrives in batches with a pass after each (a
-- loot roll's item) then finds each batch's decisions again on the next fill.
local MEMOS = 4
local function Buffer() return { lt = {}, rt = {}, gr = {}, own = {}, wantLine = {}, wantRight = {}, gated = {} } end
-- What a decided list does: the lines and right sides it hides, how many, and the hint (the keys that would show
-- more). Worked out once and kept with the list.
local function Plan(b, list)
    local wantLine, wantRight, gated, count = b.wantLine, b.wantRight, b.gated, 0
    wipe(wantLine); wipe(wantRight); wipe(gated)
    for _, e in ipairs(list) do
        if e.why then
            if e.right then wantRight[e.i] = true else wantLine[e.i] = true end
            count = count + 1
            if e.why == e.group then gated[ns.SlotOf(e.group)] = true end
        end
    end
    b.hiddenCount, b.hint = count, HintText(gated)
end

local function Pass(tip, s, db)
    Step()
    ClearHint(tip, s)
    Unlink(s) -- anchors and fades are worked out afresh each pass
    Unfade(s)
    if not db.enabled then Restore(tip, s) return 0 end
    local first = FS(tip, "Left", 1)
    if first and not Readable(first:GetText()) then -- secret (a unit in combat): left as the game drew it
        Restore(tip, s)
        return 0
    end
    local n = tip:NumLines() -- a pass adds no lines (and TipTrim's own hooks wait while it runs: s.busy)
    squeezeOn = Exp("squeeze")
    Reconcile(tip, s, n)
    Step("restore")
    s.passId = s.passId + 1
    local b, m = s.spare, s.memos[n] -- a free buffer, and the decisions kept for this line count
    Snapshot(tip, s, b, n)
    if SameAs(m, b, s, db) then
        b = m
        Step("classify")
    else
        local now, sorted0 = GetTime(), ns.sorted or 0
        local list = Classify(tip, s, b)
        if now ~= frameAt then NewFrame(now) end -- counted here, so a pass nested in this one counts once
        frameFresh, frameSorted = frameFresh + 1, frameSorted + (ns.sorted or 0) - sorted0
        Step("classify")
        Gate(list, db)
        Learn(list, db)
        if db.dedupe then Dedupe(list, s) end
        HideOrphanHeaders(list)
        if db.blanks then MergeBlanks(list) end
        b.list, b.version, b.keys, b.sell = list, ns.version, s.keys, s.sellPrice
        b.dedupe, b.blanks = db.dedupe, db.blanks
        Plan(b, list)
        if b.ok then -- decisions read from a secret value are never reused, so they don't replace kept ones
            if not m then
                s.memoCount = s.memoCount + 1
                if s.memoCount > MEMOS then wipe(s.memos); s.memoCount = 1 end
            end
            s.memos[n], s.spare = b, m or Buffer()
        end
    end
    Step("rules")
    local list, wantLine, wantRight = b.list, b.wantLine, b.wantRight
    for i, saved in pairs(s.hidden) do -- hidden last pass, to show now
        if not wantLine[i] then
            Unflatten(tip, i)
            Put(FS(tip, "Left", i), saved[1], saved[2])
            Put(FS(tip, "Right", i), saved[3], saved[4])
            s.hidden[i] = nil
        end
    end
    for i, saved in pairs(s.right) do
        if not wantRight[i] then
            Put(FS(tip, "Right", i), saved[1], saved[2], saved[3])
            s.right[i] = nil
        end
    end
    for _, e in ipairs(list) do
        if e.why then
            if e.right then
                if s.right[e.i] then Rehide(FS(tip, "Right", e.i)) else HideRight(tip, s, e.i) end
            elseif s.hidden[e.i] then
                Rehide(FS(tip, "Left", e.i))
                Rehide(FS(tip, "Right", e.i))
            else
                HideLine(tip, s, e.i)
            end
        end
    end
    Step("hide")
    if not Exp("norelink") then Relink(tip, s, n) end
    Step("relink")
    local ok, err = true, nil
    if not Exp("nofade") then ok, err = pcall(Fade, tip, s, n) end
    if not ok then ns.Log("verbose", "fading: " .. tostring(err)) end
    Step("fade")
    if db.hint then SetHint(tip, s, b.hint) end
    s.passes = (s.passes or 0) + 1
    Step("hint")
    Remember(tip, s, list)
    Step("remember")
    if ns.ChatLevel() == "verbose" then
        ns.Log("verbose", ("tidied %s: %d line(s) hidden"):format(tip:GetName(), b.hiddenCount))
    end
    return b.hiddenCount
end

-- cause: what started the pass, for the pass log (dev builds): show, later, again, defer, refresh, onshow, fill.
-- What a pass depends on: the fill, its line count, the settings and the keys held. A Show with all of them as
-- they were (each addon's post call shows the tooltip again; the game refills a bag item's tooltip and its
-- comparison five times a second) changes nothing, so it is skipped.
local SIG_SLOTS, SIG_BITS = { "lctrl", "rctrl", "lalt", "ralt", "lshift", "rshift" }, { 1, 2, 4, 8, 16, 32 }
local function KeysHeld()
    local keys = 0
    for k, slot in ipairs(SIG_SLOTS) do
        if ns.SlotDown(slot) then keys = keys + SIG_BITS[k] end
    end
    return keys
end

-- One pass per tooltip per frame. Inside GameTooltip's per-frame update the game refills a bag item's tooltip, and
-- its comparison several times over (its own refresh, then each addon that asks for the comparison again), and only
-- the last fill is drawn. So while that update is still to run this frame, a pass waits for TipTrim's hook at its
-- end, which tidies each tooltip that changed once. A comparison tooltip filled but not placed yet (it can't be
-- seen until AnchorShoppingTooltips places it) waits for that. Anything else is tidied at once, as before, and a
-- next-frame timer catches what is still waiting. One timer at most, and a tooltip deferred while that timer's own
-- flush runs waits for the hooks instead of setting another: a zero-delay timer set from a timer runs in the same
-- frame, and the stress test showed that chain running about 49,000 times a second.
-- An item fill (the game's ProcessInfo, or RefreshData; s.filling: the frame it began in) calls Show many times:
-- each addon's post call shows the tooltip, then the game does. Nothing is drawn before the fill returns, so its
-- Shows wait (counted as held) and the fill's end tidies once (Filled). A fill still open in a later frame, at the
-- end of GameTooltip's update or when a timer runs, never reported its end (an error inside it): its Shows are tidied
-- then (Unclosed), and after 3 such fills in a row that tooltip's Shows are tidied at once again (fillsOff, shown in
-- /trim perf), until 3 of its item fills in a row report their end: one broken item trips it in 0.4 s (its fill and
-- the game's refreshes, 5 a second, all raise), and the next items heal it. Mob and player tooltips aren't held.
local dirty = {}
local gtUpdatedAt, gtShownAt = -1, -1 -- frame times: GameTooltip's per-frame update last ended; it was last shown
local function Unclosed(tip)
    local s = state[tip]
    if not (s and s.filling) then return end
    s.filling, s.unclosed = nil, (s.unclosed or 0) + 1
    if s.unclosed >= 3 then s.fills, s.fillsOff = nil, true end -- not one error: it keeps happening there
    perf.unclosed = perf.unclosed + 1
    if devBuild then LogPass(tip, "unclosed") end
end
local comparison = {} -- the comparison tooltips, once the game's AnchorShoppingTooltips is hooked
-- Every flush (GameTooltip's update, the comparison being placed, the next-frame timer) is the last word on a
-- tooltip: its passes are never capped (CAP). A placing flush can be the last thing before the frame is drawn.
local flushing = false
local function Flush(final)
    local list = {} -- taken first: a pass can mark a tooltip again while this runs
    for tip in pairs(dirty) do list[#list + 1] = tip end
    wipe(dirty) -- all at once: a flush inside one of these passes sees only what was marked after this point
    for _, tip in ipairs(list) do
        local s = state[tip]
        local cause = s and s.fillWait and "fill" or "later" -- a fill's pass that waited is still the fill's
        if s then s.later, s.fillWait = nil, nil end
        if s and s.item and tip:IsShown() then
            local outer = flushing
            flushing = final or outer -- a flush inside a final one is final too
            xpcall(ns.Tidy, geterrorhandler(), tip, cause) -- an error in one tooltip leaves the rest to this flush
            flushing = outer
        end
    end
end
-- A flush (at the end of GameTooltip's update, when the comparison is placed, or by the timer) is one timed region:
-- its passes are inside it, and its own time is tidying too (passMs).
local function TimedFlush(final)
    local outer = flushing
    local ms = Timed(Flush, final)
    flushing = outer -- also when an error stopped it: a nested flush leaves the outer one's flag as it found it
    perf.passMs = perf.passMs + ms
end
local timerSet, inTimer = false, false
local function TimerFlush()
    timerSet, inTimer = false, true
    if next(dirty) then TimedFlush(true) end -- the other flushes may have left it nothing: then nothing is timed
    inTimer = false
end
-- withTimer: also catch it on the next frame (not needed while GameTooltip's update hook is still to run).
local function Mark(tip, withTimer)
    local s = state[tip]
    if not s.later then
        s.later = true
        dirty[tip] = true
    end
    if withTimer ~= false and not timerSet and not inTimer then
        timerSet = true
        C_Timer.After(0, TimerFlush)
    end
end
-- GameTooltip's update is still to run this frame: it ran last frame (so TipTrim's hook at its end is alive and runs
-- every frame), not yet in this one, and GameTooltip wasn't just shown (the frame's updates may be over).
local function UpdatePending()
    local now = GetTime()
    return gtShownAt ~= now and gtUpdatedAt ~= now and now - gtUpdatedAt < 0.25 and GameTooltip:IsShown()
end
-- Dev builds: why a pass ran at once instead of waiting for the end of GameTooltip's update (in the pass log): shown
-- (GameTooltip was shown this frame), updated (its update ran already this frame), stale (it hasn't run lately),
-- gthidden (GameTooltip isn't shown). Asked only when UpdatePending is false, so one of them holds.
local function RunWhy()
    local now = GetTime()
    if gtShownAt == now then return "shown" end
    if gtUpdatedAt == now then return "updated" end
    if now - gtUpdatedAt >= 0.25 then return "stale" end
    return "gthidden"
end
local function Unplaced(tip)
    if not comparison[tip] then return false end
    local ok, n = pcall(tip.GetNumPoints, tip)
    if not (ok and Readable(n) and n == 0) then return false end
    local ok2, anchor = pcall(tip.GetAnchorType, tip)
    return ok2 and Readable(anchor) and anchor == "ANCHOR_NONE"
end

-- Dev builds: a runaway loop of Shows. The stress test logged about 49,000 deferred Shows in one second. The first
-- time a frame reaches 300 of them, the call stack is kept in TipTrimDB.loopLog (the last 3), to see who calls Show.
local loopFrame, loopCount, loopKept = -1, 0, -1
local function NoteLoop(tip, pending)
    local now = GetTime()
    if now ~= loopFrame then loopFrame, loopCount = now, 0 end
    loopCount = loopCount + 1
    if loopCount < 300 or loopKept == now or not devBuild then return end
    loopKept = now
    local why = (pending and "pending " or "") .. (Unplaced(tip) and "unplaced" or "")
    local stack = debugstack and debugstack(3, 40, 0)
    if type(stack) ~= "string" or not Readable(stack) then stack = "(no readable stack)" end
    local db = ns.DB()
    db.loopLog = db.loopLog or {}
    table.insert(db.loopLog, 1, { time = now, tip = tip:GetName(), why = why, lines = tip:NumLines(), stack = stack })
    for k = #db.loopLog, 4, -1 do db.loopLog[k] = nil end
end

-- Dev builds: who calls a burst, to see which Shows tidy the same tooltips again in one frame. A frame's 3rd to 6th
-- pass goes in TipTrimDB.burstLog (the last 20) with its call stack, unless that frame already has the same stack:
-- debugstack runs at most 4 times a frame, and the log spans several frames (the worst frame had 21 passes). Its time
-- stays out of TipTrim's timed regions, as the pass log's does (logMs).
local burstAt, burstStacks = -1, {}
local function NoteBurst(tip, cause, why)
    if framePasses < 3 or framePasses > 6 then return end
    local t0, now = Clock(), GetTime()
    if now ~= burstAt then burstAt = now; wipe(burstStacks) end
    local stack = debugstack and debugstack(3, 12, 0)
    if type(stack) ~= "string" or not Readable(stack) then stack = "(no readable stack)" end
    if not burstStacks[stack] then
        burstStacks[stack] = true
        local db = ns.DB()
        db.burstLog = db.burstLog or {}
        table.insert(db.burstLog, 1, { time = now, tip = tip:GetName(), pass = framePasses, cause = cause, why = why,
            lines = tip:NumLines(), stack = stack })
        for k = #db.burstLog, 21, -1 do db.burstLog[k] = nil end
    end
    logMs = logMs + Clock() - t0
end

local CAP = 3 -- refills of one tooltip in one frame tidied at once; the rest wait for its end (ns.Tidy)
function ns.Tidy(tip, cause)
    local s, db = state[tip], ns.DB()
    if not db or not s or s.busy or not s.item or not tip:IsShown() then return end
    perf.calls = perf.calls + 1
    if not db.enabled then -- /trim off: what a pass hid goes back, once; nothing else runs
        if s.hint or next(s.hidden) or next(s.right) or next(s.faded) or next(s.moved) then
            ClearHint(tip, s)
            Restore(tip, s)
            pcall(tip.Show, tip)
        end
        s.sigGen = nil
        return
    end
    if s.filling and s.filling ~= GetTime() then Unclosed(tip) end
    if s.filling then -- inside the fill: Filled tidies it once it returns
        perf.deferred, perf.held = perf.deferred + 1, perf.held + 1
        Mark(tip, false)
        return
    end
    -- A burst: a tooltip refilled again and again in one frame (an addon reading vendor items through GameTooltip
    -- and hiding it again: 75 times when a vendor opened). From its CAP + 1st refill in a frame its Shows wait for
    -- the frame's end (Mark), when it's tidied once, if it's still shown: only the last refill is ever seen.
    if not flushing and s.fillAt == GetTime() and s.fillN > CAP and not (devBuild and Exp("nocap")) then
        perf.deferred, perf.capped = perf.deferred + 1, perf.capped + 1
        Mark(tip, true)
        if cause == "fill" then s.fillWait = true end
        if devBuild then LogPass(tip, "cap " .. (type(cause) == "string" and cause or "show")) end
        return
    end
    local pending = UpdatePending()
    if pending or Unplaced(tip) then
        perf.deferred = perf.deferred + 1
        NoteLoop(tip, pending)
        Mark(tip, not pending)
        if cause == "fill" then s.fillWait = true end
        return
    end
    local lines, keys = tip:NumLines(), KeysHeld()
    local what = type(cause) == "string" and cause or "show"
    s.keys = keys
    if s.sigGen == s.gen and s.sigLines == lines and s.sigVersion == ns.version and s.sigKeys == keys then
        perf.skips = perf.skips + 1
        if devBuild then LogPass(tip, "skip " .. what) end
        return
    end
    -- Taken before the pass: lines another addon adds during it make the next one differ.
    s.sigGen, s.sigLines, s.sigVersion, s.sigKeys = s.gen, lines, ns.version, keys
    local why = devBuild and RunWhy()
    s.busy = true -- per tooltip: a comparison tooltip rebuilt while the main one is being tidied is tidied too
    local t0, log0 = Begin()
    local ok, res = xpcall(Pass, geterrorhandler(), tip, s, db) -- an error is reported where it was raised, as in Timed
    local passMs = math.max(Clock() - t0, 0) -- never less than 0, as in Done
    local n = tip:NumLines()
    pcall(tip.Show, tip) -- resize to the lines still shown
    s.busy = false
    Passed(s, lines, what)
    local ms = Done(t0, log0) -- the pass and its Show: 0 when the clock went back in the Show, and then so is the pass
    if passMs > ms then passMs = ms end
    local showMs = ms - passMs
    frameShow = frameShow + showMs
    perf.passes, perf.passMs, perf.showMs = perf.passes + 1, perf.passMs + passMs, perf.showMs + showMs
    if devBuild then
        LogPass(tip, ("%s %.2f+%.2fms %s"):format(what, passMs, showMs, why), ok and tonumber(res) or -1)
        NoteBurst(tip, what, why)
    end
    -- Lines another addon's Show hook added during that Show weren't sorted: one more pass, next frame.
    if tip:NumLines() ~= n and not s.again then
        s.again = true
        local gen = s.gen
        C_Timer.After(0, function()
            s.again = nil
            if s.gen == gen then ns.Tidy(tip, "again") end
        end)
    end
    s.lastN = tip:NumLines()
end

-- Re-tidy every tooltip showing an item (a setting or a modifier key changed).
function ns.RefreshAll()
    for _, name in ipairs(TIPS) do
        local tip = _G[name]
        if tip and state[tip] and state[tip].item and tip:IsShown() then ns.Tidy(tip, "refresh") end
    end
end

-- Each line of the tooltip's data the game draws: how many tooltip lines there are once it's drawn (a sell price
-- with a minimum and a maximum takes three lines, a line another addon hides takes none), and what the game put
-- on that line's right side.
local lowerMemo, lowerCount = {}, 0
local function PlainLower(text) -- the same texts come back on every refill
    local v = lowerMemo[text]
    if v == nil then
        v = string.lower(ns.Plain(text))
        if lowerCount > 4000 then wipe(lowerMemo); lowerCount = 0; ns.memoWipes = (ns.memoWipes or 0) + 1 end
        lowerMemo[text], lowerCount = v, lowerCount + 1
    end
    return v
end
local function OnDataLine(tip, line)
    local s = state[tip]
    if not s or type(line) ~= "table" then return end
    local n = tip:NumLines()
    s.drawn = n
    s.drawnRight = s.drawnRight or {}
    local rt = line.rightText
    s.drawnRight[n] = (type(rt) == "string" and Readable(rt)) and PlainLower(rt) or ""
    local sell = Enum.TooltipDataLineType and Enum.TooltipDataLineType.SellPrice
    if sell and Readable(line.type) and line.type == sell then s.drawnSell = true end
end

-- A new item went into the tooltip: note how many lines are the game's own (and what the game put on their
-- right side), then tidy once this frame's addons are done (and again on every tip:Show() an addon calls after
-- adding lines). fill: the item post call, which runs inside the game's fill: its Shows wait for its end (Filled).
local function ReadItem(tip, s, data, fill)
    local drawn, drawnRight, drawnSell = s.drawn, s.drawnRight, s.drawnSell
    Reset(tip, true) -- the tooltip was cleared and refilled: what we hid before is gone
    s.item = true
    local now = GetTime()
    if s.fillAt ~= now then s.fillAt, s.fillN = now, 0 end -- refills in this frame: a burst past CAP (ns.Tidy)
    s.fillN = s.fillN + 1
    if s.filling and s.filling ~= now then Unclosed(tip) end
    if fill and s.fills and not (devBuild and Exp("nofill")) then s.filling = GetTime() end
    if fill and s.fillsOff then s.probe = true end -- not held: does this fill report its end? (Filled)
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
            right[i] = (type(rt) == "string" and Readable(rt)) and PlainLower(rt) or ""
        end
        s.gameRight = shaped and right or nil -- unknown line data: leave the right side alone
    else -- an older client: every line there when the item was set is the game's
        s.protected = tip:NumLines()
    end
    -- Catch addons that add lines after the tooltip was shown, without redoing a pass that would change nothing
    -- (redoing it on every refresh made the tooltip's edge flicker).
    -- A timer never runs inside a fill: one still open then never reported its end (Unclosed), even when this runs in
    -- the fill's own frame.
    local gen = s.gen
    C_Timer.After(0, function()
        if s.gen ~= gen then return end
        if s.filling then
            Unclosed(tip)
            ns.Tidy(tip, "defer")
        elseif tip:NumLines() ~= s.lastN then
            ns.Tidy(tip, "defer")
        end
    end)
end
local function OnItem(tip, data, fill)
    local s = state[tip]
    if not s then return end
    local ms = Timed(ReadItem, tip, s, data, fill)
    perf.items, perf.itemMs = perf.items + 1, perf.itemMs + ms
end

-- Hidden (the mouse left, or the whole interface with Alt+Z): every line goes back as it was. A tooltip shown
-- again without being refilled (a pinned item link) is tidied again by OnShow; a refill starts over (Reset).
local function PutBack(tip, s)
    ClearHint(tip, s)
    Restore(tip, s)
    s.restored, s.sigGen = s.item, nil
end
local function OnHide(tip)
    local s = state[tip]
    if not s then return end
    local ms = Timed(PutBack, tip, s)
    perf.hides, perf.hideMs = perf.hides + 1, perf.hideMs + ms
end
-- The end of an item fill: one pass for all the Shows it held.
local function Filled(tip)
    local s = state[tip]
    if s and s.probe then -- a fill tried while not held reported its end: 3 in a row, and its fills are held again
        s.probe, s.clean = nil, (s.clean or 0) + 1
        if s.clean >= 3 then s.fills, s.fillsOff, s.unclosed, s.clean = true, nil, 0, nil end
    end
    if not (s and s.filling) then return end
    s.unclosed = 0 -- this one reported its end
    if s.busy then -- refilled from a Show hook inside TipTrim's own pass: tidied by a later pass instead
        s.filling = nil
        Mark(tip, true)
        return
    end
    s.filling, s.later, dirty[tip] = nil, nil, nil
    ns.Tidy(tip, "fill")
end
local function OnShow(tip)
    if tip == GameTooltip then
        local now = GetTime()
        if gtShownAt ~= now then perf.gtShows = perf.gtShows + 1 end
        gtShownAt = now
    end
    local s = state[tip]
    if s and s.restored then
        s.restored = nil
        ns.Tidy(tip, "onshow")
    end
end

-- Lines added to a tooltip already tidied (MobInfo2 adds its rows from the tooltip's per-frame update and calls
-- AppendText rather than Show; the game adds the comparison's stat changes after its pass): tidied again in the
-- same frame where possible, so the frame is never drawn untidied: right after GameTooltip's own per-frame update
-- (which refreshes the item and its comparison) and right after the game anchors the comparison (Mark, Flush).
local function Later(tip)
    local s, db = state[tip], ns.DB()
    if not s or not s.item or s.busy or not (db and db.enabled) then return end
    perf.adds = perf.adds + 1
    Mark(tip)
end
ns.FlushLate = function() TimedFlush(true) end

-- Which addon added a line: the first frame on the call stack in an addon folder other than TipTrim's and the
-- game's own (Blizzard_*). A library's frame (a Libs folder) counts only when no addon calls it: LibExtraTip in
-- Auctioneer's folder adds Enchantrix's lines, and those are Enchantrix's.
local function Caller()
    local stack = debugstack and debugstack(2, 20, 0)
    if type(stack) ~= "string" or not Readable(stack) then return nil end -- secret inside the game's secure code
    local host
    for folder, rest in stack:gmatch('AddOns[/\\]([^/\\%]"]+)[/\\]([^:%]"\n]*)') do
        if folder ~= "TipTrim" and not folder:find("^Blizzard_") then
            if rest:lower():find("libs?[/\\]") then host = host or folder else return folder end
        end
    end
    return host
end

-- The owner of a line's text, remembered: the game refills a tooltip and its comparison five times a second with
-- the same lines, and reading the call stack for each of them cost frames. A line with new text is read once.
local function Added(tip)
    local s, db = state[tip], ns.DB()
    if s and not s.busy and db and db.enabled then
        local n = tip:NumLines()
        if not s.drawn or n > s.drawn then
            local L = FS(tip, "Left", n)
            local text = L and L:GetText()
            if type(text) == "string" and Readable(text) then
                local known = ownerOf[text]
                if known == nil then
                    -- A region of its own (reading the call stack costs most): in ms, and left out of a region it
                    -- runs in. Not through Timed: Caller can't raise, and it reads the stack from Added down, so a
                    -- frame between them would push the adding addon's frames out of reach.
                    local t0, log0 = Begin()
                    known = Caller() or false
                    perf.ownerMs, perf.owners = perf.ownerMs + Done(t0, log0), perf.owners + 1
                    if ownerCount > 4000 then
                        wipe(ownerOf); ownerCount = 0; ns.memoWipes = (ns.memoWipes or 0) + 1
                    end
                    ownerOf[text], ownerCount = known, ownerCount + 1
                end
                s.owner[n] = known or nil
            end
        end
    end
    Later(tip)
end

-- Dev builds: once a second while an item or mob tooltip shows, a line in TipTrimDB.perfLog (the last 90): the frame
-- rate, whether the comparison is up, Shift held and TipTrim on, TipTrim's own work in that second (perf), and the
-- game's addon profiler in milliseconds per frame (its recent average): TipTrim's, all addons', the whole frame's,
-- and the six busiest addons. Read from disk after a /reload, it says where holding Shift over gear costs frames.
local function Metric(fn, ...)
    if type(fn) ~= "function" then return -1 end
    local ok, v = pcall(fn, ...)
    return (ok and Readable(v) and type(v) == "number") and v or -1
end
-- The tooltip's owner frame by name (the bag slot, a loot roll...), for the perf log; "?" when it has none.
local function OwnerName(tip)
    local ok, name = pcall(function() local o = tip:GetOwner(); return o and o:GetName() end)
    return (ok and type(name) == "string" and Readable(name)) and name or "?"
end
-- Tiny text: a line shown with text in a font squeezed to the hidden size. Each second, every tooltip TipTrim
-- tracks is checked, and each case goes in TipTrimDB.tinyLog (the last 20) with what TipTrim knew of that line.
local function TinyScan(db)
    for _, name in ipairs(TIPS) do
        local tip = _G[name]
        local s = tip and state[tip]
        if s and tip:IsShown() then
            for i = 1, tip:NumLines() do
                for _, side in ipairs({ "Left", "Right" }) do
                    local fs = FS(tip, side, i)
                    local ok, _, size = pcall(fs and fs.GetFont, fs)
                    local text = fs and fs:IsShown() and fs:GetText()
                    if ok and Readable(size) and type(size) == "number" and size < 3 and Readable(text)
                        and type(text) == "string" and text ~= "" then
                        db.tinyLog = db.tinyLog or {}
                        local fmt = "%.0f %s %s%d size=%.1f squeezed=%s hidden=%s item=%s gen=%d %s"
                        table.insert(db.tinyLog, 1, fmt:format(
                            GetTime(), name, side, i, size, tostring(squeezed[fs] ~= nil), tostring(s.hidden[i] ~= nil),
                            tostring(s.item), s.gen, ns.Plain(text):sub(1, 30)))
                        for k = #db.tinyLog, 21, -1 do db.tinyLog[k] = nil end
                    end
                end
            end
        end
    end
end
local function ExpList(db)
    local exps = {}
    for name, on in pairs(db.exp or {}) do if on then exps[#exps + 1] = name end end
    table.sort(exps)
    return #exps > 0 and table.concat(exps, ",") or "-"
end
-- Lines out of place: a shown line below the tooltip's bottom edge, or more than 8 px under the shown line above it.
-- Each second, every tooltip TipTrim tracks is checked, and each case goes in TipTrimDB.gapLog (the last 20).
local function Coord(v) return (Readable(v) and type(v) == "number") and v or nil end
local function GapScan(db)
    for _, name in ipairs(TIPS) do
        local tip = _G[name]
        local s = tip and state[tip]
        if s and s.item and tip:IsShown() then
            local ok, edge = pcall(tip.GetBottom, tip)
            edge = ok and Coord(edge)
            local above, hidden = nil, 0 -- the bottom of the shown line above; lines hidden
            for _ in pairs(s.hidden) do hidden = hidden + 1 end
            for i = 1, tip:NumLines() do
                local L = FS(tip, "Left", i)
                if L and L:IsShown() then
                    local ok2, top, bottom = pcall(function() return L:GetTop(), L:GetBottom() end)
                    top, bottom = ok2 and Coord(top), ok2 and Coord(bottom)
                    local why
                    if edge and bottom and bottom < edge - 1 then
                        why = ("%.0f px below the box"):format(edge - bottom)
                    elseif above and top and above - top > 8 then
                        why = ("%.0f px under the line above"):format(above - top)
                    end
                    if why then
                        local text = L:GetText()
                        text = (Readable(text) and type(text) == "string") and ns.Plain(text):sub(1, 30) or "?"
                        db.gapLog = db.gapLog or {}
                        table.insert(db.gapLog, 1, ("%.0f %s line %d: %s (lines=%d hidden=%d exp=%s) %s"):format(
                            GetTime(), name, i, why, tip:NumLines(), hidden, ExpList(db), text))
                        for k = #db.gapLog, 21, -1 do db.gapLog[k] = nil end
                    end
                    above = bottom or above
                end
            end
        end
    end
end
-- p: TipTrim's work in the last second, with its worst frame (StartPerfLog).
local function PerfSample(p)
    local db, s = ns.DB(), state[GameTooltip]
    if db then TinyScan(db); GapScan(db) end
    -- A second with passes gets its line even when no item tooltip shows at its end (quick hovers across a bag).
    if not (db and s and ((s.item and GameTooltip:IsShown()) or p.passes > 0)) then return end
    local cmp = ShoppingTooltip1 and ShoppingTooltip1:IsShown()
    local line = ("%.0f fps=%.0f cmp=%d shift=%d on=%d tidy=%d defer=%d pass=%d/%.1f+%.1fms skip=%d add=%d "
        .. "owner=%d/%.1fms"):format(GetTime(), GetFramerate(), cmp and 1 or 0, IsShiftKeyDown() and 1 or 0,
            db.enabled and 1 or 0, p.calls, p.deferred, p.passes, p.passMs, p.showMs, p.skips,
            p.adds, p.owners, p.ownerMs)
    local P, M = rawget(_G, "C_AddOnProfiler"), Enum and Enum.AddOnProfilerMetric
    local metric = M and M.RecentAverageTime
    if type(P) == "table" and metric then
        line = line .. (" ; ms/frame TipTrim=%.2f addons=%.2f frame=%.2f ;"):format(
            Metric(P.GetAddOnMetric, "TipTrim", metric), Metric(P.GetOverallMetric, metric),
            Metric(P.GetApplicationMetric, metric))
        local ok, top = pcall(P.GetTopKAddOnsForMetric, metric, 6)
        for _, r in ipairs(ok and type(top) == "table" and top or {}) do
            local name, v = type(r) == "table" and r.addOnName, type(r) == "table" and r.metricValue
            if Readable(name) and Readable(v) and type(v) == "number" then
                line = line .. (" %s=%.2f"):format(tostring(name), v)
            end
        end
    end
    line = line .. (" own=%s resets=%d/%.1fms wipes=%d gtupd=%d/%d exp=%s"):format(OwnerName(GameTooltip), p.resets,
        p.resetMs, ns.memoWipes or 0, p.gtShowsUpdated, p.gtShows, ExpList(db))
    local parts = {}
    for _, name in ipairs({ "restore", "classify", "rules", "hide", "relink", "fade", "hint", "remember" }) do
        parts[#parts + 1] = ("%s=%.1f"):format(name, steps[name] or 0)
    end
    line = line .. " steps " .. table.concat(parts, " ")
    -- All of it counted once, the second's worst frame (ms/passes), and the hidden tooltips put back.
    line = line .. (" ; ms=%.1f worst=%.1f/%d items=%d/%.1fms hides=%d/%.1fms"):format(p.ms, p.worstMs or 0,
        p.worstPasses or 0, p.items, p.itemMs, p.hides, p.hideMs)
    db.perfLog = db.perfLog or {}
    table.insert(db.perfLog, 1, line)
    for k = #db.perfLog, 91, -1 do db.perfLog[k] = nil end
    -- A slow second: kept with the pass log as it was then (TipTrimDB.slowLog, the last 5), so it can be read later.
    if GetFramerate() < 30 and db.enabled then
        local passes = {}
        for k = 1, math.min(60, #(db.passLog or {})) do passes[k] = db.passLog[k] end
        db.slowLog = db.slowLog or {}
        table.insert(db.slowLog, 1, { perf = line, passes = passes })
        for k = #db.slowLog, 6, -1 do db.slowLog[k] = nil end
    end
end
local function StartPerfLog()
    local elapsed, log = 0, Reader()
    StartOver(log, GetTime())
    CreateFrame("Frame"):SetScript("OnUpdate", function(_, e)
        elapsed = elapsed + e
        if elapsed < 1 then return end
        elapsed = 0
        local now = GetTime()
        local ok, err = pcall(PerfSample, Since(log, now))
        if not ok then ns.Log("verbose", "perf log: " .. tostring(err)) end
        StartOver(log, now)
        wipe(steps)
    end)
end

local function Track(tip)
    state[tip] = { hidden = {}, right = {}, faded = {}, moved = {}, owner = {}, pinned = {}, gen = 0, passId = 0,
        memos = {}, memoCount = 0, spare = Buffer(), tuples = {}, short = SHORT[tip:GetName() or ""] or "OT",
        raw = { lt = {}, ls = {}, rt = {}, rs = {}, pass = {} } }
    hooksecurefunc(tip, "Show", ns.Tidy)
    for _, method in ipairs({ "AddLine", "AddDoubleLine" }) do
        if tip[method] then hooksecurefunc(tip, method, Added) end
    end
    if tip.AppendText then hooksecurefunc(tip, "AppendText", Later) end
    if tip:HasScript("OnTooltipCleared") then
        tip:HookScript("OnTooltipCleared", function(t)
            local ms = Timed(Reset, t)
            perf.resets, perf.resetMs = perf.resets + 1, perf.resetMs + ms
        end)
    end
    tip:HookScript("OnHide", OnHide)
    tip:HookScript("OnShow", OnShow)
    for _, method in ipairs({ "ProcessInfo", "RefreshData" }) do -- the tooltip data system's fills
        if type(tip[method]) == "function" then
            hooksecurefunc(tip, method, Filled)
            state[tip].fills = true
        end
    end
    if not (TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall) and tip:HasScript("OnTooltipSetItem") then
        tip:HookScript("OnTooltipSetItem", function(t) OnItem(t, nil) end) -- older clients
    end
end

table.insert(ns.onLoad, function()
    for _, name in ipairs(TIPS) do
        if _G[name] then Track(_G[name]) end
    end
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(t, d) OnItem(t, d, true) end)
        if Enum.TooltipDataType.Unit then -- mob and player tooltips, sorted the same way
            TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Unit, OnItem)
        end
        if TooltipDataProcessor.AddLinePostCall and Enum.TooltipDataLineType then
            for _, lineType in pairs(Enum.TooltipDataLineType) do
                TooltipDataProcessor.AddLinePostCall(lineType, OnDataLine)
            end
        end
    end
    devBuild = ns.IsDevBuild()
    if devBuild then StartPerfLog() end
    StartOver(forChat, GetTime())
    loadAt = GetTime()
    -- TipTrim's own frame: the game's profiler charges what it runs to TipTrim already (ns.OwnScript).
    local f = CreateFrame("Frame")
    f:RegisterEvent("MODIFIER_STATE_CHANGED")
    f:SetScript("OnEvent", ns.OwnScript(ns.RefreshAll))
    -- The end of GameTooltip's per-frame update: every tooltip that changed during it is tidied, once (Mark).
    GameTooltip:HookScript("OnUpdate", function()
        local now = GetTime()
        if gtShownAt == now and gtUpdatedAt ~= now then perf.gtShowsUpdated = perf.gtShowsUpdated + 1 end
        gtUpdatedAt = now
        if next(dirty) then
            for tip in pairs(dirty) do Unclosed(tip) end -- no fill runs here: one still open never ends
            TimedFlush(true)
        end
    end)
    -- A comparison tooltip is placed: tidied if it changed while it couldn't be seen.
    local manager = rawget(_G, "TooltipComparisonManager")
    if type(manager) == "table" and type(manager.AnchorShoppingTooltips) == "function" then
        hooksecurefunc(manager, "AnchorShoppingTooltips", function() if next(dirty) then TimedFlush(true) end end)
        for _, name in ipairs({ "ShoppingTooltip1", "ShoppingTooltip2", "ItemRefShoppingTooltip1",
            "ItemRefShoppingTooltip2" }) do
            if _G[name] then comparison[_G[name]] = true end
        end
    end
    -- LagLens, when it's installed (an optional dependency, so it loads first), shows the time of TipTrim's work and
    -- the redraw it asks for, and its counts: looked up now and again at login. TipTrim on or off now is where its
    -- marks start from. Last, after TipTrim's own hooks: nothing in it can keep them from being set.
    Switches()
    FindLagLens()
    local login = CreateFrame("Frame")
    login:RegisterEvent("PLAYER_LOGIN")
    login:SetScript("OnEvent", FindLagLens)
end)

-- Tooltip position (/trim cursor, the settings window): the tooltip for what you point at in the world (a mob, a
-- player, an object) shows at the cursor and follows it, instead of in the game's corner. MobInfo2's own window
-- does that, so it isn't lost when MobInfo2 uses the game's tooltip. Only a tooltip the game itself put in its
-- corner is moved: one another addon placed stays, and an addon set to place tooltips (ElvUI's tooltip module,
-- Leatrix Plus's tooltip anchor, TipTac) is left to do it.
do
    local ANCHOR = { cursor = "ANCHOR_CURSOR", left = "ANCHOR_CURSOR_LEFT", right = "ANCHOR_CURSOR_RIGHT" }
    local Loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or rawget(_G, "IsAddOnLoaded")

    -- The addon set to place tooltips on this character, named as its setting is, or nil.
    function ns.TooltipPlacer()
        local elv = rawget(_G, "ElvUI")
        local E = type(elv) == "table" and elv[1]
        local tt = type(E) == "table" and type(E.private) == "table" and E.private.tooltip
        if type(tt) == "table" and tt.enable then return "ElvUI's tooltip module (its Cursor Anchor option)" end
        local lea = rawget(_G, "LeaPlusDB")
        local menu = type(lea) == "table" and tonumber(lea.TooltipAnchorMenu)
        if menu and menu ~= 1 and lea.TipModEnable == "On" then return "Leatrix Plus (its tooltip Anchor setting)" end
        if Loaded and Loaded("TipTac") then return "TipTac" end
        return nil
    end

    -- The mouse is over the 3D world, not over a frame of the interface.
    local function OverWorld()
        local Foci, Focus, focus = rawget(_G, "GetMouseFoci"), rawget(_G, "GetMouseFocus"), nil
        if Foci then
            local foci = Foci()
            focus = type(foci) == "table" and foci[1] or nil
        elseif Focus then
            focus = Focus()
        else
            return false
        end
        return focus == nil or focus == rawget(_G, "WorldFrame")
    end

    -- Still where the game put it: no anchor of its own, at the bottom right of the screen or of the game's
    -- tooltip box.
    local function AtCorner(tip)
        local ok, anchor = pcall(tip.GetAnchorType, tip)
        if not (ok and Readable(anchor) and anchor == "ANCHOR_NONE") then return false end
        local ok2, point, rel = pcall(tip.GetPoint, tip, 1)
        if not (ok2 and Readable(point) and Readable(rel)) or point ~= "BOTTOMRIGHT" then return false end
        local box = rawget(_G, "GameTooltipDefaultContainer")
        return rel == UIParent or (box ~= nil and rel == box)
    end

    local function Place(tip, parent)
        if tip ~= GameTooltip or not parent then return end
        local db = ns.DB()
        local anchor = db and db.enabled and ANCHOR[db.place]
        if not anchor or ns.TooltipPlacer() or not OverWorld() or not AtCorner(tip) then return end
        pcall(tip.SetOwner, tip, parent, anchor)
    end

    -- v: corner, cursor, left or right. Picking a place at the cursor where another addon places tooltips says so.
    function ns.SetPlace(v)
        if v ~= "corner" and not ANCHOR[v] then return false end
        ns.DB().place = v
        ns.Changed()
        local other = v ~= "corner" and ns.TooltipPlacer()
        if other then ns.Print("on this character " .. other .. " places tooltips, so TipTrim leaves them to it.") end
        return true
    end

    table.insert(ns.onLoad, function()
        if type(rawget(_G, "GameTooltip_SetDefaultAnchor")) == "function" then
            hooksecurefunc("GameTooltip_SetDefaultAnchor", Place)
        end
    end)
end

-- The demo tour's own tooltip (Demo.lua): tidied like the game's, and refreshed with them when a key changes.
-- Its made-up lines name a made-up addon as their owner, as a real addon's lines would (the Duplicates tab).
function ns.TrackTooltip(tip)
    if state[tip] then return end
    TIPS[#TIPS + 1] = tip:GetName()
    Track(tip)
end
-- The demo fills its tooltip with no real item, so no installed addon adds its lines (they can name your
-- characters). It marks the fill as an item itself: its first n lines are the game's, with nothing on their right.
function ns.DemoItem(tip, n)
    local s = state[tip]
    if not s then return end
    Reset(tip)
    s.item, s.protected, s.gameRight = true, n, {}
    for i = 1, n do s.gameRight[i] = "" end
end
-- Set by line number, it wins over the owner found by the line's text (a made-up line can share its text with a
-- real addon's, such as "Sells for").
function ns.SetLineOwner(tip, i, folder)
    local s = state[tip]
    if s then s.owner[i], s.pinned[i] = folder, true end
end
