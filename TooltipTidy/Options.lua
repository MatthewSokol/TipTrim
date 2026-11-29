-- The settings window (/tidy settings or /tidy options). Every control applies at once, and each one has a
-- slash command that does the same.
local _, ns = ...

local MODE_TIP = {
    always = "Always on the tooltip.",
    shift = "Hidden until you hold Shift.",
    alt = "Hidden until you hold Alt.",
    ctrl = "Hidden until you hold Ctrl.",
    never = "Never on the tooltip.",
}
local GROUP_TIP = {
    prices = "Vendor, auction house and disenchant values, and any other line showing money.",
    alts = "How many of the item your characters have, in bags, bank and mail (Altoholic and others).",
    sources = "Where the item comes from (drops, vendors, best-in-slot lists) and item or spell IDs.",
}

local frame
local refreshers = {}
local function Refresh() for _, fn in ipairs(refreshers) do fn() end end

local function Tip(owner, title, text)
    owner:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title, 1, 1, 1)
        GameTooltip:AddLine(text, nil, nil, nil, true)
        GameTooltip:Show()
    end)
    owner:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- A dropdown: choices is a list of { value, label, tip }; get() -> value; set(value).
local ddCount = 0
local function Dropdown(parent, anchorTo, choices, get, set)
    ddCount = ddCount + 1
    local dd = CreateFrame("Frame", "TooltipTidyDropDown" .. ddCount, parent, "UIDropDownMenuTemplate")
    dd:SetPoint("LEFT", anchorTo, "LEFT", 150, -2)
    UIDropDownMenu_SetWidth(dd, 120)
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

local function Build()
    local f = CreateFrame("Frame", "TooltipTidyOptionsFrame", UIParent, "BackdropTemplate")
    f:SetSize(380, 360)
    f:SetPoint("CENTER")
    f:SetFrameStrata("DIALOG")
    f:SetMovable(true)
    f:EnableMouse(true)
    f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart", f.StartMoving)
    f:SetScript("OnDragStop", f.StopMovingOrSizing)
    f:SetClampedToScreen(true)
    f:SetBackdrop({
        bgFile = "Interface\\Buttons\\WHITE8x8",
        edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
        edgeSize = 14,
        insets = { left = 4, right = 4, top = 4, bottom = 4 },
    })
    f:SetBackdropColor(0.05, 0.05, 0.05, 0.97)
    f:SetBackdropBorderColor(0.7, 0.7, 0.7, 1)
    f:Hide()
    tinsert(UISpecialFrames, "TooltipTidyOptionsFrame") -- Esc closes it
    f:SetScript("OnShow", Refresh)

    local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", f, "TOPRIGHT", 0, 0)
    local title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -14)
    title:SetText("TooltipTidy")

    local y = -44
    local function Label(text, tip)
        local fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        fs:SetPoint("TOPLEFT", 20, y)
        fs:SetText(text)
        local hit = CreateFrame("Frame", nil, f)
        hit:SetAllPoints(fs)
        Tip(hit, text, tip)
        return fs
    end
    local function Check(label, tip, key)
        local cb = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
        cb:SetSize(24, 24)
        cb:SetPoint("TOPLEFT", 16, y)
        if cb.Text then cb.Text:SetText("") end
        local fs = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
        fs:SetPoint("LEFT", cb, "RIGHT", 4, 0)
        fs:SetText(label)
        cb:SetScript("OnClick", function(self)
            ns.DB()[key] = self:GetChecked() and true or false
            ns.RefreshAll()
        end)
        Tip(cb, label, tip)
        refreshers[#refreshers + 1] = function() cb:SetChecked(ns.DB()[key] and true or false) end
        y = y - 26
    end

    Check("Tidy item tooltips", "Off leaves every tooltip as the addons made it. Also /tidy on || off and a key binding.", "enabled")
    Check("Hide repeated lines", "The same line twice, or a second vendor price or item ID worded differently. /tidy repeats on || off", "dedupe")
    Check("Merge blank lines", "At most one blank line in a row, none at the end. /tidy blanks on || off", "blanks")
    Check("Show the key hint", "A grey line at the bottom naming the keys that show the hidden groups. /tidy hint on || off", "hint")

    y = y - 10
    local choices = {}
    for _, m in ipairs(ns.MODES) do choices[#choices + 1] = { m, ns.MODE_LABEL[m], MODE_TIP[m] } end
    for _, g in ipairs(ns.GROUPS) do
        local label = Label(ns.GROUP_LABEL[g], GROUP_TIP[g] .. " Also /tidy " .. g .. " <mode>.")
        Dropdown(f, label, choices, function() return ns.DB().modes[g] end, function(v)
            ns.DB().modes[g] = v
            ns.RefreshAll()
        end)
        y = y - 32
    end

    y = y - 6
    local logChoices = {
        { "off", "Off", "Only replies to your commands, warnings and errors." },
        { "basic", "Basic", "Also routine lines, such as the loaded message." },
    }
    if ns.IsDevBuild() or ns.ChatLevel() == "verbose" then
        logChoices[3] = { "verbose", "Verbose", "Also a line for every tooltip tidied (for developers)." }
    end
    local logLabel = Label("Chat logging", "What TooltipTidy prints to chat. Also /tidy log off || basic || verbose.")
    Dropdown(f, logLabel, logChoices, ns.ChatLevel, function(v) ns.SetChatLevel(v) end)
    y = y - 40

    local dump = CreateFrame("Button", nil, f, "UIPanelButtonTemplate")
    dump:SetSize(200, 22)
    dump:SetPoint("TOPLEFT", 20, y)
    dump:SetText("Explain the last tooltip")
    dump:SetScript("OnClick", function() SlashCmdList.TOOLTIPTIDY("dump") end)
    Tip(dump, "Explain the last tooltip", "Lists in chat each line of the last item tooltip and what happened to it. Same as /tidy dump.")
    return f
end

function ns.OpenOptions()
    frame = frame or Build()
    frame:Show()
end
