-- Rules: which group a tooltip line belongs to (prices, alts, sources, keep, or none), from its text alone.
-- Words are matched as whole words in the line's plain, lowercase text. /trim dump shows how each line of the
-- last item tooltip was classified, and /trim rule add teaches it new words.
local _, ns = ...
local lower, find, gsub = string.lower, string.find, string.gsub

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

-- Lines that always stay, whatever else they look like (Altoholic's recipe lines, for one).
ns.KEEP = { "already known by", "could be learned by", "will be learnable by" }

-- Kinds that should appear once: a second vendor price or item ID is a repeat even if worded differently.
ns.SINGLE = { vendor = true, itemid = true }

-- First match wins, so the order matters.
ns.RULES = {
    { group = "prices", kind = "vendor", words = { "vendor", "vendors for", "sell price", "sells for", "vendor each" } },
    { group = "prices", kind = "disenchant", words = { "disenchant", "disenchants into", "enchantrix" } },
    { group = "prices", words = {
        "auction", "auctions", "buyout", "bid", "market", "median", "mean", "min bid", "min buyout", "deposit", "sold per day",
        "scans that day", "# listed", "craft cost", "profit", "auctionator", "auctioneer", "beancounter",
        "appraiser", "stddev", "undercut", "throw away", "total price", "price", "prices", "auctiondb",
        "craftprofit",
    } },
    { group = "sources", kind = "itemid", words = { "itemid", "item id" } },
    { group = "sources", words = {
        "spellid", "iconid", "npcid", "questid", "enchantid", "bonusid", "id:", "source", "sources", "drops from",
        "dropped by", "drop chance", "sold by", "reward from", "rewarded by", "bis", "best in slot", "atlasloot",
        "arena", "boss:", "zone:", "instance:", "allthethings",
    } },
    { group = "alts", words = {
        "bags", "bank", "mail", "equipped", "total owned", "guild bank", "reagent bank", "in your bags",
        "in the mail", "on alts", "altoholic",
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

-- Classify one line from its left and right text (raw, with color codes).
-- Returns group ("prices" | "alts" | "sources" | "keep" | nil), kind (or nil) and the line's plain lowercase key.
function ns.Classify(left, right)
    local raw = (left or "") .. " " .. (right or "")
    local key = lower(ns.Plain(raw))
    if key == "" then return nil, nil, key end
    for _, w in ipairs(ns.KEEP) do
        if find(key, w, 1, true) then return "keep", nil, key end
    end
    local db = ns.DB()
    if db and db.rules then
        for _, r in ipairs(db.rules) do
            if r.text and r.text ~= "" and find(key, r.text, 1, true) then return r.group, nil, key end
        end
    end
    for _, rule in ipairs(ns.RULES) do
        for _, w in ipairs(rule.words) do
            if HasWord(key, w) then return rule.group, rule.kind, key end
        end
    end
    if ns.HasMoney(raw, key) then return "prices", nil, key end
    return nil, nil, key
end
