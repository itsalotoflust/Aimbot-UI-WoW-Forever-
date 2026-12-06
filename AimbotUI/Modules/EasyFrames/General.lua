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

local MODULE_NAME = "General"
local General = EasyFrames:NewModule(MODULE_NAME)

local db

local ipairs = ipairs
local pairs = pairs

local GetFramesHealthBar = EasyFrames.Utils.GetFramesHealthBar
local GetFramesManaBar = EasyFrames.Utils.GetFramesManaBar
local GetAllFrames = EasyFrames.Utils.GetAllFrames
local GetTargetHealthBar = EasyFrames.Utils.GetTargetHealthBar
local GetTargetAdditinalHealthBar = EasyFrames.Utils.GetTargetAdditinalHealthBar
local GetFocusAdditinalHealthBar = EasyFrames.Utils.GetFocusAdditinalHealthBar
local GetFramesTexture = EasyFrames.Utils.GetFramesTexture

local GetFocusHealthBar = EasyFrames.Utils.GetFocusHealthBar

local AllFramesIterator = EasyFrames.Helpers.Iterator(GetAllFrames())

local registeredCombatEvent = false

-- The name of a frame is above it (Easy Frames style, shown, and not inside the frame): the buffs on top have to leave
-- room for it.
local function IsNameAboveFrame(frame)
    local settings
    if frame.unit == "focus" then
        settings = db.focus
    else
        settings = db.target
    end

    return db.general.useEFTextures and settings.showName and not settings.showNameInsideFrame
end

-- Health->color gradient (green at 100% -> yellow at 50% -> red at 0%), evaluated
-- via C_CurveUtil so the percentage math happens engine-side and stays safe even
-- when the unit's health is a secret value on a tainted execution path.
local healthColorCurve

local function GetHealthColorCurve()
    if (healthColorCurve == nil) and C_CurveUtil and C_CurveUtil.CreateColorCurve then
        healthColorCurve = C_CurveUtil.CreateColorCurve()
        healthColorCurve:AddPoint(0.0, CreateColor(1, 0, 0, 1))
        healthColorCurve:AddPoint(0.5, CreateColor(1, 1, 0, 1))
        healthColorCurve:AddPoint(1.0, CreateColor(0, 1, 0, 1))
    end

    return healthColorCurve
end

local function ClassColored(originStatusbar, unit, localStatusbar)
    local statusbar = localStatusbar or originStatusbar

    if db.general.colorBasedOnCurrentHealth then
        local curve = GetHealthColorCurve()

        if curve and UnitHealthPercent then
            local color = UnitHealthPercent(unit, true, curve)

            if color and color.GetRGB then
                statusbar:SetStatusBarColor(color:GetRGB())
                return
            end
        end

        -- Fallback for clients/API surfaces without the curve above: read the value
        -- straight off the bar (already set by Blizzard's secure code via
        -- UnitFrameHealthBar_Update) instead of calling UnitHealth(unit) ourselves.
        local value = originStatusbar:GetValue()
        local min, max = originStatusbar:GetMinMaxValues()

        -- WoW 12.x can hand back secret (opaque) numbers for these on tainted
        -- execution paths; comparing/doing math on them throws, so bail out
        -- and let Blizzard's own bar coloring stand.
        if issecretvalue(value) or issecretvalue(min) or issecretvalue(max) then
            return
        end

        local r, g

        if (value < min) or (value > max) then
            return
        end

        if (max - min) > 0 then
            value = (value - min) / (max - min)
        else
            value = 0
        end

        if value > 0.5 then
            r = (1.0 - value) * 2
            g = 1.0
        else
            r = 1.0
            g = value * 2
        end

        statusbar:SetStatusBarColor(r, g, 0.0)

        return
    end

    if UnitIsPlayer(unit) then
        -- player
        if db.general.classColored then
            local classColor
            local class = EasyFrames.Utils.GetClassToken(unit)

            if class then
                classColor = C_ClassColor.GetClassColor(class)

                if classColor then
                    statusbar:SetStatusBarDesaturated(true)
                    statusbar:SetStatusBarColor(classColor.r, classColor.g, classColor.b)
                    if statusbar.HealAbsorbBar then
                        statusbar.HealAbsorbBar.Fill:SetVertexColor(classColor.r, classColor.g, classColor.b)
                    end
                end
            end
        else
            local colors

            if UnitIsFriend("player", unit) then
                colors = db.general.friendlyFrameDefaultColors
            else
                colors = db.general.enemyFrameDefaultColors
            end

            statusbar:SetStatusBarColor(colors[1], colors[2], colors[3])
        end
    else
        -- non player
        local colors

        local red, green, _ = UnitSelectionColor(unit)

        if red == 0 then
            colors = db.general.friendlyFrameDefaultColors
        elseif green == 0 then
            colors = db.general.enemyFrameDefaultColors
        else
            colors = db.general.neutralFrameDefaultColors
        end

        if not UnitPlayerControlled(unit) and UnitIsTapDenied(unit) then
            colors = { 0.5, 0.5, 0.5 }
        end

        statusbar:SetStatusBarColor(colors[1], colors[2], colors[3])
    end
end

function General:OnInitialize()
    self.db = EasyFrames.db
    db = self.db.profile
end

function General:OnEnable()
    if db.general.useEFTextures then
        hooksecurefunc(TargetFrame, "UpdateAuras", function()
            self:UpdateAuras(TargetFrame)
            self:UpdateAuraContainerPadding(TargetFrame)
        end)

        hooksecurefunc(FocusFrame, "UpdateAuras", function()
            self:UpdateAuras(FocusFrame)
            self:UpdateAuraContainerPadding(FocusFrame)
        end)
    end

    self:SecureHook("UnitFrameHealthBar_Update", "MakeFramesColored")
    self:SecureHook("HealthBar_OnValueChanged", function(statusbar)
        self:MakeFramesColored(statusbar, statusbar.unit)
    end)

    self:SetFrameBarTexture(db.general.barTexture)

    if db.general.hideOutOfCombat then
        self:HideFramesOutOfCombat()

        registeredCombatEvent = true
    end

    self:UpdateFramesBorderColor()
    self:UpdateDragonsBrightness()

    self:SetMaxBuffCount(db.general.maxBuffCount)
    self:SetMaxDebuffCount(db.general.maxDebuffCount)
end

function General:OnProfileChanged(newDB)
    self.db = newDB
    db = self.db.profile

    self:SetFramesColored()

    self:SetFrameBarTexture(db.general.barTexture)

    self:HideFramesOutOfCombat()

    self:UpdateFramesBorderColor()
    self:UpdateDragonsBrightness()
    self:SetBarBackgroundOpacity(db.general.barBackgroundOpacity)
    self:SetLevelBackgroundSize(db.general.levelBackgroundSize)

    self:SetCustomBuffSize(db.general.customBuffSize)

    self:SetMaxBuffCount(db.general.maxBuffCount)
    self:SetMaxDebuffCount(db.general.maxDebuffCount)
end

function General:ResetFriendlyFrameDefaultColors()
    EasyFrames.db.profile.general.friendlyFrameDefaultColors = { 0, 1, 0 }
end

function General:ResetEnemyFrameDefaultColors()
    EasyFrames.db.profile.general.enemyFrameDefaultColors = { 1, 0, 0 }
end

function General:ResetNeutralFrameDefaultColors()
    EasyFrames.db.profile.general.neutralFrameDefaultColors = { 1, 1, 0 }
end

function General:SetFramesColored()
    local healthBars = GetFramesHealthBar()

    for _, statusbar in pairs(healthBars) do
        if UnitIsConnected(statusbar.unit) then
            ClassColored(statusbar, statusbar.unit)
        end
    end
end

function General:MakeFramesColored(statusbar, unit)
    if not unit then
        return
    end

    if UnitIsConnected(unit) and unit == statusbar.unit then
        -- Ovrerwrite to local.
        if
            db.general.useEFTextures
            and statusbar == TargetFrame.TargetFrameContent.TargetFrameContentMain.HealthBarsContainer.HealthBar
        then
            ClassColored(statusbar, unit, GetTargetHealthBar())
        elseif
            db.general.useEFTextures
            and statusbar == FocusFrame.TargetFrameContent.TargetFrameContentMain.HealthBarsContainer.HealthBar
        then
            ClassColored(statusbar, unit, GetFocusHealthBar())
        elseif db.general.useEFTextures and statusbar == PlayerFrame_GetHealthBar() then
            ClassColored(statusbar, unit, EasyFrames.S(PlayerFrame).EasyFrames.healthbar)
        elseif
            db.general.useEFTextures
            and statusbar.unitFrame
            and (statusbar.unitFrame.isBossFrame or statusbar.unitFrame == PetFrame)
            and EasyFrames.S(statusbar.unitFrame).EasyFrames
        then
            ClassColored(statusbar, unit, EasyFrames.S(statusbar.unitFrame).EasyFrames.healthbar)
        else
            -- Old (normal) behavior.
            ClassColored(statusbar, unit)
        end
    end
end

function General:CombatStatusEvent(event)
    if event == "PLAYER_REGEN_DISABLED" then
        -- combat
        self:HideFramesOutOfCombat(true)
    else
        -- out of combat
        self:HideFramesOutOfCombat()
    end
end

function General:HideFramesOutOfCombatTargetChangedEvent()
    local showIfTargetExists = db.general.hideOutOfCombatButShowIfTargetExists
    local hasTarget = UnitExists("target")
    local inCombat = InCombatLockdown()
    local forceShow = inCombat or (showIfTargetExists and hasTarget)

    self:HideFramesOutOfCombat(forceShow)
end

function General:HideFramesOutOfCombat(forceShow)
    local hide = db.general.hideOutOfCombat
    local opacity = db.general.hideOutOfCombatOpacity

    AllFramesIterator(function(frame)
        if hide and not forceShow then
            frame:SetAlpha(opacity)

            if opacity == 0 then
                if frame:IsShown() then
                    frame:Hide()
                    EasyFrames.S(frame).__hiddenByAddon__ = true
                end
            else
                if EasyFrames.S(frame).__hiddenByAddon__ then
                    frame:Show()
                end
            end
        else
            frame:SetAlpha(1)

            if EasyFrames.S(frame).__hiddenByAddon__ then
                frame:Show()
            end
        end
    end)

    if hide and not registeredCombatEvent then
        self:RegisterEvent("PLAYER_REGEN_DISABLED", "CombatStatusEvent")
        self:RegisterEvent("PLAYER_REGEN_ENABLED", "CombatStatusEvent")
        self:RegisterEvent("PLAYER_TARGET_CHANGED", "HideFramesOutOfCombatTargetChangedEvent")
    end
end

function General:SetFrameBarTexture(value)
    local texture = Media:Fetch("statusbar", value)

    local healthBars = GetFramesHealthBar()
    local manaBars = GetFramesManaBar()

    for _, healthbar in pairs(healthBars) do
        healthbar:SetStatusBarTexture(texture)
        --healthbar:GetStatusBarTexture():SetDrawLayer("BACKGROUND", 0)
    end

    -- Player's native red "health just lost" strip; keeps its red vertex color.
    PlayerFrame_GetHealthBarContainer().PlayerFrameHealthBarAnimatedLoss:GetStatusBarTexture():SetTexture(texture)

    -- Player MyHealPredictionBar and OtherHealPredictionBar.
    PlayerFrame_GetHealthBar().MyHealPredictionBar.Fill:SetTexture(texture)
    PlayerFrame_GetHealthBar().OtherHealPredictionBar.Fill:SetTexture(texture)

    -- Player in EF mode: the native ones above are gated, the visible one is ours.
    if db.general.useEFTextures and EasyFrames.S(PlayerFrame).EasyFrames and EasyFrames.S(PlayerFrame).EasyFrames.otherHealPredictionBar then
        EasyFrames.S(PlayerFrame).EasyFrames.otherHealPredictionBar:GetStatusBarTexture():SetTexture(texture)
    end

    -- Target and Focus My/OtherHealPredictionBar.
    for _, healthbar in ipairs(GetTargetAdditinalHealthBar()) do
        healthbar:SetTexture(texture)
    end

    for _, healthbar in ipairs(GetFocusAdditinalHealthBar()) do
        healthbar:SetTexture(texture)
    end

    for _, manabar in pairs(manaBars) do
        manabar:GetStatusBarTexture():SetDrawLayer("BACKGROUND", 0)
    end
end

-- The level circle of the player, the target and the focus: all the time or only with the dragon (the option "Always show the
-- level circle").
function General:UpdateLevelBackgrounds()
    EasyFrames:GetModule("Player"):UpdateLevelBackground()
    EasyFrames.Utils.UpdateLevelBackground(TargetFrame)
    EasyFrames.Utils.UpdateLevelBackground(FocusFrame)
end

-- The frame textures that we made gray: only they are turned back, so that a gray that Blizzard has set is left alone.
local grayedFrameTextures = {}

-- The color and the brightness of the frame art. "default" keeps the colors of the art (the brightness only); any other choice
-- makes the art gray first and then tints it, so that the whole frame takes one color (a tint alone gives the gray bars and the
-- gold rings of our art different colors). The brightness darkens every color. The dragons keep their own colors and have their
-- own brightness (UpdateDragonsBrightness).
function General:UpdateFramesBorderColor()
    local brightness = db.general.brightFrameBorder
    local choice = db.general.frameBorderColor
    local color
    if choice == "custom" then
        color = db.general.frameBorderCustomColor
    else
        color = EasyFrames.Const.FRAME_BORDER_COLORS[choice]
    end

    for _, t in pairs(GetFramesTexture()) do
        if color then
            t:SetDesaturated(true)
            grayedFrameTextures[t] = true
            t:SetVertexColor(color[1] * brightness, color[2] * brightness, color[3] * brightness)
        else
            if grayedFrameTextures[t] then
                t:SetDesaturated(false)
                grayedFrameTextures[t] = nil
            end
            t:SetVertexColor(brightness, brightness, brightness)
        end
    end

    -- A level circle without a dragon has the brightness of the border.
    self:UpdateLevelBackgrounds()
end

-- The brightness of the dragons around the portraits: the target's and the focus's (Blizzard's) and the player's (ours).
function General:UpdateDragonsBrightness()
    local brightness = db.general.dragonBrightness

    for _, frame in ipairs({ TargetFrame, FocusFrame }) do
        frame.TargetFrameContainer.BossPortraitFrameTexture:SetVertexColor(brightness, brightness, brightness)
    end

    EasyFrames:GetModule("Player"):UpdateDragonBrightness()
    -- A level circle over a dragon has the brightness of the dragon.
    self:UpdateLevelBackgrounds()
end

function General:SetBarBackgroundOpacity(value)
    EasyFrames:GetModule("Core"):SetBarBackgroundOpacity(value)
end

function General:SetLevelBackgroundSize(value)
    EasyFrames.Utils.SetLevelBackgroundSize(value)
end

function General:UpdateFrames()
    local frames = {
        TargetFrame,
        FocusFrame,
    }

    for _, frame in pairs(frames) do
        frame:UpdateAuras()
    end
end

function General:SetCustomBuffSize()
    self:UpdateFrames()
end

-- With the buffs on top the lines grow up from the bottom of the container, which Blizzard anchors to the top of the frame
-- art: the first line would touch the name above the frame. The bottom padding of the container lifts the lines (it
-- does nothing for the buffs below the frame). The setters of the container work from the addon (like SetSmallAuraSize);
-- the container changes its layout only when the padding changes. Called after Blizzard's UpdateAuras, which has set
-- the layout direction (buffsOnTop) by then.
function General:UpdateAuraContainerPadding(frame)
    local container = frame.GetAuraContainer and frame:GetAuraContainer()
    if not container or not container.SetFlowLayoutPadding then
        return
    end

    local defaults = TargetFrameAuraContainerDefaults
    local bottom = defaults.FlowLayoutPaddingBottom
    if container:IsFlowLayoutMirroredVertically() and IsNameAboveFrame(frame) then
        bottom = bottom + EasyFrames.Const.AURA_ON_TOP_NAME_EXTRA_Y
    end

    container:SetFlowLayoutPadding(defaults.FlowLayoutPaddingLeft, defaults.FlowLayoutPaddingRight, defaults.FlowLayoutPaddingTop, bottom)
end

-- The sizes of the icons go to the container of the auras; Blizzard lays the lines out (and moves the cast bar under them).
-- The aura buttons themselves are not reachable from the addon: the container keeps them in the secure environment.
function General:UpdateAuras(selfFrame)
    local auraContainer = selfFrame.GetAuraContainer and selfFrame:GetAuraContainer()
    if not auraContainer or not auraContainer.SetSmallAuraSize then
        return
    end

    if db.general.customBuffSize then
        auraContainer:SetSmallAuraSize(db.general.buffSize)
        auraContainer:SetLargeAuraSize(db.general.selfBuffSize)
    else
        -- The sizes stay in the container after the custom ones are turned off: give the Blizzard ones back.
        auraContainer:SetSmallAuraSize(TargetFrameAuraContainerDefaults.SmallAuraSize)
        auraContainer:SetLargeAuraSize(TargetFrameAuraContainerDefaults.LargeAuraSize)
    end
end

function General:SetMaxBuffCount(value)
    -- Aimbot UI: left out. Limiting the auras means writing maxBuffs / maxDebuffs on the game's
    -- TargetFrame and FocusFrame, and Aimbot UI never writes fields on the game's frames.
    do return end
    if db.general.limitBuffsDebuffs then
        -- maxBuffs/maxDebuffs are fields of Blizzard's frames, read by TargetFrameMixin:UpdateAuras. Written by
        -- Easy Frames they don't break it: checked in combat with the limit on (2026-10-28), no errors.
        -- luacheck: push ignore 122
        TargetFrame.maxBuffs = value
        FocusFrame.maxBuffs = value
        -- luacheck: pop

        self:UpdateFrames()
    end
end

function General:SetMaxDebuffCount(value)
    -- Aimbot UI: left out. Limiting the auras means writing maxBuffs / maxDebuffs on the game's
    -- TargetFrame and FocusFrame, and Aimbot UI never writes fields on the game's frames.
    do return end
    if db.general.limitBuffsDebuffs then
        -- luacheck: push ignore 122 (see SetMaxBuffCount)
        TargetFrame.maxDebuffs = value
        FocusFrame.maxDebuffs = value
        -- luacheck: pop

        self:UpdateFrames()
    end
end

function General:ResetMaxBuffDebuffCount()
    -- Aimbot UI: left out. Limiting the auras means writing maxBuffs / maxDebuffs on the game's
    -- TargetFrame and FocusFrame, and Aimbot UI never writes fields on the game's frames.
    do return end
    -- luacheck: push ignore 122 (see SetMaxBuffCount)
    TargetFrame.maxBuffs = nil
    TargetFrame.maxDebuffs = nil
    FocusFrame.maxBuffs = nil
    FocusFrame.maxDebuffs = nil
    -- luacheck: pop

    self:UpdateFrames()
end
