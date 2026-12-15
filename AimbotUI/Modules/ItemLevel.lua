--[[
  Aimbot UI - Item Level (2.47.0)
  Shows the item level of gear:

    - in every item tooltip: bags, bank, auction house, loot, vendors, quest rewards, chat
      links... ("Item Level 66"). Skipped when the tooltip already has an item level line.
    - on your character sheet: the number on each equipped item, and your average item level.
    - on the inspect window: the same for the person you inspect.

  Written from scratch for Aimbot UI. Blizzard frames are only read and given method calls:
  the numbers are our own font strings (created on the slot buttons, kept in our own table),
  hooks are HookScript / TooltipDataProcessor post-calls, all in pcall.
]]

local ADDON_NAME, NS = ...

local M = {
    name  = "Item Level",
    group = "QoL",
    desc  = "Shows the item level of gear: in every item tooltip, on each item of your character "
        .. "sheet with your average item level, and on the inspect window.",
    defaults = {
        enabled   = true,
        tooltip   = true,      -- "Item Level 66" line in item tooltips
        character = true,      -- numbers on your character sheet
        inspect   = true,      -- numbers on the inspect window
        average   = true,      -- average item level on both
        quality   = true,      -- colour the numbers by item quality
        size      = 13,        -- text size of the numbers on the slots
        where     = "BOTTOM",  -- where on the slot: BOTTOM / TOP / CENTER
    },
}
NS.RegisterModule("ilvl", M)

local function S() return NS.db.mod.ilvl end
local IsSecret = NS.IsSecret or function() return false end

M.stats = { tooltips = 0, hook = "none", charUpdates = 0, inspectUpdates = 0, last = nil }

----------------------------------------------------------------------
-- Item info
----------------------------------------------------------------------
-- Not counted as gear: bags, quivers, ammo pouches and items that can't be worn.
local NOT_GEAR = {
    [""] = true, INVTYPE_BAG = true, INVTYPE_QUIVER = true, INVTYPE_NON_EQUIP = true,
    INVTYPE_NON_EQUIP_IGNORE = true,
}
-- Worn, but left out of the average (cosmetic).
local NO_AVERAGE = { INVTYPE_BODY = true, INVTYPE_TABARD = true }

local function GetInfo(item)
    local get = (C_Item and C_Item.GetItemInfo) or GetItemInfo
    if not get or item == nil then return nil end
    local ok, name, _, quality, ilvl, _, _, _, _, equipLoc = pcall(get, item)
    if not ok then return nil end
    for _, v in ipairs({ name, quality, ilvl, equipLoc }) do
        if IsSecret(v) then return nil end
    end
    return name, quality, ilvl, equipLoc
end

-- Item level of an item ID or link, and its quality. nil for anything that isn't gear, or an
-- item the game hasn't loaded yet.
function M.ItemLevel(item)
    if item == nil or IsSecret(item) then return nil end
    local name, quality, ilvl, equipLoc = GetInfo(item)
    if not name or type(equipLoc) ~= "string" or NOT_GEAR[equipLoc] then return nil end
    -- the level after any changes to this copy, when the client can tell
    local detailed = (C_Item and C_Item.GetDetailedItemLevelInfo) or GetDetailedItemLevelInfo
    if detailed and type(item) == "string" then
        local ok, eff = pcall(detailed, item)
        if ok and type(eff) == "number" and not IsSecret(eff) and eff > 0 then ilvl = eff end
    end
    if type(ilvl) ~= "number" or ilvl < 1 then return nil end
    return ilvl, quality, equipLoc
end

local function QualityColor(quality)
    if not S().quality or type(quality) ~= "number" then return 1, 0.82, 0 end
    local get = (C_Item and C_Item.GetItemQualityColor) or GetItemQualityColor
    if get then
        local ok, r, g, b = pcall(get, quality)
        if ok and type(r) == "number" and not IsSecret(r) then return r, g, b end
    end
    local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    if c and c.r then return c.r, c.g, c.b end
    return 1, 1, 1
end

----------------------------------------------------------------------
-- Tooltips
----------------------------------------------------------------------
local added = setmetatable({}, { __mode = "k" })

-- "Item Level %d" in the player's language, as a Lua pattern
local function LevelPattern()
    local fmt = type(ITEM_LEVEL) == "string" and ITEM_LEVEL or "Item Level %d"
    fmt = fmt:gsub("([%(%)%.%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%%%d", "%%d+")
    return "^" .. fmt
end

-- true when the tooltip already shows an item level (the game's own line, or another addon's)
local function HasLevelLine(tooltip, data)
    local pat = LevelPattern()
    if type(data) == "table" and type(data.lines) == "table" then
        for _, line in ipairs(data.lines) do
            local t = type(line) == "table" and line.leftText
            if type(t) == "string" and not IsSecret(t) and t:find(pat) then return true end
        end
    end
    local name = tooltip and tooltip.GetName and tooltip:GetName()
    local n = tooltip and tooltip.NumLines and tooltip:NumLines()
    if type(name) == "string" and type(n) == "number" and not IsSecret(n) then
        for i = 1, n do
            local fs = _G[name .. "TextLeft" .. i]
            local ok, t = pcall(function() return fs and fs:GetText() end)
            if ok and type(t) == "string" and not IsSecret(t) and t:find(pat) then return true end
        end
    end
    return false
end
M._HasLevelLine = HasLevelLine

local function ItemFromTooltip(tooltip, data)
    if tooltip and tooltip.GetItem then
        local ok, _, link = pcall(tooltip.GetItem, tooltip)
        if ok and type(link) == "string" and not IsSecret(link) then return link end
    end
    if type(data) == "table" then
        local link = data.hyperlink
        if type(link) == "string" and not IsSecret(link) then return link end
        local id = data.id
        if type(id) == "number" and not IsSecret(id) then return id end
    end
    return nil
end

local function AddTo(tooltip, data)
    local s = S()
    if not (s.enabled and s.tooltip) or not tooltip then return end
    local item = ItemFromTooltip(tooltip, data)
    if item == nil then return end
    if added[tooltip] == item then return end
    local ilvl, quality = M.ItemLevel(item)
    if not ilvl then return end
    if HasLevelLine(tooltip, data) then return end
    added[tooltip] = item
    local label = (type(ITEM_LEVEL) == "string" and ITEM_LEVEL:find("%%d")) and ITEM_LEVEL:format(ilvl)
        or ("Item Level " .. ilvl)
    tooltip:AddLine(label, 1, 0.82, 0)
    pcall(tooltip.Show, tooltip)
    M.stats.tooltips = M.stats.tooltips + 1
    M.stats.last = ilvl
end
M._AddTo = AddTo

local tooltipHooked = false
local function HookTooltips()
    if tooltipHooked then return end
    tooltipHooked = true
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType
        and Enum.TooltipDataType.Item then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tooltip, data)
            local ok, err = pcall(AddTo, tooltip, data)
            if not ok then NS.ReportError("Item Level tooltip", err) end
        end)
        M.stats.hook = "tooltip data"
    else
        for _, tt in ipairs({ GameTooltip, ItemRefTooltip, ShoppingTooltip1, ShoppingTooltip2 }) do
            if tt and tt.HookScript then
                pcall(tt.HookScript, tt, "OnTooltipSetItem", function(t)
                    local ok, err = pcall(AddTo, t, nil)
                    if not ok then NS.ReportError("Item Level tooltip", err) end
                end)
            end
        end
        M.stats.hook = "set-item"
    end
    for _, tt in ipairs({ GameTooltip, ItemRefTooltip, ShoppingTooltip1, ShoppingTooltip2 }) do
        if tt and tt.HookScript then
            pcall(tt.HookScript, tt, "OnTooltipCleared", function(t) added[t] = nil end)
            pcall(tt.HookScript, tt, "OnHide", function(t) added[t] = nil end)
        end
    end
end

----------------------------------------------------------------------
-- Slot numbers (character sheet and inspect window)
----------------------------------------------------------------------
-- slot ID -> name part of the slot button ("Character" .. part .. "Slot", "Inspect" .. part .. "Slot")
local SLOTS = {
    { 1, "Head" }, { 2, "Neck" }, { 3, "Shoulder" }, { 15, "Back" }, { 5, "Chest" },
    { 4, "Shirt" }, { 19, "Tabard" }, { 9, "Wrist" }, { 10, "Hands" }, { 6, "Waist" },
    { 7, "Legs" }, { 8, "Feet" }, { 11, "Finger0" }, { 12, "Finger1" }, { 13, "Trinket0" },
    { 14, "Trinket1" }, { 16, "MainHand" }, { 17, "SecondaryHand" }, { 18, "Ranged" },
}
M.SLOTS = SLOTS

local labels = {}      -- slot button -> our font string
local avgText = {}     -- "Character" / "Inspect" -> our font string

local function LabelFor(button)
    local fs = labels[button]
    if fs then return fs end
    local ok, made = pcall(button.CreateFontString, button, nil, "OVERLAY")
    if not ok or not made then return nil end
    labels[button] = made
    return made
end

local function PlaceLabel(fs, button)
    local s = S()
    local path = STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
    -- follow the Game Font module when it is on
    local gf = NS.db.mod.gamefont
    local gfm = NS.modules and NS.modules.gamefont
    if gf and gf.enabled and gfm and gfm.PathFor then path = gfm.PathFor(gf.font) end
    if not fs:SetFont(path, s.size, "OUTLINE") then fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", s.size, "OUTLINE") end
    fs:ClearAllPoints()
    if s.where == "TOP" then fs:SetPoint("TOP", button, "TOP", 0, -2)
    elseif s.where == "CENTER" then fs:SetPoint("CENTER", button, "CENTER", 0, 0)
    else fs:SetPoint("BOTTOM", button, "BOTTOM", 0, 2) end
end

-- Average item level of a unit's worn gear. Shirt and tabard don't count. A two-handed weapon
-- with nothing in the off hand counts twice (the off hand is empty because of it). Empty slots
-- count as 0 over the 17 slots that can hold gear (16 + ranged / relic). Returns average and how
-- many items were still loading.
function M.Average(levels)
    local total, slots = 0, 0
    for _, entry in ipairs(SLOTS) do
        local id = entry[1]
        if id ~= 4 and id ~= 19 then
            slots = slots + 1
            local e = levels[id]
            if e then total = total + e.ilvl end
        end
    end
    local mh, oh = levels[16], levels[17]
    if mh and not oh and mh.equipLoc == "INVTYPE_2HWEAPON" then total = total + mh.ilvl end
    if slots == 0 then return nil end
    return total / slots
end

local function ReadUnit(unit)
    local levels, loading = {}, 0
    for _, entry in ipairs(SLOTS) do
        local id = entry[1]
        local ok, link = pcall(GetInventoryItemLink, unit, id)
        if ok and type(link) == "string" and not IsSecret(link) then
            local ilvl, quality, equipLoc = M.ItemLevel(link)
            if ilvl then
                if not NO_AVERAGE[equipLoc] then levels[id] = { ilvl = ilvl, quality = quality, equipLoc = equipLoc } end
                levels["show" .. id] = { ilvl = ilvl, quality = quality }
            else
                loading = loading + 1
            end
        end
    end
    return levels, loading
end
M._ReadUnit = ReadUnit

local function AverageLabel(kind, anchor)
    local fs = avgText[kind]
    if not fs and anchor and anchor.CreateFontString then
        local ok, made = pcall(anchor.CreateFontString, anchor, nil, "OVERLAY")
        if ok and made then fs = made; avgText[kind] = fs end
    end
    return fs
end

local function FirstFrame(names)
    for _, n in ipairs(names) do
        local f = _G[n]
        if f then return f end
    end
end

local function ClearKind(prefix)
    for _, entry in ipairs(SLOTS) do
        local b = _G[prefix .. entry[2] .. "Slot"]
        local fs = b and labels[b]
        if fs then fs:Hide() end
    end
    if avgText[prefix] then avgText[prefix]:Hide() end
end

local retryPending = {}

local function Fill(prefix, unit, wantSlots, wantAverage)
    local s = S()
    if not s.enabled or not (wantSlots or wantAverage) then ClearKind(prefix); return end
    local levels, loading = ReadUnit(unit)
    for _, entry in ipairs(SLOTS) do
        local button = _G[prefix .. entry[2] .. "Slot"]
        if button then
            local e = levels["show" .. entry[1]]
            local fs = (wantSlots and e) and LabelFor(button) or labels[button]
            if fs then
                if wantSlots and e then
                    PlaceLabel(fs, button)
                    fs:SetText(tostring(e.ilvl))
                    fs:SetTextColor(QualityColor(e.quality))
                    fs:Show()
                else
                    fs:Hide()
                end
            end
        end
    end
    local avg = M.Average(levels)
    local parent = (prefix == "Character")
        and FirstFrame({ "CharacterModelScene", "CharacterModelFrame", "PaperDollFrame" })
        or FirstFrame({ "InspectModelFrame", "InspectModelScene", "InspectPaperDollFrame", "InspectFrame" })
    local fs = (wantAverage and avg and avg > 0) and AverageLabel(prefix, parent) or avgText[prefix]
    if fs then
        if wantAverage and avg and avg > 0 then
            PlaceLabel(fs, parent)
            fs:SetFont(select(1, fs:GetFont()) or STANDARD_TEXT_FONT, s.size + 2, "OUTLINE")
            fs:ClearAllPoints()
            fs:SetPoint("TOP", parent, "TOP", 0, -4)
            fs:SetTextColor(1, 0.82, 0)
            fs:SetText(string.format("Item level %.1f", avg))
            fs:Show()
        else
            fs:Hide()
        end
    end
    -- items the game hasn't loaded yet: look again shortly
    if loading > 0 and not retryPending[prefix] and C_Timer and C_Timer.After then
        retryPending[prefix] = true
        C_Timer.After(0.5, function()
            retryPending[prefix] = nil
            if prefix == "Character" then M.UpdateCharacter() else M.UpdateInspect() end
        end)
    end
end

local function Shown(name)
    local f = _G[name]
    if not f or not f.IsShown then return false end
    local ok, v = pcall(f.IsShown, f)
    return ok and v == true
end

function M.UpdateCharacter()
    local s = S()
    if not Shown("PaperDollFrame") and not Shown("CharacterFrame") then return end
    M.stats.charUpdates = M.stats.charUpdates + 1
    local ok, err = pcall(Fill, "Character", "player", s.character, s.average)
    if not ok then NS.ReportError("Item Level character sheet", err) end
end

local function InspectUnit()
    local f = _G.InspectFrame
    local u = f and f.unit
    if type(u) == "string" and not IsSecret(u) then return u end
    return "target"
end

function M.UpdateInspect()
    local s = S()
    if not Shown("InspectFrame") then return end
    M.stats.inspectUpdates = M.stats.inspectUpdates + 1
    local ok, err = pcall(Fill, "Inspect", InspectUnit(), s.inspect, s.average)
    if not ok then NS.ReportError("Item Level inspect", err) end
end

local hookedFrames = {}
local function HookShow(name, fn)
    local f = _G[name]
    if not f or hookedFrames[f] or not f.HookScript then return end
    if pcall(f.HookScript, f, "OnShow", function() fn() end) then hookedFrames[f] = true end
end

local function HookFrames()
    HookShow("PaperDollFrame", M.UpdateCharacter)
    HookShow("CharacterFrame", M.UpdateCharacter)
    HookShow("InspectFrame", M.UpdateInspect)
    HookShow("InspectPaperDollFrame", M.UpdateInspect)
end

----------------------------------------------------------------------
-- Module
----------------------------------------------------------------------
local evDone = false
function M:Init()
    HookTooltips()
    HookFrames()
    if evDone then return end
    evDone = true
    NS.On("PLAYER_EQUIPMENT_CHANGED", function() M.UpdateCharacter() end)
    NS.On("UNIT_INVENTORY_CHANGED", function(_, unit) if unit == "player" then M.UpdateCharacter() end end)
    NS.On("INSPECT_READY", function()
        HookFrames()
        if C_Timer and C_Timer.After then C_Timer.After(0, M.UpdateInspect) else M.UpdateInspect() end
    end)
    NS.On("ADDON_LOADED", function(_, name)
        if name == "Blizzard_InspectUI" then HookFrames() end
    end)
    local pending = false
    NS.On("GET_ITEM_INFO_RECEIVED", function()
        if pending or not (C_Timer and C_Timer.After) then return end
        pending = true
        C_Timer.After(0.2, function()
            pending = false
            M.UpdateCharacter()
            M.UpdateInspect()
        end)
    end)
end

function M:Apply()
    HookTooltips()
    HookFrames()
    local s = S()
    if not s.enabled then
        ClearKind("Character"); ClearKind("Inspect")
        return
    end
    M.UpdateCharacter()
    M.UpdateInspect()
end

function M:Diagnose()
    local st = M.stats
    NS.Print(string.format("  tooltip hook: %s   tooltips added: %d   last: %s", st.hook, st.tooltips, tostring(st.last or "-")))
    NS.Print(string.format("  character sheet updates: %d   inspect updates: %d", st.charUpdates, st.inspectUpdates))
    local levels = ReadUnit("player")
    local avg = M.Average(levels)
    NS.Print("  your average item level: " .. (avg and string.format("%.1f", avg) or "-"))
    NS.Print("  character slot found: " .. tostring(_G.CharacterHeadSlot ~= nil)
        .. "   inspect slot found: " .. tostring(_G.InspectHeadSlot ~= nil))
end

----------------------------------------------------------------------
-- Settings page
----------------------------------------------------------------------
function M.Build(page)
    local function A() NS.ApplyModule("ilvl") end
    page:Section("Where", "Where item levels show")
    page:Check("In item tooltips", function() return S().tooltip end, function(v) S().tooltip = v end,
        "Bags, bank, auction house, loot, vendors, quest rewards and chat links.")
    page:Check("On your character sheet", function() return S().character end, function(v) S().character = v; A() end)
    page:Check("On the inspect window", function() return S().inspect end, function(v) S().inspect = v; A() end)
    page:Check("Average item level", function() return S().average end, function(v) S().average = v; A() end,
        "Shown at the top of the character sheet and the inspect window.")

    page:Section("Look", "How the numbers on the slots look")
    page:Check("Colour by item quality", function() return S().quality end, function(v) S().quality = v; A() end)
    page:Slider("Text size", 9, 20, 1, function() return S().size end, function(v) S().size = v; A() end)
    page:Cycle("Position on the item", { { "BOTTOM", "Bottom" }, { "TOP", "Top" }, { "CENTER", "Middle" } },
        function() return S().where end, function(v) S().where = v; A() end)

    page:Section("Notes", "How it works")
    page:Note("The average counts 17 slots (shirt and tabard left out; ranged / relic counted). Empty slots count "
        .. "as 0, and a two-handed weapon counts twice when the off hand is empty.")
    page:Note("Bag addons such as Baganator and Bagnon have their own item level setting for the numbers on bag "
        .. "icons; hovering any item still shows its level in the tooltip.")
end

-- Live preview at the top of the tab
function M.LivePreview(stage)
    local fs = stage:CreateFontString(nil, "OVERLAY")
    fs:SetPoint("CENTER", stage, "CENTER", 0, -2)
    return function()
        if not fs:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", 20, "OUTLINE") then return end
        fs:SetText("Item Level 66")
        fs:SetTextColor(QualityColor(4))
    end
end
