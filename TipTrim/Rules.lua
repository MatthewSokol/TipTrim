-- Rules: the blocks of tooltip lines, and which block a line belongs to, from its text alone. Words are matched
-- as whole words in the line's plain, lowercase text. /trim dump shows how each line of the last item tooltip
-- was sorted, and your own words (the settings window, or /trim words) are checked before these.
local _, ns = ...
local lower, find, gsub = string.lower, string.find, string.gsub

-- The blocks, in the order the settings window lists them, with the slot each one starts in. Owned
-- quantities and quest status start always shown; everything else waits for its key (either side: every key starts linked).
ns.BLOCKS = {
    { id = "ids", label = "System IDs", slot = "lctrl",
      tip = "Item, spell, icon, appearance and other IDs (idTip, AllTheThings and others)." },
    { id = "details", label = "Item details", slot = "lctrl",
      tip = "Item class, stack size, item level, and the patch it was added in." },
    { id = "upgrades", label = "Upgrade notes", slot = "rctrl",
      tip = "Stat weights, upgrade comparisons, gear scores and best-in-slot lists (Pawn, GearQuest, RatingBuster, AtlasBIS)." },
    { id = "owned", label = "Owned quantities", slot = "always",
      tip = "How many you and your alts have, in bags, bank and mail (Altoholic, Baganator, Bagnon and others)." },
    { id = "quests", label = "Quest status", slot = "always",
      tip = "Quests the item is for, starts or is a reward from (Questie and others)." },
    { id = "mobinfo", label = "Mob info", slot = "lalt",
      tip = "On mob tooltips: kills, XP, loot, value and drop counts (MobInfo2), and threat." },
    { id = "sources", label = "Sources", slot = "ralt",
      tip = "Where the item comes from: drops, vendors, containers, AllTheThings paths." },
    { id = "collection", label = "Collection", slot = "ralt",
      tip = "Whether it's collected, and collection progress (AllTheThings)." },
    { id = "itemtree", label = "ItemTree summary", slot = "ralt",
      tip = "ItemTree's whole block, with its divider and icons: what the item is for and its best use." },
    { id = "other", label = "Other lines", slot = "ralt",
      tip = "Every addon line no other block claims. /trim dump lists them; give a block its words to sort them." },
    { id = "auction", label = "Auction prices", slot = "lshift",
      tip = "Auction house values: market, minimum buyout, median, deposits, scan dates (Auctionator, Auctioneer, TSM...)." },
    { id = "vendor", label = "Vendor prices", slot = "lshift",
      tip = "What a vendor pays or charges, when an addon adds it (again)." },
    { id = "professions", label = "Professions", slot = "rshift",
      tip = "What makes the item and what it's used for in crafting." },
    { id = "recipes", label = "Recipe known by", slot = "rshift",
      tip = "Which of your characters already know or could learn a recipe (Altoholic)." },
    { id = "crafting", label = "Crafting cost", slot = "rshift",
      tip = "What crafting it costs and earns (CraftProfit and others)." },
    { id = "disenchant", label = "Disenchanting", slot = "rshift",
      tip = "What it disenchants into, and its value (Enchantrix and others)." },
}

-- Plain text: no color codes, textures, atlases or link wrappers; spaces squeezed.
function ns.Plain(t)
    if type(t) ~= "string" then return "" end
    t = gsub(t, "|c%x%x%x%x%x%x%x%x", "")
    t = gsub(t, "|r", "")
    t = gsub(t, "|T.-|t", " ")
    t = gsub(t, "|A.-|a", " ")
    t = gsub(t, "|H.-|h(.-)|h", "%1")
    t = gsub(t, "%s+", " ")
    return (t:match("^%s*(.-)%s*$"))
end

-- Does the line show money? Coin textures in the raw text, or "12g 34s 5c" style amounts in the plain text.
function ns.HasMoney(raw, plain)
    local r = lower(raw or "")
    if find(r, "goldicon", 1, true) or find(r, "silvericon", 1, true) or find(r, "coppericon", 1, true)
        or find(r, "moneyframe", 1, true) then
        return true
    end
    return find(plain, "%f[%d]%d+ ?[gsc]%f[%A]") ~= nil
end

-- Kinds that should appear once: a second vendor price or item ID is a repeat even if worded differently.
ns.SINGLE = { vendor = true, itemid = true }
-- Addons whose every tooltip line belongs to one block, whatever its words: Questie's quest titles (a "[60D] "
-- level tag, or none) and objectives name no quest word of their own.
ns.OWNER_BLOCK = { Questie = "quests" }

-- Headings the game itself adds after the tooltip's data (the stat changes on a comparison tooltip): never
-- hidden, nor the lines under them up to the next blank line.
local GAME_HEADINGS = {
    ["if you replace this item, the following stat changes will occur:"] = true,
    ["if you replace these items, the following stat changes will occur:"] = true,
}
for _, name in ipairs({ "ITEM_DELTA_DESCRIPTION", "ITEM_DELTA_MULTIPLE_COMPARISON_DESCRIPTION",
    "ITEM_DELTA_DUAL_WIELD_COMPARISON_MAINHAND_DESCRIPTION", "ITEM_DELTA_DUAL_WIELD_COMPARISON_OFFHAND_DESCRIPTION" }) do
    if type(_G[name]) == "string" then GAME_HEADINGS[lower(ns.Plain(_G[name]))] = true end
end

-- First match wins, so the order matters. A rule with section = true is a heading: the lines under it that no
-- rule claims, or that only show money (up to the next blank line), join its block, e.g. the list of crafters
-- under "Can be made by". Indented rows join the line above them the same way. patterns are Lua patterns on the
-- plain lowercase text. money = false: a line showing money is a price, not this block. kind = "vendor" marks a
-- vendor sell price (only on a line that shows money): a second one is a repeat of the game's own.
-- Any other line showing money is an auction price.
ns.RULES = {
    -- Marks from item-handling addons, not facts about the item.
    { block = "other", words = { "standing orders", "vendorflip" } },
    -- Mob tooltips: MobInfo2's stats ("XP 120", "Loots 11", "Value 22") and drop counts, threat, kill counts.
    { block = "mobinfo", words = { "threat", "# to l", "loots", "killed", "kills", "mobinfo" },
        patterns = { "^xp:? %d", "^cloth:? %d", "^value:? ", "^loc:? ", "^items:? %d", ": %d+ %(%d+%%%)$" },
        match = function(key) return ns.MobInfoRow(key) end },
    { block = "recipes", section = true, words = { "already known by", "could be learned by", "will be learnable by",
        "learnable by", "known by" } },
    -- AllTheThings paths: "Zone > Kalimdor > Durotar > Quests > ...".
    { block = "sources", section = true, patterns = { "^att >", "%S > %S" } },
    { block = "collection", section = true, words = { "contains" } },
    { block = "collection", words = { "collected", "not collected", "uncollected", "owned pets", "appearance",
        "progress", "things", "estimated amount needed" },
        patterns = { "%d+ ?/ ?%d+ %(%d+%.?%d*%%%)", "^%d+ ?/ ?%d+$" } },
    { block = "disenchant", section = true, words = { "disenchants into", "prospects into", "mills into",
        "disenchant value", "prospect value", "milling value" } },
    { block = "disenchant", words = { "disenchant", "disenchants", "disenchanting", "disenchantable from", "enchantrix",
        "prospect", "prospects", "prospecting", "prospectable from", "mill", "milling", "transform value",
        "convert value", "vendor trade" }, patterns = { "^%d+%.?%d*%% .- x%d" } },
    { block = "crafting", section = true, words = { "tsm crafting", "suggested price", "crafts:", "crafts item" } },
    { block = "crafting", words = { "craft cost", "crafting cost", "material cost", "reagent cost", "cost to craft",
        "break-even", "barker price", "crafting list", "needed by", "to craft", "profit" } },
    -- What a vendor charges isn't a repeat of the game's sell price; what it pays is (kind vendor).
    { block = "vendor", words = { "buy from vendor", "vendor buy", "buy price", "bought for" },
        patterns = { "^buy %d+ %(" } },
    { block = "vendor", kind = "vendor", words = { "vendor", "vendors for", "sell price", "sells for", "vendor each",
        "sell to vendor", "vendor sell", "vendor price", "throw away", "/bvp" }, patterns = { "^sell %d+ %(" } },
    { block = "owned", section = true, words = { "inventory", "could be stored on" } },
    { block = "owned", money = false, words = {
        "bag", "bags", "bank", "mail", "mailbox", "total owned", "total", "guild bank", "reagent bank", "account bank",
        "warband", "wearing", "in your bags", "in the mail", "on alts", "altoholic", "owned", "you have",
    } },
    { block = "auction", section = true, words = { "craftprofit", "simple prices", "stddev prices", "histogram prices",
        "ilevel prices", "purchased prices", "sales prices", "appraiser", "tsm auctiondb", "tsm accounting",
        "tsm auctioning", "tsm shopping", "tsm sniper" } },
    { block = "auction", words = {
        "auction", "auctions", "buyout", "bid", "market", "median", "mean", "min bid", "min buyout", "deposit",
        "sold per day", "scans that day", "# listed", "auctionator", "auctioneer", "beancounter", "stddev", "undercut",
        "total price", "price", "prices", "price level", "auctiondb", "individually", "competition", "own scan",
        "not listed", "stack of", "shift: totals", "updated", "scanned", "last scan", "ah", "dbmarket",
        "dbminbuyout", "tsm", "suggestion", "simpleauction", "sale rate", "listed", "last won", "using data for",
    } },
    { block = "ids", kind = "itemid", words = { "itemid", "item id" }, patterns = { "^item %d+$" } },
    { block = "ids", words = { "spellid", "spell id", "iconid", "icon id", "visualid", "visual id", "sourceid",
        "source id", "npcid", "npc id", "questid", "quest id", "enchantid", "enchant id", "bonusid", "bonus id",
        "expansionid", "expansion id", "appearanceid", "appearance id", "displayid", "display id", "setid",
        "set id", "gemid", "gem id", "filter id", "item string", "id:" }, patterns = { "^[%a ]-id:? ?%d+$" } },
    { block = "professions", section = true, words = { "can be made by", "made by", "made from", "reagent for",
        "reagent in", "used in", "used for", "used to make", "created by", "crafted by" } },
    { block = "professions", words = { "reagent", "recipe", "profession", "trade goods", "skill", "goes in" },
        patterns = { "^requires .+ %(%d+%)$" } },
    { block = "sources", section = true, words = { "drops from", "dropped by", "contained in", "looted from",
        "found in" } },
    { block = "sources", words = { "source", "sources", "drop chance", "drop rate", "sold by", "reward from",
        "rewarded by", "allthethings", "atlasloot", "boss:", "zone:", "instance:", "raid:", "encounter:", "faction:",
        "world drop", "drop" }, patterns = { "%d+%% %(%d+/%d+%)$" } },
    { block = "quests", words = { "quest", "quests", "questie", "objective", "objectives", "started by",
        "starts a quest", "needed for", "turn in", "quest item", "completed by" }, patterns = { "^%[%d+[^%]]*%] " } },
    { block = "upgrades", section = true, words = { "gearquest", "pawn", "stat summary", "forever leveling bis",
        "also for", "upgrade for", "recommended enchantment" } },
    { block = "upgrades", words = { "upgrade", "upgrades", "not ranked", "rank", "ranked", "bis", "best in slot",
        "atlasbis", "of best", "your best", "second best", "stat weight", "ratingbuster", "better gear",
        "can't equip", "fills an empty slot", "piece bonus" }, patterns = { "#%d+ ", "^%+%d+%.?%d* %(%+?%-?%d+%%%)" } },
    { block = "details", words = { "class:", "stacks in lots of", "stack size", "added with patch",
        "removed with patch", "added in", "item level", "ilvl", "patch", "expansion:", "bind on" } },
}

-- A pattern that finds `word` as a whole word (or phrase) in plain lowercase text.
local patternCache = {}
local function WordPattern(word)
    local p = patternCache[word]
    if p then return p end
    p = gsub(word, "[%^%$%(%)%%%.%[%]%*%+%-%?]", "%%%0")
    if find(word, "^%w") then p = "%f[%w]" .. p end
    if find(word, "%w$") then p = p .. "%f[%W]" end
    patternCache[word] = p
    return p
end
local function HasWord(text, word) return find(text, WordPattern(word)) ~= nil end

-- Every block: the built-in ones, then your own.
local function Custom(c)
    return { id = c.id, label = c.label, slot = c.slot or "never", custom = true,
        tip = "A block of your own: the lines with any of its words." }
end
function ns.AllBlocks()
    local list = {}
    for _, b in ipairs(ns.BLOCKS) do list[#list + 1] = b end
    local db = ns.DB()
    for _, c in ipairs(db and db.custom or {}) do list[#list + 1] = Custom(c) end
    return list
end
-- The built-in blocks by id (the first with each id), and your own looked up where they are: a pass asks for the
-- slot of most lines' blocks, and building the whole list for each of them cost frames.
local BUILTIN, NO_CUSTOM = {}, {}
for _, b in ipairs(ns.BLOCKS) do BUILTIN[b.id] = BUILTIN[b.id] or b end
local function CustomById(id)
    local db = ns.DB()
    for _, c in ipairs(db and db.custom or NO_CUSTOM) do if c.id == id then return c end end
end
function ns.BlockById(id)
    local b = BUILTIN[id]
    if b then return b end
    local c = CustomById(id)
    return c and Custom(c)
end
function ns.BlockLabel(id)
    if id == "game" then return "the game's own" end
    local b = ns.BlockById(id)
    return b and b.label or tostring(id)
end

-- The slot a block is in now: where you put it, else where it starts.
function ns.SlotOf(id)
    local db = ns.DB()
    local slot = db and db.layout[id]
    if slot and ns.SLOT_LABEL[slot] then return slot end
    local b = BUILTIN[id]
    if b then return b.slot or "never" end
    local c = CustomById(id)
    return c and c.slot or "never"
end
-- Is a block on the tooltip right now? The game's own lines always are.
function ns.BlockOpen(id)
    if id == nil or id == "game" then return true end
    return ns.SlotDown(ns.SlotOf(id))
end

-- Your own words: custom blocks first (so they can take lines from the built-in ones), then the extra words of
-- the built-in blocks. Plain substrings, the way you type them.
local function UserBlock(key)
    local db = ns.DB()
    if not db then return nil end
    for _, c in ipairs(db.custom) do
        for _, w in ipairs(db.words[c.id] or {}) do
            if w ~= "" and find(key, w, 1, true) then return c.id end
        end
    end
    for _, b in ipairs(ns.BLOCKS) do
        for _, w in ipairs(db.words[b.id] or {}) do
            if w ~= "" and find(key, w, 1, true) then return b.id end
        end
    end
end

-- Sort one line from its left and right text (raw, with color codes).
-- Returns the block id ("game" for the game's own lines, nil if nothing claims it), kind (or nil), the line's
-- plain lowercase key, true when the line is a heading whose section joins its block, and true when only its
-- money placed it (so a heading above it decides instead).
-- MobInfo2's rows in the game's tooltip start with its own labels ("Kills", "XP", "Loc: ..."), in the language
-- it runs in: read from its globals the first time they're needed.
local MI2_LABELS = { "MI_TXT_HEALTH", "MI_TXT_MANA", "MI_TXT_KILLS", "MI_TXT_LOOTS", "MI_TXT_COINS", "MI_TXT_ITEMVAL",
    "MI_TXT_MOBVAL", "MI_TXT_XP", "MI_TXT_TO_LEVEL", "MI_TXT_EMPTY_LOOTS", "MI_TXT_CLOTH_DROP", "MI_TXT_DAMAGE",
    "MI_TXT_LOCATION", "MI_TXT_QUALITY", "MI_TXT_RESISTS", "MI_TXT_IMMUN" }
local mi2Labels
function ns.MobInfoRow(key)
    if not mi2Labels then
        mi2Labels = {}
        for _, name in ipairs(MI2_LABELS) do
            local t = rawget(_G, name)
            if type(t) == "string" and t ~= "" then mi2Labels[#mi2Labels + 1] = lower(ns.Plain(t)) end
        end
        mi2Labels[#mi2Labels + 1] = "dps"
    end
    for _, label in ipairs(mi2Labels) do
        local n = #label
        if key:sub(1, n) == label and (key:sub(n + 1, n + 1) == " " or key:sub(n + 1, n + 1) == ":") then return true end
    end
    return false
end

local function Match(rule, key)
    if rule.match and rule.match(key) then return true end
    for _, w in ipairs(rule.words or {}) do
        if HasWord(key, w) then return true end
    end
    for _, pat in ipairs(rule.patterns or {}) do
        if find(key, pat) then return true end
    end
end
-- How each line was sorted, by its text, until the settings change: the game refills a bag item's tooltip, and
-- the comparison beside it, five times a second with the same lines.
local memo, memoVersion, memoSize = {}, -1, 0
local Sort
-- Counted for the perf numbers: lines sorted afresh (not in the memo), and full memos emptied (here and in Tidy.lua).
ns.sorted, ns.memoWipes = 0, ns.memoWipes or 0
function ns.Classify(left, right)
    if memoVersion ~= ns.version or memoSize > 4000 then
        if memoSize > 4000 then ns.memoWipes = ns.memoWipes + 1 end
        wipe(memo); memoVersion, memoSize = ns.version, 0
    end
    local l, rk = left or "", right or "" -- nil and "" sort the same (Sort reads both as "")
    local byLeft = memo[l]
    if not byLeft then byLeft = {}; memo[l] = byLeft end
    local r = byLeft[rk]
    if not r then
        r = { Sort(left, right) }
        byLeft[rk] = r
        memoSize = memoSize + 1
        ns.sorted = ns.sorted + 1
    end
    return r[1], r[2], r[3], r[4], r[5]
end
Sort = function(left, right)
    local raw = (left or "") .. " " .. (right or "")
    local key = lower(ns.Plain(raw))
    if key == "" then
        -- A row of icons and no words (ItemTooltipProfessionIcons) isn't a blank line.
        if find(raw, "|T", 1, true) or find(raw, "|A", 1, true) then return "professions", nil, "(icons)" end
        return nil, nil, key
    end
    if GAME_HEADINGS[key] or find(key, "press f6 to submit", 1, true) then return "game", nil, key, true end
    local mine = UserBlock(key)
    if mine then return mine, nil, key end
    local money = ns.HasMoney(raw, key)
    for _, rule in ipairs(ns.RULES) do
        if Match(rule, key) and not (rule.money == false and money) then
            local kind = rule.kind
            if kind == "vendor" and not money then kind = nil end -- "No vendor value" isn't a vendor price
            return rule.block, kind, key, rule.section
        end
    end
    if money then return "auction", nil, key, nil, true end
    return nil, nil, key
end

-- Addons whose tooltip block lays itself out (a divider over its first blank line, a line it keeps last). The
-- line naming one of these, and its block from the blank line above it, is one block: shown or hidden whole.
ns.FOREIGN = { itemtree = "itemtree" }
-- Where such a block ends: its own last line ("Ctrl + right click or ALT-I for the full tree"). The lines after it,
-- added by other addons, aren't the block's.
ns.FOREIGN_END = { itemtree = { "full tree" } }
local NO_END = {}
function ns.ForeignEnd(id, key)
    if type(key) ~= "string" then return false end
    for _, w in ipairs(ns.FOREIGN_END[id] or NO_END) do
        if HasWord(key, w) then return true end
    end
    return false
end
-- A line inside such a block that another addon added (its owner, an addon folder, isn't the block's: "ItemTree",
-- "ItemTree_Data" ...) keeps its own block. ItemTree moves lines added after it above its last line.
function ns.OwnedElsewhere(id, owner)
    return type(owner) == "string" and lower(owner):sub(1, #id) ~= id
end
local foreignMemo, foreignCount = {}, 0
function ns.ForeignBlock(key)
    if type(key) ~= "string" then return nil end
    local m = foreignMemo[key]
    if m == nil then
        m = false
        for w, id in pairs(ns.FOREIGN) do
            if HasWord(key, w) then m = id; break end
        end
        if foreignCount > 4000 then wipe(foreignMemo); foreignCount = 0 end
        foreignMemo[key], foreignCount = m, foreignCount + 1
    end
    return m or nil
end

-- Changing the layout. Each change re-tidies the tooltips showing and tells the settings window (ns.listeners).
ns.listeners = {}
-- ns.version counts the changes, so a tooltip pass that would change nothing is skipped (Tidy) and sorted lines
-- are remembered until the next change (Classify).
ns.version = 0
function ns.Changed()
    ns.version = ns.version + 1
    for _, fn in ipairs(ns.listeners) do fn() end
    ns.RefreshAll()
end

local function Slug(text) return (lower(text or ""):gsub("[^%w]", "")) end

-- A block from what you typed: its id, or else its name without spaces ("systemids", "SystemIDs").
function ns.FindBlock(token)
    local t = Slug(token)
    if t == "" then return nil end
    for _, b in ipairs(ns.AllBlocks()) do
        if b.id == t then return b end
    end
    for _, b in ipairs(ns.AllBlocks()) do
        if Slug(b.label) == t then return b end
    end
end

function ns.SetSlot(id, slot)
    local b = ns.BlockById(id)
    if not (b and ns.SLOT_LABEL[slot]) then return false end
    if slot == b.slot then ns.DB().layout[id] = nil else ns.DB().layout[id] = slot end -- where it starts: no entry
    ns.Changed()
    return true
end

function ns.SetLinked(key, on)
    if not ns.KEY_LABEL[key] then return false end
    ns.DB().linked[key] = on and true or false
    ns.Changed()
    return true
end

-- Your words for a block, from "word, two words, ...": lowercase, trimmed, no empty ones.
function ns.ParseWords(text)
    local list = {}
    for w in (text or ""):gmatch("[^,\n]+") do
        w = lower(w):match("^%s*(.-)%s*$")
        if w ~= "" then list[#list + 1] = w end
    end
    return list
end
function ns.SetWords(id, list)
    if not ns.BlockById(id) then return false end
    ns.DB().words[id] = (list and #list > 0) and list or nil
    ns.Changed()
    return true
end

-- Your own blocks. A new one starts in "Never shown" (its slot): drag it to a key, and give it words.
function ns.NewBlock(label)
    label = (label or ""):match("^%s*(.-)%s*$")
    if label == "" then return nil, "a block needs a name" end
    local base = Slug(label)
    if base == "" then base = "block" end
    local id, n = base, 1
    while ns.BlockById(id) or ns.SLOT_LABEL[id] or id == "game" do n = n + 1; id = base .. n end
    table.insert(ns.DB().custom, { id = id, label = label, slot = "never" })
    ns.Changed()
    return id
end
function ns.RenameBlock(id, label)
    label = (label or ""):match("^%s*(.-)%s*$")
    for _, c in ipairs(ns.DB().custom) do
        if c.id == id and label ~= "" then c.label = label; ns.Changed(); return true end
    end
    return false
end
function ns.DeleteBlock(id)
    local db = ns.DB()
    for k, c in ipairs(db.custom) do
        if c.id == id then
            table.remove(db.custom, k)
            db.layout[id], db.words[id] = nil, nil
            ns.Changed()
            return true
        end
    end
    return false
end

-- Hide (or show again) one addon's lines in one block (the Duplicates tab, /trim mute).
function ns.SetMuted(block, addon, muted)
    local db = ns.DB()
    db.muted[block] = db.muted[block] or {}
    db.muted[block][addon] = muted and true or nil
    if not next(db.muted[block]) then db.muted[block] = nil end
    ns.Changed()
end

-- Every block back where it starts, and the keys linked as they start. Your words and blocks stay.
function ns.ResetLayout()
    local db = ns.DB()
    wipe(db.layout) -- your own blocks go back to where they started too (their slot)
    for k, v in pairs(ns.DEFAULTS.linked) do db.linked[k] = v end
    ns.Changed()
end
