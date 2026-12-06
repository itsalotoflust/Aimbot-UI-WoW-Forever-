--[[
    Appreciate what others people do. (c) Mirmidonis

    Copyright (c) <2016-2026>, Mirmidonis.

    Redistribution and use in source and binary forms, with or without modification, are permitted provided that the following conditions are met:
    Redistributions of source code must retain the above copyright notice, this list of conditions and the following disclaimer.
    Redistributions in binary form must reproduce the above copyright notice, this list of conditions and the following disclaimer in the documentation and/or other materials provided with the distribution.
    Neither the name of the <EasyFrames> nor the names of its contributors may be used to endorse or promote products derived from this software without specific prior written permission.

    THIS SOFTWARE IS PROVIDED BY THE COPYRIGHT HOLDERS AND CONTRIBUTORS "AS IS" AND ANY EXPRESS OR IMPLIED WARRANTIES, INCLUDING, BUT NOT LIMITED TO,
    THE IMPLIED WARRANTIES OF MERCHANTABILITY AND FITNESS FOR A PARTICULAR PURPOSE ARE DISCLAIMED. IN NO EVENT SHALL THE COPYRIGHT HOLDER OR CONTRIBUTORS BE LIABLE FOR ANY DIRECT,
    INDIRECT, INCIDENTAL, SPECIAL, EXEMPLARY, OR CONSEQUENTIAL DAMAGES (INCLUDING, BUT NOT LIMITED TO, PROCUREMENT OF SUBSTITUTE GOODS OR SERVICES; LOSS OF USE, DATA, OR PROFITS;
    OR BUSINESS INTERRUPTION) HOWEVER CAUSED AND ON ANY THEORY OF LIABILITY, WHETHER IN CONTRACT, STRICT LIABILITY,
    OR TORT (INCLUDING NEGLIGENCE OR OTHERWISE) ARISING IN ANY WAY OUT OF THE USE OF THIS SOFTWARE, EVEN IF ADVISED OF THE POSSIBILITY OF SUCH DAMAGE.
--]]
-- Ported into Aimbot UI with the author's permission (Discord, December 2026) and under the
-- license above. Changes: Ace3 / LibSharedMedia replaced by Modules/EasyFrames/Shim.lua; the port's
-- data about the game's frames kept in a side table (EF.S) instead of fields on those frames;
-- textures read from AimbotUI\media\EasyFrames; settings shown in the Aimbot UI window.


local _, NS = ...
local EasyFrames = NS.EF
local Media = NS.EF.Media

local MODULE_NAME = "Core"
local Core = EasyFrames:NewModule(MODULE_NAME)

local db

local CreateBar = EasyFrames.Utils.CreateBar

-- Keeps a region where Core:MoveRegion put it: re-asserts the position after any other
-- SetPoint on it. Reads the target from the frame (EasyFramesMoveArgs), so a later
-- MoveRegion with other arguments takes effect, and does nothing while the region is
-- released (Core:RestoreRegion).
local OnSetPointHookScript = function(frame, _, _, _, _, _, flag)
    local args = EasyFrames.S(frame).EasyFramesMoveArgs
    if flag ~= "EasyFramesHookSetPoint" and args and not EasyFrames.S(frame).EasyFramesMoveDisabled then
        frame:ClearAllPoints()
        frame:SetPoint(args[1], args[2], args[3], args[4], args[5], "EasyFramesHookSetPoint")
    end
end

-- SetPoint doesn't accept secret arguments from tainted (addon) code. Blizzard's own
-- code does pass them (and GetPoint then hands them back to us) — e.g. anchors/offsets
-- computed from secret bar values. Such an anchor can't be repeated by us.
local issecretvalue = issecretvalue or function()
    return false
end

local function HasSecretValue(...)
    for i = 1, select("#", ...) do
        if issecretvalue((select(i, ...))) then
            return true
        end
    end

    return false
end

-- If the anchor can't be repeated (secret values), the region just keeps Blizzard's own
-- anchor until its next ordinary SetPoint, which this hook then redirects as usual.
--
-- newRelativeTo may be a function returning the target at call time (used for a bar's fill
-- texture, which isn't guaranteed to stay the same object).
local function ResolveRedirectTarget(newRelativeTo)
    if type(newRelativeTo) == "function" then
        return newRelativeTo()
    end

    return newRelativeTo
end

local OnRedirectAnchorHookScript = function(newRelativeTo)
    return function(self, point, _, relativePoint, xOffset, yOffset, flag)
        -- Not in native mode (vehicle, Core:SetNativeMode): the region is on its native anchor.
        if Core.nativeMode then
            return
        end

        if flag ~= "EasyFramesRedirectedAnchor" and not HasSecretValue(point, relativePoint, xOffset, yOffset) then
            local target = ResolveRedirectTarget(newRelativeTo)
            if target then
                self:SetPoint(point, target, relativePoint, xOffset, yOffset, "EasyFramesRedirectedAnchor")
            end
        end
    end
end

-- For regions whose position Blizzard recomputes dynamically (e.g. a StatusBar
-- Spark, re-anchored on every value change to encode % fill as an x-offset from
-- its bar's edge) — keeps whatever point/offsets Blizzard sets each time, but
-- redirects relativeTo from the native (unmoved) bar to our custom one. Also
-- reparents so strata/draw order follow the custom bar, unless keepParent is set
-- (needed when newRelativeTo is a Texture, e.g. a bar's fill texture — a Texture
-- can't be a parent). Region-only (Texture/FontString/MaskTexture), same as
-- MoveRegion — safe in combat, unlike a secure Frame's SetPoint.
function Core:RedirectRegionAnchor(region, newRelativeTo, keepParent)
    local target = ResolveRedirectTarget(newRelativeTo)

    -- SetPoint(point, nil, relativePoint, x, y) is a usage error, and the hook below
    -- would capture nil for good — bail out, the caller runs again on the next update.
    if not target then
        return
    end

    if not keepParent then
        region:SetParent(target)
    end

    local point, _, relativePoint, xOffset, yOffset = region:GetPoint()
    if point and not HasSecretValue(point, relativePoint, xOffset, yOffset) then
        region:SetPoint(point, target, relativePoint, xOffset, yOffset, "EasyFramesRedirectedAnchor")
    end

    if not EasyFrames.S(region).EasyFramesRedirectedAnchor then
        EasyFrames.S(region).EasyFramesRedirectedAnchor = true
        hooksecurefunc(region, "SetPoint", OnRedirectAnchorHookScript(newRelativeTo))
    end
end

-- A StatusBar's Spark (TextStatusBarSparkMixin) is anchored RIGHT-to-RIGHT of the bar's FILL
-- TEXTURE, so it sits at the end of the fill, not at the end of the bar. Redirect it to
-- our bar's fill texture (resolved at call time), not to the bar frame — that would put
-- it at the right edge of the whole bar. Parented to our bar so its draw order follows it.
function Core:RedirectSparkToFill(spark, bar)
    spark:SetParent(bar)
    Core:RedirectRegionAnchor(spark, function()
        return bar:GetStatusBarTexture()
    end, true)
end

-- StatusBarOverlaySegmentMixin:UpdateFillPosition re-anchors its FillMask on every update
-- to "TOPLEFT/BOTTOMLEFT of the previous fill texture's TOPRIGHT/BOTTOMRIGHT" (offset 0
-- when no xOffsetPercent is passed, as for the mana cost prediction) and sets the width
-- separately. The arguments can be secret, which SetPoint refuses from our code, so
-- instead of copying them (see RedirectRegionAnchor) pin the mask to our texture with
-- the known, constant anchors. Re-pinned after every native SetPoint on it.
function Core:PinFillMaskToTexture(fillMask, texture)
    local flag = "EasyFramesPinnedFillMask"

    EasyFrames.S(fillMask).EasyFramesPinTexture = texture

    local function Pin()
        local pinTexture = EasyFrames.S(fillMask).EasyFramesPinTexture
        -- Not in native mode (vehicle, Core:SetNativeMode): the mask is on its native anchor.
        if not pinTexture or Core.nativeMode then
            return
        end

        fillMask:ClearAllPoints()
        fillMask:SetPoint("TOPLEFT", pinTexture, "TOPRIGHT", 0, 0, flag)
        fillMask:SetPoint("BOTTOMLEFT", pinTexture, "BOTTOMRIGHT", 0, 0, flag)
    end

    Pin()

    if not EasyFrames.S(fillMask).EasyFramesPinHooked then
        EasyFrames.S(fillMask).EasyFramesPinHooked = true
        hooksecurefunc(fillMask, "SetPoint", function(_, _, _, _, _, _, setFlag)
            if setFlag ~= flag then
                Pin()
            end
        end)
    end
end

-- While true the native look is shown (vehicle): gated regions are given back their alpha
-- and stay free (see Core:SetNativeMode).
Core.nativeMode = false

-- Every region gated by Core:ForceHiddenFill, to be released in native mode.
local hiddenFills = {}

local OnSetAlphaHookScript = function(self, alpha, flag)
    if flag ~= "EasyFramesForcedAlpha" then
        -- What Blizzard last asked for; given back in native mode.
        EasyFrames.S(self).EasyFramesIntendedAlpha = alpha

        if not Core.nativeMode then
            self:SetAlpha(0, "EasyFramesForcedAlpha")
        end
    end
end

-- Permanently gates a native fill/text region to alpha 0, no matter what
-- Blizzard's own code does to it afterwards (ability casts, shapeshifting,
-- vehicle transitions, etc. can all reset alpha outside events we know to
-- listen for) — same hooksecurefunc-reassert idiom as Core:MoveRegion, just
-- for SetAlpha instead of SetPoint. Not in native mode (Core:SetNativeMode): the region is
-- registered but left alone.
function Core:ForceHiddenFill(region)
    if not EasyFrames.S(region).EasyFramesForcedHidden then
        EasyFrames.S(region).EasyFramesForcedHidden = true
        hiddenFills[#hiddenFills + 1] = region
        hooksecurefunc(region, "SetAlpha", OnSetAlphaHookScript)
    end

    if not Core.nativeMode then
        region:SetAlpha(0, "EasyFramesForcedAlpha")
    end
end

-- Native mode on: every gated region gets the alpha Blizzard last gave it (1 if none) and
-- is no longer forced to 0. Off: gated to 0 again. Our own bars and moved texts are handled
-- by the caller (Player.lua).
function Core:SetNativeMode(enabled)
    Core.nativeMode = enabled and true or false

    for _, region in ipairs(hiddenFills) do
        if Core.nativeMode then
            region:SetAlpha(EasyFrames.S(region).EasyFramesIntendedAlpha or 1, "EasyFramesForcedAlpha")
        else
            region:SetAlpha(0, "EasyFramesForcedAlpha")
        end
    end
end

-- Whether the Easy Frames style was on when the UI was loaded: the style is applied only on load, so
-- this is what the frames look like now, whatever profile is active. A profile without the setting
-- has the default, true.
local loadedWithEFStyle

function Core:OnInitialize()
    self.db = EasyFrames.db
    db = self.db.profile

    loadedWithEFStyle = db.general.useEFTextures ~= false
end

function Core:OnEnable()
    if db.general.useEFTextures then
        self:SecureHook("UnitFrame_Update", "UnitFrame_Update")
    end

    if db.general.showWelcomeMessage then
        local L = EasyFrames:GetTexts()

        print("|cff0cbd0cEasy Frames|cffffffff " .. L["loaded. Options:"] .. " |cff0cbd0c/ef")
    end
end

function Core:OnProfileChanged(newDB)
    -- AceDB strips the defaults from the profile it leaves, so the old profile can't be asked for
    -- the setting here (its db.general may be nil). The new profile still has its defaults.
    if (newDB.profile.general.useEFTextures ~= false) ~= loadedWithEFStyle then
        local L = EasyFrames:GetTexts()

        EasyFrames.Helpers.ConfirmPopup(
            L['You are changing the "Use the Easy Frames style" setting. The UI must be reloaded for it to work correctly.\n\nReload the UI now?'],
            function()
                ReloadUI()
            end
        )
    end

    self.db = newDB
    db = self.db.profile
end

function Core:UnitFrame_Update(frame)
    if
        EasyFrames.S(frame).EasyFrames
        and (frame.unit == "target" or frame.unit == "focus" or frame.unit == "player" or frame.isBossFrame or frame == PetFrame)
    then
        self:UnitFrameHealthBar_Update(EasyFrames.S(frame).EasyFrames.healthbar)
        self:UnitFrameHealPredictionBars_Update(frame)

        if EasyFrames.S(frame).EasyFrames.tempMaxHealthLossBar and EasyFrames.S(frame).EasyFrames.tempMaxHealthLossBar.initialized then
            if UnitExists(frame.unit) then
                EasyFrames.S(frame).EasyFrames.tempMaxHealthLossBar:SetAlpha(1)
                self:TempMaxHealthLoss_OnMaxHealthModifiersChanged(
                    EasyFrames.S(frame).EasyFrames.tempMaxHealthLossBar,
                    GetUnitTotalModifiedMaxHealthPercent(frame.unit)
                )
            else
                -- No unit (the boss frames shown in Edit Mode): nothing is lost, and a made-up
                -- value would hatch the whole bar.
                EasyFrames.S(frame).EasyFrames.tempMaxHealthLossBar:SetValue(0)
            end
        end
    end
end

-- The dark layer under the empty part of a bar. Blizzard's frame art has it inside the bar slot (about 40%
-- black); the art of Easy Frames has transparent slots, so the bars bring their own. It is the lowest layer
-- of the bar: under the fill, under the other frames of the bar and under our frame art. Also for the
-- native bars that stay in our style (the mana of the target and the focus, their targets, the pet, the
-- party): the texture is a new region, and the bar is not written to (the textures are kept here, by bar).
local barBackgrounds = {}

--
-- keepWhenHidden is for a bar that is hidden while its slot stays in the art: the mana bar of a unit without a mana
-- (a critter, a boss). The texture then hangs on a frame of ours next to the bar, one level under it, not on the bar:
-- the bar hides what hangs on it, and the slot would be empty.
function Core:CreateBarBackground(bar, keepWhenHidden)
    if barBackgrounds[bar] then
        return barBackgrounds[bar]
    end

    local host = bar
    if keepWhenHidden then
        host = CreateFrame("Frame", nil, bar:GetParent())

        local function SyncLevel()
            host:SetFrameStrata(bar:GetFrameStrata())
            host:SetFrameLevel(math.max(0, bar:GetFrameLevel() - 1))
        end

        SyncLevel()
        hooksecurefunc(bar, "SetFrameLevel", SyncLevel)
        hooksecurefunc(bar, "SetFrameStrata", SyncLevel)
    end

    local background = host:CreateTexture(nil, "BACKGROUND", nil, -8)
    background:SetAllPoints(bar)
    background:SetColorTexture(0, 0, 0, db.general.barBackgroundOpacity)

    barBackgrounds[bar] = background

    return background
end

function Core:SetBarBackgroundOpacity(value)
    for _, background in pairs(barBackgrounds) do
        background:SetColorTexture(0, 0, 0, value)
    end
end

function Core:CreateHealthBarFor(parentFrame)
    local HealthBar = CreateBar(parentFrame, "HealthBar")
    HealthBar:SetFrameLevel(HealthBar:GetParent():GetFrameLevel())
    HealthBar:SetStatusBarTexture(Media:Fetch("statusbar", db.general.barTexture))
    Core:CreateBarBackground(HealthBar)

    HealthBar.calculator = CreateUnitHealPredictionCalculator()
    -- Our heal prediction bar isn't clipped by the native HealthBarMask, so incoming
    -- heals must never exceed the missing health (otherwise at full HP the strip
    -- sticks out past the right edge of the bar).
    HealthBar.calculator:SetIncomingHealClampMode(Enum.UnitIncomingHealClampMode.MissingHealth)
    -- ...and with no overflow past 100% (UnitFrame uses 1.0, CompactUnitFrame 1.05 —
    -- the latter would leave a ~5% strip beyond the bar at full HP).
    HealthBar.calculator:SetIncomingHealOverflowPercent(1.0)

    HealthBar:SetScript("OnEvent", function()
        Core:UnitFrameHealthBar_Update(HealthBar)
    end)

    HealthBar:RegisterUnitEvent("UNIT_HEALTH", HealthBar.unit)
    HealthBar:RegisterUnitEvent("UNIT_MAXHEALTH", HealthBar.unit)

    local TempMaxHealthLossBar = CreateBar(parentFrame, "TempMaxHealthLoss")
    TempMaxHealthLossBar:SetFrameLevel(HealthBar:GetFrameLevel() + 1)
    TempMaxHealthLossBar:SetStatusBarTexture(Media:Fetch("statusbar", db.general.barTexture))
    TempMaxHealthLossBar:SetPoint("RIGHT", HealthBar, "RIGHT", 0, 0)

    TempMaxHealthLossBar:SetScript("OnEvent", function(_, _, ...)
        local _, arg2 = ...
        Core:TempMaxHealthLoss_OnMaxHealthModifiersChanged(TempMaxHealthLossBar, arg2)
    end)

    TempMaxHealthLossBar:RegisterUnitEvent("UNIT_MAX_HEALTH_MODIFIERS_CHANGED", HealthBar.unit)

    local tempMaxHealthLossBarTexture = TempMaxHealthLossBar:GetStatusBarTexture()
    tempMaxHealthLossBarTexture:SetAtlas("UI-HUD-UnitFrame-Player-PortraitOn-Bar-TempHPLoss", TextureKitConstants.UseAtlasSize)
    tempMaxHealthLossBarTexture:SetDrawLayer("BACKGROUND")

    local TotalAbsorbBar = CreateBar(parentFrame, "TotalAbsorbBar")
    TotalAbsorbBar:SetFrameLevel(HealthBar:GetFrameLevel())
    TotalAbsorbBar:SetStatusBarTexture("Interface\\RaidFrame\\Shield-Fill")
    TotalAbsorbBar:SetWidth(EasyFrames.Const.HEALTHBAR_WIDTH)

    TotalAbsorbBar:SetScript("OnEvent", function()
        Core:UnitFrameHealPredictionBars_Update(parentFrame)
    end)

    TotalAbsorbBar:RegisterUnitEvent("UNIT_HEALTH", HealthBar.unit)
    TotalAbsorbBar:RegisterUnitEvent("UNIT_MAXHEALTH", HealthBar.unit)
    TotalAbsorbBar:RegisterUnitEvent("UNIT_ABSORB_AMOUNT_CHANGED", HealthBar.unit)
    TotalAbsorbBar:RegisterUnitEvent("UNIT_HEAL_PREDICTION", HealthBar.unit)
    TotalAbsorbBar:RegisterUnitEvent("UNIT_HEAL_ABSORB_AMOUNT_CHANGED", HealthBar.unit)

    local TotalAbsorbBarOverlay = CreateBar(parentFrame, "TotalAbsorbBarOverlay")
    TotalAbsorbBarOverlay.tileSize = 32
    TotalAbsorbBarOverlay:SetFrameLevel(TotalAbsorbBar:GetFrameLevel() + 1)
    TotalAbsorbBarOverlay:SetStatusBarTexture("Interface\\RaidFrame\\Shield-Overlay")
    TotalAbsorbBarOverlay:SetAllPoints(TotalAbsorbBar)

    local HealPredictionBar = CreateBar(parentFrame, "HealPredictionBar")
    HealPredictionBar:SetFrameLevel(HealthBar:GetFrameLevel())
    HealPredictionBar:SetStatusBarTexture(Media:Fetch("statusbar", db.general.barTexture))
    HealPredictionBar:GetStatusBarTexture():SetVertexColor(0.0, 0.827, 0.765)
    HealPredictionBar:SetWidth(EasyFrames.Const.HEALTHBAR_WIDTH)

    local OverAbsorbGlow = CreateBar(parentFrame, "OverAbsorbGlow")
    OverAbsorbGlow:SetFrameLevel(HealthBar:GetFrameLevel() + 1)
    OverAbsorbGlow:SetStatusBarTexture("Interface\\RaidFrame\\Shield-Overshield")
    OverAbsorbGlow:GetStatusBarTexture():SetBlendMode("ADD")
    OverAbsorbGlow:SetPoint("BOTTOMLEFT", HealthBar, "BOTTOMRIGHT", -7, 0)
    OverAbsorbGlow:SetPoint("TOPLEFT", HealthBar, "TOPRIGHT", -7, 0)
    OverAbsorbGlow:SetWidth(16)

    -- The glow's bright part is the inner 7px of its 16, at the right end of the bar. Natively
    -- the frame art sits BELOW the bar content, so it is seen there; here the frame art is
    -- ABOVE our bars (EFOverlayFrame on the player, the native TargetFrameContainer at the
    -- same level as our bars on Target/Focus) and covers it, leaving visible only what sticks
    -- out past the art ("a shield that sticks out"). So the glow goes into a frame that sits
    -- above the art and clips it to the health bar's rectangle: the inner glow shows, nothing
    -- is left outside the frame. The player's art level is only known in Player.lua
    -- (PlayerFrame_ToPlayerArt sets it there); Target/Focus art is a native frame whose level
    -- is fixed, so it is set here.
    local OverAbsorbGlowClip = CreateFrame("Frame", nil, parentFrame)
    OverAbsorbGlowClip:SetPoint("TOPLEFT", HealthBar, "TOPLEFT", 0, 0)
    OverAbsorbGlowClip:SetPoint("BOTTOMRIGHT", HealthBar, "BOTTOMRIGHT", 0, 0)
    OverAbsorbGlowClip:SetClipsChildren(true)

    OverAbsorbGlow:SetParent(OverAbsorbGlowClip)

    local artFrame = parentFrame.TargetFrameContainer
    if artFrame then
        OverAbsorbGlowClip:SetFrameStrata(artFrame:GetFrameStrata())
        OverAbsorbGlowClip:SetFrameLevel(artFrame:GetFrameLevel() + 1)
        OverAbsorbGlow:SetFrameLevel(OverAbsorbGlowClip:GetFrameLevel() + 1)
    end

    local OverHealAbsorbGlow = CreateBar(parentFrame, "OverHealAbsorbGlow")
    OverHealAbsorbGlow:SetFrameLevel(HealthBar:GetFrameLevel() + 1)
    OverHealAbsorbGlow:SetStatusBarTexture("Interface\\RaidFrame\\Absorb-Overabsorb")
    OverHealAbsorbGlow:GetStatusBarTexture():SetBlendMode("ADD")
    OverHealAbsorbGlow:SetPoint("BOTTOMRIGHT", HealthBar, "BOTTOMLEFT", 7, 0)
    OverHealAbsorbGlow:SetPoint("TOPRIGHT", HealthBar, "TOPLEFT", 7, 0)
    OverHealAbsorbGlow:SetWidth(16)
    -- Shown by alpha (Core:UnitFrameHealPredictionBars_Update, from the calculator's "clamped"
    -- flag), not Show/Hide. Like the right glow it goes into the clip frame above the frame art
    -- (levels of the clip frame, see above and Player.lua).
    OverHealAbsorbGlow:SetAlpha(0)
    OverHealAbsorbGlow:SetParent(OverAbsorbGlowClip)
    if artFrame then
        OverHealAbsorbGlow:SetFrameLevel(OverAbsorbGlowClip:GetFrameLevel() + 1)
    end

    local HealAbsorbBar = CreateBar(parentFrame, "HealAbsorbBar")
    HealAbsorbBar:SetStatusBarTexture("Interface\\RaidFrame\\Absorb-Fill")
    -- Heal absorb (e.g. Necrotic Strike): the part of the health that incoming heals will be
    -- spent on. It sits ON the health fill (frame level above it) and grows to the LEFT from the
    -- end of the fill, hence the reverse fill style and the width of the whole health bar.
    HealAbsorbBar:SetFrameLevel(HealthBar:GetFrameLevel() + 1)
    HealAbsorbBar:SetFillStyle(Enum.StatusBarFillStyle.Reverse)
    HealAbsorbBar:SetWidth(EasyFrames.Const.HEALTHBAR_WIDTH_BLIZZARD)
    local HealAbsorbBarLeftShadow = CreateBar(parentFrame, "HealAbsorbBarLeftShadow")
    HealAbsorbBarLeftShadow:SetStatusBarTexture("Interface\\RaidFrame\\Absorb-Edge")
    HealAbsorbBarLeftShadow:SetSize(8, EasyFrames.Const.HEALTHBAR_HEIGHT)

    local HealAbsorbBarRightShadow = CreateBar(parentFrame, "HealAbsorbBarRightShadow")
    HealAbsorbBarRightShadow:SetStatusBarTexture("Interface\\RaidFrame\\Absorb-Edge")
    HealAbsorbBarRightShadow:SetSize(8, EasyFrames.Const.HEALTHBAR_HEIGHT)
    HealAbsorbBarRightShadow:GetStatusBarTexture():SetTexCoord(1, 0, 0, 1)

    for _, frame in pairs({
        HealthBar,
        TempMaxHealthLossBar,
    }) do
        if frame then
            frame:SetSize(EasyFrames.Const.HEALTHBAR_WIDTH_BLIZZARD, EasyFrames.Const.HEALTHBAR_HEIGHT)
        end
    end

    Core:TempMaxHealthLoss_InitalizeMaxHealthLossBar(TempMaxHealthLossBar, HealthBar, HealthBar)

    EasyFrames.S(parentFrame).EasyFrames = {
        healthbar = HealthBar,
        totalAbsorbBar = TotalAbsorbBar,
        overAbsorbGlow = OverAbsorbGlow,
        overAbsorbGlowClip = OverAbsorbGlowClip,
        otherHealPredictionBar = HealPredictionBar,
        overHealAbsorbGlow = OverHealAbsorbGlow,
        healAbsorbBar = HealAbsorbBar,
        healAbsorbBarLeftShadow = HealAbsorbBarLeftShadow,
        healAbsorbBarRightShadow = HealAbsorbBarRightShadow,
        tempMaxHealthLossBar = TempMaxHealthLossBar,
    }
    EasyFrames.S(parentFrame).EasyFrames.totalAbsorbBar.overlay = TotalAbsorbBarOverlay
end

-- Mirrors the native bar's look onto our bar: texture (file or atlas), color, and the
-- dead/ghost desaturation + alpha that the native code applies to its fill texture.
-- Also (re)gates the native fill — it is invisible, we draw instead. Called on creation
-- and after every native SetStatusBarTexture/SetStatusBarColor, because the native
-- UpdateArt/UpdateType re-applies both whenever the bar's type (e.g. the power type after
-- a shapeshift) or the player's state changes. The native art is a colored atlas and the
-- native color is white, so this must NOT be tinted on top of that.
local function SyncMirroredBarArt(nativeBar, bar)
    local nativeTexture = nativeBar:GetStatusBarTexture()

    local atlas = nativeTexture:GetAtlas()
    local file = nativeTexture:GetTexture()
    if atlas then
        bar:GetStatusBarTexture():SetAtlas(atlas)
    elseif file then
        -- Never SetStatusBarTexture(nil): it drops our bar's texture object.
        bar:SetStatusBarTexture(file)
    end
    bar:SetStatusBarColor(nativeBar:GetStatusBarColor())

    -- Fill texture state (UpdateIsAliveState): the native one is forced to alpha 0, so
    -- forward the values it is *told* to take. Hooked once per texture object.
    Core:ForceHiddenFill(nativeTexture)
    if not EasyFrames.S(nativeTexture).EasyFramesMirrored then
        EasyFrames.S(nativeTexture).EasyFramesMirrored = true

        hooksecurefunc(nativeTexture, "SetDesaturated", function(_, desaturated)
            bar:GetStatusBarTexture():SetDesaturated(desaturated)
        end)
        hooksecurefunc(nativeTexture, "SetAlpha", function(_, alpha, flag)
            -- Skip our own re-assertion of 0 from ForceHiddenFill.
            if flag ~= "EasyFramesForcedAlpha" then
                bar:GetStatusBarTexture():SetAlpha(alpha)
            end
        end)
    end
end

-- NOTE: if both CreateHealthBarFor and CreateManaBarFor are used on the same
-- parentFrame, call CreateHealthBarFor first — it overwrites EasyFrames.S(parentFrame).EasyFrames
-- wholesale, while this one merges into whatever table already exists.
--
-- nativeManaBar (optional): when given, the bar's VALUE and RANGE are mirrored from it
-- (hooks on its SetValue/SetMinMaxValues) instead of read from UnitPower. The native
-- value is not just the unit's power: while casting, UnitFrameManaBar_OnUpdate shows
-- `power - predictedPowerCost`, and the mana cost prediction segment (blue) sits on the
-- freed part of the bar. Doing that subtraction ourselves is not possible — power and
-- cost can be secret values — but forwarding the native call is.
function Core:CreateManaBarFor(parentFrame, nativeManaBar, keepBackgroundWhenHidden)
    local ManaBar = CreateBar(parentFrame, "ManaBar")
    ManaBar:SetFrameLevel(ManaBar:GetParent():GetFrameLevel())
    -- Placeholder size until the caller syncs it to the native bar's actual
    -- size (unlike HealthBar, mana keeps Blizzard's native footprint — the
    -- original code never resized the native manaBar, only repositioned it).
    ManaBar:SetSize(EasyFrames.Const.HEALTHBAR_WIDTH_BLIZZARD, EasyFrames.Const.MANABAR_HEIGHT)
    -- Placeholder texture so GetStatusBarTexture() is never nil before the
    -- caller (Player.lua) syncs it from the native manaBar right after
    -- creation — unlike HealthBar, mana intentionally ends up mirroring
    -- Blizzard's native look (matching how Target.lua leaves its own,
    -- uncustomized ManaBar) rather than using the configured barTexture skin.
    ManaBar:SetStatusBarTexture(Media:Fetch("statusbar", db.general.barTexture))
    Core:CreateBarBackground(ManaBar, keepBackgroundWhenHidden)

    ManaBar:SetScript("OnEvent", function()
        Core:UnitFrameManaBar_Update(ManaBar)
    end)

    ManaBar:RegisterUnitEvent("UNIT_POWER_UPDATE", ManaBar.unit)
    ManaBar:RegisterUnitEvent("UNIT_MAXPOWER", ManaBar.unit)
    ManaBar:RegisterUnitEvent("UNIT_DISPLAYPOWER", ManaBar.unit)

    Core:UnitFrameManaBar_Update(ManaBar)

    if nativeManaBar then
        ManaBar.mirrorsNativeValue = true

        ManaBar:SetMinMaxValues(nativeManaBar:GetMinMaxValues())
        ManaBar:SetValue(nativeManaBar:GetValue())

        -- Art and color follow the native bar too (power type changes on shapeshift).
        SyncMirroredBarArt(nativeManaBar, ManaBar)
        hooksecurefunc(nativeManaBar, "SetStatusBarTexture", function()
            SyncMirroredBarArt(nativeManaBar, ManaBar)
        end)
        hooksecurefunc(nativeManaBar, "SetStatusBarColor", function()
            SyncMirroredBarArt(nativeManaBar, ManaBar)
        end)

        hooksecurefunc(nativeManaBar, "SetMinMaxValues", function(_, ...)
            ManaBar:SetMinMaxValues(...)
        end)
        hooksecurefunc(nativeManaBar, "SetValue", function(_, ...)
            ManaBar:SetValue(...)
        end)
    end

    EasyFrames.S(parentFrame).EasyFrames = EasyFrames.S(parentFrame).EasyFrames or {}
    EasyFrames.S(parentFrame).EasyFrames.manabar = ManaBar

    return ManaBar
end

function Core:UnitFrameManaBar_Update(frame)
    -- Value, range and color come from the native bar when it is mirrored (see
    -- CreateManaBarFor). The native art is an atlas with the power's color already in it
    -- and the native bar's color is white — tinting it with PowerBarColor (e.g. pure blue
    -- for mana) would make it darker than the same bar on the target frame.
    if frame.mirrorsNativeValue then
        return
    end

    frame:SetMinMaxValues(0, UnitPowerMax(frame.unit))
    frame:SetValue(UnitPower(frame.unit))

    local _, powerToken = UnitPowerType(frame.unit)
    local color = PowerBarColor[powerToken] or PowerBarColor["MANA"]
    frame:GetStatusBarTexture():SetVertexColor(color.r, color.g, color.b)
end

-- Blizzard shows one of these as the third bar under the player's power bar (they all
-- share PlayerFrameAlternatePowerBarBaseTemplate, but each computes its own value:
-- mana for Druid/Priest/Shaman, Soul Fragments, Ebon Might, Stagger). They are all children
-- of the PlayerFrame's AlternatePowerBarArea, so they are found through the frame tree,
-- not looked up by name in _G.
local function GetAlternatePowerBarArea()
    return PlayerFrame.PlayerFrameContent.PlayerFrameContentMain.AlternatePowerBarArea
end

local alternatePowerBars

-- The native alternate power bars: every StatusBar in the area (it holds nothing else).
-- Not filtered by powerName: Blizzard clears it while a bar is not applicable (the Druid's
-- mana bar in Cat Form), so a login in such a state would leave the bar without a mirror.
-- Also used by Player.lua (text format and fonts of these bars).
function Core:GetAlternatePowerBars()
    if not alternatePowerBars then
        alternatePowerBars = {}

        for _, child in ipairs({ GetAlternatePowerBarArea():GetChildren() }) do
            if child:IsObjectType("StatusBar") then
                alternatePowerBars[#alternatePowerBars + 1] = child
            end
        end
    end

    return alternatePowerBars
end

-- Our own StatusBar for one native alternate power bar. Value/range/art/visibility are
-- mirrored from the native bar through hooks on its own methods, so this works the same
-- for every bar type without reimplementing how each one computes its value (and with
-- possibly secret values — they are only forwarded, never inspected).
function Core:CreateAlternatePowerBarFor(parentFrame, nativeBar)
    local bar = CreateBar(parentFrame, nativeBar:GetName() .. "Mirror")
    bar:SetFrameLevel(bar:GetParent():GetFrameLevel())
    bar:SetSize(nativeBar:GetWidth(), nativeBar:GetHeight())
    -- Placeholder so GetStatusBarTexture() is never nil before the first sync.
    bar:SetStatusBarTexture(Media:Fetch("statusbar", db.general.barTexture))
    Core:CreateBarBackground(bar)

    SyncMirroredBarArt(nativeBar, bar)
    bar:SetMinMaxValues(nativeBar:GetMinMaxValues())
    bar:SetValue(nativeBar:GetValue())

    hooksecurefunc(nativeBar, "SetMinMaxValues", function(_, ...)
        bar:SetMinMaxValues(...)
    end)
    hooksecurefunc(nativeBar, "SetValue", function(_, ...)
        bar:SetValue(...)
    end)
    hooksecurefunc(nativeBar, "SetStatusBarTexture", function()
        SyncMirroredBarArt(nativeBar, bar)
    end)
    hooksecurefunc(nativeBar, "SetStatusBarColor", function()
        SyncMirroredBarArt(nativeBar, bar)
    end)

    -- Visible exactly when the native bar is: Blizzard toggles both the bar and its
    -- area (AlternatePowerBarArea), so follow both.
    local function SyncVisibility()
        bar:SetShown(nativeBar:IsVisible())
    end
    nativeBar:HookScript("OnShow", SyncVisibility)
    nativeBar:HookScript("OnHide", SyncVisibility)

    local area = GetAlternatePowerBarArea()
    if not EasyFrames.S(area).EasyFramesMirrored then
        EasyFrames.S(area).EasyFramesMirrored = true
        area:HookScript("OnShow", function()
            for _, mirrored in pairs(EasyFrames.S(parentFrame).EasyFrames.alternatePowerBars) do
                mirrored:SetShown(mirrored.nativeBar:IsVisible())
            end
        end)
        area:HookScript("OnHide", function()
            for _, mirrored in pairs(EasyFrames.S(parentFrame).EasyFrames.alternatePowerBars) do
                mirrored:SetShown(mirrored.nativeBar:IsVisible())
            end
        end)
    end

    bar.nativeBar = nativeBar
    SyncVisibility()

    return bar
end

-- Same NOTE as CreateManaBarFor: call after CreateHealthBarFor, which overwrites
-- EasyFrames.S(parentFrame).EasyFrames wholesale. Returns { [nativeBar] = ourBar, ... }.
function Core:CreateAlternatePowerBarsFor(parentFrame)
    EasyFrames.S(parentFrame).EasyFrames = EasyFrames.S(parentFrame).EasyFrames or {}
    local bars = {}
    EasyFrames.S(parentFrame).EasyFrames.alternatePowerBars = bars

    for _, nativeBar in ipairs(Core:GetAlternatePowerBars()) do
        bars[nativeBar] = Core:CreateAlternatePowerBarFor(parentFrame, nativeBar)
    end

    return bars
end

function Core:UnitFrameHealPredictionBars_Update(frame)
    local calculator = EasyFrames.S(frame).EasyFrames.healthbar.calculator

    UnitGetDetailedHealPrediction(frame.unit, "player", calculator)

    -- Simulation (Core:SimulateHealAbsorb): the calculator is fed made-up values, as if a heal
    -- absorb effect and/or a damage shield were on the unit. The values are on a 0..100 scale,
    -- so the bars use that scale instead of the unit's real maximum health.
    local simulation = Core.healAbsorbSimulation
    if simulation then
        calculator:SetPredictedValues({
            health = simulation.health,
            healthMax = 100,
            totalIncomingHeals = 0,
            totalIncomingHealsFromHealer = 0,
            totalDamageAbsorbs = simulation.shield,
            totalHealAbsorbs = simulation.healAbsorb,
        })
    end

    local incomingHeals = calculator:GetIncomingHeals()
    local healAbsorbAmount, healAbsorbClamped = calculator:GetHealAbsorbs()
    local damageAbsorbAmount, damageAbsorbClamped = calculator:GetDamageAbsorbs()

    local maxHealth = simulation and 100 or UnitHealthMax(frame.unit)
    local healthTexture = EasyFrames.S(frame).EasyFrames.healthbar:GetStatusBarTexture()

    -- healing bar
    EasyFrames.S(frame).EasyFrames.otherHealPredictionBar:SetPoint("TOPLEFT", healthTexture, "TOPRIGHT", 0, 0)
    EasyFrames.S(frame).EasyFrames.otherHealPredictionBar:SetPoint("BOTTOMLEFT", healthTexture, "BOTTOMRIGHT", 0, 0)

    EasyFrames.S(frame).EasyFrames.otherHealPredictionBar:SetMinMaxValues(0, maxHealth)
    EasyFrames.S(frame).EasyFrames.otherHealPredictionBar:SetValue(incomingHeals)

    -- Absorb bar
    EasyFrames.S(frame).EasyFrames.totalAbsorbBar:SetPoint("TOPLEFT", EasyFrames.S(frame).EasyFrames.otherHealPredictionBar:GetStatusBarTexture(), "TOPRIGHT", 0, 0)
    EasyFrames.S(frame).EasyFrames.totalAbsorbBar:SetPoint(
        "BOTTOMLEFT",
        EasyFrames.S(frame).EasyFrames.otherHealPredictionBar:GetStatusBarTexture(),
        "BOTTOMRIGHT",
        0,
        0
    )

    EasyFrames.S(frame).EasyFrames.totalAbsorbBar:SetMinMaxValues(0, maxHealth)
    EasyFrames.S(frame).EasyFrames.totalAbsorbBar:SetValue(damageAbsorbAmount)

    EasyFrames.S(frame).EasyFrames.totalAbsorbBar.overlay:SetMinMaxValues(0, maxHealth)
    EasyFrames.S(frame).EasyFrames.totalAbsorbBar.overlay:SetValue(damageAbsorbAmount)

    --EasyFrames.S(frame).EasyFrames.totalAbsorbBar.overlay:GetStatusBarTexture():SetTexCoord(0, damageAbsorbAmount, 0, EasyFrames.Const.HEALTHBAR_HEIGHT / EasyFrames.S(frame).EasyFrames.totalAbsorbBar.overlay.tileSize);

    -- Right icon wheh over absorb.
    EasyFrames.S(frame).EasyFrames.overAbsorbGlow:SetAlphaFromBoolean(damageAbsorbClamped, 1, 0)

    -- Heal absorb: grows to the left from the end of the health fill (the calculator already
    -- clamps it to the current health); the glow at the left edge shows when it did clamp.
    EasyFrames.S(frame).EasyFrames.healAbsorbBar:SetPoint("TOPRIGHT", healthTexture, "TOPRIGHT", 0, 0)
    EasyFrames.S(frame).EasyFrames.healAbsorbBar:SetPoint("BOTTOMRIGHT", healthTexture, "BOTTOMRIGHT", 0, 0)

    EasyFrames.S(frame).EasyFrames.healAbsorbBar:SetMinMaxValues(0, maxHealth)
    EasyFrames.S(frame).EasyFrames.healAbsorbBar:SetValue(healAbsorbAmount)

    EasyFrames.S(frame).EasyFrames.overHealAbsorbGlow:SetAlphaFromBoolean(healAbsorbClamped, 1, 0)
end

-- Debugging aid: pretend a heal absorb effect (Necrotic Strike and the like) and/or a damage
-- shield is on the player, target, focus and boss frames. absorbPercent / shieldPercent: the
-- effect's size in % of the maximum health (nil or 0 = none; both off = simulation off);
-- healthPercent: the health the calculator should assume, in % (default 100). When it is
-- given, the health fill of the frames is set to it as well, until the next real health update
-- (the segments hang on the end of the fill); without it the real fill is left alone. If the
-- heal absorb exceeds that health it is clamped and the glow at the
-- left edge lights up; a shield bigger than the missing health lights the glow at the right
-- end. In game:
--   /run LibStub("AceAddon-3.0"):GetAddon("EasyFrames"):GetModule("Core"):SimulateHealAbsorb(30)
--   (shield 25% on 70% health:) ...:SimulateHealAbsorb(0, 70, 25)
function Core:SimulateHealAbsorb(absorbPercent, healthPercent, shieldPercent)
    absorbPercent = absorbPercent or 0
    shieldPercent = shieldPercent or 0

    if absorbPercent > 0 or shieldPercent > 0 then
        Core.healAbsorbSimulation = {
            healAbsorb = absorbPercent,
            shield = shieldPercent,
            health = healthPercent or 100,
        }
    else
        Core.healAbsorbSimulation = nil
    end

    for _, frame in ipairs({
        PlayerFrame,
        TargetFrame,
        FocusFrame,
        Boss1TargetFrame,
        Boss2TargetFrame,
        Boss3TargetFrame,
        Boss4TargetFrame,
        Boss5TargetFrame,
    }) do
        if frame and EasyFrames.S(frame).EasyFrames and EasyFrames.S(frame).EasyFrames.healthbar then
            local healthBar = EasyFrames.S(frame).EasyFrames.healthbar

            if Core.healAbsorbSimulation and healthPercent then
                -- The segments hang on the end of the fill: show the assumed health too
                -- (the next real health update puts the real fill back).
                healthBar:SetMinMaxValues(0, 100)
                healthBar:SetValue(healthPercent)
            elseif not Core.healAbsorbSimulation and UnitExists(frame.unit) then
                Core:UnitFrameHealthBar_Update(healthBar)
            end

            Core:UnitFrameHealPredictionBars_Update(frame)
        end
    end
end

function Core:TempMaxHealthLoss_InitalizeMaxHealthLossBar(bar, healthBarsContainer, healthBar)
    bar.myHealthBarContainer = healthBarsContainer
    bar.healthBar = healthBar
    bar:SetFillStyle(Enum.StatusBarFillStyle.Reverse)
    bar:SetMinMaxValues(0, 1)

    bar.initialized = true
end

function Core:TempMaxHealthLoss_OnMaxHealthModifiersChanged(bar, value)
    if GetCVarBool("showTempMaxHealthLoss") then
        self:TempMaxHealthLoss_Update_MaxHealthLoss(bar, value)
    end
end

function Core:TempMaxHealthLoss_Update_MaxHealthLoss(bar, fillPercent)
    bar:Show()
    bar:SetValue(fillPercent)
end

function Core:UnitFrameHealthBar_Update(frame)
    frame:SetMinMaxValues(0, UnitHealthMax(frame.unit))
    frame:SetValue(UnitHealth(frame.unit))
end

-- replaceKept: the position kept by the hook (see below) is replaced by this one, for a region that is moved again
-- later (the texts of a bar under an option).
function Core:MoveRegion(frame, point, relativeTo, relativePoint, xOffset, yOffset, replaceKept)
    -- Remember where the region was anchored before our first move, so it can be given
    -- back (Core:RestoreRegion). Anchors with secret values can't be repeated: no restore.
    if EasyFrames.S(frame).EasyFramesOriginalPoints == nil then
        local points = {}
        for i = 1, frame:GetNumPoints() do
            local p, rel, relP, x, y = frame:GetPoint(i)
            if HasSecretValue(p, relP, x, y) then
                points = false
                break
            end
            points[i] = { p, rel, relP, x, y }
        end
        EasyFrames.S(frame).EasyFramesOriginalPoints = points
    end

    -- The position kept by the hook is the one of the FIRST call (as before): callers that
    -- derive their arguments from the region's current anchor (MovePlayerClassPowerBar)
    -- would otherwise shift it a little more on every repeated call.
    EasyFrames.S(frame).EasyFramesMoveDisabled = nil
    if replaceKept or not EasyFrames.S(frame).EasyFramesMoveArgs then
        EasyFrames.S(frame).EasyFramesMoveArgs = { point, relativeTo, relativePoint, xOffset, yOffset }
    end

    frame:ClearAllPoints()
    frame:SetPoint(point, relativeTo, relativePoint, xOffset, yOffset, "EasyFramesHookSetPoint")

    if not EasyFrames.S(frame).EasyFramesHookSetPoint then
        hooksecurefunc(frame, "SetPoint", OnSetPointHookScript)
        EasyFrames.S(frame).EasyFramesHookSetPoint = true
    end
end

-- Gives a region moved with Core:MoveRegion back its original anchors and stops keeping it
-- in place, until the next MoveRegion on it. Used to show the native layout (vehicle).
--
-- fallback ({ point, relativePoint, x, y }, anchored to the region's parent) is used when the
-- original anchors could not be remembered — GetPoint() can return secret values for regions
-- anchored to a frame whose geometry is secret (the health bar texts), which SetPoint won't
-- take back. Pass the anchor from the native XML.
function Core:RestoreRegion(frame, fallback)
    local points = EasyFrames.S(frame).EasyFramesOriginalPoints

    if not points and not fallback then
        return
    end

    EasyFrames.S(frame).EasyFramesMoveDisabled = true
    frame:ClearAllPoints()

    if points then
        for _, p in ipairs(points) do
            frame:SetPoint(p[1], p[2], p[3], p[4], p[5], "EasyFramesRestoredPoint")
        end
    else
        frame:SetPoint(fallback[1], frame:GetParent(), fallback[2], fallback[3], fallback[4], "EasyFramesRestoredPoint")
    end
end
