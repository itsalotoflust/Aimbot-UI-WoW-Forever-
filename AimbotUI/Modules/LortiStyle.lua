--[[
  Aimbot UI - Lorti Style
  A port of "Lorti UI Classic" (Lorti, Chordsy, Macumba, Knall, Jozh, Xyz, Arrone,
  Redskin) to the Retail-style frames that WoW Forever uses.

  The original addon targets Classic Era's old frame layout, which Forever does not
  have, so the logic is re-done against the Retail layout. Lorti's real artwork is
  bundled in the media folder and used as-is: gloss borders, outer shadow, pushed /
  hover / checked / flash textures, flat bar texture and class portraits.

  Safety rules this module follows (Midnight-era clients are strict):
    * never writes custom fields onto Blizzard frames (that taints them)
    * never reads health/power numbers, only colors, alpha, textures and fonts
    * creates new frames only out of combat
  Every lookup is guarded: a frame that doesn't exist on this client is skipped
  and listed in "Run diagnostics" instead of causing an error.
]]

local ADDON_NAME, NS = ...

local MEDIA = "Interface\\AddOns\\" .. ADDON_NAME .. "\\media\\"
local TEX = {
    gloss   = MEDIA .. "gloss",
    gloss3  = MEDIA .. "gloss3",
    flash   = MEDIA .. "flash",
    hover   = MEDIA .. "hover",
    pushed  = MEDIA .. "pushed",
    checked = MEDIA .. "checked",
    shadow  = MEDIA .. "outer_shadow",
    back    = MEDIA .. "button_background",
    flat    = MEDIA .. "flat",
    classes = MEDIA .. "classes\\",
}
local CLASS_FILES = {
    DEATHKNIGHT = true, DRUID = true, HUNTER = true, MAGE = true, PALADIN = true,
    PRIEST = true, ROGUE = true, SHAMAN = true, WARLOCK = true, WARRIOR = true,
}

local M = {
    name  = "Lorti Style",
    group = "Style",
    desc  = "The LortiUI look on Forever's frames: glossy dark action buttons with a shadow, "
        .. "darkened unit frames and windows, class colors, class portraits, flat bars and cleaner buffs.",
    defaults = {
        enabled = true,

        -- action bars
        buttons      = true,
        itemRack     = true,               -- 2.42.8: ItemRack's slot buttons get the same look
        gloss        = false,
        shadow       = true,
        slotBack     = true,
        iconCrop     = true,
        borderTint   = { 1, 1, 1, 1 },
        classBorder  = false,
        edge         = true,               -- solid edge that hides stray icon pixels at the corners
        edgeSize     = 2,
        edgeColor    = { 0, 0, 0, 1 },
        hideHotkeys  = false,
        hideMacro    = false,
        hotkeyFont   = 12,
        macroFont    = 12,
        countFont    = 12,
        hideBarArt   = false,
        customText   = false,
        macroColor   = { 1, 1, 1, 1 },
        countColor   = { 1, 1, 1, 1 },

        -- unit frames
        darkFrames   = true,
        frameShade   = 0.12,
        hideNameBg   = true,               -- hide the colored strip behind unit names
        artShade     = 0.35,
        classBars    = false,
        reactionBars = true,
        classPortraits = false,
        flatBars     = false,
        customHealth = false,
        healthColor  = { 0.20, 0.85, 0.30, 1 },
        customMana   = false,
        manaColor    = { 0.30, 0.50, 1.00, 1 },
        hideHit      = true,

        -- buffs / debuffs
        auras        = true,

        -- windows
        darkWindows  = true,

        -- 2.43.0: the game's own damage meter (Blizzard_DamageMeter)
        damageMeter  = true,
        dmShade      = 0.15,               -- brightness of the meter's outer frame (0 = black)
        dmGloss      = true,               -- glossy bars (off: flat); Lorti look only
        dmStyle      = "details",          -- 2.44.0: "details" (flat bars, see-through black) or "lorti"
        dmAlpha      = 0.70,               -- Details look: background opacity

        -- interface
        minimapZoom  = true,
        hideZoomBtns = true,
        hideErrors   = true,
    },
}
NS.RegisterModule("lorti", M)

local function S() return NS.db.mod.lorti end
-- 2.32.0: true when the Frame Style module restyles this unit's frame (Lorti then leaves its
-- bars, portrait and name strip alone)
-- 2.39.0: Easy Frames, while it runs, owns every unit frame it styles (Lorti leaves them alone)
local function EasyFramesOn() return NS.EasyFramesOn and NS.EasyFramesOn() end
M._t_EasyFramesOn = EasyFramesOn
local function Owned(unit)
    if EasyFramesOn() then return true end
    return NS.FrameStyleOwns and NS.FrameStyleOwns(unit)
end

----------------------------------------------------------------------
-- Helpers
----------------------------------------------------------------------
local function Shade(paths, v)
    for _, p in ipairs(paths) do
        local t = NS.Resolve(p)
        if t and t.SetVertexColor then t:SetVertexColor(v, v, v) end
    end
end

local function SetAlphaOf(paths, a)
    for _, p in ipairs(paths) do
        local f = NS.Resolve(p)
        if f and f.SetAlpha then f:SetAlpha(a) end
    end
end

local function ClassColor(unit)
    local class = NS.SafeUnitClass(unit)
    if not class then return end
    if class == "SHAMAN" then return 0, 0.44, 0.87 end   -- Lorti's shaman blue
    local c = RAID_CLASS_COLORS and RAID_CLASS_COLORS[class]
    if c then return c.r, c.g, c.b end
end

local needsCombatPass = false

----------------------------------------------------------------------
-- Action buttons
----------------------------------------------------------------------
local styled  = {}   -- button -> { border, shadow, back }   (local table: no fields on Blizzard frames)
local hooked  = {}   -- button -> true

local function ButtonList()
    local list = {}
    NS.ForEachButton(function(btn) list[#list + 1] = btn end)
    for i = 1, 10 do
        local p = _G["PetActionButton" .. i]; if p then list[#list + 1] = p end
        local s = _G["StanceButton" .. i];    if s then list[#list + 1] = s end
    end
    for i = 1, 2 do
        local p = _G["PossessButton" .. i];   if p then list[#list + 1] = p end
    end
    return list
end

-- The outer shadow, built from eight plain textures (four corners, four edges) cut from the
-- Lorti shadow file. No backdrop template: Blizzard's backdrop code does maths on the frame's
-- size whenever it changes, and on this client an aura icon's size is secret, which made that
-- code error (Backdrop.lua:226 "arithmetic on a secret number", 2.15.1 / 2.16.0). Plain textures
-- just follow their anchors; nothing ever reads the size.
local SHADOW_EDGE = 4.85
-- the shadow file holds 8 strips side by side: left, right, top, bottom, then the 4 corners
local function Strip(i) return (i - 1) / 8, i / 8 end
M._t_shadowParts = {}

local function MakeShadow(btn, anchor)
    if not CreateFrame then return end
    local ok, sh = pcall(CreateFrame, "Frame", nil, btn)
    if not ok or not sh then return end
    anchor = anchor or btn
    local e = SHADOW_EDGE
    sh:EnableMouse(false)
    sh:SetPoint("TOPLEFT", anchor, "TOPLEFT", -4, 4)
    sh:SetPoint("BOTTOMRIGHT", anchor, "BOTTOMRIGHT", 4, -4)
    sh:SetFrameLevel(math.max(0, btn:GetFrameLevel() - 1))
    local parts = {}
    local function Part(strip)
        local t = sh:CreateTexture(nil, "BACKGROUND")
        t:SetTexture(TEX.shadow)
        t:SetVertexColor(0.05, 0.05, 0.05, 1)
        parts[#parts + 1] = t
        return t, Strip(strip)
    end
    -- corners
    local function Corner(strip, point)
        local t, x0, x1 = Part(strip)
        t:SetSize(e, e)
        t:SetPoint(point, sh, point, 0, 0)
        t:SetTexCoord(x0, x1, 0, 1)
    end
    Corner(5, "TOPLEFT"); Corner(6, "TOPRIGHT"); Corner(7, "BOTTOMLEFT"); Corner(8, "BOTTOMRIGHT")
    -- left / right edges: the strips stand upright as stored
    local l, lx0, lx1 = Part(1)
    l:SetWidth(e); l:SetPoint("TOPLEFT", sh, "TOPLEFT", 0, -e); l:SetPoint("BOTTOMLEFT", sh, "BOTTOMLEFT", 0, e)
    l:SetTexCoord(lx0, lx1, 0, 1)
    local r, rx0, rx1 = Part(2)
    r:SetWidth(e); r:SetPoint("TOPRIGHT", sh, "TOPRIGHT", 0, -e); r:SetPoint("BOTTOMRIGHT", sh, "BOTTOMRIGHT", 0, e)
    r:SetTexCoord(rx0, rx1, 0, 1)
    -- top / bottom edges: the strips are stored upright, so they are turned on their side
    local t, tx0, tx1 = Part(3)
    t:SetHeight(e); t:SetPoint("TOPLEFT", sh, "TOPLEFT", e, 0); t:SetPoint("TOPRIGHT", sh, "TOPRIGHT", -e, 0)
    t:SetTexCoord(tx0, 1, tx1, 1, tx0, 0, tx1, 0)
    local bt, bx0, bx1 = Part(4)
    bt:SetHeight(e); bt:SetPoint("BOTTOMLEFT", sh, "BOTTOMLEFT", e, 0); bt:SetPoint("BOTTOMRIGHT", sh, "BOTTOMRIGHT", -e, 0)
    bt:SetTexCoord(bx0, 1, bx1, 1, bx0, 0, bx1, 0)
    M._t_shadowParts[sh] = parts
    return sh
end

-- extra (other addons' buttons): { on = <bool>, icon = <texture>, hide = { <textures to fade> } }
local function StyleButton(btn, extra)
    local s = S()
    local on = s.enabled and s.buttons and true or false
    if extra and extra.on ~= nil then on = extra.on and true or false end
    local st = styled[btn]

    if not st then
        if not on then return end
        if InCombatLockdown() then needsCombatPass = true; return end
        st = {}
        styled[btn] = st
        st.border = btn:CreateTexture(nil, "ARTWORK", nil, 3)
        st.border:SetAllPoints(btn)
        st.back = btn:CreateTexture(nil, "BACKGROUND", nil, -8)
        st.back:SetAllPoints(btn)
        st.back:SetTexture(TEX.back)
        st.shadow = MakeShadow(btn)
        -- Solid frame on top of the gloss. The gloss art has see-through corners, so
        -- the corner pixels of the icon (often bright) peeked out as white/colored dots.
        st.edges = {}
        for i = 1, 4 do
            local e = btn:CreateTexture(nil, "ARTWORK", nil, 5)
            e:SetColorTexture(0, 0, 0, 1)
            st.edges[i] = e
        end
    end

    -- Lorti border + slot background + outer shadow
    st.border:SetTexture(s.gloss and TEX.gloss3 or TEX.gloss)
    st.border:SetTexCoord(0, 1, 0, 1)
    local r, g, b, a = s.borderTint[1], s.borderTint[2], s.borderTint[3], s.borderTint[4] or 1
    if s.classBorder then
        local cr, cg, cb = ClassColor("player")
        if cr then r, g, b = cr, cg, cb end
    end
    st.border:SetVertexColor(r, g, b, a)
    st.border:SetShown(on)
    st.back:SetShown(on and s.slotBack and true or false)

    -- solid edge: top, bottom, left, right
    do
        local show = on and s.edge and true or false
        local sz = math.max(1, s.edgeSize or 2)
        local c = s.edgeColor or { 0, 0, 0, 1 }
        local e = st.edges
        if e then
            e[1]:ClearAllPoints(); e[1]:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, 0); e[1]:SetPoint("TOPRIGHT", btn, "TOPRIGHT", 0, 0); e[1]:SetHeight(sz)
            e[2]:ClearAllPoints(); e[2]:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 0, 0); e[2]:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 0, 0); e[2]:SetHeight(sz)
            e[3]:ClearAllPoints(); e[3]:SetPoint("TOPLEFT", btn, "TOPLEFT", 0, 0); e[3]:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 0, 0); e[3]:SetWidth(sz)
            e[4]:ClearAllPoints(); e[4]:SetPoint("TOPRIGHT", btn, "TOPRIGHT", 0, 0); e[4]:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", 0, 0); e[4]:SetWidth(sz)
            for i = 1, 4 do
                e[i]:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
                e[i]:SetShown(show)
            end
        end
    end
    st.back:SetVertexColor(0.2, 0.2, 0.2, 0.55)
    if st.shadow then st.shadow:SetShown(on and s.shadow and true or false) end

    -- Blizzard's own button art
    local nt = btn.NormalTexture or (btn.GetNormalTexture and btn:GetNormalTexture())
    if nt and nt.SetAlpha then nt:SetAlpha(on and 0 or 1) end
    for _, key in ipairs({ "SlotBackground", "SlotArt", "FlyoutBorder", "FlyoutBorderShadow" }) do
        local part = btn[key]
        if part and part.SetAlpha then part:SetAlpha(on and 0 or 1) end
    end
    if extra and extra.hide then
        for _, part in ipairs(extra.hide) do
            if type(part) == "table" and part.SetAlpha then pcall(part.SetAlpha, part, on and 0 or 1) end
        end
    end

    -- icon: square crop, no rounded mask
    local icon = (extra and extra.icon) or btn.icon or btn.Icon
    if icon and icon.SetTexCoord then
        local crop = on and s.iconCrop
        if crop then icon:SetTexCoord(0.1, 0.9, 0.1, 0.9) else icon:SetTexCoord(0, 1, 0, 1) end
        if btn.IconMask and icon.RemoveMaskTexture and icon.AddMaskTexture then
            if on then pcall(icon.RemoveMaskTexture, icon, btn.IconMask)
            else pcall(icon.AddMaskTexture, icon, btn.IconMask) end
        end
    end

    -- Lorti's pushed / hover / checked / flash textures
    if on then
        local pt = btn.GetPushedTexture and btn:GetPushedTexture()
        if pt and pt.SetTexture then pt:SetTexture(TEX.pushed); pt:SetAllPoints(btn) end
        local ht = btn.GetHighlightTexture and btn:GetHighlightTexture()
        if ht and ht.SetTexture then ht:SetTexture(TEX.hover); ht:SetAllPoints(btn); ht:SetBlendMode("ADD") end
        local ct = btn.GetCheckedTexture and btn:GetCheckedTexture()
        if ct and ct.SetTexture then ct:SetTexture(TEX.checked); ct:SetAllPoints(btn) end
        if btn.Flash and btn.Flash.SetTexture then btn.Flash:SetTexture(TEX.flash) end
    end

    -- text
    local hk = btn.HotKey
    if hk and hk.SetAlpha then
        hk:SetAlpha((on and s.hideHotkeys) and 0 or 1)
        if on and not s.hideHotkeys then
            hk:SetFont(STANDARD_TEXT_FONT, s.hotkeyFont, "OUTLINE")
            hk:ClearAllPoints()
            hk:SetPoint("TOPRIGHT", btn, "TOPRIGHT", -1, -3)
            hk:SetPoint("TOPLEFT", btn, "TOPLEFT", 1, -3)
            hk:SetJustifyH("RIGHT")
        end
    end
    local nm = btn.Name
    if nm and nm.SetAlpha then
        nm:SetAlpha((on and s.hideMacro) and 0 or 1)
        if on and not s.hideMacro then
            nm:SetFont(STANDARD_TEXT_FONT, s.macroFont, "OUTLINE")
            local mc = s.customText and s.macroColor or { 1, 1, 1 }
            nm:SetTextColor(mc[1], mc[2], mc[3])
            nm:ClearAllPoints()
            nm:SetPoint("BOTTOMLEFT", btn, "BOTTOMLEFT", 1, 1)
            nm:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
        end
    end
    local co = btn.Count
    if co and co.SetFont and on then
        co:SetFont(STANDARD_TEXT_FONT, s.countFont, "OUTLINE")
        local cc = s.customText and s.countColor or { 1, 1, 1 }
        co:SetTextColor(cc[1], cc[2], cc[3])
        co:ClearAllPoints()
        co:SetPoint("BOTTOMRIGHT", btn, "BOTTOMRIGHT", -1, 1)
    end
end

local function HookButton(btn)
    if hooked[btn] then return end
    hooked[btn] = true
    -- Blizzard re-applies its art from these; re-skin right after.
    for _, method in ipairs({ "UpdateButtonArt", "UpdateHotkeys" }) do
        if type(btn[method]) == "function" then
            pcall(hooksecurefunc, btn, method, function() StyleButton(btn) end)
        end
    end
end

----------------------------------------------------------------------
-- 2.42.8: ItemRack's slot buttons (ItemRackButton0 - 30), by the region names the game reports for
-- them (/fstack: <name>ItemRackIcon, <name>Border, <name>NormalTexture); no ItemRack code read.
-- Same Lorti look as the action buttons, with ItemRack's red border and slot art faded out. Left to
-- Masque when Masque is loaded (ItemRack skins itself through it).
----------------------------------------------------------------------
local ITEMRACK_MAX = 30
local function MasqueLoaded()
    local f = (C_AddOns and C_AddOns.IsAddOnLoaded) or _G.IsAddOnLoaded
    return (f and f("Masque")) and true or false
end
M._t_itemRackSeen = 0

local function ApplyItemRack()
    local s = S()
    local on = (s.enabled and s.buttons and s.itemRack and not MasqueLoaded()) and true or false
    local n = 0
    for i = 0, ITEMRACK_MAX do
        local name = "ItemRackButton" .. i
        local btn = rawget(_G, name)
        if type(btn) == "table" and btn.CreateTexture and (on or styled[btn]) then
            StyleButton(btn, {
                on = on,
                icon = rawget(_G, name .. "ItemRackIcon") or rawget(_G, name .. "Icon"),
                hide = { rawget(_G, name .. "Border"), rawget(_G, name .. "NormalTexture") },
            })
            n = n + 1
        end
    end
    M._t_itemRackSeen = n
    return n
end
M._t_ApplyItemRack = ApplyItemRack

local function ApplyButtons()
    for _, btn in ipairs(ButtonList()) do
        StyleButton(btn)
        if styled[btn] then HookButton(btn) end
    end
    ApplyItemRack()
end

----------------------------------------------------------------------
-- Action bar background / gryphons
----------------------------------------------------------------------
local BAR_ART = {
    "MainActionBar.BorderArt", "MainMenuBar.BorderArt",
    "MainActionBar.Background", "MainMenuBar.Background",
    "MainActionBar.EndCaps", "MainMenuBar.EndCaps",
    "MainMenuBarLeftEndCap", "MainMenuBarRightEndCap",
    "StanceBar.Background", "PetActionBar.Background",
}

local function ApplyBarArt()
    local s = S()
    SetAlphaOf(BAR_ART, (s.enabled and s.hideBarArt) and 0 or 1)
end

----------------------------------------------------------------------
-- Unit frames: dark art
----------------------------------------------------------------------
local FRAME_ART = {
    "PlayerFrame.PlayerFrameContainer.FrameTexture",
    "PlayerFrame.PlayerFrameContainer.VehicleFrameTexture",
    "PlayerFrame.PlayerFrameContainer.AlternatePowerFrameTexture",
    "PlayerFrameTexture",
    "TargetFrame.TargetFrameContainer.FrameTexture",
    "TargetFrameTextureFrameTexture",
    "FocusFrame.TargetFrameContainer.FrameTexture",
    "FocusFrameTextureFrameTexture",
    "PetFrameTexture", "PetFrame.FrameTexture",
    "TargetFrameToT.FrameTexture", "TargetFrame.totFrame.FrameTexture",
    "FocusFrameToT.FrameTexture", "FocusFrame.totFrame.FrameTexture",
}
local OTHER_ART = {
    "MainActionBar.BorderArt", "MainMenuBar.BorderArt",
    "MinimapCompassTexture", "MinimapCluster.BorderTop",
}

-- The colored strip behind the unit name (hostile red, neutral yellow, friendly green).
-- Hidden with SetAlpha(0) so the game can keep updating it; alpha 1 puts it back.
local NAME_BG = {
    "TargetFrame.TargetFrameContent.TargetFrameContentMain.ReputationColor",
    "FocusFrame.TargetFrameContent.TargetFrameContentMain.ReputationColor",
    "PlayerFrame.PlayerFrameContent.PlayerFrameContentMain.ReputationColor",
    -- 2.34.1: classic names of the same strip
    "TargetFrameNameBackground", "FocusFrameNameBackground",
}

local function NameBgUnit(p)
    if p:find("^Target") then return "target" end
    if p:find("^Player") then return "player" end
    return nil
end

-- 0 when the strip should be hidden: Lorti's switch, or Frame Style restyling that frame
local function NameBgAlpha(unit)
    local s = S()
    if unit and Owned(unit) then return 0 end
    return (s.enabled and s.hideNameBg) and 0 or 1
end
M._t_NameBgAlpha = NameBgAlpha

-- 2.34.1: the game colours and shows the strip again when a target is picked (and on faction
-- changes), and can fade it in. Post-hooks on the strip itself hide it again at once, instead
-- of waiting for the next refresh. Our own SetAlpha call is guarded so it doesn't loop.
local nameBgHooked = {}
local nameBgForcing = false
local function EnforceNameBg(t, unit)
    if nameBgForcing or EasyFramesOn() then return end
    local want = NameBgAlpha(unit)
    if want ~= 0 then return end            -- shown: leave the game's own alpha alone
    nameBgForcing = true
    pcall(t.SetAlpha, t, 0)
    nameBgForcing = false
end
M._t_EnforceNameBg = EnforceNameBg

local function HookNameBg(t, unit)
    if nameBgHooked[t] then return end
    nameBgHooked[t] = true
    for _, method in ipairs({ "Show", "SetShown", "SetVertexColor", "SetAlpha", "SetColorTexture" }) do
        if type(t[method]) == "function" then
            pcall(hooksecurefunc, t, method, function(self) EnforceNameBg(self, unit) end)
        end
    end
end

local function ApplyNameBg()
    for _, p in ipairs(NAME_BG) do
        local t = NS.Resolve(p)
        local unit = NameBgUnit(p)
        if t and t.SetAlpha then
            HookNameBg(t, unit)
            -- Frame Style hides it itself when it owns the frame; otherwise Lorti's switch decides
            if not (unit and Owned(unit)) then
                nameBgForcing = true
                pcall(t.SetAlpha, t, NameBgAlpha(unit))
                nameBgForcing = false
            end
        end
    end
end
M._t_ApplyNameBg = ApplyNameBg

local function ApplyFrameArt()
    local s = S()
    local dark = s.enabled and s.darkFrames
    -- Easy Frames colours this art itself (frame border brightness / colour)
    if not EasyFramesOn() then Shade(FRAME_ART, dark and s.frameShade or 1) end
    Shade(OTHER_ART, dark and s.artShade or 1)
end

----------------------------------------------------------------------
-- Unit frames: bar colors, flat bars
----------------------------------------------------------------------
local HEALTH_BARS = {
    { unit = "player", paths = {
        "PlayerFrame.PlayerFrameContent.PlayerFrameContentMain.HealthBarsContainer.HealthBar",
        "PlayerFrameHealthBar" } },
    { unit = "target", paths = {
        "TargetFrame.TargetFrameContent.TargetFrameContentMain.HealthBarsContainer.HealthBar",
        "TargetFrameHealthBar" } },
    { unit = "focus", paths = {
        "FocusFrame.TargetFrameContent.TargetFrameContentMain.HealthBarsContainer.HealthBar",
        "FocusFrameHealthBar" } },
    { unit = "targettarget", paths = {
        "TargetFrameToT.HealthBar", "TargetFrame.totFrame.HealthBar", "TargetFrameToTHealthBar" } },
    { unit = "pet", paths = { "PetFrame.HealthBar", "PetFrameHealthBar" } },
}
local MANA_BARS = {
    { unit = "player", paths = {
        "PlayerFrame.PlayerFrameContent.PlayerFrameContentMain.ManaBarArea.ManaBar",
        "PlayerFrameManaBar" } },
    { unit = "target", paths = {
        "TargetFrame.TargetFrameContent.TargetFrameContentMain.ManaBar",
        "TargetFrame.TargetFrameContent.TargetFrameContentMain.ManaBarArea.ManaBar",
        "TargetFrameManaBar" } },
    { unit = "focus", paths = {
        "FocusFrame.TargetFrameContent.TargetFrameContentMain.ManaBar",
        "FocusFrame.TargetFrameContent.TargetFrameContentMain.ManaBarArea.ManaBar",
        "FocusFrameManaBar" } },
    { unit = "pet", paths = { "PetFrame.ManaBar", "PetFrameManaBar" } },
}

local barInfo = {}      -- statusbar -> { unit, kind }   (local table: nothing written to Blizzard frames)
local barHooked = {}

-- Lorti's colour(): class color, tap-denied gray, or reaction green / yellow / red.
local function HealthColor(unit)
    local s = S()
    local T = NS.UnitTruth
    if not T(UnitExists, unit) then return end
    if s.classBars and T(UnitIsPlayer, unit) then
        local r, g, b = ClassColor(unit)
        if r then return r, g, b end
    end
    if T(UnitPlayerControlled, unit) == false and T(UnitIsTapDenied, unit) then
        return 0.5, 0.5, 0.5
    end
    if s.reactionBars then
        local r, g = UnitSelectionColor(unit)
        if r == nil or g == nil or NS.IsSecret(r) or NS.IsSecret(g) then return end
        if r == 0 then return 0, 1, 0 end
        if g == 0 then return 1, 0, 0 end
        return 1, 1, 0
    end
end

local function ManaColor(unit)
    local _, token = UnitPowerType(unit)
    local info = token and PowerBarColor and PowerBarColor[token]
    if info then return info.r, info.g, info.b end
end

local function Recolor(bar, info)
    local s = S()
    if not s.enabled then return end
    if Owned(info.unit) then return end     -- 2.32.0: Frame Style colours this frame
    if info.kind == "health" then
        if s.customHealth then
            local c = s.healthColor
            bar:SetStatusBarColor(c[1], c[2], c[3])
        elseif s.classBars or s.reactionBars then
            local r, g, b = HealthColor(info.unit)
            if r then bar:SetStatusBarColor(r, g, b) end
        end
    elseif s.customMana then
        local c = s.manaColor
        bar:SetStatusBarColor(c[1], c[2], c[3])
    elseif s.flatBars then
        local r, g, b = ManaColor(info.unit)
        if r then bar:SetStatusBarColor(r, g, b) end
    end
end

local function SetFlat(bar, on)
    if not on then return end
    bar:SetStatusBarTexture(TEX.flat)
    local tex = bar.GetStatusBarTexture and bar:GetStatusBarTexture()
    local mask = bar.Mask or bar.HealthBarMask or bar.ManaBarMask
    if tex and mask and tex.AddMaskTexture then pcall(tex.AddMaskTexture, tex, mask) end
end

local function ApplyBarList(list, kind)
    local s = S()
    for _, entry in ipairs(list) do
        local bar = NS.ResolveFirst(entry.paths)
        if bar and bar.SetStatusBarColor then
            barInfo[bar] = { unit = entry.unit, kind = kind }
            if not barHooked[bar] and bar.HookScript then
                barHooked[bar] = true
                -- value arguments may be secret values; the handler ignores them.
                pcall(bar.HookScript, bar, "OnValueChanged", function()
                    local info = barInfo[bar]
                    if info then pcall(Recolor, bar, info) end
                end)
            end
            if s.enabled and s.flatBars and not Owned(entry.unit) then SetFlat(bar, true) end
            Recolor(bar, barInfo[bar])
        end
    end
end

local function ApplyBars()
    ApplyBarList(HEALTH_BARS, "health")
    ApplyBarList(MANA_BARS, "mana")
    -- NEVER call Blizzard's own UnitFrameHealthBar_Update (or any other Blizzard Lua function)
    -- from here to "repaint" the bars. Code that runs from an addon is tainted, and a tainted
    -- call leaves the health bar's stored values tainted for good: every later health update
    -- then fails with "attempt to compare a secret number value (execution tainted by ...)".
    -- When the color options are turned off, Blizzard's colors come back on the next /reload.
end

----------------------------------------------------------------------
-- Class portraits (target / focus, like Lorti: player and pet keep their own)
----------------------------------------------------------------------
local PORTRAITS = {
    { unit = "target", paths = { "TargetFrame.TargetFrameContainer.Portrait", "TargetFramePortrait" } },
    { unit = "focus",  paths = { "FocusFrame.TargetFrameContainer.Portrait",  "FocusFramePortrait" } },
}

local function ClassPortrait(tex, unit)
    if not (tex and tex.SetTexture) then return end
    -- nil when the game hides the unit's class (e.g. just after leaving a group): the game's own
    -- portrait stays until it can be read again
    local class = NS.SafeUnitClass(unit, true)
    if class and CLASS_FILES[class] then
        tex:SetTexture(TEX.classes .. class)
        tex:SetTexCoord(0, 1, 0, 1)
    end
end

local function ApplyPortraits()
    local s = S()
    for _, entry in ipairs(PORTRAITS) do
        local tex = NS.ResolveFirst(entry.paths)
        if tex and not Owned(entry.unit) then
            if s.enabled and s.classPortraits then
                ClassPortrait(tex, entry.unit)
            elseif SetPortraitTexture then
                pcall(SetPortraitTexture, tex, entry.unit)
            end
        end
    end
end

----------------------------------------------------------------------
-- Player hit indicator (the floating damage numbers on the portrait)
----------------------------------------------------------------------
local HIT_FRAMES = {
    "PlayerFrame.PlayerFrameContent.PlayerFrameContentMain.HitIndicator",
    "PlayerHitIndicator", "PetHitIndicator",
}
local hitHooked = {}

local function ApplyHit()
    local s = S()
    for _, path in ipairs(HIT_FRAMES) do
        local f = NS.Resolve(path)
        if f and f.Hide and f.Show then
            if not hitHooked[f] then
                hitHooked[f] = true
                pcall(hooksecurefunc, f, "Show", function(self)
                    local ss = S()
                    if ss.enabled and ss.hideHit and not EasyFramesOn() then self:Hide() end
                end)
            end
            -- Easy Frames has its own "Show hit indicator" switch for these
            if s.enabled and s.hideHit and not EasyFramesOn() then f:Hide() end
        end
    end
end

----------------------------------------------------------------------
-- Buffs / debuffs
----------------------------------------------------------------------
local function IsSecret(v) return NS.IsSecret(v) end
local auraStyled = {}
M.auraStats = { skinned = 0, skipped = 0, shown = 0 }

-- The icon texture of an aura button, or nil (the empty slots and private-aura anchors in the
-- game's aura rows have no icon; they never get a border).
local function AuraIcon(btn)
    local icon = btn.Icon or btn.icon
    if type(icon) == "table" and icon.GetTexture and icon.SetTexCoord then return icon end
end

-- True when the slot really shows an aura right now.
local function AuraPresent(btn, icon)
    local okB, shownB = pcall(btn.IsShown, btn)
    if not okB or IsSecret(shownB) or not shownB then return false end
    local okI, shownI = pcall(icon.IsShown, icon)
    if okI and not IsSecret(shownI) and not shownI then return false end
    local okT, tex = pcall(icon.GetTexture, icon)
    if not okT then return false end
    if IsSecret(tex) then return true end
    return tex ~= nil and tex ~= "" and tex ~= 0
end

local function SkinAura(btn, isDebuff)
    if not btn or not btn.CreateTexture then return end
    local icon = AuraIcon(btn)
    local s = S()
    local st = auraStyled[btn]
    if not st then
        if not icon then M.auraStats.skipped = M.auraStats.skipped + 1; return end
        if not (s.enabled and s.auras) then return end
        if InCombatLockdown() then needsCombatPass = true; return end
        st = {}
        auraStyled[btn] = st
        M.auraStats.skinned = M.auraStats.skinned + 1
        -- Borders sit on the icon itself, not the whole button (the button also holds the
        -- duration text, so a border on it ended up too big and off to one side).
        if not isDebuff then
            st.border = btn:CreateTexture(nil, "ARTWORK", nil, 3)
            st.border:SetPoint("TOPLEFT", icon, "TOPLEFT", 0, 0)
            st.border:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", 0, 0)
            st.border:SetTexture(TEX.gloss)
            st.border:SetVertexColor(0.4, 0.35, 0.35)
        end
        st.shadow = MakeShadow(btn, icon)
    end
    local on = (s.enabled and s.auras) and AuraPresent(btn, icon) or false
    if on then M.auraStats.shown = M.auraStats.shown + 1 end
    if st.border then st.border:SetShown(on and true or false) end
    if st.shadow then st.shadow:SetShown(on and s.shadow and true or false) end
    if s.enabled and s.auras then icon:SetTexCoord(0.1, 0.9, 0.1, 0.9) else icon:SetTexCoord(0, 1, 0, 1) end
end
M._t_SkinAura = SkinAura
M._t_ApplyBarList = function(...) return ApplyBarList(...) end
M._t_MANA_BARS = MANA_BARS
M._t_MakeShadow = MakeShadow
M._t_auraStyled = auraStyled

local function SkinFrameAuras(frame, isDebuff)
    local list = frame and frame.auraFrames
    if type(list) == "table" then
        for _, btn in ipairs(list) do SkinAura(btn, isDebuff) end
    end
end

local function SkinUnitAuras(unitFrame)
    local pools = unitFrame and unitFrame.auraPools
    if pools and pools.EnumerateActive then
        for obj in pools:EnumerateActive() do
            if type(obj) == "table" and obj.CreateTexture then
                local isDebuff = (obj.DebuffBorder ~= nil) or (obj.Border ~= nil and obj.Symbol ~= nil)
                SkinAura(obj, isDebuff)
            end
        end
    end
end

local function ApplyAuras()
    M.auraStats.shown = 0
    SkinFrameAuras(BuffFrame, false)
    SkinFrameAuras(DebuffFrame, true)
    SkinUnitAuras(TargetFrame)
    SkinUnitAuras(FocusFrame)
end

----------------------------------------------------------------------
-- Windows (Lorti darkens the Blizzard windows too)
----------------------------------------------------------------------
local WINDOWS = {
    "CharacterFrame", "PlayerSpellsFrame", "SpellBookFrame", "TalentFrame", "QuestFrame",
    "GossipFrame", "MerchantFrame", "MailFrame", "FriendsFrame", "CommunitiesFrame",
    "PVEFrame", "WorldMapFrame", "CollectionsJournal", "AchievementFrame", "GameMenuFrame",
    "ChatConfigFrame", "HelpFrame", "TradeFrame", "TaxiFrame", "BankFrame", "LootFrame",
    "ProfessionsFrame", "InspectFrame", "MacroFrame", "AddonList", "TabardFrame",
    "ContainerFrameCombinedBags", "ContainerFrame1", "ContainerFrame2", "ContainerFrame3",
    "ContainerFrame4", "ContainerFrame5", "ContainerFrame6", "ClassTrainerFrame",
    "TradeSkillFrame", "CraftFrame", "ItemTextFrame", "StackSplitFrame", "DressUpFrame",
}

local function ShadeRegions(owner, v)
    if not (owner and owner.GetRegions) then return end
    for _, region in ipairs({ owner:GetRegions() }) do
        if region and region.SetVertexColor and region.IsObjectType and region:IsObjectType("Texture") then
            region:SetVertexColor(v, v, v)
        end
    end
end

local function ApplyWindows()
    local s = S()
    local v = (s.enabled and s.darkWindows) and s.artShade or 1
    for _, name in ipairs(WINDOWS) do
        local f = _G[name]
        if f then
            if f.NineSlice then ShadeRegions(f.NineSlice, v) end
            if f.TopTileStreaks and f.TopTileStreaks.SetVertexColor then f.TopTileStreaks:SetVertexColor(v, v, v) end
            if f.Border then ShadeRegions(f.Border, v) end
        end
    end
end

----------------------------------------------------------------------
-- Damage meter (2.43.0): the game's own meter, Blizzard_DamageMeter, in the Lorti look:
-- a dark grey frame around each window, a dark title bar with a near-black line under it,
-- and every player row with a glossy bar, a near-black background and a dark 1 px border.
-- Method calls and our own textures only; nothing is written on the game's frames. The
-- meter draws its rows from a pool as it scrolls, so new rows are picked up on a short timer.
-- Values on the rows may be secret: they are never read, only the look changes.
----------------------------------------------------------------------
local DM_BAR_GLOSS = "Interface\\TargetingFrame\\UI-StatusBar"
local DM_BAR_FLAT  = "Interface\\Buttons\\WHITE8X8"
local dmWin, dmBar, dmHidden = {}, {}, {}      -- our pieces per window / bar; regions we hid (and their alpha)
M.dmStats = { windows = 0, bars = 0, hidden = 0 }

local function DmOn() local s = S(); return s.enabled and s.damageMeter end
local function DmDetails() return S().dmStyle ~= "lorti" end
M._t_DmDetails = DmDetails

local function Num(v) if type(v) == "number" and not NS.IsSecret(v) then return v end end

local function IsTex(r)
    if not (r and r.IsObjectType) then return false end
    local ok, t = pcall(r.IsObjectType, r, "Texture")
    local okM, m = pcall(r.IsObjectType, r, "MaskTexture")
    return ok and t and not (okM and m)
end

-- hide a game texture (remembering its alpha), or give it back
local function HideRegion(r, hide)
    if hide then
        if dmHidden[r] == nil then
            local okA, a = pcall(r.GetAlpha, r)
            dmHidden[r] = Num(okA and a) or 1
        end
        pcall(r.SetAlpha, r, 0)
    elseif dmHidden[r] ~= nil then
        pcall(r.SetAlpha, r, dmHidden[r])
        dmHidden[r] = nil
    end
end

-- background-like textures of a frame (wide or large ones); small square ones (icons, arrows) stay
local function SweepWide(f, hide, keep)
    if not (f and f.GetRegions) then return end
    local okR, regions = pcall(function() return { f:GetRegions() } end)
    if not okR then return end
    for _, r in ipairs(regions) do
        if IsTex(r) and not (keep and keep[r]) then
            local okW, w, h = pcall(r.GetSize, r)
            w, h = Num(okW and w), Num(okW and h)
            if w and h and ((w >= 30 and w >= h * 2) or (w >= 60 and h >= 60)) then HideRegion(r, hide) end
        end
    end
end
M._t_SweepWide = SweepWide

local function Edges(holder, list, size)
    for i = 1, 4 do list[i] = list[i] or holder:CreateTexture(nil, "OVERLAY", nil, 7) end
    local e = list
    for i = 1, 4 do e[i]:ClearAllPoints() end
    e[1]:SetPoint("TOPLEFT", holder, "TOPLEFT", -size, size); e[1]:SetPoint("TOPRIGHT", holder, "TOPRIGHT", size, size); e[1]:SetHeight(size)
    e[2]:SetPoint("BOTTOMLEFT", holder, "BOTTOMLEFT", -size, -size); e[2]:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", size, -size); e[2]:SetHeight(size)
    e[3]:SetPoint("TOPLEFT", holder, "TOPLEFT", -size, 0); e[3]:SetPoint("BOTTOMLEFT", holder, "BOTTOMLEFT", -size, 0); e[3]:SetWidth(size)
    e[4]:SetPoint("TOPRIGHT", holder, "TOPRIGHT", size, 0); e[4]:SetPoint("BOTTOMRIGHT", holder, "BOTTOMRIGHT", size, 0); e[4]:SetWidth(size)
    return e
end

local dmForcing = false
local function DmBarTexture(bar)
    local tex = (S().dmGloss and not DmDetails()) and DM_BAR_GLOSS or DM_BAR_FLAT
    dmForcing = true
    pcall(bar.SetStatusBarTexture, bar, tex)
    dmForcing = false
end

local function SkinDmBar(bar)
    local on = DmOn()
    local d = dmBar[bar]
    if not d then
        if not on then return end
        d = { edges = {} }
        dmBar[bar] = d
        local okB, bg = pcall(bar.CreateTexture, bar, nil, "BACKGROUND", nil, -8)
        if okB and bg then d.bg = bg; bg:SetAllPoints(bar) end
        d.holder = CreateFrame("Frame", nil, bar)
        d.holder:SetAllPoints(bar)
        d.holder:SetFrameLevel((Num(bar:GetFrameLevel()) or 1) + 2)
        -- Details look: a faint light sheen over the filled part, fading out downwards
        local okS, sheen = pcall(d.holder.CreateTexture, d.holder, nil, "ARTWORK", nil, 0)
        if okS and sheen then
            d.sheen = sheen
            sheen:SetTexture(DM_BAR_FLAT)
            local fill0 = bar.GetStatusBarTexture and bar:GetStatusBarTexture()
            if fill0 then sheen:SetAllPoints(fill0) else sheen:SetAllPoints(bar) end
            local okG = CreateColor and pcall(sheen.SetGradient, sheen, "VERTICAL",
                CreateColor(1, 1, 1, 0), CreateColor(1, 1, 1, 0.14))
            if not okG then sheen:SetColorTexture(1, 1, 1, 0.06) end
        end
        -- the game puts its own bar texture back: ours again straight after
        pcall(hooksecurefunc, bar, "SetStatusBarTexture", function(self)
            if not dmForcing and DmOn() and dmBar[self] then DmBarTexture(self) end
        end)
        M.dmStats.bars = M.dmStats.bars + 1
    end
    local det = DmDetails()
    if d.bg then
        if det then d.bg:SetColorTexture(0, 0, 0, 0.35) else d.bg:SetColorTexture(0.02, 0.02, 0.02, 1) end
        d.bg:SetShown(on)
    end
    d.holder:SetShown(on)
    if d.sheen then d.sheen:SetShown(on and det) end
    if on then
        Edges(d.holder, d.edges, 1)
        for i = 1, 4 do
            d.edges[i]:SetColorTexture(0.10, 0.10, 0.10, 1)
            d.edges[i]:SetShown(not det)                -- Details: no border around the rows
        end
        DmBarTexture(bar)
    end
    -- the bar's own dark background and its shadow edge, by name: their sizes can't be read
    -- (they come back as nothing), so the size rule below misses them
    for _, k in ipairs({ "Background", "BackgroundEdge" }) do
        local r = bar[k]
        if r and r ~= d.bg and IsTex(r) then HideRegion(r, on) end
    end
    -- other background textures of the bar and the row (wide or large ones)
    local keep = { [d.bg or 0] = true }
    local fill = bar.GetStatusBarTexture and bar:GetStatusBarTexture()
    if fill then keep[fill] = true end
    SweepWide(bar, on, keep)
    local row = bar.GetParent and bar:GetParent()
    if row and not dmWin[row] then SweepWide(row, on, keep) end
end
M._t_SkinDmBar = SkinDmBar

-- every status bar under a frame (rows live a few levels down)
local function FindBars(f, out, depth)
    if depth > 7 or not (f and f.GetChildren) then return end
    local okC, kids = pcall(function() return { f:GetChildren() } end)
    if not okC then return end
    for _, c in ipairs(kids) do
        local okT, isBar = pcall(c.IsObjectType, c, "StatusBar")
        if okT and isBar then out[#out + 1] = c end
        FindBars(c, out, depth + 1)
    end
end

local function SkinDmWindow(w)
    local on = DmOn()
    local d = dmWin[w]
    if not d then
        if not on then return end
        d = {}
        dmWin[w] = d
        -- outer frame (grey), inner background (near-black) behind everything of the window
        local okO, outer = pcall(w.CreateTexture, w, nil, "BACKGROUND", nil, -8)
        if okO and outer then d.outer = outer end
        local okL, mid = pcall(w.CreateTexture, w, nil, "BACKGROUND", nil, -7)
        if okL and mid then d.mid = mid end
        local okI, inner = pcall(w.CreateTexture, w, nil, "BACKGROUND", nil, -6)
        if okI and inner then d.inner = inner end
        M.dmStats.windows = M.dmStats.windows + 1
    end
    local s = S()
    local det = DmDetails()
    local v = math.max(0, math.min(0.6, s.dmShade or 0.15))
    local alpha = math.max(0, math.min(1, s.dmAlpha or 0.7))
    if d.outer then
        d.outer:ClearAllPoints()
        d.outer:SetPoint("TOPLEFT", w, "TOPLEFT", -3, 3)
        d.outer:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", 3, -3)
        d.outer:SetColorTexture(v, v, v, 1)
        d.outer:SetShown(on and not det)               -- Details: no grey frame
    end
    -- a near-black 1 px line between the frame and the inside
    if d.mid then
        d.mid:ClearAllPoints()
        d.mid:SetPoint("TOPLEFT", w, "TOPLEFT", -1, 1)
        d.mid:SetPoint("BOTTOMRIGHT", w, "BOTTOMRIGHT", 1, -1)
        if det then d.mid:SetColorTexture(0, 0, 0, math.min(1, alpha + 0.2)) else d.mid:SetColorTexture(0.04, 0.04, 0.04, 1) end
        d.mid:SetShown(on)
    end
    if d.inner then
        d.inner:ClearAllPoints()
        d.inner:SetAllPoints(w)
        if det then d.inner:SetColorTexture(0, 0, 0, alpha) else d.inner:SetColorTexture(0.08, 0.08, 0.08, 0.96) end
        d.inner:SetShown(on)
    end
    local keep = { [d.outer or 0] = true, [d.mid or 0] = true, [d.inner or 0] = true }
    SweepWide(w, on, keep)
    if w.NineSlice then SweepWide(w.NineSlice, on) end
    if w.Background and IsTex(w.Background) then HideRegion(w.Background, on) end
    -- title bar. On this client the window's Header is one texture (atlas
    -- ui-damagemeters-header-bar), seen in the user's report: hide it and draw our strip over its place
    local h = w.Header
    if h and IsTex(h) then
        if not d.head then
            local okH, head = pcall(w.CreateTexture, w, nil, "BACKGROUND", nil, -5)
            if okH and head then d.head = head; head:SetAllPoints(h) end
            local okL, line = pcall(w.CreateTexture, w, nil, "BACKGROUND", nil, -4)
            if okL and line then
                d.line = line
                line:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 0, 0)
                line:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", 0, 0)
                line:SetHeight(1)
            end
        end
        if d.head then
            if det then d.head:SetColorTexture(0.07, 0.07, 0.07, math.min(1, alpha + 0.25)) else d.head:SetColorTexture(0.13, 0.13, 0.13, 1) end
            d.head:SetShown(on)
        end
        if d.line then d.line:SetColorTexture(0.04, 0.04, 0.04, 1); d.line:SetShown(on and not det) end
        HideRegion(h, on)
    elseif h and h.CreateTexture then
        if not d.head then
            local okH, head = pcall(h.CreateTexture, h, nil, "BACKGROUND", nil, -8)
            if okH and head then d.head = head; head:SetAllPoints(h) end
            local okL, line = pcall(h.CreateTexture, h, nil, "BORDER", nil, 7)
            if okL and line then
                d.line = line
                line:SetPoint("BOTTOMLEFT", h, "BOTTOMLEFT", 0, 0)
                line:SetPoint("BOTTOMRIGHT", h, "BOTTOMRIGHT", 0, 0)
                line:SetHeight(1)
            end
        end
        if d.head then
            if det then d.head:SetColorTexture(0.07, 0.07, 0.07, math.min(1, alpha + 0.25)) else d.head:SetColorTexture(0.13, 0.13, 0.13, 1) end
            d.head:SetShown(on)
        end
        if d.line then d.line:SetColorTexture(0.04, 0.04, 0.04, 1); d.line:SetShown(on and not det) end
        SweepWide(h, on, { [d.head or 0] = true, [d.line or 0] = true })
    end
    local mc = w.MinimizeContainer
    if mc and mc.Background and IsTex(mc.Background) then HideRegion(mc.Background, on) end
    -- rows
    local bars = {}
    FindBars(w, bars, 0)
    for _, b in ipairs(bars) do pcall(SkinDmBar, b) end
end
M._t_SkinDmWindow = SkinDmWindow

local function DmWindows()
    local list, seen = {}, {}
    for i = 1, 10 do
        local w = _G["DamageMeterSessionWindow" .. i]
        if type(w) == "table" and w.GetObjectType and not seen[w] then seen[w] = true; list[#list + 1] = w end
    end
    -- other windows the meter may own (anything with a Header) under its container
    local root = _G.DamageMeter
    if root and root.GetChildren then
        local okC, kids = pcall(function() return { root:GetChildren() } end)
        if okC then
            for _, c in ipairs(kids) do
                if type(c) == "table" and c.Header and not seen[c] then seen[c] = true; list[#list + 1] = c end
            end
        end
    end
    return list
end
M._t_DmWindows = DmWindows

local function ApplyDamageMeter()
    local on = DmOn()
    for _, w in ipairs(DmWindows()) do
        local skip = false
        if InCombatLockdown and InCombatLockdown() and w.IsProtected then
            local okP, prot = pcall(w.IsProtected, w)
            skip = okP and prot and not NS.IsSecret(prot)
        end
        if not skip then
            local ok, err = pcall(SkinDmWindow, w)
            if not ok then NS.ReportError("Lorti Style: damage meter", err) end
        end
    end
    local n = 0
    for _ in pairs(dmHidden) do n = n + 1 end
    M.dmStats.hidden = n
    if not on then
        -- turned off: anything still hidden comes back
        for r in pairs(dmHidden) do HideRegion(r, false) end
    end
end
M._t_ApplyDamageMeter = ApplyDamageMeter

-- a short report of the meter's structure, saved in the settings (AimbotUIDB.dmDump)
function M.DumpDamageMeter()
    local out = { "Damage meter report " .. tostring(NS.version) }
    local function Desc(o)
        local bits = {}
        local okT, t = pcall(o.GetObjectType, o); bits[#bits + 1] = okT and tostring(t) or "?"
        local okS, w, h = pcall(o.GetSize, o)
        if okS and Num(w) and Num(h) then bits[#bits + 1] = string.format("%dx%d", math.floor(w + 0.5), math.floor(h + 0.5)) end
        if o.GetAtlas then local ok, a = pcall(o.GetAtlas, o); if ok and type(a) == "string" then bits[#bits + 1] = "atlas=" .. a end end
        if o.GetTexture then local ok, x = pcall(o.GetTexture, o); if ok and x ~= nil and not NS.IsSecret(x) then bits[#bits + 1] = "tex=" .. tostring(x) end end
        return table.concat(bits, " ")
    end
    local function KeyIn(parent, child)
        for k, v in pairs(parent) do if v == child and type(k) == "string" then return k end end
    end
    local seen = {}
    local function Walk(o, name, depth)
        if not o or seen[o] or depth > 7 or #out > 500 then return end
        seen[o] = true
        out[#out + 1] = string.rep("  ", depth) .. name .. "  " .. Desc(o)
        if o.GetRegions then
            local ok, regions = pcall(function() return { o:GetRegions() } end)
            if ok then for i, r in ipairs(regions) do
                local rn = (r.GetName and select(2, pcall(r.GetName, r))) or KeyIn(o, r) or ("region" .. i)
                out[#out + 1] = string.rep("  ", depth + 1) .. tostring(rn) .. "  " .. Desc(r)
            end end
        end
        if o.GetChildren then
            local ok, kids = pcall(function() return { o:GetChildren() } end)
            if ok then for i, c in ipairs(kids) do
                local cn = (c.GetName and select(2, pcall(c.GetName, c))) or KeyIn(o, c) or ("child" .. i)
                Walk(c, tostring(cn), depth + 1)
            end end
        end
    end
    if _G.DamageMeter then Walk(_G.DamageMeter, "DamageMeter", 0) else out[#out + 1] = "DamageMeter (not loaded)" end
    NS.db.dmDump = out
    return out
end

----------------------------------------------------------------------
-- Minimap
----------------------------------------------------------------------
local wheelInstalled = false

local function ApplyMinimap()
    local s = S()
    if not Minimap then return end
    if s.enabled and s.minimapZoom and not wheelInstalled
        and not (Minimap.IsMouseWheelEnabled and Minimap:IsMouseWheelEnabled()) then
        wheelInstalled = true
        Minimap:EnableMouseWheel(true)
        Minimap:SetScript("OnMouseWheel", function(mp, delta)
            local zoom = mp:GetZoom()
            local levels = (mp.GetZoomLevels and mp:GetZoomLevels()) or 5
            if delta > 0 and zoom < levels - 1 then mp:SetZoom(zoom + 1)
            elseif delta < 0 and zoom > 0 then mp:SetZoom(zoom - 1) end
        end)
    end
    local hide = s.enabled and s.hideZoomBtns
    for _, key in ipairs({ "ZoomIn", "ZoomOut" }) do
        local b = Minimap[key]
        if b and b.SetAlpha then b:SetAlpha(hide and 0 or 1) end
    end
end

----------------------------------------------------------------------
-- Error text ("Ability is not ready yet" and friends)
----------------------------------------------------------------------
local ERROR_BLOCKS = {
    "Ability is not ready yet", "Another action is in progress", "Can't attack while mounted",
    "Can't do that while moving", "Item is not ready yet", "Not enough", "Nothing to attack",
    "Spell is not ready yet", "You have no target", "You can't do that yet",
}
for _, g in ipairs({ "ERR_ABILITY_COOLDOWN", "ERR_SPELL_COOLDOWN", "ERR_ITEM_COOLDOWN",
    "SPELL_FAILED_SPELL_IN_PROGRESS", "SPELL_FAILED_MOVING", "ERR_NO_ATTACK_TARGET",
    "ERR_GENERIC_NO_TARGET", "SPELL_FAILED_NOT_READY" }) do
    local v = _G[g]
    if type(v) == "string" and v ~= "" then ERROR_BLOCKS[#ERROR_BLOCKS + 1] = (v:gsub("%.$", "")) end
end

-- IMPORTANT: this must stay a hooksecurefunc post-hook. Replacing UIErrorsFrame.AddMessage
-- with our own function (what this module did before) makes Blizzard's secure code run
-- OUR function whenever a spell fails, which taints everything that runs after it in that
-- call chain - cast bars, other addons' secret-value math, etc.
-- The post-hook lets Blizzard add the message, then clears it again in the same Lua
-- execution (before the frame is drawn), so the text never appears.
local errorsHooked = false
local function ApplyErrors()
    local s = S()
    if errorsHooked or not (s.enabled and s.hideErrors) then return end
    if not (UIErrorsFrame and type(UIErrorsFrame.AddMessage) == "function") then return end
    errorsHooked = true
    pcall(hooksecurefunc, UIErrorsFrame, "AddMessage", function(frame, text)
        local cfg = NS.db and S()
        if not (cfg and cfg.enabled and cfg.hideErrors) then return end
        if type(text) ~= "string" or NS.IsSecret(text) then return end
        for _, pattern in ipairs(ERROR_BLOCKS) do
            if text:find(pattern, 1, true) then
                if frame.Clear then frame:Clear() end
                return
            end
        end
    end)
end

----------------------------------------------------------------------
-- Apply / init
----------------------------------------------------------------------
local STEPS = {
    { "action buttons",  ApplyButtons },
    { "bar art",         ApplyBarArt },
    { "frame art",       ApplyFrameArt },
    { "name background", ApplyNameBg },
    { "unit bars",       ApplyBars },
    { "portraits",       ApplyPortraits },
    { "hit indicator",   ApplyHit },
    { "buffs",           ApplyAuras },
    { "windows",         ApplyWindows },
    { "damage meter",    ApplyDamageMeter },
    { "minimap",         ApplyMinimap },
    { "error text",      ApplyErrors },
}

function M:Apply()
    for _, step in ipairs(STEPS) do
        local ok, err = pcall(step[2])
        if not ok then NS.ReportError("Lorti Style: " .. step[1], err) end
    end
end

local pending = false
local function ApplySoon()
    if pending then return end
    pending = true
    C_Timer.After(0, function() pending = false; M:Apply() end)
end

function M:Init()
    -- Blizzard recolors / repaints these itself; run right after it.
    if type(_G.UnitFrameHealthBar_Update) == "function" then
        hooksecurefunc("UnitFrameHealthBar_Update", function(bar)
            local info = barInfo[bar]
            if info then pcall(Recolor, bar, info) end
        end)
    end
    if type(_G.UnitFrameManaBar_UpdateType) == "function" then
        hooksecurefunc("UnitFrameManaBar_UpdateType", function(bar)
            local info = barInfo[bar]
            -- 2.39.2: not on frames Easy Frames (or Frame Style) owns: it painted the target's mana bar
            -- flat white on every target change, and Recolor (which steps aside) left it white / grey
            if info and S().enabled and S().flatBars and not Owned(info.unit) then
                pcall(SetFlat, bar, true); pcall(Recolor, bar, info)
            end
        end)
    end
    if type(_G.UnitFramePortrait_Update) == "function" then
        hooksecurefunc("UnitFramePortrait_Update", function(frame)
            local s = S()
            if not (s.enabled and s.classPortraits) then return end
            local unit = frame and frame.unit
            if unit == "player" or unit == "pet" then return end
            if frame.portrait and unit and not Owned(unit) then pcall(ClassPortrait, frame.portrait, unit) end
        end)
    end

    NS.On("PLAYER_ENTERING_WORLD", function()
        ApplySoon()
        C_Timer.After(1.5, function() M:Apply() end)
    end)
    for _, ev in ipairs({ "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "UNIT_FACTION",
        "UPDATE_SHAPESHIFT_FORMS", "PET_BAR_UPDATE", "ACTIONBAR_PAGE_CHANGED", "GROUP_ROSTER_UPDATE" }) do
        NS.On(ev, ApplySoon)
    end
    -- 2.34.1: the name strip right away on a target / focus / faction change, not a frame later
    for _, ev in ipairs({ "PLAYER_TARGET_CHANGED", "PLAYER_FOCUS_CHANGED", "UNIT_FACTION" }) do
        NS.On(ev, function() pcall(ApplyNameBg) end)
    end
    -- The game redraws its buff / debuff rows by itself (also when the last buff runs out): put
    -- the borders right straight after it, so an emptied slot never keeps a box.
    for _, name in ipairs({ "BuffFrame", "DebuffFrame" }) do
        local f = _G[name]
        if type(f) == "table" then
            for _, method in ipairs({ "UpdateAuraButtons", "Update" }) do
                if type(f[method]) == "function" then
                    pcall(hooksecurefunc, f, method, function() pcall(ApplyAuras) end)
                    break
                end
            end
        end
    end
    NS.On("UNIT_AURA", function(_, unit)
        if unit == "player" or unit == "target" or unit == "focus" then ApplySoon() end
    end)
    NS.On("ADDON_LOADED", function() ApplySoon() end)       -- load-on-demand windows
    -- 2.43.0: the damage meter draws new rows as it fills and scrolls: skin them shortly after
    if C_Timer and C_Timer.NewTicker then
        C_Timer.NewTicker(0.5, function()
            if not DmOn() then return end
            local any = false
            for _, w in ipairs(DmWindows()) do
                local okV, v = pcall(w.IsVisible, w)
                if okV and v then any = true; break end
            end
            if any then pcall(ApplyDamageMeter) end
        end)
    end
    NS.On("PLAYER_REGEN_ENABLED", function()
        if needsCombatPass then needsCombatPass = false; ApplySoon() end
    end)
end

----------------------------------------------------------------------
-- Diagnostics
----------------------------------------------------------------------
function M:Diagnose()
    local n = 0
    for _ in pairs(styled) do n = n + 1 end
    NS.Print("  action buttons styled: " .. n)
    local function Found(label, paths)
        local _, p = NS.ResolveFirst(paths)
        NS.Print("  " .. label .. ": " .. (p and ("|cff00ff00" .. p .. "|r") or "|cffff4444not found|r"))
    end
    for _, e in ipairs(HEALTH_BARS) do Found(e.unit .. " health bar", e.paths) end
    for _, e in ipairs(MANA_BARS) do Found(e.unit .. " mana bar", e.paths) end
    for _, e in ipairs(PORTRAITS) do Found(e.unit .. " portrait", e.paths) end
    for _, p in ipairs(FRAME_ART) do
        if NS.Resolve(p) then NS.Print("  frame art: |cff00ff00" .. p .. "|r") end
    end
    for _, p in ipairs(NAME_BG) do
        if NS.Resolve(p) then NS.Print("  name background: |cff00ff00" .. p .. "|r") end
    end
    local b = _G["ActionButton1"]
    if b then
        NS.Print(string.format("  ActionButton1 parts: icon=%s NormalTexture=%s HotKey=%s Name=%s Count=%s Flash=%s IconMask=%s",
            tostring(b.icon ~= nil), tostring(b.NormalTexture ~= nil), tostring(b.HotKey ~= nil),
            tostring(b.Name ~= nil), tostring(b.Count ~= nil), tostring(b.Flash ~= nil), tostring(b.IconMask ~= nil)))
    else
        NS.Print("  ActionButton1: |cffff4444not found|r")
    end
    NS.Print(string.format("  ItemRack buttons styled: %d%s", M._t_itemRackSeen or 0,
        MasqueLoaded() and " (Masque loaded: left to Masque)" or ""))
    NS.Print("  BuffFrame.auraFrames: " .. tostring(BuffFrame and type(BuffFrame.auraFrames) == "table"))
    NS.Print(string.format("  aura icons with borders: %d   showing now: %d   empty slots left alone: %d",
        M.auraStats.skinned, M.auraStats.shown, M.auraStats.skipped))
    NS.Print("  TargetFrame.auraPools: " .. tostring(TargetFrame and TargetFrame.auraPools ~= nil))
    NS.Print(string.format("  damage meter: %s   windows %d   rows skinned %d   game textures hidden %d",
        DmOn() and "skinned" or "off", M.dmStats.windows, M.dmStats.bars, M.dmStats.hidden))
end

----------------------------------------------------------------------
-- Settings page
----------------------------------------------------------------------
function M.Build(page)
    local function Bind(key)
        return function() return S()[key] end,
               function(v) S()[key] = v; NS.ApplyModule("lorti") end
    end
    local function Pct(v) return string.format("%d%%", math.floor(v * 100 + 0.5)) end
    local function Px(v) return string.format("%d px", math.floor(v + 0.5)) end
    local function ColorRow(label, key)
        page:Color(label,
            function() return S()[key] end,
            function(r, g, b, a) local c = S()[key]; c[1], c[2], c[3], c[4] = r, g, b, a or 1; NS.ApplyModule("lorti") end)
    end
    local function Size(label, key)
        page:Slider(label, 8, 18, 1,
            function() return S()[key] end,
            function(v) S()[key] = v; NS.ApplyModule("lorti") end)
    end

    page:Section("Button style", "Gloss, shadow, square icons and the bar background")
    page:Check("Lorti button style (gloss border, shadow, square icons)", Bind("buttons"))
    page:Check("High gloss border", Bind("gloss"))
    page:Check("Outer shadow", Bind("shadow"))
    page:Check("Dark slot background", Bind("slotBack"))
    page:Check("Crop icons to a square", Bind("iconCrop"))
    page:Check("Same look on ItemRack's buttons (black border)", Bind("itemRack"))
    page:Check("Hide action bar background and end caps", Bind("hideBarArt"))

    page:Section("Button edge and border", "The solid edge and the color of the border around each button")
    page:Check("Solid edge around every button (hides white corner pixels)", Bind("edge"))
    page:Slider("Edge thickness", 1, 5, 1,
        function() return S().edgeSize end,
        function(v) S().edgeSize = v; NS.ApplyModule("lorti") end, Px)
    page:Color("Edge color",
        function() return S().edgeColor end,
        function(r, g, b, a) local c = S().edgeColor; c[1], c[2], c[3] = r, g, b; c[4] = 1; NS.ApplyModule("lorti") end)
    page:Check("Color the border with my class color (High gloss only)", Bind("classBorder"))
    ColorRow("Border tint (High gloss only)", "borderTint")

    page:Section("Text on buttons", "Keybind, macro name and count text: size, visibility and color")
    page:Check("Hide keybind text", Bind("hideHotkeys"))
    page:Check("Hide macro names", Bind("hideMacro"))
    Size("Keybind text size", "hotkeyFont")
    Size("Macro name size", "macroFont")
    Size("Item count size", "countFont")
    page:Check("Use my own colors for macro names and counts", Bind("customText"))
    ColorRow("Macro name color", "macroColor")
    ColorRow("Item count color", "countColor")
    page:Note("Keybind text keeps Blizzard's own colors, because the game turns it red when you are out of range.")

    page:Section("Frame art and portraits", "Darkened unit frames, class portraits and the player hit numbers")
    page:Check("Darken unit frame art", Bind("darkFrames"))
    page:Slider("Unit frame border brightness", 0, 1, 0.05,
        function() return S().frameShade end,
        function(v) S().frameShade = v; NS.ApplyModule("lorti") end, Pct)
    page:Slider("Other UI art brightness", 0, 1, 0.05,
        function() return S().artShade end,
        function(v) S().artShade = v; NS.ApplyModule("lorti") end, Pct)
    page:Check("Hide the colored background behind names", Bind("hideNameBg"))
    page:Check("Class portraits on target and focus", Bind("classPortraits"))
    page:Check("Hide hit numbers on the player portrait", Bind("hideHit"))

    page:Section("Health and mana bars", "Bar texture and bar colors: class, hostility or your own")
    page:Check("Flat health and mana bar texture", Bind("flatBars"))
    page:Check("Class colored health bars", Bind("classBars"))
    page:Check("Color health by hostility (green / yellow / red)", Bind("reactionBars"))
    page:Check("Use one color of my own for all health bars", Bind("customHealth"))
    ColorRow("Health bar color", "healthColor")
    page:Check("Use one color of my own for all mana / power bars", Bind("customMana"))
    ColorRow("Mana / power bar color", "manaColor")
    page:Note("A color of your own wins over class and hostility colors. Turning these off again fully "
        .. "restores Blizzard's colors after a /reload.")

    page:Section("Buffs and debuffs", "Borders around buff and debuff icons")
    page:Check("Lorti style borders on buffs and debuffs", Bind("auras"))

    page:Section("Damage meter", "The game's own damage meter in the Lorti look")
    page:Check("Skin the damage meter", Bind("damageMeter"))
    page:Cycle("Look", { { "details", "Details (flat bars, see-through black)" }, { "lorti", "Lorti (grey frame, bordered rows)" } },
        function() return S().dmStyle == "lorti" and "lorti" or "details" end,
        function(v) S().dmStyle = v; NS.ApplyModule("lorti") end)
    page:Slider("Background opacity (Details look)", 0, 1, 0.05,
        function() return S().dmAlpha end,
        function(v) S().dmAlpha = v; NS.ApplyModule("lorti") end, Pct)
    page:Slider("Frame brightness (Lorti look, 0 = black)", 0, 0.5, 0.01,
        function() return S().dmShade end,
        function(v) S().dmShade = v; NS.ApplyModule("lorti") end, Pct)
    page:Check("Glossy bars (Lorti look; off: flat)", Bind("dmGloss"))
    page:Button("Save a damage meter report", function()
        local out = M.DumpDamageMeter()
        NS.Print("Lorti: damage meter report saved (" .. #out .. " lines). Written to disk on /reload or logout.")
    end, 280)
    page:Note("Turning the skin off gives the meter's own background back at once; its own bar texture comes back after a /reload.")

    page:Section("Windows and minimap", "Dark Blizzard windows, minimap and error text")
    page:Check("Darken Blizzard windows", Bind("darkWindows"))
    page:Check("Mouse wheel zooms the minimap", Bind("minimapZoom"))
    page:Check("Hide minimap zoom buttons", Bind("hideZoomBtns"))
    page:Check("Hide 'Ability is not ready yet' style error text", Bind("hideErrors"))
    page:Note("Some changes can't be undone live because Blizzard has no way to restore its original art "
        .. "(flat bars, button textures). Type /reload after turning those off.")
    page:Note("Lorti's 'Thick Frames' option is not included: it swaps in Classic Era frame textures "
        .. "that don't fit the Retail-style frames Forever uses. Everything else from LortiUI is here.")
end
