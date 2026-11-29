-- Rules: the blocks of tooltip lines, and which block a line belongs to, from its text alone. Words are matched
-- as whole words in the line's plain, lowercase text. /trim dump shows how each line of the last item tooltip
-- was sorted, and your own words (the settings window, or /trim words) are checked before these.
local _, ns = ...
local lower, find, gsub = string.lower, string.find, string.gsub

-- The blocks, in the order the settings window lists them, with the slot each one starts in. Nothing starts
-- in "Always shown", so a tooltip looks like the game's own until you hold a key.
ns.BLOCKS = {
    { id = "ids", label = "System IDs", slot = "lctrl",
      tip = "Item, spell, icon, appearance and other IDs (idTip, AllTheThings and others)." },
    { id = "details", label = "Item details", slot = "lctrl",
      tip = "Item class, stack size, item level, and the patch it was added in." },
    { id = "upgrades", label = "Upgrade notes", slot = "rctrl",
      tip = "Stat weights, upgrade comparisons, gear scores and best-in-slot lists (Pawn, GearQuest, RatingBuster, AtlasBIS)." },
    { id = "owned", label = "Owned quantities", slot = "lalt",
      tip = "How many you and your alts have, in bags, bank and mail (Altoholic, Baganator, Bagnon and others)." },
    { id = "quests", label = "Quest status", slot = "lalt",
      tip = "Quests the item is for, starts or is a reward from (Questie and others)." },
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

-- First match wins, so the order matters. A rule with section = true is a heading: the unsorted lines under it
-- (up to the next blank line) join its block, e.g. the list of crafters under "Can be made by". patterns are Lua
-- patterns on the plain lowercase text. money = false: a line showing money is a price, not this block.
-- Any other line showing money is an auction price.
ns.RULES = {
    { block = "recipes", words = { "already known by", "could be learned by", "will be learnable by", "learnable by",
        "known by" } },
    { block = "disenchant", words = { "disenchant", "disenchants", "disenchants into", "disenchanting", "enchantrix" },
        patterns = { "^%d+%.?%d*%% .- x%d" } },
    -- What a vendor charges isn't a repeat of the game's sell price; what it pays is (kind vendor).
    { block = "vendor", words = { "buy from vendor", "vendor buy", "buy price", "bought for" } },
    { block = "vendor", kind = "vendor", words = { "vendor", "vendors for", "sell price", "sells for", "vendor each",
        "sell to vendor", "vendor sell" } },
    { block = "crafting", words = { "craft cost", "crafting cost", "craftprofit", "profit", "reagent cost",
        "material cost", "cost to craft" } },
    { block = "auction", words = {
        "auction", "auctions", "buyout", "bid", "market", "median", "mean", "min bid", "min buyout", "deposit",
        "sold per day", "scans that day", "# listed", "auctionator", "auctioneer", "beancounter", "appraiser",
        "stddev", "undercut", "throw away", "total price", "price", "prices", "auctiondb", "individually",
        "competition", "own scan", "not listed", "stack of", "shift: totals", "updated", "ah", "dbmarket",
        "dbminbuyout", "tsm", "suggestion", "simpleauction", "sale rate", "listed",
    } },
    { block = "ids", kind = "itemid", words = { "itemid", "item id" } },
    { block = "ids", words = { "spellid", "spell id", "iconid", "icon id", "visualid", "visual id", "sourceid",
        "source id", "npcid", "npc id", "questid", "quest id", "enchantid", "enchant id", "bonusid", "bonus id",
        "expansionid", "expansion id", "appearanceid", "appearance id", "displayid", "display id", "setid",
        "set id", "id:" }, patterns = { "^[%a ]-id:? ?%d+$" } },
    { block = "collection", section = true, words = { "contains" } },
    { block = "collection", words = { "collected", "not collected", "uncollected", "currency", "things",
        "estimated amount needed" }, patterns = { "%d+ ?/ ?%d+ %(%d+%.?%d*%%%)" } },
    { block = "professions", section = true, words = { "can be made by", "made by", "reagent for", "reagent in",
        "used in", "used to make", "created by", "crafted by" } },
    { block = "professions", words = { "reagent", "recipe", "profession", "trade goods", "skill" } },
    { block = "sources", section = true, words = { "drops from", "dropped by", "contained in", "looted from",
        "found in", "att" } },
    { block = "sources", words = { "source", "sources", "drop chance", "drop rate", "sold by", "reward from",
        "rewarded by", "allthethings", "atlasloot", "boss:", "zone:", "instance:", "world drop", "drop" },
        patterns = { "%d+%% %(%d+/%d+%)$" } },
    { block = "quests", words = { "quest", "quests", "questie", "objective", "objectives", "started by",
        "starts a quest", "needed for", "turn in", "quest item" } },
    { block = "upgrades", section = true, words = { "gearquest", "pawn" } },
    { block = "upgrades", words = { "upgrade", "upgrades", "not ranked", "bis", "best in slot", "atlasbis",
        "of best", "stat weight", "ratingbuster", "better gear" }, patterns = { "#%d+ " } },
    { block = "details", words = { "class:", "stacks in lots of", "stack size", "added with patch", "added in",
        "item level", "ilvl", "patch" } },
    { block = "owned", section = true, words = { "inventory" } },
    { block = "owned", money = false, words = {
        "bag", "bags", "bank", "mail", "equipped", "total owned", "total", "guild bank", "reagent bank",
        "in your bags", "in the mail", "on alts", "altoholic", "owned", "you have",
    } },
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
function ns.AllBlocks()
    local list = {}
    for _, b in ipairs(ns.BLOCKS) do list[#list + 1] = b end
    local db = ns.DB()
    for _, c in ipairs(db and db.custom or {}) do
        list[#list + 1] = { id = c.id, label = c.label, slot = "never", custom = true,
            tip = "A block of your own: the lines with any of its words." }
    end
    return list
end
function ns.BlockById(id)
    for _, b in ipairs(ns.AllBlocks()) do if b.id == id then return b end end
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
    local b = ns.BlockById(id)
    return b and b.slot or "never"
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
-- plain lowercase key, and true when the line is a heading whose section joins its block.
function ns.Classify(left, right)
    local raw = (left or "") .. " " .. (right or "")
    local key = lower(ns.Plain(raw))
    if key == "" then return nil, nil, key end
    if GAME_HEADINGS[key] or find(key, "press f6 to submit", 1, true) then return "game", nil, key, true end
    local mine = UserBlock(key)
    if mine then return mine, nil, key end
    local money = ns.HasMoney(raw, key)
    for _, rule in ipairs(ns.RULES) do
        if rule.money == false and money then return "auction", nil, key end
        for _, w in ipairs(rule.words) do
            if HasWord(key, w) then return rule.block, rule.kind, key, rule.section end
        end
        for _, pat in ipairs(rule.patterns or {}) do
            if find(key, pat) then return rule.block, rule.kind, key, rule.section end
        end
    end
    if money then return "auction", nil, key end
    return nil, nil, key
end

-- Addons whose tooltip block lays itself out (a divider over its first blank line, a line it keeps last). The
-- line naming one of these, and its block from the blank line above it, is one block: shown or hidden whole.
ns.FOREIGN = { itemtree = "itemtree" }
function ns.ForeignBlock(key)
    for w, id in pairs(ns.FOREIGN) do
        if HasWord(key, w) then return id end
    end
end

-- Changing the layout. Each change re-tidies the tooltips showing and tells the settings window (ns.listeners).
ns.listeners = {}
function ns.Changed()
    for _, fn in ipairs(ns.listeners) do fn() end
    ns.RefreshAll()
end

local function Slug(text) return (lower(text or ""):gsub("[^%w]", "")) end

-- A block from what you typed: its id, or its name without spaces ("systemids", "SystemIDs").
function ns.FindBlock(token)
    local t = Slug(token)
    if t == "" then return nil end
    for _, b in ipairs(ns.AllBlocks()) do
        if b.id == t or Slug(b.label) == t then return b end
    end
end

function ns.SetSlot(id, slot)
    local b = ns.BlockById(id)
    if not (b and ns.SLOT_LABEL[slot]) then return false end
    ns.DB().layout[id] = (not b.custom and slot == b.slot) and nil or slot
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

-- Your own blocks. A new one starts in "Never shown": drag it to a key, and give it words.
function ns.NewBlock(label)
    label = (label or ""):match("^%s*(.-)%s*$")
    if label == "" then return nil, "a block needs a name" end
    local base = Slug(label)
    if base == "" then base = "block" end
    local id, n = base, 1
    while ns.BlockById(id) or ns.SLOT_LABEL[id] do n = n + 1; id = base .. n end
    local db = ns.DB()
    table.insert(db.custom, { id = id, label = label })
    db.layout[id] = "never"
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

-- Every block back where it starts, and no key linked. Your words and blocks stay.
function ns.ResetLayout()
    local db = ns.DB()
    wipe(db.layout)
    for _, c in ipairs(db.custom) do db.layout[c.id] = "never" end
    for k in pairs(db.linked) do db.linked[k] = false end
    ns.Changed()
end
