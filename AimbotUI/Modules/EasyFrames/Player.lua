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

local MODULE_NAME = "Player"
local Player = EasyFrames:NewModule(MODULE_NAME)
local Core = EasyFrames:GetModule("Core")

local db

local UpdateHealthValues = EasyFrames.Utils.UpdateHealthValues
local UpdateManaValues = EasyFrames.Utils.UpdateManaValues
local UpdateAltPowerBarValues = EasyFrames.Utils.UpdateAltPowerBarValues
local SetClassPortraitsOldSyle = EasyFrames.Utils.SetClassPortraitsOldSyle
local SetClassPortraitsNewStyle = EasyFrames.Utils.SetClassPortraitsNewStyle
local SetElementVisibility = EasyFrames.Utils.SetElementVisibility
local DefaultPortraits = EasyFrames.Utils.DefaultPortraits

-- Our alternate power bars are the native size (124x9) plus these. The top left corner is
-- what is anchored (see PlayerFrame_ToPlayerArt), so the bar grows right and down.
local ALTERNATE_BAR_EXTRA_WIDTH = 1
local ALTERNATE_BAR_EXTRA_HEIGHT = 1

-- Regions of the native alternate power bars that follow our mirror bar.
local ALTERNATE_BAR_REPARENTED_REGIONS = { "PowerBarMask" }
local ALTERNATE_BAR_ANCHORED_REGIONS = {
    "OverflowFill",
    "OverflowCap", -- Evoker: Ebon Might
    "CollapsingStarBackground",
    "Glow",
    "Ready",
    "Deplete",
    "CollapsingStarDepleteFin", -- Demon Hunter: Soul Fragments
}

local OnSetTextHookScript = function(frame, _, flag)
    if flag ~= "EasyFramesHookSetText" and not db.player.showHitIndicator then
        frame:SetText(nil, "EasyFramesHookSetText")
    end
end

function Player:OnInitialize()
    self.db = EasyFrames.db
    db = self.db.profile
end

local EnsureOverlayFrame   -- defined below (Aimbot UI)

function Player:OnEnable()
    EnsureOverlayFrame()
    self:ApplySettings()

    -- The dragon is hidden in a vehicle (the frame has its own art there). The hooks of the Easy Frames style below
    -- are not set in the Blizzard style, so these two are separate.
    hooksecurefunc("PlayerFrame_ToVehicleArt", function()
        self:SetDragon()
    end)
    hooksecurefunc("PlayerFrame_ToPlayerArt", function()
        self:SetDragon()
    end)

    if db.general.useEFTextures then
        -- Order matters: CreateHealthBarFor overwrites EasyFrames.S(PlayerFrame).EasyFrames
        -- wholesale, CreateManaBarFor merges into it — health must go first.
        Core:CreateHealthBarFor(PlayerFrame)
        Core:CreateManaBarFor(PlayerFrame, PlayerFrame_GetManaBar())
        Core:CreateAlternatePowerBarsFor(PlayerFrame)

        self:SecureHook("PlayerFrame_ToPlayerArt", "PlayerFrame_ToPlayerArt")
        self:SecureHook("PlayerFrame_ToVehicleArt", "PlayerFrame_ToVehicleArt")

        self:SecureHook("PlayerFrame_UpdateStatus", "PlayerFrame_UpdateStatus")
        self:SecureHook("PlayerFrame_UpdateLevel", "PlayerFrame_UpdateLevel")
        self:SecureHook("PlayerFrame_UpdatePlayerNameTextAnchor", "PlayerFrame_UpdatePlayerNameTextAnchor")

        -- Blizzard's own shapeshift/power-display handling resets the native
        -- manaBar fill alpha back to 1 without going through PlayerFrame_ToPlayerArt
        -- — re-run it here to re-gate it. Safe in combat: all geometry lives on our
        -- own bars, nothing here touches a secure frame. UNIT_DISPLAYPOWER (fired when
        -- the displayed resource actually changes, e.g. mana -> energy in Cat Form)
        -- tends to fire after UPDATE_SHAPESHIFT_FORM and is what actually resets it.
        self:RegisterEvent("UPDATE_SHAPESHIFT_FORM", "PlayerFrame_ToPlayerArt")
        self:RegisterEvent("UNIT_DISPLAYPOWER", "UnitDisplayPower")

        self:MovePlayerClassPowerBar()
    end

    hooksecurefunc(PlayerFrame_GetHealthBar(), "UpdateTextString", function()
        self:UpdateHealthBarTextString(PlayerFrame)
    end)

    hooksecurefunc(PlayerFrame_GetManaBar(), "UpdateTextString", function()
        self:UpdateManaBarTextString(PlayerFrame)
    end)

    -- The alternate power bars (mana under Balance/Shadow/Elemental, Soul Fragments, Ebon
    -- Might, Stagger) are all frames that exist from the start; only one is active at a time.
    for _, bar in ipairs(Core:GetAlternatePowerBars()) do
        hooksecurefunc(bar, "UpdateTextString", function()
            self:UpdateAltPowerBarTextString(bar)
        end)
    end

    self:SecureHook("UnitFramePortrait_Update", "MakeClassPortraits")
end

function Player:OnProfileChanged(newDB)
    self.db = newDB
    db = self.db.profile

    self:ApplySettings()

    self:UpdateHealthBarTextString(PlayerFrame)
    self:UpdateManaBarTextString(PlayerFrame)
    self:UpdateAltPowerBarTextStrings()

    if db.general.useEFTextures then
        self:MovePlayerClassPowerBar()
    end
end

function Player:ApplySettings()
    self:MakeClassPortraits(PlayerFrame)
    self:ShowName(db.player.showName)
    self:SetFrameNameFont()
    self:SetFrameNameColor()
    self:SetHealthBarsFont()
    self:SetManaBarsFont()
    self:SetAltPowerBarsFont()
    self:ShowHitIndicator(db.player.showHitIndicator)
    self:ShowSpecialbar(db.player.showSpecialbar)
    self:ShowRestIcon(db.player.showRestIcon)
    self:ShowStatusTexture(db.player.showStatusTexture)
    self:ShowAttackBackground(db.player.showAttackBackground)
    self:SetAttackBackgroundOpacity(db.player.attackBackgroundOpacity)
    self:ShowGroupIndicator(db.player.showGroupIndicator)
    self:ShowRoleIcon(db.player.showRoleIcon)
    self:ShowPVPIcon(db.player.showPVPIcon)
    self:SetDragon()
end

function Player:UnitDisplayPower(_, unit)
    if unit == "player" then
        self:PlayerFrame_ToPlayerArt()
    end
end

-- Aimbot UI: made when the port starts (Player:OnEnable), not when the file loads, so nothing is
-- added to the player frame while Easy Frames is off.
EnsureOverlayFrame = function()
    if not EasyFrames.S(PlayerFrame).EFOverlayFrame then
        EasyFrames.S(PlayerFrame).EFOverlayFrame = CreateFrame("Frame", nil, PlayerFrame)
    end
end

function Player:PlayerFrame_ToPlayerArt()
    local healthBarContainer = PlayerFrame_GetHealthBarContainer()
    local healthBar = PlayerFrame_GetHealthBar()
    local manaBar = PlayerFrame_GetManaBar()
    local alternatePowerBar = PlayerFrame_GetAlternatePowerBar()

    -- In a vehicle the frame stays native (see Player:EnterNativeMode). This also runs from our
    -- own events (shapeshift, power type), not only from Blizzard's ToPlayerArt, which is
    -- what resets the state to "player" on the way out.
    if PlayerFrame.state == "vehicle" then
        return
    end

    -- Back to our look: gate the native fills again and show our bars (the moved texts are
    -- moved again by the code below).
    if Core.nativeMode then
        self:LeaveNativeMode()
    end

    -- Update other stuff. Deliberately FIRST: a Lua error further down (bars hooking into
    -- native regions that are not fully set up yet at login) aborts the rest of this
    -- function, and these must not be left unapplied (level text, role/group/pvp icons).
    local playerFrameTargetContextual = PlayerFrame_GetPlayerFrameContentContextual()
    playerFrameTargetContextual.GroupIndicator:SetPoint("BOTTOMRIGHT", PlayerFrame, "TOPLEFT", 95, -15)
    playerFrameTargetContextual.GroupIndicator.GroupIndicatorLeft:SetAlpha(0)
    playerFrameTargetContextual.GroupIndicator.GroupIndicatorRight:SetAlpha(0)

    playerFrameTargetContextual.RoleIcon:SetPoint("TOPLEFT", 28, -63)

    -- PvP icon: next to the level, the mirror of the Target's. The icon is scaled (0.8 in Forever)
    -- and anchor offsets are in its own scale: hence the division.
    local pvpIcon = EasyFrames.Utils.GetPlayerFrameContentMain().PvpBackgroundIcon
    local pvpIconScale = pvpIcon:GetScale()
    pvpIcon:ClearAllPoints()
    pvpIcon:SetPoint(
        "CENTER",
        PlayerLevelText,
        "CENTER",
        EasyFrames.Const.PLAYER_PVP_ICON_X / pvpIconScale,
        EasyFrames.Const.PLAYER_PVP_ICON_Y / pvpIconScale
    )

    -- Level: the text goes into the level ring of our frame art. Blizzard centers it in its own
    -- circle (LevelBackgroundCircle) once in PlayerFrame_OnLoad; the circle would sit under our
    -- ring, so it's hidden by alpha. The font is Midnight's: Forever's WhiteLargeNumberFont is
    -- too big for the ring.
    EasyFrames.Utils.GetPlayerFrameContentMain().LevelBackgroundCircle:SetAlpha(0)
    PlayerLevelText:SetFontObject(GameNormalNumberFont)
    PlayerLevelText:ClearAllPoints()
    PlayerLevelText:SetPoint("CENTER", EasyFrames.Const.PLAYER_LEVEL_RING_X, EasyFrames.Const.PLAYER_LEVEL_RING_Y)
    self:PlayerFrame_UpdateLevel()

    -- Overlay frame setup — our own frame, always safe, no combat guard needed
    local overlay = EasyFrames.S(PlayerFrame).EFOverlayFrame
    overlay:SetFrameStrata(healthBarContainer:GetFrameStrata())
    overlay:SetFrameLevel(math.max(healthBarContainer:GetFrameLevel(), manaBar:GetFrameLevel()))

    -- The over-absorb glow (shield) has to be drawn above our frame art, see Core:CreateHealthBarFor.
    local glowClip = EasyFrames.S(PlayerFrame).EasyFrames.overAbsorbGlowClip
    if glowClip then
        glowClip:SetFrameStrata(overlay:GetFrameStrata())
        glowClip:SetFrameLevel(overlay:GetFrameLevel() + 1)
        EasyFrames.S(PlayerFrame).EasyFrames.overAbsorbGlow:SetFrameLevel(glowClip:GetFrameLevel() + 1)
        EasyFrames.S(PlayerFrame).EasyFrames.overHealAbsorbGlow:SetFrameLevel(glowClip:GetFrameLevel() + 1)
    end

    local frameTex = PlayerFrame.PlayerFrameContainer.FrameTexture
    frameTex:SetParent(overlay)
    frameTex:SetTexture(Media:Fetch("frames", "default"))
    frameTex:SetTexCoord(1.01, 0.025, 0.24, 1)
    frameTex:SetDrawLayer("ARTWORK", 1)

    local altTex = PlayerFrame.PlayerFrameContainer.AlternatePowerFrameTexture
    altTex:SetParent(overlay)
    altTex:SetTexture(Media:Fetch("frames", "default-alternate"))
    altTex:SetTexCoord(1.01, 0.025, 0.24, 1.03)
    altTex:SetDrawLayer("ARTWORK", 1)

    -- Update Flash and Status Textures
    local frameFlash = PlayerFrame.PlayerFrameContainer.FrameFlash
    if alternatePowerBar then
        frameFlash:SetTexture(Media:Fetch("misc", "player-alternate-status-flash"))
        frameFlash:SetTexCoord(unpack(EasyFrames.Const.PLAYER_FLASH_TEXCOORD))
        frameFlash:SetPoint("CENTER", frameFlash:GetParent(), "CENTER", EasyFrames.Const.PLAYER_FLASH_X, EasyFrames.Const.PLAYER_FLASH_Y)
    else
        frameFlash:SetTexture(Media:Fetch("misc", "player-status-flash-forever"))
        frameFlash:SetTexCoord(unpack(EasyFrames.Const.PLAYER_FLASH_FOREVER_TEXCOORD))
        frameFlash:SetPoint("CENTER", frameFlash:GetParent(), "CENTER", EasyFrames.Const.PLAYER_FLASH_X, EasyFrames.Const.PLAYER_FLASH_Y)
    end

    local statusTexture = PlayerFrame.PlayerFrameContent.PlayerFrameContentMain.StatusTexture
    statusTexture:SetTexture(Media:Fetch("misc", "player-status"))
    statusTexture:SetTexCoord(1.008, 0.025, 0.22, 1)

    -- Health/Mana geometry now lives entirely on our own custom bars
    -- (EasyFrames.S(PlayerFrame).EasyFrames.healthbar/manabar, see Core:CreateHealthBarFor /
    -- CreateManaBarFor). No Set*/Show/Hide calls happen here on the native
    -- secure healthBarContainer/healthBar/manaBar anymore — only SetAlpha on
    -- their fill textures (gating) and MoveRegion on their FontString text
    -- regions (safe in combat, unlike SetPoint on the frames themselves) — so
    -- none of this needs an InCombatLockdown() guard.
    local customHealthBar = EasyFrames.S(PlayerFrame).EasyFrames.healthbar
    local customManaBar = EasyFrames.S(PlayerFrame).EasyFrames.manabar
    -- Native HealthBarsContainer/ManaBar anchor to PlayerFrameContentMain (not
    -- PlayerFrame itself, which is offset within PlayerFrame) — match that so
    -- our custom bars land in the same spot the original SetPoint calls did.
    local contentMain = PlayerFrame.PlayerFrameContent.PlayerFrameContentMain

    customHealthBar:SetPoint("TOPLEFT", contentMain, "TOPLEFT", 85, -30)
    Core:ForceHiddenFill(healthBar:GetStatusBarTexture())
    -- Native heal-prediction / absorb overlays: we draw our own (Core:CreateHealthBarFor,
    -- driven by Core:UnitFrame_Update), so gate the native ones or they show up doubled.
    -- Same set Target.lua/Focus.lua hide.
    for _, nativeOverlay in pairs({
        healthBar.MyHealPredictionBar,
        healthBar.OtherHealPredictionBar,
        healthBar.TotalAbsorbBar,
        healthBar.OverAbsorbGlow,
        healthBar.OverHealAbsorbGlow,
        healthBar.HealAbsorbBar,
    }) do
        Core:ForceHiddenFill(nativeOverlay)
    end
    self:SetHealthBarTextsPosition()
    if healthBar.Spark then
        Core:RedirectSparkToFill(healthBar.Spark, customHealthBar)
    end
    -- Native red "health just lost" strip (AnimatedHealthLossMixin StatusBar), timers and
    -- all. It must sit UNDER our health fill, but it has useParentLevel, so SetFrameLevel
    -- on it is silently ignored — its level just follows its parent. Hence: reparent it to
    -- a holder frame of ours that sits one level below our bar, and anchor it to our bar.
    -- Blizzard re-runs SetUnitHealthBar (SetAllPoints to the native bar) when the unit
    -- changes, e.g. vehicle — the hook puts it back.
    local lossBar = healthBarContainer.PlayerFrameHealthBarAnimatedLoss
    if lossBar then
        local holder = EasyFrames.S(PlayerFrame).EFLossBarHolder
        if not holder then
            holder = CreateFrame("Frame", nil, PlayerFrame)
            EasyFrames.S(PlayerFrame).EFLossBarHolder = holder
        end
        holder:SetFrameLevel(math.max(0, customHealthBar:GetFrameLevel() - 1))

        lossBar:SetParent(holder)
        lossBar:ClearAllPoints()
        lossBar:SetAllPoints(customHealthBar)

        if not EasyFrames.S(lossBar).EasyFramesRedirectedLoss then
            EasyFrames.S(lossBar).EasyFramesRedirectedLoss = true
            hooksecurefunc(lossBar, "SetUnitHealthBar", function(bar)
                -- In a vehicle the strip stays on the native health bar (Player:EnterNativeMode).
                if Core.nativeMode or PlayerFrame.state == "vehicle" then
                    return
                end

                bar:ClearAllPoints()
                bar:SetAllPoints(customHealthBar)
            end)
        end
    end

    healthBarContainer.HealthBarMask:Hide() -- Reverse in Vehicle; a mask texture, not a secure Frame

    -- Unlike health, Easy Frames never resized the native manaBar — match its
    -- actual footprint so it doesn't peek out from behind ours, plus the dark edge of the
    -- fill art on each side, which goes under our frame border (Const.MANABAR_ART_EDGE).
    local manaEdge = EasyFrames.Const.MANABAR_ART_EDGE
    customManaBar:SetSize(manaBar:GetWidth() + 2 * manaEdge, manaBar:GetHeight())
    customManaBar:SetPoint("TOPLEFT", contentMain, "TOPLEFT", 85 - manaEdge, -55.4)

    -- The native manaBar's texture/color are mirrored onto our bar by Core:CreateManaBarFor
    -- (hooks on the native SetStatusBarTexture/SetStatusBarColor), so it follows the power
    -- type on shapeshift exactly when the native bar changes it. Here only the native
    -- fill is gated.
    Core:ForceHiddenFill(manaBar:GetStatusBarTexture())
    Core:MoveRegion(manaBar.ManaBarText, "CENTER", customManaBar, "CENTER", 0, -1)
    Core:MoveRegion(manaBar.LeftText, "LEFT", customManaBar, "LEFT", 2 + manaEdge, -1)
    Core:MoveRegion(manaBar.RightText, "RIGHT", customManaBar, "RIGHT", -2 - manaEdge, -1)
    if manaBar.Spark then
        Core:RedirectSparkToFill(manaBar.Spark, customManaBar)
    end
    if manaBar.Full then
        Core:RedirectRegionAnchor(manaBar.Full, customManaBar)
    end
    -- "Resource full" spike/pulse effect: a plain child Frame of the native manaBar
    -- (not a Region), anchored TOPRIGHT to it; SpikeFrame/PulseFrame anchor to it in
    -- turn, so re-anchoring this one frame moves the whole effect. Blizzard never
    -- re-anchors it, so a plain SetPoint is enough — no hook needed.
    if manaBar.FullPowerFrame then
        manaBar.FullPowerFrame:ClearAllPoints()
        manaBar.FullPowerFrame:SetPoint("TOPRIGHT", customManaBar, "TOPRIGHT", 0, 0)
    end
    -- Spend/gain feedback strip (BuilderSpender): another child Frame of the native
    -- manaBar with setAllPoints; the strip textures are anchored to it, and it is
    -- clipped by ManaBarMask, which is anchored to the native manaBar too. Both have
    -- to follow our custom bar or the strip is drawn at the native (offset) spot.
    if manaBar.FeedbackFrame then
        manaBar.FeedbackFrame:ClearAllPoints()
        manaBar.FeedbackFrame:SetAllPoints(customManaBar)
    end
    if manaBar.ManaBarMask then
        Core:RedirectRegionAnchor(manaBar.ManaBarMask, customManaBar)
    end
    -- Mana cost prediction (blue strip while casting): Fill is setAllPoints to this
    -- frame, so moving the frame moves it; the visible part is cut out by FillMask,
    -- which Blizzard re-anchors on every update to the right edge of the NATIVE
    -- fill texture (the hidden one) — redirect that to our bar's fill texture.
    local costBar = manaBar.ManaCostPredictionBar
    if costBar then
        costBar:ClearAllPoints()
        costBar:SetAllPoints(customManaBar)
        local customManaTexture = customManaBar:GetStatusBarTexture()
        if costBar.FillMask and customManaTexture then
            Core:PinFillMaskToTexture(costBar.FillMask, customManaTexture)
        end
    end

    -- Alternate power bars (mana under Balance/Shadow/Elemental, Soul Fragments, Ebon
    -- Might, Stagger): one mirror bar of ours per native bar (Core:CreateAlternatePowerBarsFor,
    -- it mirrors value/art/visibility and gates the native fill). Only geometry and the
    -- native text/effect regions that hang off the native bar are handled here.
    for nativeBar, customBar in pairs(EasyFrames.S(PlayerFrame).EasyFrames.alternatePowerBars or {}) do
        customBar:SetSize(nativeBar:GetWidth() + ALTERNATE_BAR_EXTRA_WIDTH, nativeBar:GetHeight() + ALTERNATE_BAR_EXTRA_HEIGHT)
        customBar:SetPoint("TOPLEFT", contentMain, "TOPLEFT", 84, -68)

        if nativeBar.TextString then
            Core:MoveRegion(nativeBar.TextString, "CENTER", customBar, "CENTER", 0, 0)
        end
        if nativeBar.LeftText then
            Core:MoveRegion(nativeBar.LeftText, "LEFT", customBar, "LEFT", 2, 0)
        end
        if nativeBar.RightText then
            Core:MoveRegion(nativeBar.RightText, "RIGHT", customBar, "RIGHT", -2, 0)
        end

        -- The spark follows the END OF THE FILL, not the end of the bar.
        if nativeBar.Spark then
            Core:RedirectSparkToFill(nativeBar.Spark, customBar)
        end

        for _, key in ipairs(ALTERNATE_BAR_REPARENTED_REGIONS) do
            if nativeBar[key] then
                Core:RedirectRegionAnchor(nativeBar[key], customBar)
            end
        end
        -- Type-specific effect textures (they have animations/draw layers of the native
        -- bar's own frame): only re-anchor them, leave them parented where they are.
        for _, key in ipairs(ALTERNATE_BAR_ANCHORED_REGIONS) do
            if nativeBar[key] then
                Core:RedirectRegionAnchor(nativeBar[key], customBar, true)
            end
        end
    end
end

-- Level text color. Forever's PlayerFrame_GetLevelRGBA paints the level white; we keep the gold
-- of our frame art. The green of a scaled-down level (level sync) is Blizzard's and stays.
function Player:PlayerFrame_UpdateLevel()
    local unit = PlayerFrame.unit
    if UnitLevel(unit) == UnitEffectiveLevel(unit) then
        PlayerLevelText:SetVertexColor(unpack(EasyFrames.Const.PLAYER_LEVEL_COLOR))
    end
end

function Player:PlayerFrame_ToVehicleArt()
    local healthBarContainer = PlayerFrame_GetHealthBarContainer()
    healthBarContainer.HealthBarMask:Show() -- Default state.

    -- FrameStrata handling removed entirely — the overlay frame approach
    -- means native strata never gets changed, so there's nothing to restore here

    PlayerFrame.PlayerFrameContainer.FrameFlash:SetTexCoord(0, 0, 0, 1, 1, 0, 1, 1) -- Default state.
    PlayerFrame.PlayerFrameContent.PlayerFrameContentMain.StatusTexture:SetTexCoord(0, 0, 0, 1, 1, 0, 1, 1) -- Default state.

    self:EnterNativeMode()
end

-- Our own bars on PlayerFrame (EasyFrames.S(PlayerFrame).EasyFrames).
local function ForEachOwnBarFrame(callback)
    local own = EasyFrames.S(PlayerFrame).EasyFrames
    if own then
        for _, key in ipairs({
            "healthbar",
            "otherHealPredictionBar",
            "totalAbsorbBar",
            "overAbsorbGlow",
            "overHealAbsorbGlow",
            "healAbsorbBar",
            "healAbsorbBarLeftShadow",
            "healAbsorbBarRightShadow",
            "tempMaxHealthLossBar",
            "manabar",
        }) do
            if own[key] then
                callback(own[key])
            end
        end

        if own.totalAbsorbBar and own.totalAbsorbBar.overlay then
            callback(own.totalAbsorbBar.overlay)
        end
    end

    -- PlayerFrame.EFLossBarHolder is not here: it carries the native loss strip in a vehicle too.
end

-- The native texts of the health and mana bars, which we move onto our own bars.
local function ForEachMovedBarText(callback)
    local healthBar = PlayerFrame_GetHealthBar()
    local manaBar = PlayerFrame_GetManaBar()

    -- The second value is the native anchor from PlayerFrame.xml (relative to the text's
    -- parent), for when the original could not be remembered.
    local CENTER, LEFT, RIGHT = { "CENTER", "CENTER", 0, 0 }, { "LEFT", "LEFT", 2, 0 }, { "RIGHT", "RIGHT", -2, 0 }

    for _, entry in ipairs({
        { healthBar.TextString, CENTER },
        { healthBar.LeftText, LEFT },
        { healthBar.RightText, RIGHT },
        { manaBar.ManaBarText, CENTER },
        { manaBar.LeftText, LEFT },
        { manaBar.RightText, RIGHT },
    }) do
        callback(entry[1], entry[2])
    end
end

-- In a vehicle PlayerFrame looks exactly like the standard UI: the native fills are given
-- back, our bars are hidden and the bar texts return to their native anchors. Only regions
-- and our own frames are touched, so this is safe in combat. Left by ToPlayerArt.
function Player:EnterNativeMode()
    Core:SetNativeMode(true)

    ForEachOwnBarFrame(function(frame)
        if frame:IsShown() then
            frame:Hide()
            EasyFrames.S(frame).EasyFramesHiddenByNativeMode = true
        end
    end)

    ForEachMovedBarText(function(text, nativeAnchor)
        Core:RestoreRegion(text, nativeAnchor)
    end)

    -- The red "health just lost" strip goes onto the native health bar (outside a vehicle it is
    -- anchored to our hidden bar). It stays on our holder frame, one level under the native bar:
    -- back in the native container it would be drawn OVER the native fill (a frame that is
    -- reparented becomes the last child, and it has useParentLevel like the bar), and the whole
    -- bar would turn red when the vehicle takes damage. ToPlayerArt puts it back on the way out.
    local healthBarContainer = PlayerFrame_GetHealthBarContainer()
    local lossBar = healthBarContainer.PlayerFrameHealthBarAnimatedLoss
    if lossBar then
        local holder = EasyFrames.S(PlayerFrame).EFLossBarHolder
        if not holder then
            holder = CreateFrame("Frame", nil, PlayerFrame)
            EasyFrames.S(PlayerFrame).EFLossBarHolder = holder
        end
        holder:SetFrameLevel(math.max(0, PlayerFrame_GetHealthBar():GetFrameLevel() - 1))

        lossBar:SetParent(holder)
        lossBar:ClearAllPoints()
        lossBar:SetAllPoints(PlayerFrame_GetHealthBar())
    end

    -- Everything we re-anchored onto our mana / health bar goes back to the native bars. The
    -- redirect hooks do nothing while in native mode (Core.nativeMode). All of this is
    -- re-applied by ToPlayerArt on the way out.
    local healthBar = PlayerFrame_GetHealthBar()
    local manaBar = PlayerFrame_GetManaBar()

    -- End-cap sparks: native parent is the bar, anchored RIGHT-to-RIGHT of the bar's fill
    -- texture (the anchor TextStatusBarSparkMixin:SetVisuals sets). The anchor is set here
    -- directly: SetVisuals also compares the bar's values (UpdateShown), which are secret and
    -- would raise an error when run from our tainted code.
    for _, bar in ipairs({ healthBar, manaBar }) do
        local spark = bar.Spark
        local fillTexture = bar:GetStatusBarTexture()
        if spark and fillTexture then
            local visualInfo = spark.visualInfo

            spark:SetParent(bar)
            spark:ClearAllPoints()
            spark:SetPoint("RIGHT", fillTexture, "RIGHT", visualInfo and visualInfo.xOffset or 0, 0)
        end
    end

    -- Mask of the mana bar (PlayerFrame.xml: TOPLEFT -2, 2 of the bar).
    local manaBarMask = manaBar.ManaBarMask
    if manaBarMask then
        manaBarMask:SetParent(manaBar)
        manaBarMask:ClearAllPoints()
        manaBarMask:SetPoint("TOPLEFT", manaBar, "TOPLEFT", -2, 2)
    end

    -- Effect frames of the mana bar (PlayerFrame.xml): "full resource" pulse TOPRIGHT of the
    -- bar, spend/gain feedback and cost prediction fill the bar (setAllPoints).
    if manaBar.FullPowerFrame then
        manaBar.FullPowerFrame:ClearAllPoints()
        manaBar.FullPowerFrame:SetPoint("TOPRIGHT", manaBar, "TOPRIGHT", 0, 0)
    end
    if manaBar.FeedbackFrame then
        manaBar.FeedbackFrame:ClearAllPoints()
        manaBar.FeedbackFrame:SetAllPoints(manaBar)
    end

    local costBar = manaBar.ManaCostPredictionBar
    if costBar then
        costBar:ClearAllPoints()
        costBar:SetAllPoints(manaBar)

        -- Its FillMask is re-anchored by the native code on every update to the right edge of
        -- the native fill texture; put it there until the next one.
        local manaTexture = manaBar:GetStatusBarTexture()
        if costBar.FillMask and manaTexture then
            costBar.FillMask:ClearAllPoints()
            costBar.FillMask:SetPoint("TOPLEFT", manaTexture, "TOPRIGHT", 0, 0)
            costBar.FillMask:SetPoint("BOTTOMLEFT", manaTexture, "BOTTOMRIGHT", 0, 0)
        end
    end
end

function Player:LeaveNativeMode()
    Core:SetNativeMode(false)

    ForEachOwnBarFrame(function(frame)
        if EasyFrames.S(frame).EasyFramesHiddenByNativeMode then
            EasyFrames.S(frame).EasyFramesHiddenByNativeMode = nil
            frame:Show()
        end
    end)
end

-- The option "Show the name inside the frame": only in the Easy Frames style, with the name shown, not in a vehicle (there
-- the frame is the native one).
local function IsNameInsideFrame()
    return db.general.useEFTextures
        and db.player.showName
        and db.player.showNameInsideFrame
        and PlayerFrame.unit ~= "vehicle"
        and PlayerFrame.state ~= "vehicle"
end

function Player:PlayerFrame_UpdatePlayerNameTextAnchor()
    if db.general.useEFTextures then
        local yOffset = -14
        if IsNameInsideFrame() then
            yOffset = yOffset - EasyFrames.Const.NAME_INSIDE_FRAME_NAME_SHIFT
        end

        PlayerName:SetJustifyH("CENTER")
        PlayerName:SetWidth(116)

        if PlayerFrame.unit == "vehicle" then
            PlayerName:SetPoint("TOPLEFT", 96, -27)
        else
            PlayerName:SetPoint("TOPLEFT", 88, yOffset)
        end
    end
end

-- The texts of the health bar on our bar; with the name inside the frame they are lower, so that the name and the numbers
-- do not overlap.
function Player:SetHealthBarTextsPosition()
    local customHealthBar = EasyFrames.S(PlayerFrame).EasyFrames and EasyFrames.S(PlayerFrame).EasyFrames.healthbar
    if not customHealthBar or Core.nativeMode then
        return
    end

    local healthBar = PlayerFrame_GetHealthBar()
    local yOffset = IsNameInsideFrame() and -EasyFrames.Const.NAME_INSIDE_FRAME_TEXT_SHIFT or 0
    local inset = EasyFrames.Const.HEALTHBAR_TEXT_INSET

    Core:MoveRegion(healthBar.TextString, "CENTER", customHealthBar, "CENTER", 0, yOffset, true)
    Core:MoveRegion(healthBar.RightText, "RIGHT", customHealthBar, "RIGHT", -inset, yOffset, true)
    Core:MoveRegion(healthBar.LeftText, "LEFT", customHealthBar, "LEFT", inset, yOffset, true)
end

function Player:ShowName(value)
    if value then
        PlayerName:Show()
    else
        PlayerName:Hide()
    end

    self:PlayerFrame_UpdatePlayerNameTextAnchor()
    self:SetHealthBarTextsPosition()
end

function Player:ShowNameInsideFrame()
    self:PlayerFrame_UpdatePlayerNameTextAnchor()
    self:SetHealthBarTextsPosition()
end

function Player:PlayerFrame_UpdateStatus()
    PlayerFrame.PlayerFrameContent.PlayerFrameContentContextual.PlayerPortraitCornerIcon:Hide()
end

function Player:MovePlayerClassPowerBar()
    local frame
    local class = EasyFrames.Utils.GetClassToken("player")
    local adXOffset = 5
    local adYOffset = 0
    local xGlobalOffset
    local yGlobalOffset

    if PlayerFrame.classPowerBar then
        frame = PlayerFrame.classPowerBar
    elseif class == "SHAMAN" then
        frame = TotemFrame
    elseif class == "DEATHKNIGHT" then
        frame = RuneFrame
        adXOffset = -2
        adYOffset = 4
    elseif class == "PRIEST" then
        frame = PriestBarFrame
    elseif class == "EVOKER" then
        frame = EssencePlayerFrame
        adXOffset = 4
    end

    if class == "DRUID" then
        xGlobalOffset = -4 -- TODO: need to check
        yGlobalOffset = 4
    elseif class == "MAGE" then
        adXOffset = 0
    elseif class == "ROGUE" then
        adXOffset = 5
    end

    if frame and db.player.specialbarFixPosition then
        local point, relativeTo, relativePoint, xOffset, yOffset = frame:GetPoint()

        if point then
            Core:MoveRegion(
                frame,
                point,
                relativeTo,
                relativePoint,
                xGlobalOffset or (xOffset - adXOffset),
                yGlobalOffset or (yOffset + adYOffset)
            )
        end
    end
end

function Player:MakeClassPortraits(frame)
    if frame.unit == "vehicle" then
        DefaultPortraits(frame)

        return
    end

    if frame.unit == "player" and frame.portrait then
        if db.player.portrait == "2" then
            SetClassPortraitsOldSyle(frame)
        elseif db.player.portrait == "3" then
            SetClassPortraitsNewStyle(frame, true)
        else
            DefaultPortraits(frame)
        end
    end
end

function Player:ShowHitIndicator(value)
    local frame = PlayerFrame.PlayerFrameContent.PlayerFrameContentMain.HitIndicator.HitText

    if not value then
        frame:SetText(nil)

        if not EasyFrames.S(frame).EasyFramesHookSetText then
            hooksecurefunc(frame, "SetText", OnSetTextHookScript)
            EasyFrames.S(frame).EasyFramesHookSetText = true
        end
    end
end

function Player:ShowSpecialbar(value)
    local frame = PlayerBottomManagedFrameContainer
    SetElementVisibility(self, frame, value)
end

function Player:UpdateHealthBarTextString(frame)
    if frame.unit == "player" then
        UpdateHealthValues(PlayerFrame_GetHealthBar(), db.player)
    end
end

function Player:UpdateManaBarTextString(frame)
    if frame.unit == "player" then
        UpdateManaValues(PlayerFrame_GetManaBar(), db.player)
    end
end

function Player:SetHealthBarsFont()
    local fontSize = db.player.healthBarFontSize
    local fontFamily = Media:Fetch("font", db.player.healthBarFontFamily)
    local fontStyle = db.player.healthBarFontStyle

    PlayerFrame_GetHealthBar().TextString:SetFont(fontFamily, fontSize, fontStyle)
    PlayerFrame_GetHealthBar().RightText:SetFont(fontFamily, fontSize, fontStyle)
    PlayerFrame_GetHealthBar().LeftText:SetFont(fontFamily, fontSize, fontStyle)
end

function Player:SetManaBarsFont()
    local fontSize = db.player.manaBarFontSize
    local fontFamily = Media:Fetch("font", db.player.manaBarFontFamily)
    local fontStyle = db.player.manaBarFontStyle

    PlayerFrame_GetManaBar().TextString:SetFont(fontFamily, fontSize, fontStyle)
    PlayerFrame_GetManaBar().RightText:SetFont(fontFamily, fontSize, fontStyle)
    PlayerFrame_GetManaBar().LeftText:SetFont(fontFamily, fontSize, fontStyle)
end

-- Text of an alternate power bar: the "current / max" format applies to the mana one only
-- (the others show a count, seconds or a percentage, which that format would spoil).
function Player:UpdateAltPowerBarTextString(bar)
    if bar.powerName == "MANA" then
        UpdateAltPowerBarValues(bar, db.player)
    end
end

function Player:UpdateAltPowerBarTextStrings()
    for _, bar in ipairs(Core:GetAlternatePowerBars()) do
        self:UpdateAltPowerBarTextString(bar)
    end
end

-- Own font settings for the texts of all the alternate power bars (they used to take the
-- mana bar's).
function Player:SetAltPowerBarsFont()
    local fontSize = db.player.altPowerBarFontSize
    local fontFamily = Media:Fetch("font", db.player.altPowerBarFontFamily)
    local fontStyle = db.player.altPowerBarFontStyle

    for _, bar in ipairs(Core:GetAlternatePowerBars()) do
        for _, key in ipairs({ "TextString", "LeftText", "RightText" }) do
            if bar[key] then
                bar[key]:SetFont(fontFamily, fontSize, fontStyle)
            end
        end
    end
end

function Player:SetFrameNameFont()
    local fontFamily = Media:Fetch("font", db.player.playerNameFontFamily)
    local fontSize = db.player.playerNameFontSize
    local fontStyle = db.player.playerNameFontStyle

    PlayerName:SetFont(fontFamily, fontSize, fontStyle)
end

function Player:SetFrameNameColor()
    local color = db.player.playerNameColor
    local classColor = EasyFrames.Utils.GetColorByClass(PlayerFrame)

    if db.player.playerNameColorByClass and classColor then
        EasyFrames.Utils.SetTextColor(PlayerName, classColor)
    else
        EasyFrames.Utils.SetTextColor(PlayerName, color)
    end
end

function Player:ResetFrameNameColor()
    EasyFrames.db.profile.player.playerNameColor = { unpack(EasyFrames.Const.DEFAULT_FRAMES_NAME_COLOR) }
end

-- Our own texture above the portrait and the frame art, like the dragon of the target frame. In the Easy Frames style the
-- frame art sits on EFOverlayFrame (a higher frame level than the art container, see PlayerFrame_ToPlayerArt), so the dragon
-- goes there too, in a higher sublevel of the same layer; in the Blizzard style it is the art container. The art of the
-- target frame looks to the right; here it is flipped.
local dragonTexture
-- The dragon covers the level badge of the frame art: the level number gets a round background above the dragon (same frame,
-- the next sublevel), like the target frame does; with the option "Always show the level circle" it is there without the dragon
-- too. Only in the Easy Frames style: Blizzard's own frame has its own level circle.
local levelBackground

function Player:UpdateLevelBackground()
    if not db.general.useEFTextures then
        return
    end

    local inVehicle = PlayerFrame.state == "vehicle" or PlayerFrame.unit == "vehicle"
    local hasDragon = dragonTexture ~= nil and dragonTexture:IsShown()
    local show = not inVehicle and (db.general.levelBackgroundAlways or hasDragon)

    if show and not levelBackground then
        levelBackground = EasyFrames.Utils.CreateLevelBackground(
            EasyFrames.S(PlayerFrame).EFOverlayFrame,
            PlayerLevelText,
            "ARTWORK",
            3,
            EasyFrames.Const.PLAYER_LEVEL_BACKGROUND_X,
            EasyFrames.Const.PLAYER_LEVEL_BACKGROUND_Y
        )
    end

    if levelBackground then
        levelBackground:SetShown(show)
        EasyFrames.Utils.SetLevelBackgroundBrightness(levelBackground, hasDragon)
    end
end

-- Aimbot UI: the dragon texture, for the bar heights (BarHeights.lua moves it with the portrait)
function Player:GetDragonTexture()
    return dragonTexture
end

function Player:UpdateDragonBrightness()
    if dragonTexture then
        local brightness = EasyFrames.db.profile.general.dragonBrightness
        dragonTexture:SetVertexColor(brightness, brightness, brightness)
    end
end

function Player:SetDragon()
    local info = EasyFrames.Const.PLAYER_DRAGONS[db.player.dragon]

    if not info or PlayerFrame.state == "vehicle" or PlayerFrame.unit == "vehicle" then
        if dragonTexture then
            dragonTexture:Hide()
        end
        self:UpdateLevelBackground()
        return
    end

    if not dragonTexture then
        local parent = db.general.useEFTextures and EasyFrames.S(PlayerFrame).EFOverlayFrame or PlayerFrame.PlayerFrameContainer
        dragonTexture = parent:CreateTexture(nil, "ARTWORK", nil, 2)
    end

    dragonTexture:SetAtlas(info.atlas, true)
    -- The left and the right side are swapped. The coordinates of a texture with an atlas are inside the atlas (0..1; Blizzard's
    -- default for it is SetTexCoord(0, 0, 0, 1, 1, 0, 1, 1)), so the same numbers every time: nothing depends on the previous
    -- state (a repeated SetAtlas of the same atlas may leave the old coordinates in place).
    dragonTexture:SetTexCoord(1, 0, 0, 1)

    dragonTexture:ClearAllPoints()
    dragonTexture:SetPoint("TOPLEFT", PlayerFrame.PlayerFrameContainer, "TOPLEFT", info.x, info.y)
    dragonTexture:Show()
    self:UpdateDragonBrightness()
    self:UpdateLevelBackground()
end

function Player:ShowRestIcon(value)
    local frame = PlayerFrame.PlayerFrameContent.PlayerFrameContentContextual.PlayerRestLoop
    SetElementVisibility(self, frame, value, IsResting)
end

function Player:ShowStatusTexture(value)
    local frame = PlayerFrame.PlayerFrameContent.PlayerFrameContentMain.StatusTexture
    SetElementVisibility(self, frame, value, function()
        return IsResting() or UnitAffectingCombat("player")
    end)
end

function Player:ShowAttackBackground(value)
    local frame = PlayerFrame.PlayerFrameContainer.FrameFlash
    SetElementVisibility(self, frame, value, function()
        return UnitAffectingCombat("player")
    end)
end

function Player:SetAttackBackgroundOpacity(value)
    PlayerFrame.PlayerFrameContainer.FrameFlash:SetAlpha(value)
end

function Player:ShowGroupIndicator(value)
    local frame = PlayerFrame.PlayerFrameContent.PlayerFrameContentContextual.GroupIndicator
    SetElementVisibility(self, frame, value, function()
        return IsInRaid("player")
    end)
end

function Player:ShowRoleIcon(value)
    local frame = PlayerFrame.PlayerFrameContent.PlayerFrameContentContextual.RoleIcon
    SetElementVisibility(self, frame, value, function()
        return IsInGroup("player")
    end)
end

-- Forever's only PvP indicator is the faction icon next to the level (PvpBackgroundIcon, in
-- ContentMain, not in ContentContextual): there is no prestige art, and PVPIcon is never shown.
-- Hidden by alpha: Blizzard shows it through TextureMetatable.SetShown, which a hook on the
-- icon's Show never sees.
function Player:ShowPVPIcon(value)
    EasyFrames.Utils.GetPlayerFrameContentMain().PvpBackgroundIcon:SetAlpha(value and 1 or 0)
    SetElementVisibility(self, PlayerPVPTimerText, value, function()
        return UnitIsPVP("player")
    end)
end
