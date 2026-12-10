--[[
  Aimbot UI - Disenchant Values (2.45.0)
  Adds what an item disenchants into to the tooltip of every green, blue and purple weapon and
  armour piece (rings, necks, trinkets and cloaks too):

      Disenchants into
        75%  1-2 Illusion Dust            12s 40c
        20%  1-2 Greater Eternal Essence  1g 10s
         5%  Large Brilliant Shard        2g 50s
      Disenchant value  ~74s (Auctionator)

  The results follow the Classic disenchant table, which WoW Forever keeps: the material depends on
  the item's level and quality, armour gives mostly dust, weapons mostly essence. Prices come
  from Auctionator if it is installed (its last scanned price); without it only the materials show.
  The tooltip is only read and added to: no frame that isn't ours gets a field written.
]]

local ADDON_NAME, NS = ...

local M = {
    name = "Disenchant Values",
    group = "QoL",
    desc = "Shows what every green, blue and purple weapon and armour piece disenchants into, with the "
        .. "chances, and what that's worth using your Auctionator prices.",
    defaults = {
        enabled  = true,
        chances  = true,      -- show each result's chance
        prices   = true,      -- Auctionator price per result and the expected total
        shift    = false,     -- only while Shift is held
        compare  = true,      -- "worth more / less than selling to a vendor"
        color    = { 0.75, 0.55, 1.00, 1 },
    },
}
NS.RegisterModule("devalue", M)

local function S() return NS.db.mod.devalue end
local IsSecret = NS.IsSecret

-- Materials (item ID, name used if the game hasn't loaded the item yet)
local MAT = {
    STRANGE  = { 10940, "Strange Dust" },
    SOUL     = { 11083, "Soul Dust" },
    VISION   = { 11137, "Vision Dust" },
    DREAM    = { 11176, "Dream Dust" },
    ILLUSION = { 16204, "Illusion Dust" },
    LMAGIC   = { 10938, "Lesser Magic Essence" },
    GMAGIC   = { 10939, "Greater Magic Essence" },
    LASTRAL  = { 10998, "Lesser Astral Essence" },
    GASTRAL  = { 11082, "Greater Astral Essence" },
    LMYSTIC  = { 11134, "Lesser Mystic Essence" },
    GMYSTIC  = { 11135, "Greater Mystic Essence" },
    LNETHER  = { 11174, "Lesser Nether Essence" },
    GNETHER  = { 11175, "Greater Nether Essence" },
    LETERNAL = { 16202, "Lesser Eternal Essence" },
    GETERNAL = { 16203, "Greater Eternal Essence" },
    SGLIM    = { 10978, "Small Glimmering Shard" },
    LGLIM    = { 11084, "Large Glimmering Shard" },
    SGLOW    = { 11138, "Small Glowing Shard" },
    LGLOW    = { 11139, "Large Glowing Shard" },
    SRAD     = { 11177, "Small Radiant Shard" },
    LRAD     = { 11178, "Large Radiant Shard" },
    SBRIL    = { 14343, "Small Brilliant Shard" },
    LBRIL    = { 14344, "Large Brilliant Shard" },
    NEXUS    = { 20725, "Nexus Crystal" },
}
M.MAT = MAT

-- Uncommon (green): by item level. dust / essence / shard with min-max counts and the shard chance.
-- Armour: dust 75%, essence = the rest minus the shard. Weapons swap dust and essence.
local GREEN = {
    { max = 15, dust = { MAT.STRANGE, 1, 2 },  ess = { MAT.LMAGIC, 1, 2 },   shard = nil,        sh = 0 },
    { max = 20, dust = { MAT.STRANGE, 2, 3 },  ess = { MAT.GMAGIC, 1, 2 },   shard = MAT.SGLIM,  sh = 5 },
    { max = 25, dust = { MAT.STRANGE, 4, 6 },  ess = { MAT.LASTRAL, 1, 2 },  shard = MAT.SGLIM,  sh = 10 },
    { max = 30, dust = { MAT.SOUL, 1, 2 },     ess = { MAT.GASTRAL, 1, 2 },  shard = MAT.LGLIM,  sh = 5 },
    { max = 35, dust = { MAT.SOUL, 2, 5 },     ess = { MAT.LMYSTIC, 1, 2 },  shard = MAT.SGLOW,  sh = 5 },
    { max = 40, dust = { MAT.VISION, 1, 2 },   ess = { MAT.GMYSTIC, 1, 2 },  shard = MAT.LGLOW,  sh = 5 },
    { max = 45, dust = { MAT.VISION, 2, 5 },   ess = { MAT.LNETHER, 1, 2 },  shard = MAT.SRAD,   sh = 5 },
    { max = 50, dust = { MAT.DREAM, 1, 2 },    ess = { MAT.GNETHER, 1, 2 },  shard = MAT.LRAD,   sh = 5 },
    { max = 55, dust = { MAT.DREAM, 2, 5 },    ess = { MAT.LETERNAL, 1, 2 }, shard = MAT.SBRIL,  sh = 5 },
    { max = 60, dust = { MAT.ILLUSION, 1, 2 }, ess = { MAT.GETERNAL, 1, 2 }, shard = MAT.LBRIL,  sh = 5 },
    { max = 999, dust = { MAT.ILLUSION, 2, 5 }, ess = { MAT.GETERNAL, 2, 3 }, shard = MAT.LBRIL, sh = 5 },
}
-- Rare (blue): one shard; the top range has a small Nexus Crystal chance.
local BLUE = {
    { max = 25, shard = MAT.SGLIM }, { max = 30, shard = MAT.LGLIM },
    { max = 35, shard = MAT.SGLOW }, { max = 40, shard = MAT.LGLOW },
    { max = 45, shard = MAT.SRAD },  { max = 50, shard = MAT.LRAD },
    { max = 55, shard = MAT.SBRIL }, { max = 999, shard = MAT.LBRIL, nexus = 0.5 },
}
-- Epic (purple)
local PURPLE = {
    { max = 45, mat = MAT.SRAD, lo = 2, hi = 4 },
    { max = 50, mat = MAT.LRAD, lo = 2, hi = 4 },
    { max = 55, mat = MAT.SBRIL, lo = 2, hi = 4 },
    { max = 60, mat = MAT.NEXUS, lo = 1, hi = 1 },
    { max = 999, mat = MAT.NEXUS, lo = 1, hi = 2 },
}

local function Row(list, ilvl)
    for _, r in ipairs(list) do if ilvl <= r.max then return r end end
end

-- Results for an item: list of { mat, lo, hi, chance } or nil if it can't be disenchanted.
-- quality 2/3/4, isWeapon, item level.
function M.Results(quality, isWeapon, ilvl)
    if type(ilvl) ~= "number" or ilvl < 1 then return nil end
    if quality == 2 then
        if ilvl < 5 then return nil end
        local r = Row(GREEN, ilvl)
        local sh = r.shard and r.sh or 0
        local main, other = 75, 100 - 75 - sh
        local out = {}
        if isWeapon then
            out[#out + 1] = { r.ess[1], r.ess[2], r.ess[3], main }
            out[#out + 1] = { r.dust[1], r.dust[2], r.dust[3], other }
        else
            out[#out + 1] = { r.dust[1], r.dust[2], r.dust[3], main }
            out[#out + 1] = { r.ess[1], r.ess[2], r.ess[3], other }
        end
        if r.shard then out[#out + 1] = { r.shard, 1, 1, sh } end
        return out
    elseif quality == 3 then
        if ilvl < 11 then return nil end
        local r = Row(BLUE, ilvl)
        if r.nexus then return { { r.shard, 1, 1, 100 - r.nexus }, { MAT.NEXUS, 1, 1, r.nexus } } end
        return { { r.shard, 1, 1, 100 } }
    elseif quality == 4 then
        if ilvl < 40 then return nil end
        local r = Row(PURPLE, ilvl)
        return { { r.mat, r.lo, r.hi, 100 } }
    end
    return nil
end

-- Can this item be disenchanted at all?
local NO_DE_SLOT = { INVTYPE_BODY = true, INVTYPE_TABARD = true, INVTYPE_BAG = true, INVTYPE_QUIVER = true,
    INVTYPE_AMMO = true, INVTYPE_THROWN = false }
function M.Eligible(quality, classID, subclassID, equipLoc)
    if quality ~= 2 and quality ~= 3 and quality ~= 4 then return false end
    if classID ~= 2 and classID ~= 4 then return false end
    if classID == 4 and subclassID == 5 then return false end     -- cosmetic
    if type(equipLoc) ~= "string" or equipLoc == "" or NO_DE_SLOT[equipLoc] then return false end
    return true
end

-- Prices (copper) from Auctionator, or nil
local CALLER = "Aimbot UI"
local function Price(itemID)
    if not S().prices then return nil end
    local api = Auctionator and Auctionator.API and Auctionator.API.v1
    if not (api and api.GetAuctionPriceByItemID) then return nil end
    local ok, v = pcall(api.GetAuctionPriceByItemID, CALLER, itemID)
    if ok and type(v) == "number" and not IsSecret(v) and v > 0 then return v end
    return nil
end
M._t_Price = Price

local function Money(c)
    c = math.floor(c + 0.5)
    local g, s, cp = math.floor(c / 10000), math.floor((c % 10000) / 100), c % 100
    local GOLD, SILVER, COPPER = "|cffffd700", "|cffc7c7cf", "|cffeda55f"
    if g > 0 then return string.format("%s%d|rg %s%d|rs", GOLD, g, SILVER, s) end
    if s > 0 then return string.format("%s%d|rs %s%d|rc", SILVER, s, COPPER, cp) end
    return string.format("%s%d|rc", COPPER, cp)
end
M._t_Money = Money

local function MatName(mat)
    local name = C_Item and C_Item.GetItemNameByID and select(2, pcall(C_Item.GetItemNameByID, mat[1]))
    if type(name) ~= "string" or IsSecret(name) or name == "" then name = mat[2] end
    return name
end

local function ItemInfo(id)
    local get = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if not get then return nil end
    local ok, name, _, quality, ilvl, minLevel, _, _, _, equipLoc, _, sellPrice, classID, subclassID = pcall(get, id)
    if not ok or name == nil then return nil end
    for _, v in ipairs({ quality, ilvl, minLevel, classID, subclassID, sellPrice }) do
        if IsSecret(v) then return nil end
    end
    if IsSecret(equipLoc) then return nil end
    -- item level hidden or missing: about required level + 5 (how the Classic table lines up)
    if type(ilvl) ~= "number" or ilvl < 1 then ilvl = (type(minLevel) == "number" and minLevel > 0) and (minLevel + 5) or nil end
    return quality, ilvl, classID, subclassID, equipLoc, sellPrice
end
M._t_ItemInfo = ItemInfo

M.stats = { shown = 0, priced = 0, last = nil, hook = "none" }
local added = setmetatable({}, { __mode = "k" })

-- Build the lines for an item ID (also used by the tests): { left, right } pairs and the total.
function M.Lines(id)
    local quality, ilvl, classID, subclassID, equipLoc, sellPrice = ItemInfo(id)
    if not quality or not ilvl then return nil end
    if not M.Eligible(quality, classID, subclassID, equipLoc) then return nil end
    local res = M.Results(quality, classID == 2, ilvl)
    if not res then return nil end
    local s = S()
    local lines, total, allPriced = {}, 0, true
    for _, r in ipairs(res) do
        local mat, lo, hi, chance = r[1], r[2], r[3], r[4]
        local count = (lo == hi) and "" or string.format("%d-%d ", lo, hi)
        if lo == hi and lo > 1 then count = lo .. " " end
        local pct = ""
        if s.chances then pct = (chance < 1 and string.format("%.1f%%", chance) or string.format("%d%%", chance)) .. "  " end
        local left = "  " .. pct .. count .. MatName(mat)
        local price = Price(mat[1])
        local right = ""
        if price then
            local each = price * (lo + hi) / 2
            right = Money(each)
            total = total + each * chance / 100
        elseif s.prices then
            allPriced = false
        end
        lines[#lines + 1] = { left, right }
    end
    return lines, total, allPriced, sellPrice
end

local function AddTo(tooltip, id)
    local s = S()
    if not s.enabled or type(id) ~= "number" or IsSecret(id) then return end
    if s.shift and not (IsShiftKeyDown and IsShiftKeyDown()) then return end
    if added[tooltip] == id then return end
    local lines, total, allPriced, sellPrice = M.Lines(id)
    if not lines then return end
    added[tooltip] = id
    local c = s.color
    tooltip:AddLine("Disenchants into", c[1], c[2], c[3])
    for _, l in ipairs(lines) do
        if l[2] ~= "" then tooltip:AddDoubleLine(l[1], l[2], 0.85, 0.85, 0.85, 1, 1, 1)
        else tooltip:AddLine(l[1], 0.85, 0.85, 0.85) end
    end
    if total > 0 then
        local note = allPriced and "" or " (some prices missing)"
        tooltip:AddDoubleLine("  Disenchant value", "~" .. Money(total) .. note, c[1], c[2], c[3], 1, 1, 1)
        if s.compare and type(sellPrice) == "number" and sellPrice > 0 then
            local better = total > sellPrice
            tooltip:AddLine(better and "  Worth more disenchanted than sold to a vendor"
                or "  Worth more sold to a vendor (" .. Money(sellPrice) .. ")",
                better and 0.4 or 1, better and 1 or 0.8, better and 0.4 or 0.3)
        end
        M.stats.priced = M.stats.priced + 1
    end
    M.stats.shown = M.stats.shown + 1
    M.stats.last = id
    pcall(tooltip.Show, tooltip)
end
M._t_AddTo = AddTo

local hooked = false
local function Hook()
    if hooked then return end
    hooked = true
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType
        and Enum.TooltipDataType.Item then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
            local id = data and data.id
            local ok, err = pcall(AddTo, tooltip, id)
            if not ok then NS.ReportError("Disenchant Values", err) end
        end)
        M.stats.hook = "tooltip data"
    elseif GameTooltip and GameTooltip.HookScript then
        pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipSetItem", function(tt)
            if not tt.GetItem then return end
            local ok, _, link = pcall(tt.GetItem, tt)
            if not ok or type(link) ~= "string" or IsSecret(link) then return end
            local id = tonumber(link:match("item:(%d+)"))
            local ok2, err = pcall(AddTo, tt, id)
            if not ok2 then NS.ReportError("Disenchant Values", err) end
        end)
        M.stats.hook = "set-item"
    end
    if GameTooltip and GameTooltip.HookScript then
        pcall(GameTooltip.HookScript, GameTooltip, "OnTooltipCleared", function(tt) added[tt] = nil end)
        pcall(GameTooltip.HookScript, GameTooltip, "OnHide", function(tt) added[tt] = nil end)
    end
    if ItemRefTooltip and ItemRefTooltip.HookScript then
        pcall(ItemRefTooltip.HookScript, ItemRefTooltip, "OnTooltipCleared", function(tt) added[tt] = nil end)
    end
end

function M:Init() Hook() end
function M:Apply() Hook() end

function M.Build(page)
    page:Section("Tooltip", "What's added to green, blue and purple gear")
    page:Check("Show each result's chance", function() return S().chances end, function(v) S().chances = v end)
    page:Check("Show prices (from Auctionator)", function() return S().prices end, function(v) S().prices = v end)
    page:Check("Say whether disenchanting beats selling to a vendor", function() return S().compare end,
        function(v) S().compare = v end)
    page:Check("Only while Shift is held", function() return S().shift end, function(v) S().shift = v end)
    page:Color("Heading colour", function() return S().color end,
        function(r, g, b) local c = S().color; c[1], c[2], c[3] = r, g, b end)
    local api = Auctionator and Auctionator.API and Auctionator.API.v1
    page:Note(api and "Auctionator found: prices are its last scanned auction house prices. Scan the auction "
        .. "house now and then to keep them fresh."
        or "Auctionator isn't loaded, so only the materials and chances show. With Auctionator, its prices are used.")
    page:Note("Results follow the Classic disenchant table, which WoW Forever keeps: the material depends on the "
        .. "item's level and quality; armour gives mostly dust, weapons mostly essence. The value is the expected "
        .. "average per item, not a guarantee.")
end

function M:Diagnose()
    local st = M.stats
    local api = Auctionator and Auctionator.API and Auctionator.API.v1
    NS.Print(string.format("  hook %s   Auctionator prices: %s   tooltips added %d (priced %d)   last item %s",
        tostring(st.hook), tostring(api ~= nil), st.shown, st.priced, tostring(st.last or "-")))
    local p = Price(MAT.ILLUSION[1])
    NS.Print("  Illusion Dust price: " .. (p and Money(p) or "none"))
end
