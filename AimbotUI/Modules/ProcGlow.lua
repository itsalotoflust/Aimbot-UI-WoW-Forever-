--[[
  Aimbot UI - Proc Glow
  Lights up the action buttons that hold a spell while a proc for it is up, for every class.

  Two kinds of proc:
    * Buff procs (Fingers of Frost -> Ice Lance, Shadow Trance -> Shadow Bolt, The Art of War ->
      Exorcism ...). On Forever these buffs are "secret" in combat: addons can't read them. So the
      glow is a slot in the game's own aura container (CustomAuraContainerTemplate), anchored over
      the button. The game shows the slot only while the buff is on you, secret or not; our code
      never has to read the buff. Idea learned from SpellActivationOverlay (MIT), which draws its
      proc art the same way. Buff -> spell data: Data\ProcData.lua (from SpellActivationOverlay).
    * Abilities that unlock (Overpower, Revenge, Riposte, Counterattack, Mongoose Bite, Victory
      Rush; optional: Execute, Hammer of Wrath, Kill Shot): C_Spell.IsSpellUsable, which addons can
      read in combat. These use our own glow frame on the button.

  Rules kept: no fields written on Blizzard frames, secret values never compared, nothing
  protected touched in combat (slots are created / moved / switched only out of combat; in combat
  a slot whose button changed spell is just made see-through until combat ends).
]]

local ADDON_NAME, NS = ...

local M = {
    name = "Proc Glow",
    group = "Combat",
    desc = "Your action buttons light up while a spell has a proc: buff procs for every class "
        .. "(Fingers of Frost, Hot Streak, Shadow Trance, The Art of War...) and abilities that unlock "
        .. "(Overpower, Revenge, Riposte...).",
    defaults = {
        enabled     = true,
        buffs       = true,       -- buff procs (game aura container)
        reactive    = true,       -- Overpower, Revenge, Riposte...
        execute     = false,      -- Execute, Hammer of Wrath, Kill Shot
        rules       = {},         -- own rules: { { ids = {12536}, spell = "Arcane Missiles" }, ... }
        hideOnCD    = true,       -- unlocked abilities: no glow while cooling down
        onlyCombat  = false,
        thirdParty  = true,
        style       = "retail",   -- "retail" ring (when the client has it) / "simple" glow + border
        flash       = true,       -- short flash when a proc comes up
        size        = 1.0,        -- ring / ants size (1 = like the game)
        glow        = true,       -- simple style: soft glow
        border      = true,       -- simple style: thin border
        borderSize  = 2,
        outset      = 3,
        keybind     = true,
        tint        = "game",     -- "game" gold art / "custom" / "class"
        color       = { 1.00, 0.82, 0.20, 1 },
        opacity     = 1.0,
        pulse       = true,
        pulseSpeed  = 1.0,
        pulseMin    = 0.35,
    },
}
NS.RegisterModule("procs", M)

local function S() return NS.db.mod.procs end
local IsSecret = NS.IsSecret

M.stats = { slotsMade = 0, slotFail = nil, deferred = 0 }

----------------------------------------------------------------------
-- Helpers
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

local function InCombat()
    return InCombatLockdown and InCombatLockdown() and true or false
end

local function BtnName(btn)
    local ok, n = pcall(btn.GetName, btn)
    if ok and type(n) == "string" and not IsSecret(n) then return n end
    return tostring(btn)
end

----------------------------------------------------------------------
-- Which spells light up from which buffs (by spell name, so every rank counts)
----------------------------------------------------------------------
local REACTIVE = { 7384, 6572, 14251, 19306, 1495, 34428 }   -- Overpower, Revenge, Riposte, Counterattack, Mongoose Bite, Victory Rush
local EXECUTE  = { 5308, 24275, 53351 }                       -- Execute, Hammer of Wrath, Kill Shot
local reactiveNames, executeNames = {}, {}
local buffIndex = {}        -- spell name -> { [stacks] = { [buffID] = true } }   (stacks 0 = any count)
local rulesVersion = 0

local function PlayerClass()
    local ok, _, class = pcall(UnitClass, "player")
    if ok and type(class) == "string" and not IsSecret(class) then return class end
end

local function BuildIndex()
    wipe(reactiveNames); wipe(executeNames); wipe(buffIndex)
    for _, id in ipairs(REACTIVE) do local n = SpellName(id); if n then reactiveNames[n] = true end end
    for _, id in ipairs(EXECUTE) do local n = SpellName(id); if n then executeNames[n] = true end end
    local function Add(name, buff, stacks)
        if not name or type(buff) ~= "number" then return end
        stacks = tonumber(stacks) or 0
        buffIndex[name] = buffIndex[name] or {}
        buffIndex[name][stacks] = buffIndex[name][stacks] or {}
        buffIndex[name][stacks][buff] = true
    end
    local class = PlayerClass()
    local list = class and NS.ProcData and NS.ProcData[class]
    for _, e in ipairs(list or {}) do
        for _, sid in ipairs(e.spells) do Add(SpellName(sid), e.buff, e.stacks) end
    end
    for _, r in ipairs(S().rules or {}) do
        local n = Lower(r.spell)
        for _, id in ipairs(r.ids or {}) do Add(n, tonumber(id)) end
    end
end
M._BuildIndex = BuildIndex
M._buffIndex = buffIndex

----------------------------------------------------------------------
-- The look (same on container slots and on our own frames)
--   retail : the game's modern proc ring (atlas UI-HUD-ActionBar-Proc-Loop-Flipbook), looping
--   simple : a soft glow and a thin border
-- Every style starts with a short flash when the proc comes up.
----------------------------------------------------------------------
local GLOW_TEX  = "Interface\\AddOns\\AimbotUI\\media\\sparkle\\squareglow"
local ANTS_TEX  = "Interface\\SpellActivationOverlay\\IconAlertAnts"
local ALERT_TEX = "Interface\\SpellActivationOverlay\\IconAlert"
local LOOP_ATLAS = "UI-HUD-ActionBar-Proc-Loop-Flipbook"
local LOOP_ROWS, LOOP_COLS, LOOP_FRAMES, LOOP_TIME = 6, 5, 30, 1.0
local ANTS_COLS, ANTS_FRAMES, ANTS_STEP, ANTS_UV = 5, 22, 0.01, 48 / 256
local FLASH_TIME = 0.35
local decors = {}           -- list of every decor object, for the animation driver

-- the retail art, looked up once: { file, l, r, t, b } or false
local loopArt
local function LoopArt()
    if loopArt ~= nil then return loopArt or nil end
    loopArt = false
    if C_Texture and C_Texture.GetAtlasInfo then
        local ok, info = pcall(C_Texture.GetAtlasInfo, LOOP_ATLAS)
        if ok and type(info) == "table" and (info.file or info.filename) then
            loopArt = {
                file = info.file or info.filename,
                l = info.leftTexCoord or 0, r = info.rightTexCoord or 1,
                t = info.topTexCoord or 0, b = info.bottomTexCoord or 1,
                w = info.width, h = info.height,
            }
        end
    end
    return loopArt or nil
end
M._LoopArt = function() return LoopArt() end

-- the style actually drawn. "retail" falls back to "simple" when the client lacks the ring art.
-- "classic" (the old ants sheet) is gone: on Forever that file is laid out differently and drew
-- a smear of tiny squares (2.36.1); old saves holding "classic" draw "simple".
local function Style()
    local st = S().style or "retail"
    if st == "classic" then return "simple" end
    if st == "retail" and not LoopArt() then return "simple" end
    return st
end

local function Tint()
    local s = S()
    if s.tint == "class" then
        local class = PlayerClass()
        local c = class and RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
        if c then return c.r, c.g, c.b, true end
    elseif s.tint == "custom" then
        local c = s.color
        return c[1], c[2], c[3], true
    end
    return 1, 0.82, 0.2, false      -- the game's own gold
end

local function HotKeyOf(btn)
    local hk = btn.HotKey
    if not hk then hk = _G[BtnName(btn) .. "HotKey"] end
    return hk
end

local function ButtonWidth(btn)
    if btn and btn.GetWidth then
        local ok, w = pcall(btn.GetWidth, btn)
        if ok and type(w) == "number" and not IsSecret(w) and w > 4 then return w end
    end
    return 36
end

-- textures on frame f (which covers the button), kept in our own table
local function NewDecor(f)
    local d = { frame = f, edges = {} }
    d.soft = f:CreateTexture(nil, "OVERLAY", nil, 5)
    d.soft:SetTexture(GLOW_TEX)
    d.soft:SetBlendMode("ADD")
    for i = 1, 4 do d.edges[i] = f:CreateTexture(nil, "OVERLAY", nil, 6) end
    d.loop = f:CreateTexture(nil, "OVERLAY", nil, 6)
    -- the ring's animation is played by the game itself (a looping FlipBook on the atlas), so it
    -- keeps running in combat. Our own frame-stepping is only a fallback for clients without it.
    if LoopArt() then
        local okA = pcall(function()
            d.loop:SetAtlas(LOOP_ATLAS)
            local ag = d.loop:CreateAnimationGroup()
            ag:SetLooping("REPEAT")
            local fb = ag:CreateAnimation("FlipBook")
            fb:SetDuration(LOOP_TIME)
            fb:SetFlipBookRows(LOOP_ROWS)
            fb:SetFlipBookColumns(LOOP_COLS)
            fb:SetFlipBookFrames(LOOP_FRAMES)
            fb:SetFlipBookFrameWidth(0)
            fb:SetFlipBookFrameHeight(0)
            ag:Play()
            d.ag = ag
        end)
        if not okA then d.ag = nil end
    end
    d.ants = f:CreateTexture(nil, "OVERLAY", nil, 6)
    d.ants:SetTexture(ANTS_TEX)
    d.flash = f:CreateTexture(nil, "OVERLAY", nil, 7)
    d.flash:SetTexture(GLOW_TEX)          -- our own art: the game's IconAlert sheet is laid out differently on Forever
    d.flash:SetBlendMode("ADD")
    d.flash:SetAlpha(0)
    d.key = f:CreateFontString(nil, "OVERLAY")
    d.key:SetFont(STANDARD_TEXT_FONT, 12, "THICKOUTLINE")
    d.key:SetJustifyH("RIGHT")
    d.flashStart = nil
    -- everything starts see-through; the animation driver shows a glow only once we manage it,
    -- so a slot the game refused can never leave a stray picture behind
    d.loop:SetAlpha(0); d.ants:SetAlpha(0); d.soft:SetAlpha(0); d.key:SetAlpha(0)
    for i = 1, 4 do d.edges[i]:SetAlpha(0) end
    decors[#decors + 1] = d
    return d
end

local function Around(tex, f, o)
    tex:ClearAllPoints()
    tex:SetPoint("TOPLEFT", f, "TOPLEFT", -o, o)
    tex:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", o, -o)
end

local function StyleDecor(d, btn)
    local s = S()
    local f = d.frame
    local st = Style()
    local w = ButtonWidth(btn) * (s.size or 1)
    d.w = w
    local r, g, bb, tinted = Tint()

    -- retail ring: drawn on a square 1.4x the button, like the game does
    local art = LoopArt()
    if art and not d.ag then d.loop:SetTexture(art.file) end
    Around(d.loop, f, w * 0.2)
    d.loop:SetDesaturated(tinted)
    if tinted then d.loop:SetVertexColor(r, g, bb, 1) else d.loop:SetVertexColor(1, 1, 1, 1) end
    d.loop:SetShown(st == "retail")

    -- classic ants: 85% of that square
    Around(d.ants, f, w * 0.095)
    d.ants:SetDesaturated(tinted)
    if tinted then d.ants:SetVertexColor(r, g, bb, 1) else d.ants:SetVertexColor(1, 1, 1, 1) end
    d.ants:SetShown(false)

    -- simple: soft glow + thin border, kept close to the button
    local o = s.outset or 3
    Around(d.soft, f, o)
    d.soft:SetVertexColor(r, g, bb, 1)
    d.soft:SetShown(st == "simple" and s.glow and true or false)
    local b = s.borderSize or 2
    local e = d.edges
    e[1]:ClearAllPoints(); e[1]:SetPoint("TOPLEFT", f, "TOPLEFT"); e[1]:SetPoint("TOPRIGHT", f, "TOPRIGHT"); e[1]:SetHeight(b)
    e[2]:ClearAllPoints(); e[2]:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT"); e[2]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT"); e[2]:SetHeight(b)
    e[3]:ClearAllPoints(); e[3]:SetPoint("TOPLEFT", f, "TOPLEFT"); e[3]:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT"); e[3]:SetWidth(b)
    e[4]:ClearAllPoints(); e[4]:SetPoint("TOPRIGHT", f, "TOPRIGHT"); e[4]:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT"); e[4]:SetWidth(b)
    for i = 1, 4 do
        e[i]:SetColorTexture(r, g, bb, 1)
        e[i]:SetShown(st == "simple" and s.border and true or false)
    end

    -- flash when the proc comes up
    d.flash:SetVertexColor(tinted and r or 1, tinted and g or 1, tinted and bb or 1, 1)
    d.flash:SetShown(s.flash and true or false)

    -- keybind: a coloured copy of the button's keybind text, drawn on top of it
    d.key:SetTextColor(r, g, bb, 1)
    local show = false
    local hk = s.keybind and btn and HotKeyOf(btn)
    if hk then
        local okT, text = pcall(hk.GetText, hk)
        local okA, a = pcall(hk.GetAlpha, hk)
        local hidden = okA and type(a) == "number" and not IsSecret(a) and a < 0.05   -- hidden on purpose (Lorti)
        if okT and type(text) == "string" and not IsSecret(text) and text ~= ""
            and not (RANGE_INDICATOR and text == RANGE_INDICATOR) and not hidden then
            local okF, face, size = pcall(hk.GetFont, hk)
            if not okF or IsSecret(face) or IsSecret(size) or type(size) ~= "number" then face, size = STANDARD_TEXT_FONT, 12 end
            if d.key:SetFont(face or STANDARD_TEXT_FONT, size, "THICKOUTLINE") == false then
                d.key:SetFont(STANDARD_TEXT_FONT, 12, "THICKOUTLINE")
            end
            d.key:ClearAllPoints()
            if not pcall(d.key.SetPoint, d.key, "TOPRIGHT", hk, "TOPRIGHT", 0, 0) then
                d.key:SetPoint("TOPRIGHT", f, "TOPRIGHT", -1, -3)
            end
            d.key:SetText(text)
            show = true
        end
    end
    d.key:SetShown(show)
end
----------------------------------------------------------------------
-- Buff procs: slots in the game's aura container
----------------------------------------------------------------------
local container, containerErr
local slots = {}            -- key -> { key, btn, name, frame, decor, enabled, valid }
local slotByBtn = {}        -- btn -> { [key] = true } of the slots it should have now

local function EnsureContainer()
    if container then return container end
    if containerErr then return nil end
    if C_AddOns and C_AddOns.LoadAddOn then
        pcall(C_AddOns.LoadAddOn, "Blizzard_AuraContainer")
    elseif LoadAddOn then
        pcall(LoadAddOn, "Blizzard_AuraContainer")
    end
    local ok, f = pcall(CreateFrame, "AuraContainer", "AimbotUIProcGlowContainer", UIParent, "CustomAuraContainerTemplate")
    if not ok or not f then
        containerErr = "the game's aura container is not available (" .. tostring(f) .. ")"
        return nil
    end
    pcall(f.SetAllPoints, f, UIParent)
    pcall(f.SetFrameStrata, f, "HIGH")
    local okU, errU = pcall(f.SetUnit, f, "player")
    local okE, errE = pcall(f.SetEnabled, f, true)
    if not okU or not okE then
        containerErr = "aura container refused set-up: " .. tostring(errU or errE)
        return nil
    end
    container = f
    return f
end

-- The game locks ("forbids") its aura-container slots for addon code at times, in combat above
-- all; any call on them then errors (2.37.x: "calling 'SetAlpha' on bad self (Attempt to access
-- forbidden object ...)", thousands of times a fight). So slots are only touched out of combat,
-- only when not forbidden, and never from the per-frame driver.
local function SlotUsable(sl)
    if InCombat() then return false end
    local f = sl and sl.frame
    if not f then return false end
    if f.IsForbidden then
        local ok, forbidden = pcall(f.IsForbidden, f)
        if not ok or IsSecret(forbidden) or forbidden then return false end
    end
    return true
end
M._SlotUsable = SlotUsable

-- the fixed look of a slot's glow (set once; the game shows / hides the slot and animates the ring)
local function SlotAlpha(d)
    local s = S()
    local st = Style()
    local a = s.opacity or 1
    d.loop:SetAlpha(st == "retail" and a or 0)
    d.ants:SetAlpha(0)
    d.flash:SetAlpha(0)
    d.soft:SetAlpha(st == "simple" and a or 0)
    for i = 1, 4 do d.edges[i]:SetAlpha(st == "simple" and math.min(1, a + 0.25) or 0) end
    d.key:SetAlpha(1)
end

local function PlaceSlot(sl)
    local f = sl.frame
    if not SlotUsable(sl) then return end
    pcall(f.ClearAllPoints, f)
    pcall(f.SetAllPoints, f, sl.btn)
    pcall(f.EnableMouse, f, false)
    if sl.decor then
        local ok = pcall(StyleDecor, sl.decor, sl.btn)
        if ok then pcall(SlotAlpha, sl.decor) end
    end
    sl.placed = true
end

local function SetSlotEnabled(sl, on)
    if sl.enabled == on or InCombat() then return end
    if sl.frame and not SlotUsable(sl) then return end
    if container and container.SetAuraSlotEnabled then
        local ok = pcall(container.SetAuraSlotEnabled, container, sl.key, on)
        if ok then sl.enabled = on end
    end
end

-- A slot that needs an exact stack count (Heating Up at 3 for Pyroblast) puts its glow on a
-- status bar inside the slot and hands that bar to the game with SetApplicationBar: the game
-- shows the bar only while the buff's stack count is inside the range, without our code ever
-- reading the (secret) count. Same technique SpellActivationOverlay uses for stack-based alerts.
local function AttachStackBar(sl, f)
    local okB, bar = pcall(CreateFrame, "StatusBar", nil, f)
    if not okB or not bar then return nil, "no status bar" end
    bar:SetAllPoints(f)
    bar:Hide()
    if Enum and Enum.StatusBarFillStyle and Enum.StatusBarFillStyle.StandardNoRangeFill then
        pcall(bar.SetFillStyle, bar, Enum.StatusBarFillStyle.StandardNoRangeFill)
    end
    if not f.SetApplicationBar then return nil, "the game's slot has no stack-count bar" end
    local ok, err = pcall(f.SetApplicationBar, f, bar, { minApplications = sl.stacks, maxApplications = sl.stacks })
    if not ok then return nil, tostring(err) end
    return bar
end

local function MakeSlot(key, btn, name, ids, stacks)
    if M.stats.slotBroken then return nil end
    local c = EnsureContainer()
    if not c or InCombat() then return nil end
    local sl = { key = key, btn = btn, name = name, stacks = stacks or 0, enabled = true, valid = true }
    local include = {}
    for id in pairs(ids) do include[id] = true end
    local opts = {
        templateNames = { "AimbotUIProcSlotTemplate" },
        initializeFrame = function(f)
            sl.frame = f
            if not sl.decor then
                local host = f
                if sl.stacks > 0 then
                    local bar, why = AttachStackBar(sl, f)
                    if bar then
                        host = bar
                    else
                        -- can't require the stack count here: build nothing rather than light at any count
                        sl.stackFail = why
                        M.stats.stackFail = why
                        host = nil
                    end
                end
                if host then sl.decor = NewDecor(host) end
            end
            -- no scripts on this frame: the game shows / hides it with a secret value, which it
            -- refuses on frames that have script handlers (2.36.1: "Cannot be called with secrets
            -- due to existing script handlers"). So buff procs get the ring without the flash.
            PlaceSlot(sl)
        end,
        candidateFilters = { includeSpellIDs = include },
    }
    if AuraContainerSortMethod then opts.sortMethod = AuraContainerSortMethod.ExpirationOnly end
    if AuraContainerSortDirection then opts.sortDirection = AuraContainerSortDirection.Reverse end
    local ok, f = pcall(c.AddAuraSlot, c, key, "HELPFUL", opts)
    if not ok then
        M.stats.slotFail = tostring(f)
        M.stats.slotBroken = true          -- don't retry on every bar update; /reload tries again
        if sl.decor then
            sl.decor.loop:Hide(); sl.decor.ants:Hide(); sl.decor.soft:Hide(); sl.decor.flash:Hide(); sl.decor.key:Hide()
            for i = 1, 4 do sl.decor.edges[i]:Hide() end
        end
        return nil
    end
    if f and not sl.frame then
        sl.frame = f
        if sl.stacks > 0 then
            local bar, why = AttachStackBar(sl, f)
            if bar then sl.decor = NewDecor(bar) else sl.stackFail = why; M.stats.stackFail = why end
        else
            sl.decor = sl.decor or NewDecor(f)
        end
        PlaceSlot(sl)
    end
    M.stats.slotsMade = M.stats.slotsMade + 1
    slots[key] = sl
    return sl
end

----------------------------------------------------------------------
-- Unlocked abilities (and the test): our own frame on the button
----------------------------------------------------------------------
local own = {}              -- btn -> decor on our own child frame
local ownLit = {}           -- btn -> why

local function OwnDecor(btn)
    local d = own[btn]
    if d then return d end
    local f = CreateFrame("Frame", nil, btn)
    f:SetAllPoints(btn)
    local okL, lvl = pcall(btn.GetFrameLevel, btn)
    if okL and type(lvl) == "number" and not IsSecret(lvl) then f:SetFrameLevel(lvl + 8) end
    f:EnableMouse(false)
    f:Hide()
    d = NewDecor(f)
    own[btn] = d
    return d
end

local function Usable(sid)
    local fn = (C_Spell and C_Spell.IsSpellUsable) or _G.IsUsableSpell
    if not fn then return nil end
    local ok, usable, noMana = pcall(fn, sid)
    if not ok or IsSecret(usable) or IsSecret(noMana) then return nil end
    return (usable and not noMana) and true or false
end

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

----------------------------------------------------------------------
-- Buttons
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

local function HasActionIn(action)
    if not HasAction then return true end
    local ok, has = pcall(HasAction, action)
    if not ok or IsSecret(has) then return true end
    return has and true or false
end

local function ButtonSpell(btn)
    local action = NS.GetAction(btn)
    if not action then return nil end
    local sid = NS.SpellForAction(action)
    if not sid or IsSecret(sid) then return nil, action end
    return SpellName(sid), action, sid
end

----------------------------------------------------------------------
-- Refresh
----------------------------------------------------------------------
local testUntil = 0
local pendingSync = false
local refreshSeen, refreshWant = {}, {}

-- slot keys are built once per button / spell / stack rule and reused
local keyCache = setmetatable({}, { __mode = "k" })   -- btn -> { [name] = { [stacks] = key } }
local keyStacks = {}                                   -- key -> stacks
local keyCacheVersion = -1
local function SlotKey(btn, name, stacks)
    if keyCacheVersion ~= rulesVersion then
        wipe(keyCache); keyCacheVersion = rulesVersion
    end
    local byName = keyCache[btn]
    if not byName then byName = {}; keyCache[btn] = byName end
    local byStacks = byName[name]
    if not byStacks then byStacks = {}; byName[name] = byStacks end
    local key = byStacks[stacks]
    if not key then
        key = BtnName(btn) .. "|" .. name .. "|" .. stacks .. "|" .. rulesVersion
        byStacks[stacks] = key
        keyStacks[key] = stacks
    end
    return key
end
M._SlotKey = SlotKey

local function Refresh()
    local s = S()
    local on = s.enabled
    local inCombat = InCombat()
    local seen = refreshSeen
    wipe(seen)
    if not on then
        for _, sl in pairs(slots) do sl.valid = false; SetSlotEnabled(sl, false) end
        for btn in pairs(ownLit) do ownLit[btn] = nil; if own[btn] then own[btn].frame:Hide() end end
        return
    end
    local testing = testUntil > GetTime()
    EachButton(function(btn)
        local name, action, sid = ButtonSpell(btn)

        -- buff procs: one slot per stack rule (any count, or exactly N) for this button's spell
        -- (reused tables and cached key strings: this runs often in combat)
        local want = refreshWant
        wipe(want)
        local groups = name and s.buffs and buffIndex[name]
        if groups then
            for stacks, ids in pairs(groups) do want[SlotKey(btn, name, stacks)] = ids end
        end
        local keys = slotByBtn[btn]
        if keys then
            for oldKey in pairs(keys) do
                if not want[oldKey] then
                    keys[oldKey] = nil
                    if slots[oldKey] then
                        slots[oldKey].valid = false
                        SetSlotEnabled(slots[oldKey], false)
                    end
                end
            end
        end
        for key, ids in pairs(want) do
            local sl = slots[key]
            if not sl then
                if inCombat then
                    pendingSync = true
                    M.stats.deferred = M.stats.deferred + 1
                else
                    sl = MakeSlot(key, btn, name, ids, keyStacks[key])
                end
            end
            if sl then
                sl.valid = true
                SetSlotEnabled(sl, true)
                if not inCombat and not sl.placed then PlaceSlot(sl) end
            end
            keys = keys or {}
            keys[key] = true
        end
        if keys and next(keys) == nil then keys = nil end
        slotByBtn[btn] = keys
        seen[btn] = true

        -- unlocked abilities / test
        local why
        if testing and action and HasActionIn(action) then
            why = "test"
        elseif name and action then
            if (s.reactive and reactiveNames[name]) or (s.execute and executeNames[name]) then
                if Usable(sid) and not (s.hideOnCD and OnCooldown(action)) then
                    why = reactiveNames[name] and "unlocked" or "execute"
                end
            end
        end
        if why then
            local d = OwnDecor(btn)
            if not ownLit[btn] then
                StyleDecor(d, btn)
                d.flashStart = GetTime()
            end
            d.frame:Show()
            ownLit[btn] = why
        elseif ownLit[btn] then
            ownLit[btn] = nil
            own[btn].frame:Hide()
        end
    end)
    -- buttons that disappeared
    for btn, keys in pairs(slotByBtn) do
        if not seen[btn] then
            for key in pairs(keys) do
                if slots[key] then slots[key].valid = false; SetSlotEnabled(slots[key], false) end
            end
            slotByBtn[btn] = nil
        end
    end
    for btn in pairs(ownLit) do
        if not seen[btn] then ownLit[btn] = nil; own[btn].frame:Hide() end
    end
    -- keep the game-played ring animations running (re-started out of combat if one stopped)
    if not inCombat then
        local function KeepPlaying(d)
            if d and d.ag then
                local okP, playing = pcall(d.ag.IsPlaying, d.ag)
                if okP and not IsSecret(playing) and not playing then pcall(d.ag.Play, d.ag) end
            end
        end
        for _, sl in pairs(slots) do if SlotUsable(sl) then KeepPlaying(sl.decor) end end
        for _, d in pairs(own) do KeepPlaying(d) end
    end
    -- slots that went stale in combat get switched off once it's over
    if not inCombat then
        for _, sl in pairs(slots) do
            if not sl.valid then SetSlotEnabled(sl, false) end
        end
    end
end
M._Refresh = Refresh

local queued = false
local function RunQueued()
    queued = false
    local ok, err = pcall(Refresh)
    if not ok then NS.ReportError("Proc Glow", err) end
end
local function RefreshSoon()
    if queued then return end
    queued = true
    C_Timer.After(0.05, RunQueued)
end
M._RefreshSoon = RefreshSoon

----------------------------------------------------------------------
-- Pulse: one driver for every glow, so they all pulse together
----------------------------------------------------------------------
local driver = CreateFrame("Frame")

-- one frame of the animation for every glow
local function Animate(d, show, a, now, st, loopUV, antsUV)
    if not show then
        d.loop:SetAlpha(0); d.ants:SetAlpha(0); d.soft:SetAlpha(0); d.flash:SetAlpha(0)
        for i = 1, 4 do d.edges[i]:SetAlpha(0) end
        d.key:SetAlpha(0)
        return
    end
    local s = S()
    if st == "retail" and d.ag then
        d.loop:SetAlpha(a)                     -- the game animates it
    elseif st == "retail" and loopUV then
        d.loop:SetTexCoord(loopUV[1], loopUV[2], loopUV[3], loopUV[4])
        d.loop:SetAlpha(a)
    else
        d.loop:SetAlpha(0)
    end
    d.ants:SetAlpha(0)
    if st == "simple" then
        local pa = a
        if s.pulse then
            local lo = s.pulseMin or 0.35
            local wave = 0.5 + 0.5 * math.cos(now * math.pi * 2 * (s.pulseSpeed or 1))
            pa = a * (lo + (1 - lo) * wave)
        end
        d.soft:SetAlpha(pa)
        for i = 1, 4 do d.edges[i]:SetAlpha(math.min(1, pa + 0.25)) end
    else
        d.soft:SetAlpha(0)
        for i = 1, 4 do d.edges[i]:SetAlpha(0) end
    end
    -- flash: a bright square that shrinks from twice the button onto it and fades out
    local fs = d.flashStart
    if fs and s.flash and now - fs < FLASH_TIME then
        local p = (now - fs) / FLASH_TIME
        local o = (d.w or 36) * (0.5 * (1 - p))
        Around(d.flash, d.frame, o)
        d.flash:SetAlpha(a * (1 - p))
    else
        d.flash:SetAlpha(0)
        d.flashStart = nil
    end
    d.key:SetAlpha(1)
end

-- one reused table each: these run every frame while something glows
local loopBuf, antsBuf = { 0, 1, 0, 1 }, { 0, 1, 0, 1 }
local function LoopUV(now)
    local art = LoopArt()
    if not art then return nil end
    local i = math.floor((now % LOOP_TIME) / LOOP_TIME * LOOP_FRAMES)
    local col, row = i % LOOP_COLS, math.floor(i / LOOP_COLS)
    local cw, rh = (art.r - art.l) / LOOP_COLS, (art.b - art.t) / LOOP_ROWS
    local l, t = art.l + col * cw, art.t + row * rh
    local uv = loopBuf
    uv[1], uv[2], uv[3], uv[4] = l, l + cw, t, t + rh
    return uv
end

local function AntsUV(now)
    local i = math.floor(now / ANTS_STEP) % ANTS_FRAMES
    local col, row = i % ANTS_COLS, math.floor(i / ANTS_COLS)
    local l, t = col * ANTS_UV, row * ANTS_UV
    local uv = antsBuf
    uv[1], uv[2], uv[3], uv[4] = l, l + ANTS_UV, t, t + ANTS_UV
    return uv
end
M._LoopUV, M._AntsUV = LoopUV, AntsUV

driver:SetScript("OnUpdate", function()
    if not NS.db or next(ownLit) == nil then return end   -- nothing of ours is lit: no work at all
    local s = S()
    local now = GetTime()
    local a = s.opacity or 1
    local st = Style()
    local loopUV = (st == "retail") and LoopUV(now) or nil
    local antsUV = AntsUV(now)
    local combatGate = (not s.onlyCombat) or InCombat() or testUntil > now
    -- buff-proc slots are never touched here (see SlotUsable); only our own frames animate
    for btn in pairs(ownLit) do
        Animate(own[btn], combatGate, a, now, st, loopUV, antsUV)
    end
end)

----------------------------------------------------------------------
-- Life cycle
----------------------------------------------------------------------
function M:Init()
    for _, ev in ipairs({
        "ACTIONBAR_SLOT_CHANGED", "ACTIONBAR_PAGE_CHANGED", "UPDATE_BONUS_ACTIONBAR",
        "UPDATE_SHAPESHIFT_FORM", "SPELL_UPDATE_USABLE", "ACTIONBAR_UPDATE_USABLE",
        "SPELL_UPDATE_COOLDOWN", "ACTIONBAR_UPDATE_COOLDOWN",
        "PLAYER_TARGET_CHANGED", "PLAYER_REGEN_DISABLED",
    }) do NS.On(ev, RefreshSoon) end
    NS.On("UPDATE_BINDINGS", function()
        for _, sl in pairs(slots) do sl.placed = false end
        RefreshSoon()
    end)
    NS.On("UNIT_HEALTH", function(_, unit) if unit == "target" and S().execute then RefreshSoon() end end)
    NS.On("PLAYER_REGEN_ENABLED", function()
        pendingSync = false
        RefreshSoon()
    end)
    NS.On("SPELLS_CHANGED", function() wipe(nameCache); BuildIndex(); RefreshSoon() end)
    NS.On("PLAYER_ENTERING_WORLD", function() BuildIndex(); RefreshSoon() end)
end

function M:Apply()
    BuildIndex()
    for _, sl in pairs(slots) do sl.placed = false; if SlotUsable(sl) then PlaceSlot(sl) end end
    for btn, d in pairs(own) do StyleDecor(d, btn) end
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
    local class = PlayerClass() or "?"
    local nRules = #((NS.ProcData and NS.ProcData[class]) or {})
    local nNames = 0
    for _ in pairs(buffIndex) do nNames = nNames + 1 end
    P(string.format("  class %s: %d buff rules, %d spells that can light up", class, nRules, nNames))
    if container then
        P("  aura container: |cff55ff55ready|r")
    elseif containerErr then
        P("  aura container: |cffff5555" .. containerErr .. "|r  (buff procs can't glow)")
    else
        P("  aura container: not made yet (made when a button holds a spell that can light up)")
    end
    local art = LoopArt()
    P("  style: " .. Style() .. ((S().style == "retail" and not art) and "  (retail ring art not found on this client, using simple)" or "")
        .. (art and string.format("  [ring art %sx%s]", tostring(art.w), tostring(art.h)) or ""))
    local anyD = nil
    for _, sl in pairs(slots) do if sl.decor then anyD = sl.decor; break end end
    if not anyD then for _, d in pairs(own) do anyD = d; break end end
    if anyD then
        P("  ring animation: " .. (anyD.ag and "played by the game (keeps going in combat)" or "stepped by Aimbot UI (fallback)"))
    end
    if M.stats.stackFail then
        P("  |cffff5555stack-count glows unavailable:|r " .. M.stats.stackFail .. "  (those glows are left off)")
    end
    if M.stats.slotFail then
        P("  |cffff5555last slot error:|r " .. M.stats.slotFail
            .. (M.stats.slotBroken and "  (stopped trying until /reload)" or ""))
    end
    local list = {}
    for _, sl in pairs(slots) do
        local shown = "?"
        if sl.frame then
            local ok, v = pcall(sl.frame.IsShown, sl.frame)
            if ok and not IsSecret(v) then shown = v and "SHOWN" or "hidden" elseif ok then shown = "secret" end
        end
        if sl.valid then
            list[#list + 1] = string.format("%s=%s%s(%s)", BtnName(sl.btn), sl.name,
                sl.stacks > 0 and (" at " .. sl.stacks .. " stacks") or "", sl.stackFail and "can't check stacks" or shown)
        end
    end
    table.sort(list)
    P(string.format("  buff slots: %d made, %d in use%s", M.stats.slotsMade, #list,
        M.stats.deferred > 0 and (", " .. M.stats.deferred .. " waited for combat to end") or ""))
    if #list > 0 then P("  " .. table.concat(list, ", ")) end
    local lit = {}
    for btn, why in pairs(ownLit) do lit[#lit + 1] = BtnName(btn) .. "=" .. why end
    P("  unlocked abilities lit now: " .. (#lit > 0 and table.concat(lit, ", ") or "none"))
end

----------------------------------------------------------------------
-- Own rules: "12536 > Arcane Missiles" (buff spell ID, then the spell to light)
----------------------------------------------------------------------
function M.ParseRule(text)
    if type(text) ~= "string" then return nil, "empty" end
    local left, spell = text:match("^(.-)%s*%-?>%s*(.+)$")
    if not left then left, spell = text:match("^(.-)%s*[=:]%s*(.+)$") end
    spell = spell and spell:gsub("^%s+", ""):gsub("%s+$", "")
    local ids = {}
    for n in (left or ""):gmatch("%d+") do ids[#ids + 1] = tonumber(n) end
    if #ids == 0 or not spell or spell == "" then
        return nil, "write it as  BuffID > Spell name  (e.g. 12536 > Arcane Missiles)"
    end
    return ids, spell
end

function M.AddRule(text)
    local ids, spell = M.ParseRule(text)
    if not ids then NS.Print("Proc Glow: " .. tostring(spell)); return false end
    table.insert(S().rules, { ids = ids, spell = spell })
    rulesVersion = rulesVersion + 1
    BuildIndex()
    RefreshSoon()
    return true
end

function M.RemoveRule(n)
    local rules = S().rules
    n = tonumber(n)
    if not n or not rules[n] then return false end
    table.remove(rules, n)
    rulesVersion = rulesVersion + 1
    BuildIndex()
    RefreshSoon()
    return true
end

local function RulesText()
    local r = S().rules or {}
    if #r == 0 then return "No rules of your own yet." end
    local parts = {}
    for i, e in ipairs(r) do
        local ids = {}
        for _, id in ipairs(e.ids or {}) do ids[#ids + 1] = tostring(id) end
        parts[#parts + 1] = string.format("%d.  %s  ->  %s", i, table.concat(ids, ", "), tostring(e.spell))
    end
    return table.concat(parts, "\n")
end

----------------------------------------------------------------------
-- Settings page
----------------------------------------------------------------------
local function Changed()
    for _, sl in pairs(slots) do sl.placed = false; if SlotUsable(sl) then PlaceSlot(sl) end end
    for btn, d in pairs(own) do StyleDecor(d, btn) end
    RefreshSoon()
end

local function Bind(key, after)
    return function() return S()[key] end,
           function(v) S()[key] = v; if after then after() end; Changed() end
end

function M.Build(page)
    page:Section("Where procs come from")
    local g, s = Bind("buffs")
    page:Check("Buff procs (every class)", g, s,
        "Fingers of Frost, Brain Freeze, Hot Streak, Missile Barrage, Shadow Trance, Backlash, Molten Core, "
        .. "The Art of War, Infusion of Light, Sudden Death, Sword and Board, Lock and Load, Surge of Light and more. "
        .. "Works in combat even though the game hides these buffs from addons.")
    g, s = Bind("reactive")
    page:Check("Abilities that unlock after a dodge, block or parry", g, s,
        "Overpower, Revenge, Riposte, Counterattack, Mongoose Bite and Victory Rush.")
    g, s = Bind("execute")
    page:Check("Execute-range abilities (target at low health)", g, s,
        "Execute, Hammer of Wrath and Kill Shot.")
    g, s = Bind("hideOnCD")
    page:Check("No glow on an unlocked ability while it is on cooldown", g, s)
    g, s = Bind("onlyCombat")
    page:Check("Only while in combat (unlocked abilities)", g, s,
        "Buff-proc glows can't be switched on and off at the start of a fight: the game locks them then.")
    g, s = Bind("thirdParty")
    page:Check("Bartender4, Dominos and ElvUI buttons", g, s)

    page:Section("Your own rules", "Light a spell while a buff of your choice is on you")
    page:Note("Type the buff's spell ID (several can be split with commas), then >, then the spell's name. "
        .. "Example:  12536 > Arcane Missiles.  The game only lets this kind of glow follow a buff by its ID. "
        .. "To remove a rule, type its number and press Remove. Changes to buttons happen out of combat.")
    local list = page:Note(RulesText())
    local function Redraw() list:SetText(RulesText()); page:Reflow() end
    page:Input("BuffID > Spell name", function(text) local ok = M.AddRule(text); Redraw(); return ok end, "Add")
    page:Input("Number to remove", function(text)
        local ok = M.RemoveRule(text)
        if not ok then NS.Print("Proc Glow: no rule with that number") end
        Redraw()
        return ok
    end, "Remove")

    page:Section("Look")
    g, s = Bind("style")
    page:Cycle("Style", {
        { "retail", "Retail (the modern proc ring, if this client has it)" },
        { "simple", "Simple glow and border" },
    }, g, s)
    g, s = Bind("flash")
    page:Check("Flash when an ability unlocks (Overpower, Revenge...)", g, s,
        "Buff procs show the ring without the flash: the game won't let a buff-proc glow run code when it appears.")
    g, s = Bind("size")
    page:Slider("Ring size", 0.6, 1.6, 0.05, g, s, function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end)
    g, s = Bind("tint")
    page:Cycle("Color", {
        { "game", "The game's gold" },
        { "custom", "Custom color" },
        { "class", "My class color" },
    }, g, s)
    page:Color("Custom color",
        function() return S().color end,
        function(r, gg, b) local c = S().color; c[1], c[2], c[3] = r, gg, b; Changed() end)
    g, s = Bind("opacity")
    page:Slider("Opacity", 0.2, 1, 0.05, g, s, function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end)
    g, s = Bind("keybind")
    page:Check("Light up the keybind text too", g, s)

    page:Section("Simple style", "Only used with the Simple style")
    g, s = Bind("glow")
    page:Check("Soft glow around the button", g, s)
    g, s = Bind("border")
    page:Check("Thin border", g, s)
    local function Num(v) return string.format("%d", math.floor(v + 0.5)) end
    g, s = Bind("borderSize")
    page:Slider("Border thickness", 1, 5, 1, g, s, Num)
    g, s = Bind("outset")
    page:Slider("Glow reach past the button", 0, 12, 1, g, s, Num)
    g, s = Bind("pulse")
    page:Check("Pulse", g, s)
    g, s = Bind("pulseSpeed")
    page:Slider("Pulses per second", 0.3, 3, 0.1, g, s, function(v) return string.format("%.1f", v) end)
    g, s = Bind("pulseMin")
    page:Slider("Faintest point of the pulse", 0, 0.9, 0.05, g, s, function(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end)

    page:Button("Test: light every button for 5 seconds", function() M:Test() end)
end
