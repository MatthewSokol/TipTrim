-- The settings window (/trim settings or /trim options). Switches at the top; then the blocks laid out by key,
-- left and right like the keyboard's Ctrl, Alt and Shift, with Always shown and Never shown at the bottom. Drag
-- a block to another key, or right-click it for a menu; hover it to see which keys show it. Every control
-- applies at once, and each one has a slash command that does the same.
local _, ns = ...

local WHITE = "Interface\\Buttons\\WHITE8x8"
local W, PAD, GAP = 540, 16, 44         -- window width, side margin, room between a left and a right box
local CELL = (W - 2 * PAD - GAP) / 2    -- one key's box
local HEAD, CHIP_H, CHIP_GAP, INSET = 22, 20, 4, 6
local MIN_H = HEAD + CHIP_H + INSET + 4 -- a box with one row of blocks, or none
local ROW_GAP, FOOTER_H = 8, 74

local frame, menu, ghost, dragging
local boxes, chips, linkChecks = {}, {}, {}
local refreshers = {}
local function Refresh() for _, fn in ipairs(refreshers) do fn() end end
local Render, Tabs -- lay the blocks out; make the tabs. Defined below.
local ICON = "Interface\\AddOns\\TipTrim\\Media\\Icon"
local currentTab = 1
-- The window's frames are TipTrim's own: the game's profiler charges their scripts to TipTrim already, so the tooltip
-- work they cause (a help tooltip shown or hidden, the tooltips tidied again) goes through ns.OwnScript and skips
-- LagLens.Time. The dropdown menus' funcs don't: they run in the game's menu frames.
local HideTip = ns.OwnScript(function() GameTooltip:Hide() end)

local function Tip(owner, title, text)
    owner:SetScript("OnEnter", ns.OwnScript(function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title, 1, 1, 1)
        GameTooltip:AddLine(text, nil, nil, nil, true)
        GameTooltip:Show()
    end))
    owner:SetScript("OnLeave", HideTip)
end

-- A dropdown: choices is a list of { value, label, tip }; get() -> value; set(value).
local ddCount = 0
local function Dropdown(parent, anchorTo, x, choices, get, set)
    ddCount = ddCount + 1
    local dd = CreateFrame("Frame", "TipTrimDropDown" .. ddCount, parent, "UIDropDownMenuTemplate")
    dd:SetPoint("LEFT", anchorTo, "RIGHT", x, -2)
    UIDropDownMenu_SetWidth(dd, 100)
    local function LabelOf(v) for _, c in ipairs(choices) do if c[1] == v then return c[2] end end return "?" end
    UIDropDownMenu_Initialize(dd, function()
        for _, c in ipairs(choices) do
            local info = UIDropDownMenu_CreateInfo()
            info.text, info.checked = c[2], get() == c[1]
            info.tooltipTitle, info.tooltipText, info.tooltipOnButton = c[2], c[3], true
            info.func = function()
                set(c[1])
                UIDropDownMenu_SetText(dd, LabelOf(get()))
            end
            UIDropDownMenu_AddButton(info)
        end
    end)
    refreshers[#refreshers + 1] = function() UIDropDownMenu_SetText(dd, LabelOf(get())) end
    return dd
end

-- Each key's color; Always shown and Never shown are grey.
local KEY_COLOR = {
    ctrl = { 0.35, 0.6, 1 }, alt = { 1, 0.65, 0.25 }, shift = { 0.45, 0.9, 0.45 },
    always = { 0.9, 0.9, 0.9 }, never = { 0.55, 0.55, 0.55 },
}
local function ColorOf(slot) return KEY_COLOR[ns.KEY_OF[slot] or slot] end

local function WhereText(id)
    local slot = ns.SlotOf(id)
    if slot == "always" then return "Always on the tooltip." end
    if slot == "never" then return "Never on the tooltip." end
    return "Shown while you hold " .. ns.SlotKeys(slot) .. "."
end

local function SlotUnderCursor()
    for _, slot in ipairs(ns.SLOTS) do
        local box = boxes[slot]
        if box and box:IsShown() and MouseIsOver(box) then return slot end
    end
end

-- A linked pair's box keeps a block on the side it's already on; one from elsewhere goes to the left key.
local function DropSlot(id, slot)
    local key = ns.KEY_OF[slot]
    if key and ns.DB().linked[key] then
        local cur = ns.SlotOf(id)
        if ns.KEY_OF[cur] == key then return cur end
        return ns.SIDES[key][1]
    end
    return slot
end

local function PaintBox(box, slot, hot)
    local c = ColorOf(slot)
    local key = ns.KEY_OF[slot]
    local linked = key and ns.DB().linked[key]
    box:SetBackdropColor(c[1] * 0.12, c[2] * 0.12, c[3] * 0.12, 0.95)
    if hot then box:SetBackdropBorderColor(1, 0.82, 0, 1)
    elseif linked then box:SetBackdropBorderColor(c[1], c[2], c[3], 1)
    else box:SetBackdropBorderColor(c[1] * 0.55, c[2] * 0.55, c[3] * 0.55, 1) end
end

-- The label that follows the cursor while a block is dragged; the box under it lights up.
local function Ghost()
    if ghost then return ghost end
    ghost = CreateFrame("Frame", nil, UIParent, "BackdropTemplate")
    ghost:SetFrameStrata("TOOLTIP")
    ghost:SetHeight(CHIP_H)
    ghost:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    ghost:SetBackdropColor(0.15, 0.15, 0.15, 0.9)
    ghost:SetBackdropBorderColor(1, 0.82, 0, 1)
    ghost.text = ghost:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    ghost.text:SetPoint("CENTER")
    ghost:EnableMouse(false)
    ghost:Hide()
    ghost:SetScript("OnUpdate", function(self)
        local x, y = GetCursorPosition()
        local scale = UIParent:GetEffectiveScale()
        self:ClearAllPoints()
        self:SetPoint("CENTER", UIParent, "BOTTOMLEFT", x / scale, y / scale)
        local over = SlotUnderCursor()
        for slot, box in pairs(boxes) do PaintBox(box, slot, slot == over) end
    end)
    return ghost
end

-- The right-click menu of a block: move it to any slot, and what the block editor adds (ns.blockMenu).
local function OpenMenu(chip)
    menu = menu or CreateFrame("Frame", "TipTrimBlockMenu", UIParent, "UIDropDownMenuTemplate")
    local id = chip.id
    UIDropDownMenu_Initialize(menu, function(_, level)
        local b = ns.BlockById(id)
        if not b then return end
        local info = UIDropDownMenu_CreateInfo()
        info.text, info.isTitle, info.notCheckable = b.label, true, true
        UIDropDownMenu_AddButton(info, level)
        for _, slot in ipairs(ns.SLOTS) do
            info = UIDropDownMenu_CreateInfo()
            info.text, info.checked = ns.SLOT_LABEL[slot], ns.SlotOf(id) == slot
            info.func = function() ns.SetSlot(id, slot) end
            UIDropDownMenu_AddButton(info, level)
        end
        for _, extra in ipairs(ns.blockMenu or {}) do extra(b, level) end
    end, "MENU")
    ToggleDropDownMenu(1, nil, menu, "cursor", 0, 0)
end

local function ChipEnter(self)
    if dragging then return end
    local b = ns.BlockById(self.id)
    if not b then return end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:SetText(b.label, 1, 1, 1)
    GameTooltip:AddLine(WhereText(b.id), 0.4, 0.8, 1, true)
    GameTooltip:AddLine(b.tip, nil, nil, nil, true)
    local words = ns.DB().words[b.id]
    if words and #words > 0 then
        GameTooltip:AddLine("Your words: " .. table.concat(words, ", "), 0.6, 1, 0.6, true)
    end
    GameTooltip:AddLine("Drag it to another key. Right-click for more.", 0.6, 0.6, 0.6, true)
    GameTooltip:Show()
end

local function Chip(n)
    local c = chips[n]
    if c then return c end
    c = CreateFrame("Button", nil, frame.page, "BackdropTemplate")
    c:SetHeight(CHIP_H)
    c:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    c.text = c:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    c.text:SetPoint("CENTER")
    c:RegisterForDrag("LeftButton")
    c:RegisterForClicks("RightButtonUp")
    c:SetScript("OnEnter", ns.OwnScript(ChipEnter))
    c:SetScript("OnLeave", HideTip)
    c:SetScript("OnClick", ns.OwnScript(function(self, button) if button == "RightButton" then OpenMenu(self) end end))
    c:SetScript("OnDragStart", ns.OwnScript(function(self)
        dragging = self.id
        GameTooltip:Hide()
        local g = Ghost()
        g.text:SetText(self.text:GetText())
        g:SetWidth(self:GetWidth())
        g:Show()
        self:SetAlpha(0.35)
    end))
    c:SetScript("OnDragStop", ns.OwnScript(function(self)
        self:SetAlpha(1)
        if ghost then ghost:Hide() end
        local id, slot = dragging, SlotUnderCursor()
        dragging = nil
        if id and slot and DropSlot(id, slot) ~= ns.SlotOf(id) then
            ns.SetSlot(id, DropSlot(id, slot)) -- re-renders through ns.listeners
        else
            Render()
        end
    end))
    chips[n] = c
    return c
end

-- Lay the blocks out left to right in a box, wrapping at its width. Returns the last chip used and the height
-- the box needs.
local function Flow(box, slot, list, width, n)
    local x, y = INSET, HEAD + 2
    local c0 = ColorOf(slot)
    for _, b in ipairs(list) do
        n = n + 1
        local c = Chip(n)
        c.id = b.id
        c.text:SetText(b.label)
        if b.custom then c.text:SetTextColor(0.7, 1, 0.7) else c.text:SetTextColor(1, 1, 1) end
        local w = math.ceil(c.text:GetStringWidth()) + 14
        c:SetWidth(w)
        if x > INSET and x + w > width - INSET then x, y = INSET, y + CHIP_H + CHIP_GAP end
        c:SetParent(box)
        c:SetFrameLevel(box:GetFrameLevel() + 2)
        c:ClearAllPoints()
        c:SetPoint("TOPLEFT", box, "TOPLEFT", x, -y)
        c:SetBackdropColor(c0[1] * 0.35, c0[2] * 0.35, c0[3] * 0.35, 1)
        c:SetBackdropBorderColor(c0[1] * 0.9, c0[2] * 0.9, c0[3] * 0.9, 1)
        c:SetAlpha(1)
        c:Show()
        x = x + w + CHIP_GAP
    end
    if #list == 0 then box.empty:Show() else box.empty:Hide() end
    return n, math.max(MIN_H, y + CHIP_H + INSET)
end

local function Place(box, x, y, w, h)
    box:ClearAllPoints()
    box:SetPoint("TOPLEFT", frame, "TOPLEFT", x, -y)
    box:SetSize(w, h)
    box:Show()
end

local function BlocksIn(a, b)
    local list = {}
    for _, blk in ipairs(ns.AllBlocks()) do
        local slot = ns.SlotOf(blk.id)
        if slot == a or slot == b then list[#list + 1] = blk end
    end
    return list
end

Render = function()
    if not frame then return end
    for _, c in ipairs(chips) do c:Hide() end
    local db, n, y = ns.DB(), 0, frame.layoutTop
    for _, key in ipairs(ns.KEYS) do
        local l, r = ns.SIDES[key][1], ns.SIDES[key][2]
        local bl, br = boxes[l], boxes[r]
        local h
        if db.linked[key] then -- one box across both columns, for either key
            bl.head:SetText(ns.KEY_LABEL[key] .. "  |cff888888(left or right: linked)|r")
            n, h = Flow(bl, l, BlocksIn(l, r), W - 2 * PAD, n)
            Place(bl, PAD, y, W - 2 * PAD, h)
            br:Hide()
            linkChecks[key].label:Hide()
        else
            bl.head:SetText(ns.SLOT_LABEL[l])
            br.head:SetText(ns.SLOT_LABEL[r])
            local hl, hr
            n, hl = Flow(bl, l, BlocksIn(l), CELL, n)
            n, hr = Flow(br, r, BlocksIn(r), CELL, n)
            h = math.max(hl, hr)
            Place(bl, PAD, y, CELL, h)
            Place(br, PAD + CELL + GAP, y, CELL, h)
            linkChecks[key].label:Show()
        end
        PaintBox(bl, l, false)
        PaintBox(br, r, false)
        local check = linkChecks[key]
        check:ClearAllPoints()
        check:SetPoint("TOP", frame, "TOPLEFT", PAD + CELL + GAP / 2, -y + 1)
        check:SetFrameLevel(bl:GetFrameLevel() + 3)
        check:SetChecked(db.linked[key] and true or false)
        y = y + h + ROW_GAP
    end
    for _, slot in ipairs({ "always", "never" }) do
        local box, h = boxes[slot], nil
        box.head:SetText(ns.SLOT_LABEL[slot])
        n, h = Flow(box, slot, BlocksIn(slot), W - 2 * PAD, n)
        Place(box, PAD, y, W - 2 * PAD, h)
        PaintBox(box, slot, false)
        y = y + h + ROW_GAP
    end
    frame.footer:ClearAllPoints()
    frame.footer:SetPoint("TOPLEFT", frame, "TOPLEFT", 0, -y)
    frame:SetHeight(y + FOOTER_H)
end

local BOX_TIP = {
    always = "Always on item tooltips, no key needed.",
    never = "Never on item tooltips. Your own new blocks start here.",
}
local function Box(slot)
    local b = CreateFrame("Frame", nil, frame.page, "BackdropTemplate")
    b:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    b.head = b:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    b.head:SetPoint("TOPLEFT", INSET, -5)
    b.empty = b:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    b.empty:SetPoint("TOPLEFT", INSET, -HEAD - 6)
    b.empty:SetText("Drop blocks here")
    b:EnableMouse(true)
    b:SetScript("OnEnter", ns.OwnScript(function(self)
        if dragging then return end -- no tooltip over the drop targets
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:SetText(ns.SLOT_LABEL[slot], 1, 1, 1)
        GameTooltip:AddLine(BOX_TIP[slot] or ("Hold " .. ns.SlotKeys(slot) .. " over an item to show these blocks."),
            nil, nil, nil, true)
        GameTooltip:AddLine("Drag blocks here, or right-click a block and choose a key.", 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end))
    b:SetScript("OnLeave", HideTip)
    boxes[slot] = b
end

-- The link switch between a key's two boxes: on, either side shows both boxes' blocks.
local function LinkCheck(key)
    local cb = CreateFrame("CheckButton", nil, frame.page, "UICheckButtonTemplate")
    cb:SetSize(24, 24)
    if cb.Text then cb.Text:SetText("") end
    cb.label = cb:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    cb.label:SetPoint("TOP", cb, "BOTTOM", 0, 2)
    cb.label:SetText("link")
    cb:SetScript("OnClick", ns.OwnScript(function(self) ns.SetLinked(key, self:GetChecked()) end))
    Tip(cb, "Link left and right " .. ns.KEY_LABEL[key],
        "On: either " .. ns.KEY_LABEL[key] .. " key shows the blocks of both, shown as one box. Off: each side shows its own. Also /trim link "
        .. key .. " on || off.")
    linkChecks[key] = cb
end

-- Two tabs above the window: Layout (switches, the key boxes, the footer) and Supported addons.
local TAB_NAMES = { "Layout", "Supported addons", "Duplicates" }
Tabs = function(f)
    f.tabs = {}
    for i, label in ipairs(TAB_NAMES) do
        local ok, t = pcall(CreateFrame, "Button", "TipTrimOptionsFrameTab" .. i, f, "PanelTopTabButtonTemplate")
        if not ok then t = CreateFrame("Button", "TipTrimOptionsFrameTab" .. i, f, "UIPanelButtonTemplate") end
        t:SetID(i)
        t:SetText(label)
        if PanelTemplates_TabResize and ok then PanelTemplates_TabResize(t, 0) else t:SetSize(130, 22) end
        if i == 1 then t:SetPoint("BOTTOMLEFT", f, "TOPLEFT", 12, -3)
        else t:SetPoint("LEFT", f.tabs[i - 1], "RIGHT", 2, 0) end
        t:SetScript("OnClick", ns.OwnScript(function() ns.ShowTab(i) end))
        f.tabs[i] = t
    end
    if PanelTemplates_SetNumTabs then PanelTemplates_SetNumTabs(f, #TAB_NAMES) end
end

local function Build()
    local f = CreateFrame("Frame", "TipTrimOptionsFrame", UIParent, "BackdropTemplate")
    frame = f
    f:SetSize(W, 600)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetClampedToScreen(true)
    f:SetBackdrop({
        bgFile = WHITE,
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 14,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    f:SetBackdropColor(0.05, 0.05, 0.05, 0.97)
    f:SetBackdropBorderColor(0.7, 0.7, 0.7, 1)
    f:Hide()
    tinsert(UISpecialFrames, "TipTrimOptionsFrame") -- Esc closes it
    f:SetScript("OnShow", ns.OwnScript(function() ns.ShowTab(currentTab) end))
    f:SetScript("OnHide", ns.OwnScript(function() -- closed mid-drag (Esc): drop the drag
        dragging = nil
        if ghost then ghost:Hide() end
        for _, c in ipairs(chips) do c:SetAlpha(1) end
    end))

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
    local icon = f:CreateTexture(nil, "ARTWORK")
    icon:SetSize(28, 28)
    icon:SetPoint("TOPLEFT", 12, -8)
    icon:SetTexture(ICON)
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("LEFT", icon, "RIGHT", 6, 0)
    title:SetText("TipTrim")
    local page = CreateFrame("Frame", nil, f)
    page:SetAllPoints(f)
    f.page = page
    Tabs(f)

    local function Check(label, tip, key, x, y)
        local cb = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
        cb:SetSize(24, 24)
        cb:SetPoint("TOPLEFT", x, y)
        if cb.Text then cb.Text:SetText("") end
        local fs = page:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        fs:SetPoint("LEFT", cb, "RIGHT", 4, 0)
        fs:SetText(label)
        cb:SetScript("OnClick", ns.OwnScript(function(self)
            ns.DB()[key] = self:GetChecked() and true or false
            ns.Changed()
        end))
        Tip(cb, label, tip)
        refreshers[#refreshers + 1] = function() cb:SetChecked(ns.DB()[key] and true or false) end
    end
    Check("Trim item tooltips", "Off leaves every tooltip as the addons made it. Also /trim on || off and a key binding.",
        "enabled", 16, -40)
    Check("Show the key hint", "The keys that would show more, in grey beside the item's name. /trim hint on || off",
        "hint", 16 + W / 2, -40)
    Check("Hide repeated lines",
        "Among the lines shown: the same line twice, or a second vendor price or item ID. /trim repeats on || off",
        "dedupe", 16, -64)
    Check("Merge blank lines", "At most one blank line in a row, none at the end. /trim blanks on || off",
        "blanks", 16 + W / 2, -64)

    local help = page:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    help:SetPoint("TOPLEFT", PAD, -96)
    help:SetWidth(W - 2 * PAD)
    help:SetJustifyH("LEFT")
    help:SetText("Hold a key over an item to show its blocks. Drag blocks between keys; hover one to see what it holds, right-click it for more.")
    f.layoutTop = 124

    for _, slot in ipairs(ns.SLOTS) do Box(slot) end
    for _, key in ipairs(ns.KEYS) do LinkCheck(key) end

    local footer = CreateFrame("Frame", nil, page)
    footer:SetSize(W, FOOTER_H)
    f.footer = footer
    local logLabel = footer:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    logLabel:SetPoint("TOPLEFT", PAD + 4, -8)
    logLabel:SetText("Chat logging")
    local logHit = CreateFrame("Frame", nil, footer)
    logHit:SetAllPoints(logLabel)
    Tip(logHit, "Chat logging", "What TipTrim prints to chat. Also /trim log off || basic || verbose.")
    local logChoices = {
        { "off", "Off", "Only replies to your commands, warnings and errors." },
        { "basic", "Basic", "Also routine lines, such as the loaded message." },
    }
    if ns.IsDevBuild() or ns.ChatLevel() == "verbose" then
        logChoices[3] = { "verbose", "Verbose", "Also a line for every tooltip tidied (for developers)." }
    end
    Dropdown(footer, logLabel, -4, logChoices, ns.ChatLevel, function(v) ns.SetChatLevel(v) end)
    local placeLabel = footer:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    placeLabel:SetPoint("TOPLEFT", W / 2 + 4, -8)
    placeLabel:SetText("Tooltip position")
    local placeHit = CreateFrame("Frame", nil, footer)
    placeHit:SetAllPoints(placeLabel)
    Tip(placeHit, "Tooltip position", "Where the tooltip goes for what you point at in the world: a mob, a player, an "
        .. "object. Also /trim cursor corner || cursor || left || right.")
    Dropdown(footer, placeLabel, -4, {
        { "corner", "Corner", "Where the game puts it, or an addon that places tooltips (such as ElvUI)." },
        { "cursor", "Cursor", "At the cursor, following it, as MobInfo2's own window does." },
        { "left", "Left of cursor", "Left of the cursor, following it." },
        { "right", "Right of cursor", "Right of the cursor, following it." },
    }, function() return ns.DB().place end, function(v) ns.SetPlace(v) end)

    local function Button(text, tip, x, y, width, onClick)
        local b = CreateFrame("Button", nil, footer, "UIPanelButtonTemplate")
        b:SetSize(width, 22)
        b:SetPoint("TOPLEFT", x, y)
        b:SetText(text)
        b:SetScript("OnClick", ns.OwnScript(onClick))
        Tip(b, text, tip)
        return b
    end
    Button("Explain the last tooltip",
        "Lists in chat each line of the last item tooltip, its block and what happened to it. Same as /trim dump.",
        PAD, -38, 180, function() SlashCmdList.TIPTRIM("dump") end)
    Button("Reset layout",
        "Every block back where it starts, and every key linked. Your own words and blocks stay. Same as /trim reset.",
        PAD + 188, -38, 120, function() SlashCmdList.TIPTRIM("reset") end)
    f.footerButton = Button -- the block editor adds its button here
    for _, fn in ipairs(ns.onBuild or {}) do fn(f) end
end

table.insert(ns.listeners, function()
    if frame and frame:IsShown() then
        Refresh()
        Render() -- also behind the other tab: the window keeps the Layout height
    end
end)

function ns.OpenOptions()
    if not frame then Build() end
    frame:Show()
end

-- The block editor: a name (your own blocks) and words, one per line or comma separated. A line containing any
-- of them joins the block, before TipTrim's own words. Opened from a block's right-click menu, the New block
-- button, or /trim words and /trim new in chat.
local editor

StaticPopupDialogs.TIPTRIM_DELETE_BLOCK = {
    text = "Delete your block \"%s\"? Its words go with it, and its lines go back to the other blocks.",
    button1 = DELETE or "Delete",
    button2 = CANCEL or "Cancel",
    OnAccept = function(_, id)
        ns.DeleteBlock(id)
        if editor and editor.id == id then editor:Hide() end
    end,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}
local function ConfirmDelete(b)
    local popup = StaticPopup_Show("TIPTRIM_DELETE_BLOCK", b.label, nil, b.id)
    if popup and popup.Raise then popup:Raise() end -- above the editor, which shares its strata
end

local function BuildEditor()
    local e = CreateFrame("Frame", "TipTrimBlockEditor", UIParent, "BackdropTemplate")
    e:SetSize(360, 320)
    e:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
    e:SetFrameStrata("DIALOG")
    e:SetToplevel(true)
    e:SetMovable(true)
    e:EnableMouse(true)
    e:RegisterForDrag("LeftButton")
    e:SetScript("OnDragStart", e.StartMoving)
    e:SetScript("OnDragStop", e.StopMovingOrSizing)
    e:SetClampedToScreen(true)
    e:SetBackdrop({
        bgFile = WHITE, edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 14,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    e:SetBackdropColor(0.05, 0.05, 0.05, 0.98)
    e:SetBackdropBorderColor(0.7, 0.7, 0.7, 1)
    e:Hide()
    tinsert(UISpecialFrames, "TipTrimBlockEditor")
    local close = CreateFrame("Button", nil, e, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", e, "TOPRIGHT", 0, 0)
    local icon = e:CreateTexture(nil, "ARTWORK")
    icon:SetSize(28, 28)
    icon:SetPoint("TOPLEFT", 12, -8)
    icon:SetTexture(ICON)
    e.title = e:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    e.title:SetPoint("LEFT", icon, "RIGHT", 6, 0)

    local nameLabel = e:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    nameLabel:SetPoint("TOPLEFT", 18, -46)
    nameLabel:SetText("Name")
    e.name = CreateFrame("EditBox", nil, e, "InputBoxTemplate")
    e.name:SetSize(240, 20)
    e.name:SetPoint("LEFT", nameLabel, "RIGHT", 14, 0)
    e.name:SetAutoFocus(false)
    e.name:SetMaxLetters(40)
    e.nameNote = e:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    e.nameNote:SetPoint("LEFT", nameLabel, "RIGHT", 14, 0)
    e.nameNote:SetText("(TipTrim's own block: only its words change)")

    local wordsLabel = e:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    wordsLabel:SetPoint("TOPLEFT", 18, -76)
    wordsLabel:SetWidth(324)
    wordsLabel:SetJustifyH("LEFT")
    wordsLabel:SetText("Words, one per line. A tooltip line containing any of them joins this block.")
    local well = CreateFrame("Frame", nil, e, "BackdropTemplate")
    well:SetPoint("TOPLEFT", 16, -110)
    well:SetPoint("BOTTOMRIGHT", -16, 48)
    well:SetBackdrop({ bgFile = WHITE, edgeFile = WHITE, edgeSize = 1 })
    well:SetBackdropColor(0, 0, 0, 0.6)
    well:SetBackdropBorderColor(0.4, 0.4, 0.4, 1)
    local scroll = CreateFrame("ScrollFrame", "TipTrimBlockEditorScroll", well, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 6, -6)
    scroll:SetPoint("BOTTOMRIGHT", -26, 6)
    e.words = CreateFrame("EditBox", nil, scroll)
    e.words:SetMultiLine(true)
    e.words:SetFontObject(ChatFontNormal)
    e.words:SetWidth(290)
    e.words:SetAutoFocus(false)
    e.words.cursorOffset, e.words.cursorHeight = 0, 0
    e.words:SetScript("OnEscapePressed", e.words.ClearFocus)
    if ScrollingEdit_OnCursorChanged and ScrollingEdit_OnTextChanged and ScrollingEdit_OnUpdate then -- keep the cursor in view
        e.words:SetScript("OnCursorChanged", ScrollingEdit_OnCursorChanged)
        e.words:SetScript("OnTextChanged", function(self) ScrollingEdit_OnTextChanged(self, scroll) end)
        e.words:SetScript("OnUpdate", function(self, elapsed) ScrollingEdit_OnUpdate(self, elapsed, scroll) end)
    end
    scroll:SetScrollChild(e.words)
    well:EnableMouse(true)
    well:SetScript("OnMouseDown", function() e.words:SetFocus() end)

    local function Button(text, x, width, onClick)
        local b = CreateFrame("Button", nil, e, "UIPanelButtonTemplate")
        b:SetSize(width, 22)
        b:SetPoint("BOTTOMLEFT", x, 16)
        b:SetText(text)
        b:SetScript("OnClick", ns.OwnScript(onClick))
        return b
    end
    Button("Save", 16, 90, function()
        local id = e.id
        local words = ns.ParseWords(e.words:GetText())
        local b = id and ns.BlockById(id)
        local name = e.name:GetText():match("^%s*(.-)%s*$")
        if id and not b then ns.Print("that block was deleted meanwhile; nothing saved."); e:Hide(); return end
        if (not b or b.custom) and name == "" then ns.Print("a block needs a name."); return end
        if not b then
            local made, err = ns.NewBlock(name)
            if not made then ns.Print(err .. "."); return end
            id = made
        elseif b.custom and name ~= b.label then
            ns.RenameBlock(id, name)
        end
        ns.SetWords(id, words)
        e:Hide()
    end)
    Button(CANCEL or "Cancel", 112, 90, function() e:Hide() end)
    e.delete = Button(DELETE or "Delete", 254, 90, function()
        local b = e.id and ns.BlockById(e.id)
        if b and b.custom then ConfirmDelete(b) end
    end)
    return e
end

-- id: the block to edit, or nil for a new block of your own.
function ns.OpenBlockEditor(id)
    editor = editor or BuildEditor()
    local b = id and ns.BlockById(id)
    editor.id = b and b.id or nil
    editor.title:SetText(b and ("Block: " .. b.label) or "New block")
    editor.name:SetText(b and b.label or "")
    local own = not b or b.custom
    if own then editor.name:Show(); editor.nameNote:Hide() else editor.name:Hide(); editor.nameNote:Show() end
    if b and b.custom then editor.delete:Show() else editor.delete:Hide() end
    editor.words:SetText(table.concat(b and ns.DB().words[b.id] or {}, "\n"))
    editor:Show()
    editor:Raise()
    if b then editor.words:SetFocus() else editor.name:SetFocus() end
end

-- In each block's right-click menu: edit its words (and name), and delete your own.
ns.blockMenu = {
    function(b, level)
        local info = UIDropDownMenu_CreateInfo()
        info.text, info.notCheckable = b.custom and "Edit name and words..." or "Edit words...", true
        info.func = function() ns.OpenBlockEditor(b.id) end
        UIDropDownMenu_AddButton(info, level)
        if b.custom then
            info = UIDropDownMenu_CreateInfo()
            info.text, info.notCheckable = "Delete...", true
            info.func = function() ConfirmDelete(b) end
            UIDropDownMenu_AddButton(info, level)
        end
    end,
}

-- And a New block button beside the others at the bottom of the settings window.
ns.onBuild = ns.onBuild or {}
table.insert(ns.onBuild, function(f)
    f.footerButton("New block...", "Make a block of your own: give it a name and words, then drag it to a key. Also /trim new <name>.",
        PAD + 316, -38, 110, function() ns.OpenBlockEditor(nil) end)
end)

-- The supported addons: the ones whose tooltip wording TipTrim's rules were written against, and the blocks their
-- lines go to. TipTrim doesn't hook any of them; it sorts every line by its words, so other addons work too (what
-- no rule knows goes to Other lines). Shown the way the author's other addons show theirs: green with the
-- addon's own icon and a check when it's loaded, white with its icon when it's installed but turned off, grey
-- with a grey dot when it isn't installed.
ns.SUPPORTED = {
    { "AllTheThings", "AllTheThings", { "sources", "collection", "ids", "details", "recipes" } },
    { "Altoholic", "Altoholic", { "owned", "recipes", "details", "sources" } },
    { "ArkInventory", "ArkInventory", { "owned", "collection" } },
    { "AtlasBIStooltips", "AtlasBIS Tooltips", { "upgrades" } },
    { "AtlasLootClassic", "AtlasLoot", { "sources", "collection", "ids", "details" } },
    { "Auc-Advanced", "Auctioneer", { "auction" } },
    { "AuctionDB", "AuctionDB", { "auction", "vendor" } },
    { "Auctionator", "Auctionator", { "auction", "vendor", "disenchant" } },
    { "AutoBiographer", "AutoBiographer", { "details" } },
    { "BagBrother", "Bagnon / BagBrother", { "owned" } },
    { "BeanCounter", "BeanCounter", { "auction" } },
    { "BetterVendorPrice", "BetterVendorPrice", { "vendor" } },
    { "CraftProfit", "CraftProfit", { "auction", "crafting" } },
    { "Enchantrix", "Enchantrix", { "disenchant", "crafting" } },
    { "ForeverLevelingBiS", "Forever Leveling BiS", { "upgrades" } },
    { "ForeverPlus", "ForeverPlus", { "ids", "owned", "vendor" } },
    { "GearQuestForever", "GearQuest", { "upgrades" } },
    { "idTip", "idTip", { "ids" } },
    { "Informant", "Informant", { "vendor", "details", "sources", "professions", "quests" } },
    { "ItemTooltipProfessionIcons", "Item Tooltip Profession Icons", { "professions" } },
    { "ItemTree", "ItemTree", { "itemtree" } },
    { "LOF", "LOF", { "auction", "vendor", "disenchant", "upgrades" } },
    { "MobInfo2", "MobInfo2", { "mobinfo", "sources", "vendor" } },
    { "Pawn", "Pawn", { "upgrades" } },
    { "Questie", "Questie", { "quests" } },
    { "RatingBuster", "RatingBuster", { "upgrades" } },
    { "StandingOrders", "Standing Orders", { "other" } },
    { "Syndicator", "Syndicator", { "owned" } },
    { "TradeSkillMaster", "TradeSkillMaster", { "auction", "vendor", "crafting", "disenchant", "owned" } },
    { "VendorFlip", "VendorFlip", { "other" } },
}

local CHECK, NO_ICON, MISSING = "Interface\\RaidFrame\\ReadyCheck-Ready", "Interface\\Icons\\INV_Misc_QuestionMark",
    "Interface\\COMMON\\Indicator-Gray"
local function Tex(path) return "|T" .. path .. ":16:16|t" end
local GetMeta = (C_AddOns and C_AddOns.GetAddOnMetadata) or GetAddOnMetadata
local IsLoaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
local function Meta(folder, key)
    if not GetMeta then return nil end
    local ok, value = pcall(GetMeta, folder, key)
    return ok and value ~= "" and value or nil
end

-- One line per supported addon: loaded ones first, then turned off, then not installed, each by name.
function ns.SupportedLines()
    local rows = {}
    for _, a in ipairs(ns.SUPPORTED) do
        local folder, label, blocks = a[1], a[2], a[3]
        local names = {}
        for _, id in ipairs(blocks) do names[#names + 1] = ns.BlockLabel(id) end
        local where = " |cff999999- " .. table.concat(names, ", ") .. "|r"
        local loaded, installed = IsLoaded and IsLoaded(folder), Meta(folder, "Title") ~= nil
        local icon = Meta(folder, "IconTexture") or NO_ICON
        local text, rank
        if loaded then
            text, rank = Tex(icon) .. " |cff33ff99" .. label .. "|r " .. Tex(CHECK) .. where, 1
        elseif installed then
            text, rank = Tex(icon) .. " " .. label .. " |cffbbbbbb(installed, turned off)|r" .. where, 2
        else
            text, rank = Tex(MISSING) .. " |cffbbbbbb" .. label .. "|r" .. where, 3
        end
        for _, adv in ipairs(ns.ApplicableAdvice and ns.ApplicableAdvice(true) or {}) do
            if adv.addon == folder then text = text .. "\n      |cffff9900Advice:|r " .. adv.short end
        end
        rows[#rows + 1] = { rank = rank, label = label:lower(), text = text }
    end
    table.sort(rows, function(x, y) if x.rank ~= y.rank then return x.rank < y.rank end return x.label < y.label end)
    local out = {}
    for _, r in ipairs(rows) do out[#out + 1] = r.text end
    return out
end

-- The Supported addons tab: a page over the window's body, sized to its list.
local function SupportedPage(f)
    local p = CreateFrame("Frame", nil, f)
    p:SetAllPoints(f)
    local note = p:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    note:SetPoint("TOPLEFT", PAD, -46)
    note:SetWidth(W - 2 * PAD)
    note:SetJustifyH("LEFT")
    note:SetText("TipTrim sorts lines by their words, so it works with any addon. These are the ones its words were "
        .. "written for, and the blocks their lines go to; what no rule knows goes to Other lines. Also /trim addons.")
    -- The list scrolls inside the window, which keeps the Layout tab's size.
    local scroll = CreateFrame("ScrollFrame", "TipTrimSupportedScroll", p, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", PAD, -80)
    scroll:SetPoint("BOTTOMRIGHT", -PAD - 24, 16)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(W - 2 * PAD - 28, 1)
    scroll:SetScrollChild(content)
    p.list = content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    p.list:SetPoint("TOPLEFT", 0, 0)
    p.list:SetWidth(W - 2 * PAD - 28)
    p.list:SetJustifyH("LEFT")
    p.list:SetSpacing(4)
    p.content, p.scroll = content, scroll
    p:Hide()
    return p
end

-- The Duplicates tab: for each block, the addons seen adding lines to it (learned as you hover items), each with a
-- tick box. Untick one to hide that addon's lines in that block, whatever key is held: three addons all listing
-- your alts' bags, say. Blocks with more than one addon come first. Also /trim dupes and /trim mute.
local ROW_H = 20
local function AddonName(folder)
    local title = Meta(folder, "Title")
    return title and ns.Plain(title) or folder
end

local function DupesPage(f)
    local p = CreateFrame("Frame", nil, f)
    p:SetAllPoints(f)
    local note = p:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    note:SetPoint("TOPLEFT", PAD, -46)
    note:SetWidth(W - 2 * PAD)
    note:SetJustifyH("LEFT")
    note:SetText("Which addons add lines to each block, learned as you hover items. Untick an addon to hide its lines "
        .. "in that block, whatever key you hold. Blocks with more than one addon come first. Also /trim dupes.")
    local scroll = CreateFrame("ScrollFrame", "TipTrimDupesScroll", p, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", PAD, -80)
    scroll:SetPoint("BOTTOMRIGHT", -PAD - 24, 16)
    local content = CreateFrame("Frame", nil, scroll)
    content:SetSize(W - 2 * PAD - 28, 1)
    scroll:SetScrollChild(content)
    p.empty = content:CreateFontString(nil, "OVERLAY", "GameFontDisable")
    p.empty:SetPoint("TOPLEFT", 4, -4)
    p.empty:SetText("Nothing learned yet: hover a few items and mobs, then come back.")
    p.scroll, p.content, p.rows = scroll, content, {}
    p:Hide()
    return p
end

local function DupeRow(p, n)
    local r = p.rows[n]
    if r then return r end
    r = CreateFrame("Frame", nil, p.content)
    r:SetHeight(ROW_H)
    r.head = r:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    r.head:SetPoint("LEFT", 2, 0)
    r.check = CreateFrame("CheckButton", nil, r, "UICheckButtonTemplate")
    r.check:SetSize(20, 20)
    r.check:SetPoint("LEFT", 14, 0)
    if r.check.Text then r.check.Text:SetText("") end
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(16, 16)
    r.icon:SetPoint("LEFT", r.check, "RIGHT", 2, 0)
    r.name = r:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    r.name:SetPoint("LEFT", r.icon, "RIGHT", 4, 0)
    r.sample = r:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    r.sample:SetPoint("LEFT", r.name, "RIGHT", 8, 0)
    r.sample:SetPoint("RIGHT", r, "RIGHT", -2, 0)
    r.sample:SetJustifyH("LEFT")
    r.sample:SetWordWrap(false)
    r:EnableMouse(true)
    r:SetScript("OnEnter", ns.OwnScript(function(self)
        if not self.addon then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(AddonName(self.addon), 1, 1, 1)
        GameTooltip:AddLine("In " .. ns.BlockLabel(self.block) .. ", for example:", 0.4, 0.8, 1, true)
        GameTooltip:AddLine(self.sampleText or "", 0.8, 0.8, 0.8, true)
        GameTooltip:AddLine("Untick to hide this addon's lines in this block, whatever key you hold.", 0.6, 0.6, 0.6, true)
        GameTooltip:Show()
    end))
    r:SetScript("OnLeave", HideTip)
    r.check:SetScript("OnClick", ns.OwnScript(function(self) ns.SetMuted(r.block, r.addon, not self:GetChecked()) end))
    p.rows[n] = r
    return r
end

-- The blocks with addons seen, those with more than one first, each in the settings window's order.
function ns.DuplicateBlocks()
    local db, list = ns.DB(), {}
    for order, blk in ipairs(ns.AllBlocks()) do
        local seen = db.seen[blk.id]
        if seen and next(seen) then
            local addons = {}
            for addon, rec in pairs(seen) do addons[#addons + 1] = { addon = addon, sample = rec.sample } end
            table.sort(addons, function(x, y) return x.addon:lower() < y.addon:lower() end)
            list[#list + 1] = { block = blk, addons = addons, order = order }
        end
    end
    table.sort(list, function(x, y)
        if (#x.addons > 1) ~= (#y.addons > 1) then return #x.addons > 1 end
        return x.order < y.order
    end)
    return list
end

local function FillDupes(p)
    local db, n, y = ns.DB(), 0, 0
    for _, r in ipairs(p.rows) do r:Hide() end
    for _, d in ipairs(ns.DuplicateBlocks()) do
        n = n + 1
        local h = DupeRow(p, n)
        h.addon, h.block = nil, d.block.id
        h.head:SetText(("%s  |cff888888%d addon%s, %s|r"):format(d.block.label, #d.addons, #d.addons > 1 and "s" or "",
            ns.SlotKeys(ns.SlotOf(d.block.id))))
        h.head:Show(); h.check:Hide(); h.icon:Hide(); h.name:Hide(); h.sample:Hide()
        h:ClearAllPoints()
        h:SetPoint("TOPLEFT", p.content, "TOPLEFT", 0, -y)
        h:SetPoint("TOPRIGHT", p.content, "TOPRIGHT", 0, -y)
        h:Show()
        y = y + ROW_H + 2
        for _, a in ipairs(d.addons) do
            n = n + 1
            local r = DupeRow(p, n)
            r.addon, r.block, r.sampleText = a.addon, d.block.id, a.sample
            r.head:Hide(); r.check:Show(); r.icon:Show(); r.name:Show(); r.sample:Show()
            local muted = db.muted[d.block.id] and db.muted[d.block.id][a.addon]
            r.check:SetChecked(not muted)
            r.icon:SetTexture(Meta(a.addon, "IconTexture") or NO_ICON)
            r.name:SetText(muted and ("|cff888888" .. AddonName(a.addon) .. "|r") or AddonName(a.addon))
            r.sample:SetText(a.sample or "")
            r:ClearAllPoints()
            r:SetPoint("TOPLEFT", p.content, "TOPLEFT", 0, -y)
            r:SetPoint("TOPRIGHT", p.content, "TOPRIGHT", 0, -y)
            r:Show()
            y = y + ROW_H
        end
        y = y + 6
    end
    if n == 0 then p.empty:Show() else p.empty:Hide() end
    p.content:SetHeight(math.max(y, 1))
end

-- Show a tab (1 Layout, 2 Supported addons, 3 Duplicates). The window keeps the Layout tab's size.
function ns.ShowTab(i)
    local f = frame
    if not f then return end
    currentTab = i
    if PanelTemplates_SetTab then pcall(PanelTemplates_SetTab, f, i) end
    Render()
    f.page:SetShown(i == 1)
    if i == 1 then Refresh() end
    if i == 2 then
        f.supported = f.supported or SupportedPage(f)
        local p = f.supported
        p.list:SetText(table.concat(ns.SupportedLines(), "\n"))
        p.content:SetHeight(p.list:GetStringHeight() + 4)
        p.scroll:SetVerticalScroll(0)
    elseif i == 3 then
        f.dupes = f.dupes or DupesPage(f)
        FillDupes(f.dupes)
    end
    if f.supported then f.supported:SetShown(i == 2) end
    if f.dupes then f.dupes:SetShown(i == 3) end
end

table.insert(ns.listeners, function()
    if frame and frame:IsShown() and currentTab == 3 and frame.dupes then FillDupes(frame.dupes) end
end)

-- Advice: another addon's setting that keeps TipTrim from doing its job well. Offered once a session at login
-- (Switch it, Not now, or Don't ask again, which is remembered); /trim advice shows it again any time, and the
-- Supported addons tab notes it under the addon.
ns.ADVICE = {
    {
        id = "mobinfo2-gametooltip", addon = "MobInfo2",
        applies = function()
            local c = rawget(_G, "MobInfoConfig")
            return type(c) == "table" and c.ShowMobInfo == 1 and c.UseGameTT == 0
        end,
        text = "MobInfo2 shows mob info in a window of its own and hides the game's tooltip, so TipTrim can't keep "
            .. "the mob's basic lines and put its kill history and drops on a key.\n\nSwitch MobInfo2 to its option "
            .. "\"Instead of MobInfo-Tooltip use the Game-Tooltip\"? If its window follows the mouse, TipTrim then "
            .. "shows the game's tooltip at the cursor the same way.",
        short = "turn on MobInfo2's \"Instead of MobInfo-Tooltip use the Game-Tooltip\" (/mi2) so TipTrim can sort its lines.",
        done = "MobInfo2 now uses the game's tooltip: its lines go to TipTrim's Mob info block (Alt to start with).",
        -- Returns a line to add to done when TipTrim's tooltip position changed with it.
        fix = function()
            local follow, mode = MobInfoConfig.MouseTooltip == 1, MobInfoConfig.TooltipMode
            MobInfoConfig.UseGameTT = 1
            if MI2_UpdateAnchor then pcall(MI2_UpdateAnchor) end
            if MI2_TooltipFrame then MI2_TooltipFrame:Hide() end
            if follow and ns.DB().place == "corner" then
                -- MobInfo2's window positions 1-2 hang right of the mouse, 3-4 left of it, 5-6 above or below it.
                ns.SetPlace((mode == 1 or mode == 2) and "right" or (mode == 3 or mode == 4) and "left" or "cursor")
                if ns.TooltipPlacer() then return nil end -- it said which addon places tooltips here
                return "Tooltips for what you point at in the world now show at the cursor, as MobInfo2's window did "
                    .. "(Tooltip position in TipTrim's settings)."
            end
        end,
    },
}

-- The advice that applies now; with all, also the advice you said not to ask about again.
function ns.ApplicableAdvice(all)
    local db, list = ns.DB(), {}
    for _, a in ipairs(ns.ADVICE) do
        local ok, yes = pcall(a.applies)
        if ok and yes and (all or not (db and db.ignoredAdvice[a.id])) then list[#list + 1] = a end
    end
    return list
end

StaticPopupDialogs.TIPTRIM_ADVICE = {
    text = "|cff33ff99TipTrim|r\n\n%s",
    button1 = "Switch it",
    button2 = "Not now",
    button3 = "Don't ask again",
    OnAccept = function(_, a) ns.ApplyAdvice(a) end,
    OnAlt = function(_, a)
        ns.DB().ignoredAdvice[a.id] = true
        ns.Print("won't ask about that again. /trim advice shows it any time.")
    end,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

-- Switch the other addon's setting: the only thing TipTrim changes outside itself, so the demo's guard sits here.
function ns.ApplyAdvice(a)
    if not ns.CanAct("changing " .. a.addon .. "'s settings") then return false end
    local ok, extra = pcall(a.fix)
    ns.Print(ok and (a.done .. (extra and (" " .. extra) or "")) or "couldn't change that setting; " .. a.short)
    ns.Changed()
    return ok
end

-- all: also advice you said not to ask about again (/trim advice).
function ns.ShowAdvice(all)
    local list = ns.ApplicableAdvice(all)
    if #list == 0 then return false end
    local a = list[1]
    StaticPopup_Show("TIPTRIM_ADVICE", a.text, nil, a)
    return true
end

local adviceFrame = CreateFrame("Frame")
adviceFrame:RegisterEvent("PLAYER_LOGIN")
adviceFrame:SetScript("OnEvent", function()
    -- After the login rush of other addons' messages; not during the demo tour, nor over the welcome popup.
    local function Offer()
        if ns.demo then return end
        if ns.PopupShown and ns.PopupShown() then ns.afterPopup = Offer; return end
        ns.ShowAdvice(false)
    end
    C_Timer.After(8, Offer)
end)

-- Two more ways to open the settings window, beside /trim: TipTrim's page under Esc > Options > AddOns (a button
-- there opens the window), and an entry in the addon compartment (the minimap's addon menu), where the client has
-- them. Each is skipped on a client without it.
local function OpenFromOptions()
    local panel = rawget(_G, "SettingsPanel")
    if panel and panel:IsShown() then pcall(HideUIPanel, panel) end
    ns.OpenOptions()
end
local function ShowTip(owner, title, text)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    GameTooltip:SetText(title)
    GameTooltip:AddLine(text, 1, 1, 1, true)
    GameTooltip:Show()
end
table.insert(ns.onLoad, function()
    local Settings = rawget(_G, "Settings")
    if type(Settings) == "table" and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
        local panel = CreateFrame("Frame")
        panel.name = "TipTrim"
        local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
        title:SetPoint("TOPLEFT", 16, -16)
        title:SetText("TipTrim")
        local note = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        note:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
        note:SetText("Blocks, keys, supported addons and duplicates are set in TipTrim's own window (also /trim).")
        local open = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        open:SetSize(200, 24)
        open:SetPoint("TOPLEFT", note, "BOTTOMLEFT", 0, -12)
        open:SetText("Open TipTrim settings")
        open:SetScript("OnClick", ns.OwnScript(OpenFromOptions))
        open:SetScript("OnEnter", ns.OwnScript(function(b)
            ShowTip(b, "Open TipTrim settings", "Closes the game's options and opens TipTrim's settings window.")
        end))
        open:SetScript("OnLeave", HideTip)
        local ok, err = pcall(function()
            Settings.RegisterAddOnCategory(Settings.RegisterCanvasLayoutCategory(panel, panel.name))
        end)
        if not ok then ns.Log("verbose", "options page: " .. tostring(err)) end
    end
    local compartment = rawget(_G, "AddonCompartmentFrame")
    if type(compartment) == "table" and type(compartment.RegisterAddon) == "function" then
        local ok, err = pcall(compartment.RegisterAddon, compartment, {
            text = "TipTrim",
            icon = ICON,
            notCheckable = true,
            func = function() ns.OpenOptions() end,
            funcOnEnter = function(button)
                ShowTip(button, "TipTrim", "Click: open the settings window (also /trim).")
            end,
            funcOnLeave = function() GameTooltip:Hide() end,
        })
        if not ok then ns.Log("verbose", "addon compartment: " .. tostring(err)) end
    end
end)

-- /trim stress (dev builds): a stand-in for the loot roll window, to test solo. A button showing the first piece of
-- gear in your bags; while you hover it, its item tooltip is filled again every frame from the button's own
-- per-frame update, as the roll window's item does (Shift brings up the comparison, as anywhere). Hover it with
-- TipTrim on and with /trim off and compare the frame rate. /trim stress again (or a right-click) closes it.
local stress
local function FirstGear()
    local Slots = C_Container and C_Container.GetContainerNumSlots or rawget(_G, "GetContainerNumSlots")
    local Link = C_Container and C_Container.GetContainerItemLink or rawget(_G, "GetContainerItemLink")
    local Instant = C_Item and C_Item.GetItemInfoInstant or rawget(_G, "GetItemInfoInstant")
    if not (Slots and Link and Instant) then return nil end
    for bag = 0, 4 do
        for slot = 1, Slots(bag) or 0 do
            local link = Link(bag, slot)
            if link then
                local _, _, _, equipLoc, icon = Instant(link)
                if equipLoc and equipLoc ~= "" and equipLoc ~= "INVTYPE_BAG" and equipLoc ~= "INVTYPE_AMMO"
                    and equipLoc ~= "INVTYPE_NON_EQUIP_IGNORE" then
                    return bag, slot, icon
                end
            end
        end
    end
end
function ns.StressTest()
    if stress and stress:IsShown() then stress:Hide(); return end
    local bag, slot, icon = FirstGear()
    if not bag then ns.Print("stress test: no gear in your bags to show.") return end
    if not stress then
        stress = CreateFrame("Button", "TipTrimStressButton", UIParent)
        stress:SetSize(48, 48)
        stress:SetPoint("CENTER", 0, 120)
        stress:SetFrameStrata("DIALOG")
        stress:SetMovable(true)
        stress:RegisterForDrag("LeftButton")
        stress:RegisterForClicks("RightButtonUp")
        stress:SetScript("OnDragStart", stress.StartMoving)
        stress:SetScript("OnDragStop", stress.StopMovingOrSizing)
        stress:SetScript("OnClick", ns.OwnScript(function(b) b:Hide() end))
        stress.icon = stress:CreateTexture(nil, "ARTWORK")
        stress.icon:SetAllPoints()
        stress.label = stress:CreateFontString(nil, "OVERLAY", "GameFontNormal")
        stress.label:SetPoint("TOP", stress, "BOTTOM", 0, -4)
        stress.label:SetText("TipTrim stress test: hover me (right-click closes)")
        -- Its scripts are TipTrim's own (ns.OwnScript): the profiler charges them to TipTrim, not LagLens.Time.
        stress:SetScript("OnEnter", ns.OwnScript(function(b)
            GameTooltip:SetOwner(b, "ANCHOR_RIGHT")
            GameTooltip:SetBagItem(b.bag, b.slot)
        end))
        stress:SetScript("OnLeave", HideTip)
        stress:SetScript("OnUpdate", ns.OwnScript(function(b) -- every frame, like the roll window's item
            if GameTooltip:IsOwned(b) then GameTooltip:SetBagItem(b.bag, b.slot) end
        end))
    end
    stress.bag, stress.slot = bag, slot
    stress.icon:SetTexture(icon)
    stress:Show()
    ns.Print("stress test: hover the button for a few seconds with TipTrim on, then with /trim off, and compare the frame rate.")
end
