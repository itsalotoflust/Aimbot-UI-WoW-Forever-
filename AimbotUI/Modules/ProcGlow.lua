--[[
  Aimbot UI - Proc Glow
  Lights up every action button (and its keybind text) that holds a spell while that spell
  has a proc: "you can use this now / it's empowered".

  Where a proc comes from (each can be switched off):
    1. The game's own proc events (SPELL_ACTIVATION_OVERLAY_GLOW_SHOW / _HIDE), the same
       signal the game uses for its own button glow.
    2. Reactive abilities that only become usable after something happens (Overpower after a
       dodge, Revenge after a block, Riposte after a parry, Counterattack, Mongoose Bite,
       Victory Rush). Optional: execute-range abilities (Execute, Hammer of Wrath, Kill Shot).
    3. Buffs that empower a spell (Hot Streak -> Pyroblast, Shadow Trance -> Shadow Bolt,
       The Art of War -> Exorcism...), plus your own "buff -> spell" rules.

  Spells are matched by name, so every rank of a spell lights up. Our glow is our own frame
  on each button; Blizzard frames are only read, and the keybind text is hidden with a
  pcall'd SetAlpha while our coloured copy sits on top (put back when the glow ends).
  Values the client marks as secret are never compared: an unreadable answer means "no glow".
]]

local ADDON_NAME, NS = ...

local M = {
    name = "Proc Glow",
    group = "Combat",
    desc = "Your action buttons and their keybinds light up while a spell has a proc "
        .. "(Overpower after a dodge, Hot Streak, Shadow Trance, the game's own proc alerts...).",
    defaults = {
        enabled     = true,
        -- where procs come from
        useEvents   = true,       -- the game's proc events
        useReactive = true,       -- Overpower, Revenge, Riposte...
        useExecute  = false,      -- Execute, Hammer of Wrath, Kill Shot (target at low health)
        useAuras    = true,       -- buff -> spell list below
        rules       = {},         -- own rules: { { buff = "name", spell = "name" }, ... }
        hideOnCD    = true,       -- reactive / buff procs: no glow while the spell is cooling down
        onlyCombat  = false,
        thirdParty  = true,       -- Bartender4 / Dominos / ElvUI buttons
        -- look
        glow        = true,       -- soft glow around the button
        border      = true,       -- solid coloured edge
        borderSize  = 2,
        outset      = 6,          -- how far the soft glow reaches past the button (px)
        keybind     = true,       -- colour the keybind text too
        keybindScale = 1.15,
        colorMode   = "custom",   -- "custom" / "class"
        color       = { 1.00, 0.82, 0.20, 1 },
        opacity     = 1.0,
        pulse       = true,
        pulseSpeed  = 1.0,        -- pulses per second (about)
        pulseMin    = 0.35,       -- lowest opacity while pulsing
    },
}
NS.RegisterModule("procglow", M)

local function S() return NS.db.mod.procglow end
local IsSecret = NS.IsSecret

M.stats = { events = 0, shown = 0, recent = {}, sources = {} }

----------------------------------------------------------------------
-- Spell data (IDs are only used to look up the local name; unknown IDs are skipped)
----------------------------------------------------------------------
-- usable only after something happens
local REACTIVE = {
    7384,   -- Overpower (after the target dodges)
    6572,   -- Revenge (after you block / dodge / parry)
    14251,  -- Riposte (after you parry)
    19306,  -- Counterattack (after you parry)
    1495,   -- Mongoose Bite (after the target dodges)
    34428,  -- Victory Rush (after a killing blow)
}
-- usable only while the target is at low health
local EXECUTE = {
    5308,   -- Execute
    24275,  -- Hammer of Wrath
    53351,  -- Kill Shot
}
-- buff on you -> spells it empowers
local AURAS = {
    { buffs = { 17941 },               spells = { 686 } },                    -- Shadow Trance (Nightfall) -> Shadow Bolt
    { buffs = { 34936 },               spells = { 686, 29722 } },             -- Backlash -> Shadow Bolt, Incinerate
    { buffs = { 47383, 71162, 71165 }, spells = { 29722, 6353 } },            -- Molten Core -> Incinerate, Soul Fire
    { buffs = { 63165, 63167 },        spells = { 6353 } },                   -- Decimation -> Soul Fire
    { buffs = { 44401 },               spells = { 5143 } },                   -- Missile Barrage -> Arcane Missiles
    { buffs = { 48108 },               spells = { 11366 } },                  -- Hot Streak -> Pyroblast
    { buffs = { 57761 },               spells = { 133, 44614 } },             -- Brain Freeze -> Fireball, Frostfire Bolt
    { buffs = { 44544 },               spells = { 30455, 44572 } },           -- Fingers of Frost -> Ice Lance, Deep Freeze
    { buffs = { 64343 },               spells = { 2136 } },                   -- Impact -> Fire Blast
    { buffs = { 54741 },               spells = { 2120 } },                   -- Firestarter -> Flamestrike
    { buffs = { 59578, 53489 },        spells = { 879, 19750 } },             -- The Art of War -> Exorcism, Flash of Light
    { buffs = { 53672, 54149 },        spells = { 635, 19750 } },             -- Infusion of Light -> Holy Light, Flash of Light
    { buffs = { 52437 },               spells = { 5308 } },                   -- Sudden Death -> Execute
    { buffs = { 60503 },               spells = { 7384 } },                   -- Taste for Blood -> Overpower
    { buffs = { 46916 },               spells = { 1464 } },                   -- Slam! (Bloodsurge) -> Slam
    { buffs = { 50227 },               spells = { 23922 } },                  -- Sword and Board -> Shield Slam
    { buffs = { 32216 },               spells = { 34428 } },                  -- Victorious -> Victory Rush
    { buffs = { 56453 },               spells = { 53301, 3044 } },            -- Lock and Load -> Explosive Shot, Arcane Shot
    { buffs = { 53220 },               spells = { 19434, 3044 } },            -- Improved Steady Shot -> Aimed Shot, Arcane Shot
    { buffs = { 33151 },               spells = { 585, 2061 } },              -- Surge of Light -> Smite, Flash Heal
    { buffs = { 48517 },               spells = { 5176 } },                   -- Eclipse (Solar) -> Wrath
    { buffs = { 48518 },               spells = { 2912 } },                   -- Eclipse (Lunar) -> Starfire
    { buffs = { 69369 },               spells = { 5185, 8936, 339 } },        -- Predator's Swiftness -> Healing Touch, Regrowth, Roots
    { buffs = { 59052 },               spells = { 49184, 45477 } },           -- Freezing Fog (Rime) -> Howling Blast, Icy Touch
    { buffs = { 51124 },               spells = { 45477, 49184, 49143 } },    -- Killing Machine -> Icy Touch, Howling Blast, Frost Strike
}
M._data = { REACTIVE = REACTIVE, EXECUTE = EXECUTE, AURAS = AURAS }

----------------------------------------------------------------------
-- Name helpers
----------------------------------------------------------------------
local function Lower(s)
    if type(s) ~= "string" or IsSecret(s) then return nil end
    s = s:gsub("^%s+", ""):gsub("%s+$", "")
    if s == "" then return nil end
    return string.lower(s)
end

local nameCache = {}
local function SpellName(id)
    if type(id) ~= "number" or IsSecret(id) then return nil end
    local c = nameCache[id]
    if c ~= nil then return c or nil end
    local name
    if C_Spell and C_Spell.GetSpellName then
        local ok, n = pcall(C_Spell.GetSpellName, id)
        if ok then name = n end
    end
    if not name and GetSpellInfo then
        local ok, n = pcall(GetSpellInfo, id)
        if ok then name = n end
    end
    name = Lower(name)
    nameCache[id] = name or false
    return name
end

-- local names, rebuilt on login / spell changes
local reactiveNames, executeNames = {}, {}
local auraBuffIDs = {}     -- buff spellID -> list of spell names
local auraBuffNames = {}   -- buff name -> list of spell names
local function BuildNames()
    wipe(reactiveNames); wipe(executeNames); wipe(auraBuffIDs); wipe(auraBuffNames)
    for _, id in ipairs(REACTIVE) do local n = SpellName(id); if n then reactiveNames[n] = true end end
    for _, id in ipairs(EXECUTE) do local n = SpellName(id); if n then executeNames[n] = true end end
    for _, e in ipairs(AURAS) do
        local spells = {}
        for _, sid in ipairs(e.spells) do local n = SpellName(sid); if n then spells[#spells + 1] = n end end
        if #spells > 0 then
            for _, bid in ipairs(e.buffs) do
                auraBuffIDs[bid] = spells
                local bn = SpellName(bid)
                if bn then auraBuffNames[bn] = spells end
            end
        end
    end
end

----------------------------------------------------------------------
-- Proc state
----------------------------------------------------------------------
local overlayNames = {}    -- spell name -> true while the game says it is procced
local overlayIDs = {}      -- spellID -> true (kept for spells without a readable name)
local auraLit = {}         -- spell name -> buff name that lights it
local testUntil = 0

local function Recent(text)
    local r = M.stats.recent
    r[#r + 1] = (date and date("%H:%M:%S") or "") .. " " .. text
    if #r > 10 then table.remove(r, 1) end
end

local function IsOverlayedNow(id)
    local fn = (C_SpellActivationOverlay and C_SpellActivationOverlay.IsSpellOverlayed) or _G.IsSpellOverlayed
    if not fn then return nil end
    local ok, v = pcall(fn, id)
    if not ok or IsSecret(v) then return nil end
    return v and true or false
end

-- the player's helpful auras: names and IDs that can be read
local function ScanAuras()
    wipe(auraLit)
    local s = S()
    if not s.useAuras then return end
    local rules = {}
    for _, r in ipairs(s.rules or {}) do
        local b, sp = Lower(r.buff), Lower(r.spell)
        if b and sp then rules[b] = rules[b] or {}; table.insert(rules[b], sp) end
    end
    local function Light(list, buffName)
        for _, sp in ipairs(list) do if not auraLit[sp] then auraLit[sp] = buffName end end
    end
    local CU = C_UnitAuras
    if CU and CU.GetAuraDataByIndex then
        for i = 1, 60 do
            local ok, a = pcall(CU.GetAuraDataByIndex, "player", i, "HELPFUL")
            if not ok or IsSecret(a) or type(a) ~= "table" then break end
            local id, name = a.spellId, a.name
            if IsSecret(id) then id = nil end
            local lname = Lower(name)
            local label = lname or (id and ("buff " .. id)) or "buff"
            if id and auraBuffIDs[id] then Light(auraBuffIDs[id], label) end
            if lname and auraBuffNames[lname] then Light(auraBuffNames[lname], label) end
            if lname and rules[lname] then Light(rules[lname], label) end
        end
    elseif UnitBuff then
        for i = 1, 60 do
            local ok, name, _, _, _, _, _, _, _, id = pcall(UnitBuff, "player", i)
            if not ok or IsSecret(name) or type(name) ~= "string" then break end
            if IsSecret(id) then id = nil end
            local lname = Lower(name)
            if id and auraBuffIDs[id] then Light(auraBuffIDs[id], lname) end
            if lname and auraBuffNames[lname] then Light(auraBuffNames[lname], lname) end
            if lname and rules[lname] then Light(rules[lname], lname) end
        end
    end
end

----------------------------------------------------------------------
-- Per-button decision
----------------------------------------------------------------------
local function Usable(action)
    local fn = (C_ActionBar and C_ActionBar.IsUsableAction) or _G.IsUsableAction
    if not fn then return nil end
    local ok, usable, noMana = pcall(fn, action)
    if not ok or IsSecret(usable) or IsSecret(noMana) then return nil end
    return (usable and not noMana) and true or false
end

-- true = cooling down (longer than a global cooldown), false = ready, nil = can't tell
local function OnCooldown(action)
    local start, dur
    if C_ActionBar and C_ActionBar.GetActionCooldown then
        local ok, info = pcall(C_ActionBar.GetActionCooldown, action)
        if ok and type(info) == "table" then start, dur = info.startTime, info.duration end
    end
    if start == nil and GetActionCooldown then
        local ok, s1, d1 = pcall(GetActionCooldown, action)
        if ok then start, dur = s1, d1 end
    end
    if type(start) ~= "number" or type(dur) ~= "number" or IsSecret(start) or IsSecret(dur) then return nil end
    if dur <= 1.5 then return false end
    return (start + dur - GetTime()) > 0.1
end

-- Why this button should glow (a short source label), or nil.
local function Reason(btn)
    local s = S()
    local action = NS.GetAction(btn)
    if not action then return nil end
    if testUntil > GetTime() then
        if HasAction then
            local ok, has = pcall(HasAction, action)
            if ok and not IsSecret(has) and not has then return nil end
        end
        return "test"
    end
    local sid = NS.SpellForAction(action)
    if not sid or IsSecret(sid) then return nil end
    local name = SpellName(sid)

    if s.useEvents then
        if (name and overlayNames[name]) or overlayIDs[sid] then return "proc" end
    end
    if not name then return nil end

    local why
    if s.useReactive and reactiveNames[name] then
        if Usable(action) then why = "reactive" end
    end
    if not why and s.useExecute and executeNames[name] then
        if Usable(action) then why = "execute" end
    end
    if not why and auraLit[name] then why = "buff: " .. auraLit[name] end
    if why and s.hideOnCD and OnCooldown(action) then return nil end
    return why
end
M._Reason = Reason

----------------------------------------------------------------------
-- Glow frames (ours, one per button)
----------------------------------------------------------------------
local GLOW_TEX = "Interface\\AddOns\\AimbotUI\\media\\sparkle\\squareglow"
local glows = {}          -- btn -> our glow object
local lit = {}            -- btn -> source label while lit
local hotkeyAlpha = {}    -- btn -> the keybind's alpha before we hid it

local function Color()
    local s = S()
    if s.colorMode == "class" then
        local ok, _, class = pcall(UnitClass, "player")
        local c = ok and class and not IsSecret(class) and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
        if c then return c.r, c.g, c.b end
    end
    local c = s.color
    return c[1], c[2], c[3]
end

local function HotKeyOf(btn)
    local hk = btn.HotKey
    if not hk and btn.GetName then
        local ok, n = pcall(btn.GetName, btn)
        if ok and type(n) == "string" and not IsSecret(n) then hk = _G[n .. "HotKey"] end
    end
    return hk
end

local function NewGlow(btn)
    local g = {}
    local f = CreateFrame("Frame", nil, btn)
    f:SetAllPoints(btn)
    local okL, lvl = pcall(btn.GetFrameLevel, btn)
    if okL and type(lvl) == "number" and not IsSecret(lvl) then f:SetFrameLevel(lvl + 8) end
    f:EnableMouse(false)
    f:Hide()
    g.frame = f

    local soft = f:CreateTexture(nil, "OVERLAY", nil, 5)
    soft:SetTexture(GLOW_TEX)
    soft:SetBlendMode("ADD")
    g.soft = soft

    g.edges = {}
    for i = 1, 4 do
        local t = f:CreateTexture(nil, "OVERLAY", nil, 6)
        g.edges[i] = t
    end

    local key = f:CreateFontString(nil, "OVERLAY")
    key:SetFont(STANDARD_TEXT_FONT, 12, "THICKOUTLINE")
    key:SetJustifyH("RIGHT")
    g.key = key
    return g
end

local function Layout(g, btn)
    local s = S()
    local o = s.outset or 6
    g.soft:ClearAllPoints()
    g.soft:SetPoint("TOPLEFT", g.frame, "TOPLEFT", -o, o)
    g.soft:SetPoint("BOTTOMRIGHT", g.frame, "BOTTOMRIGHT", o, -o)
    local b = s.borderSize or 2
    local e = g.edges
    e[1]:ClearAllPoints(); e[1]:SetPoint("TOPLEFT"); e[1]:SetPoint("TOPRIGHT"); e[1]:SetHeight(b)
    e[2]:ClearAllPoints(); e[2]:SetPoint("BOTTOMLEFT"); e[2]:SetPoint("BOTTOMRIGHT"); e[2]:SetHeight(b)
    e[3]:ClearAllPoints(); e[3]:SetPoint("TOPLEFT"); e[3]:SetPoint("BOTTOMLEFT"); e[3]:SetWidth(b)
    e[4]:ClearAllPoints(); e[4]:SetPoint("TOPRIGHT"); e[4]:SetPoint("BOTTOMRIGHT"); e[4]:SetWidth(b)
    local r, gg, bb = Color()
    g.soft:SetVertexColor(r, gg, bb, 1)
    g.soft:SetShown(s.glow and true or false)
    for i = 1, 4 do
        e[i]:SetColorTexture(r, gg, bb, 1)
        e[i]:SetShown(s.border and true or false)
    end
    g.key:SetTextColor(r, gg, bb, 1)
end

-- our coloured keybind copy on top of the game's; returns true when it is showing
local function ShowKey(g, btn)
    local s = S()
    if not s.keybind then g.key:Hide(); return false end
    local hk = HotKeyOf(btn)
    if not hk then g.key:Hide(); return false end
    local okT, text = pcall(hk.GetText, hk)
    if not okT or type(text) ~= "string" or IsSecret(text) or text == "" then g.key:Hide(); return false end
    if RANGE_INDICATOR and text == RANGE_INDICATOR then g.key:Hide(); return false end
    local okS, shown = pcall(hk.IsShown, hk)
    if okS and not IsSecret(shown) and not shown then g.key:Hide(); return false end
    if hotkeyAlpha[btn] == nil then
        -- a keybind someone else hid on purpose (Lorti's "hide keybinds") stays hidden
        local okA, a = pcall(hk.GetAlpha, hk)
        if okA and type(a) == "number" and not IsSecret(a) and a < 0.05 then g.key:Hide(); return false end
    end
    local okF, face, size, flags = pcall(hk.GetFont, hk)
    if not okF or IsSecret(face) or IsSecret(size) or type(size) ~= "number" then face, size = STANDARD_TEXT_FONT, 12 end
    if not face then face = STANDARD_TEXT_FONT end
    if g.key:SetFont(face, math.max(6, size * (s.keybindScale or 1)), "THICKOUTLINE") == false then
        g.key:SetFont(STANDARD_TEXT_FONT, 12, "THICKOUTLINE")
    end
    g.key:ClearAllPoints()
    if not pcall(g.key.SetPoint, g.key, "TOPRIGHT", hk, "TOPRIGHT", 0, 0) then
        g.key:SetPoint("TOPRIGHT", g.frame, "TOPRIGHT", -1, -3)
    end
    g.key:SetText(text)
    g.key:Show()
    if hotkeyAlpha[btn] == nil then
        local okA, a = pcall(hk.GetAlpha, hk)
        hotkeyAlpha[btn] = (okA and type(a) == "number" and not IsSecret(a)) and a or 1
    end
    pcall(hk.SetAlpha, hk, 0)
    return true
end

local function RestoreKey(btn)
    local a = hotkeyAlpha[btn]
    if a == nil then return end
    hotkeyAlpha[btn] = nil
    local hk = HotKeyOf(btn)
    if hk then pcall(hk.SetAlpha, hk, a) end
end

local function Light(btn, why)
    local g = glows[btn]
    if not g then g = NewGlow(btn); glows[btn] = g end
    Layout(g, btn)
    if not ShowKey(g, btn) then RestoreKey(btn) end
    if not lit[btn] then
        M.stats.shown = M.stats.shown + 1
        local src = why:match("^buff") and "buff" or why
        M.stats.sources[src] = (M.stats.sources[src] or 0) + 1
    end
    lit[btn] = why
    g.frame:Show()
end

local function Unlight(btn)
    if not lit[btn] then return end
    lit[btn] = nil
    local g = glows[btn]
    if g then g.frame:Hide(); g.key:Hide() end
    RestoreKey(btn)
end

----------------------------------------------------------------------
-- Which buttons
----------------------------------------------------------------------
local THIRD_PARTY = {}
do
    for i = 1, 180 do THIRD_PARTY[#THIRD_PARTY + 1] = "BT4Button" .. i end
    for i = 1, 168 do THIRD_PARTY[#THIRD_PARTY + 1] = "DominosActionButton" .. i end
    for bar = 1, 15 do
        for i = 1, 12 do THIRD_PARTY[#THIRD_PARTY + 1] = "ElvUI_Bar" .. bar .. "Button" .. i end
    end
end

local function EachButton(fn)
    NS.ForEachButton(fn)
    if S().thirdParty then
        for _, name in ipairs(THIRD_PARTY) do
            local b = _G[name]
            if b then fn(b) end
        end
    end
end

----------------------------------------------------------------------
-- Refresh
----------------------------------------------------------------------
local function RefreshNow()
    local s = S()
    local active = s.enabled and (not s.onlyCombat or UnitAffectingCombat("player") or testUntil > GetTime())
    local seen = {}
    if active then
        EachButton(function(btn)
            seen[btn] = true
            local ok, why = pcall(Reason, btn)
            if ok and why then Light(btn, why) else Unlight(btn) end
        end)
    end
    for btn in pairs(lit) do
        if not seen[btn] then Unlight(btn) end
    end
end
M._RefreshNow = RefreshNow

local pending = false
local function RefreshSoon()
    if pending then return end
    pending = true
    C_Timer.After(0.05, function()
        pending = false
        local ok, err = pcall(RefreshNow)
        if not ok then NS.ReportError("Proc Glow", err) end
    end)
end
M._RefreshSoon = RefreshSoon

----------------------------------------------------------------------
-- Pulse: one driver for every lit button so they pulse together
----------------------------------------------------------------------
local driver = CreateFrame("Frame")
driver:SetScript("OnUpdate", function()
    local s = NS.db and S()
    if not s then return end
    local a = s.opacity or 1
    if s.pulse then
        local lo = s.pulseMin or 0.35
        local wave = 0.5 + 0.5 * math.cos(GetTime() * math.pi * 2 * (s.pulseSpeed or 1))
        a = a * (lo + (1 - lo) * wave)
    end
    for btn in pairs(lit) do
        local g = glows[btn]
        if g then
            g.soft:SetAlpha(a)
            for i = 1, 4 do g.edges[i]:SetAlpha(math.min(1, a + 0.25)) end
        end
    end
end)

----------------------------------------------------------------------
-- Events
----------------------------------------------------------------------
local function OverlayEvent(show, id)
    M.stats.events = M.stats.events + 1
    if type(id) ~= "number" or IsSecret(id) then
        Recent((show and "proc on" or "proc off") .. " (spell unreadable)")
        return
    end
    local name = SpellName(id)
    if show then
        overlayIDs[id] = true
        if name then overlayNames[name] = true end
    else
        overlayIDs[id] = nil
        if name then overlayNames[name] = nil end
    end
    Recent(string.format("%s %s (%d)", show and "proc on:" or "proc off:", name or "?", id))
    RefreshSoon()
end

-- after a login or /reload the show events have already gone by: ask about the bar spells
local function SeedOverlays()
    EachButton(function(btn)
        local action = NS.GetAction(btn)
        local sid = action and NS.SpellForAction(action)
        if sid and not IsSecret(sid) and IsOverlayedNow(sid) then
            overlayIDs[sid] = true
            local n = SpellName(sid)
            if n then overlayNames[n] = true end
        end
    end)
end

local auraPending = false
local function AurasSoon()
    if auraPending then return end
    auraPending = true
    C_Timer.After(0.05, function()
        auraPending = false
        local ok, err = pcall(ScanAuras)
        if not ok then NS.ReportError("Proc Glow auras", err) end
        RefreshSoon()
    end)
end

function M:Init()
    NS.On("SPELL_ACTIVATION_OVERLAY_GLOW_SHOW", function(_, id) OverlayEvent(true, id) end)
    NS.On("SPELL_ACTIVATION_OVERLAY_GLOW_HIDE", function(_, id) OverlayEvent(false, id) end)
    NS.On("UNIT_AURA", function(_, unit) if unit == "player" then AurasSoon() end end)
    for _, ev in ipairs({
        "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR",
        "UPDATE_SHAPESHIFT_FORM", "ACTIONBAR_UPDATE_USABLE", "SPELL_UPDATE_USABLE",
        "ACTIONBAR_UPDATE_COOLDOWN", "SPELL_UPDATE_COOLDOWN", "UPDATE_BINDINGS",
        "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_ENABLED", "PLAYER_REGEN_DISABLED",
    }) do
        NS.On(ev, RefreshSoon)
    end
    NS.On("UNIT_HEALTH", function(_, unit) if unit == "target" and S().useExecute then RefreshSoon() end end)
    NS.On("SPELLS_CHANGED", function() wipe(nameCache); BuildNames(); AurasSoon() end)
    NS.On("PLAYER_ENTERING_WORLD", function()
        BuildNames()
        pcall(SeedOverlays)
        AurasSoon()
    end)
end

function M:Apply()
    BuildNames()
    pcall(ScanAuras)
    for btn, g in pairs(glows) do if lit[btn] then Layout(g, btn) end end
    RefreshSoon()
end

function M:Test()
    testUntil = GetTime() + 5
    RefreshSoon()
    C_Timer.After(5.1, RefreshSoon)
end

----------------------------------------------------------------------
-- /aimbot diag
----------------------------------------------------------------------
function M:Diagnose()
    local P = NS.Print
    local fnOverlay = (C_SpellActivationOverlay and C_SpellActivationOverlay.IsSpellOverlayed) or _G.IsSpellOverlayed
    local n = 0
    for _ in pairs(reactiveNames) do n = n + 1 end
    local a = 0
    for _ in pairs(auraBuffIDs) do a = a + 1 end
    P(string.format("  proc events seen: %d   IsSpellOverlayed: %s   reactive spells known by name: %d   buff ids: %d",
        M.stats.events, fnOverlay and "yes" or "no", n, a))
    local src = {}
    for k, v in pairs(M.stats.sources) do src[#src + 1] = k .. "=" .. v end
    P("  glows started this session: " .. M.stats.shown .. (#src > 0 and ("  (" .. table.concat(src, ", ") .. ")") or ""))
    local now = {}
    for btn, why in pairs(lit) do
        local okN, name = pcall(btn.GetName, btn)
        now[#now + 1] = ((okN and type(name) == "string") and name or "?") .. "=" .. tostring(why)
    end
    P("  lit right now: " .. (#now > 0 and table.concat(now, ", ") or "none"))
    local on = {}
    for name in pairs(overlayNames) do on[#on + 1] = name end
    for name, buff in pairs(auraLit) do on[#on + 1] = name .. " (" .. buff .. ")" end
    P("  procced spells right now: " .. (#on > 0 and table.concat(on, ", ") or "none"))
    -- what the reactive check reads, per reactive button on the bars
    local shown = 0
    EachButton(function(btn)
        if shown >= 6 then return end
        local action = NS.GetAction(btn)
        local sid = action and NS.SpellForAction(action)
        local name = sid and SpellName(sid)
        if name and (reactiveNames[name] or executeNames[name]) then
            shown = shown + 1
            local u = Usable(action)
            local cd = OnCooldown(action)
            P(string.format("  %s slot %d: usable=%s cooldown=%s", name, action,
                u == nil and "unreadable" or tostring(u), cd == nil and "unreadable" or tostring(cd)))
        end
    end)
    if #M.stats.recent > 0 then P("  last proc events: " .. table.concat(M.stats.recent, " | ")) end
end

----------------------------------------------------------------------
-- Settings page
----------------------------------------------------------------------
local function Changed()
    for btn, g in pairs(glows) do if lit[btn] then Layout(g, btn); ShowKey(g, btn) end end
    RefreshSoon()
end

local function Bind(key, after)
    return function() return S()[key] end,
           function(v) S()[key] = v; if after then after() end; Changed() end
end

local function RulesText()
    local r = S().rules or {}
    if #r == 0 then return "No rules of your own yet." end
    local parts = {}
    for i, e in ipairs(r) do parts[#parts + 1] = string.format("%d.  %s  ->  %s", i, e.buff, e.spell) end
    return table.concat(parts, "\n")
end

-- "Buff name > Spell name" (also accepts -> , = or :). Returns buff, spell or nil, reason.
function M.ParseRule(text)
    if type(text) ~= "string" then return nil, "empty" end
    local b, sp = text:match("^(.-)%s*%-?>%s*(.+)$")
    if not b then b, sp = text:match("^(.-)%s*[=:]%s*(.+)$") end
    b = b and b:gsub("^%s+", ""):gsub("%s+$", "")
    sp = sp and sp:gsub("^%s+", ""):gsub("%s+$", "")
    if not b or b == "" or not sp or sp == "" then
        return nil, "write it as  Buff name > Spell name"
    end
    return b, sp
end

function M.AddRule(text)
    local b, sp = M.ParseRule(text)
    if not b then NS.Print("Proc Glow: " .. tostring(sp)); return false end
    local rules = S().rules
    for _, e in ipairs(rules) do
        if Lower(e.buff) == Lower(b) and Lower(e.spell) == Lower(sp) then return true end
    end
    rules[#rules + 1] = { buff = b, spell = sp }
    AurasSoon()
    return true
end

function M.RemoveRule(n)
    local rules = S().rules
    n = tonumber(n)
    if not n or not rules[n] then return false end
    table.remove(rules, n)
    AurasSoon()
    return true
end

function M.Build(page)
    page:Section("Where procs come from", "Which kinds of proc light a button up")
    local g, s = Bind("useEvents")
    page:Check("The game's own proc alerts", g, s,
        "The same signal the game uses for its own button glow (e.g. Revenge, Overpower and talent procs on newer clients).")
    g, s = Bind("useReactive")
    page:Check("Abilities that unlock after a dodge, block or parry", g, s,
        "Overpower, Revenge, Riposte, Counterattack, Mongoose Bite and Victory Rush light up while they can be used.")
    g, s = Bind("useExecute")
    page:Check("Execute-range abilities (target at low health)", g, s,
        "Execute, Hammer of Wrath and Kill Shot light up while the target is low enough to use them.")
    g, s = Bind("useAuras", AurasSoon)
    page:Check("Buffs that empower a spell", g, s,
        "Hot Streak, Shadow Trance, The Art of War, Missile Barrage, Brain Freeze, Sudden Death, Lock and Load, "
        .. "Eclipse and more, plus your own rules below.")
    g, s = Bind("hideOnCD")
    page:Check("No glow while the spell is on cooldown", g, s,
        "For unlocked abilities and buff procs. The game's own alerts are shown as the game sends them.")
    g, s = Bind("onlyCombat")
    page:Check("Only while in combat", g, s)
    g, s = Bind("thirdParty")
    page:Check("Bartender4, Dominos and ElvUI buttons", g, s)

    page:Section("Your own rules", "Light up a spell while a buff of your choice is on you")
    page:Note("Type the buff's name, then >, then the spell's name, exactly as the game spells them. "
        .. "Example:  Clearcasting > Arcane Missiles.   To remove one, type its number and press Remove.")
    local list = page:Note(RulesText())
    local function Redraw() list:SetText(RulesText()); page:Reflow() end
    page:Input("Buff name > Spell name", function(text)
        local ok = M.AddRule(text)
        Redraw()
        return ok
    end, "Add")
    page:Input("Number to remove", function(text)
        local ok = M.RemoveRule(text)
        if not ok then NS.Print("Proc Glow: no rule with that number") end
        Redraw()
        return ok
    end, "Remove")

    page:Section("Look", "Glow, border, keybind text and colour")
    g, s = Bind("glow")
    page:Check("Soft glow around the button", g, s)
    g, s = Bind("border")
    page:Check("Solid coloured border", g, s)
    g, s = Bind("keybind")
    page:Check("Light up the keybind text too", g, s,
        "The keybind in the corner turns the glow colour while the proc is up.")
    local function Num(v) return string.format("%d", math.floor(v + 0.5)) end
    g, s = Bind("borderSize")
    page:Slider("Border thickness", 1, 5, 1, g, s, Num)
    g, s = Bind("outset")
    page:Slider("Glow reach past the button", 0, 16, 1, g, s, Num)
    g, s = Bind("keybindScale")
    page:Slider("Keybind text size while lit", 0.8, 1.8, 0.05, g, s, function(v) return string.format("%.2fx", v) end)
    g, s = Bind("colorMode")
    page:Cycle("Color", { { "custom", "Custom color" }, { "class", "My class color" } }, g, s)
    page:Color("Custom color",
        function() return S().color end,
        function(r, gg, b) local c = S().color; c[1], c[2], c[3] = r, gg, b; Changed() end)
    g, s = Bind("opacity")
    page:Slider("Opacity", 0.2, 1, 0.05, g, s, function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end)
    g, s = Bind("pulse")
    page:Check("Pulse", g, s)
    g, s = Bind("pulseSpeed")
    page:Slider("Pulses per second", 0.3, 3, 0.1, g, s, function(v) return string.format("%.1f", v) end)
    g, s = Bind("pulseMin")
    page:Slider("Faintest point of the pulse", 0, 0.9, 0.05, g, s, function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end)

    page:Button("Test: light every button for 5 seconds", function() M:Test() end)
end
