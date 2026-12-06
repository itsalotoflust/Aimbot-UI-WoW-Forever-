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

local MODULE_NAME = "Focus"
local Focus = EasyFrames:NewModule(MODULE_NAME)
local CoreModule = EasyFrames:GetModule("Core")

local db

local UpdateHealthValues = EasyFrames.Utils.UpdateHealthValues
local UpdateManaValues = EasyFrames.Utils.UpdateManaValues
local SetClassPortraitsOldSyle = EasyFrames.Utils.SetClassPortraitsOldSyle
local SetClassPortraitsNewStyle = EasyFrames.Utils.SetClassPortraitsNewStyle
local SetElementVisibility = EasyFrames.Utils.SetElementVisibility
local DefaultPortraits = EasyFrames.Utils.DefaultPortraits

local targetFrameContentMain = EasyFrames.Utils.GetFocusFrameContentMain()
local GetFocusHealthBar = EasyFrames.Utils.GetFocusHealthBar
local UpdatePortraitAuraIcon = EasyFrames.Utils.UpdatePortraitAuraIcon
local ApplyPortraitAuraFontOptions = EasyFrames.Utils.ApplyPortraitAuraFontOptions

function Focus:OnInitialize()
    self.db = EasyFrames.db
    db = self.db.profile
end

function Focus:OnEnable()
    if db.general.useEFTextures then
        CoreModule:CreateHealthBarFor(FocusFrame)
        -- The bars of Blizzard that stay (the mana, the target of the focus) get the same dark layer.
        -- The mana bars are hidden for the units without mana, but the slot stays in the art.
        CoreModule:CreateBarBackground(targetFrameContentMain.ManaBar, true)
        CoreModule:CreateBarBackground(FocusFrameToT.HealthBar)
        CoreModule:CreateBarBackground(FocusFrameToT.ManaBar, true)
        -- After the health bar (it sets the glow clip levels this moves above the art).
        EasyFrames.Utils.RaiseFrameArtAbovePortraitAura(FocusFrame)

        self:RegisterEvent("PLAYER_ENTERING_WORLD", "PlayerEnteringWorld")
        -- The aura container of the portrait follows the unit's auras by itself (see
        -- Utils.UpdatePortraitAuraIcon); it only has to be told that the focus changed.
        self:RegisterEvent("PLAYER_FOCUS_CHANGED", "UpdateFocusPortraitAuraIcon")

        hooksecurefunc(FocusFrame, "CheckClassification", function()
            self:CheckClassification(FocusFrame)
        end)

        hooksecurefunc(FocusFrame.TargetFrameContent.TargetFrameContentMain.ManaBar, "SetStatusBarTexture", function(manaBar)
            self:ManaBar_SetStatusBarTexture(manaBar)
            EasyFrames.Utils.UseStraightManaBarArt(manaBar)
        end)

        hooksecurefunc(FocusFrameToT.ManaBar, "SetStatusBarTexture", function(manaBar)
            self:ManaBar_SetStatusBarTexture(manaBar)
        end)
    else
        hooksecurefunc(FocusFrame, "CheckClassification", function()
            self:CheckClassificationForNonEFMode(FocusFrame)
        end)
    end

    self:ApplySettings()

    hooksecurefunc(targetFrameContentMain.HealthBarsContainer.HealthBar, "UpdateTextString", function()
        self:UpdateHealthBarTextString(FocusFrame)
    end)

    hooksecurefunc(targetFrameContentMain.ManaBar, "UpdateTextString", function()
        self:UpdateManaBarTextString(FocusFrame)
    end)

    self:SecureHook("UnitFramePortrait_Update", "MakeClassPortraits")
end

function Focus:OnProfileChanged(newDB)
    self.db = newDB
    db = self.db.profile

    self:ApplySettings()

    self:UpdateHealthBarTextString(FocusFrame)
    self:UpdateManaBarTextString(FocusFrame)
    self:UpdateFocusPortraitAuraIcon()
end

function Focus:ApplySettings()
    self:MakeClassPortraits(FocusFrame)
    EasyFrames.Utils.UpdateLevelBackground(FocusFrame)

    self:ShowFocusFrameToT()
    self:ShowName(db.focus.showName)
    self:SetFrameNameFont()
    self:SetFrameNameColor()
    self:SetHealthBarsFont()
    self:SetManaBarsFont()

    self:ReverseDirectionLosingHP(db.focus.reverseDirectionLosingHP)

    self:ShowAttackBackground(db.focus.showAttackBackground)
    self:SetAttackBackgroundOpacity(db.focus.attackBackgroundOpacity)
    self:ShowPVPIcon(db.focus.showPVPIcon)
    self:ShowCastbar(db.focus.showFocusCastbar)
    self:UpdateFocusPortraitAuraIcon()
end

function Focus:PlayerEnteringWorld()
    local reputationBar = targetFrameContentMain.ReputationColor
    reputationBar:Hide()

    -- FrameTexture
    FocusFrame.TargetFrameContainer.FrameTexture:SetTexCoord(0.024, 0.99, 0.25, 1)

    FocusFrame.TargetFrameContainer.Flash:SetTexCoord(0.01, 0.985, 0.24, 1)
    FocusFrame.TargetFrameContainer.Flash:SetPoint("CENTER", FocusFrame.TargetFrameContainer.Flash:GetParent(), "CENTER", 0, 0)

    -- Level: the text and the skull go into the level ring of our frame art. The native circle
    -- (LevelBackgroundCircle) would sit under it, so it's hidden by alpha: Blizzard shows/hides it itself.
    -- The font is Midnight's: Forever's WhiteLargeNumberFont is too big for the ring.
    local ringX, ringY = EasyFrames.Const.TARGET_LEVEL_RING_X, EasyFrames.Const.TARGET_LEVEL_RING_Y
    targetFrameContentMain.LevelBackgroundCircle:SetAlpha(0)
    targetFrameContentMain.LevelText:SetFontObject(GameNormalNumberFont)
    targetFrameContentMain.LevelText:ClearAllPoints()
    targetFrameContentMain.LevelText:SetPoint("CENTER", ringX, ringY)
    FocusFrame.TargetFrameContent.TargetFrameContentContextual.HighLevelTexture:ClearAllPoints()
    FocusFrame.TargetFrameContent.TargetFrameContentContextual.HighLevelTexture:SetPoint("CENTER", ringX, ringY)
    FocusFrame.TargetFrameContent.TargetFrameContentContextual.HighLevelTexture:SetSize(
        EasyFrames.Const.LEVEL_SKULL_WIDTH,
        EasyFrames.Const.LEVEL_SKULL_HEIGHT
    )

    -- PetBattleIcon
    local point, relativeTo, relativePoint, xOffset, yOffset =
        FocusFrame.TargetFrameContent.TargetFrameContentContextual.PetBattleIcon:GetPoint()
    FocusFrame.TargetFrameContent.TargetFrameContentContextual.PetBattleIcon:ClearAllPoints()
    FocusFrame.TargetFrameContent.TargetFrameContentContextual.PetBattleIcon:SetPoint(
        point,
        relativeTo,
        relativePoint,
        xOffset + 5,
        yOffset + 20
    )

    -- Threat Frame
    local numericalThreat = FocusFrame.TargetFrameContent.TargetFrameContentContextual.NumericalThreat
    numericalThreat:SetScale(0.8)
    -- The position and the frame level: Focus:SetThreatPlatePosition.
    FocusFrameBG:Hide()

    -- HealthBar
    local originHealthBar = targetFrameContentMain.HealthBarsContainer.HealthBar
    local localHealthBar = GetFocusHealthBar()

    -- Something like permanent hide.
    originHealthBar:GetStatusBarTexture():SetAlpha(0)
    originHealthBar.MyHealPredictionBar:SetAlpha(0)
    originHealthBar.OtherHealPredictionBar:SetAlpha(0)
    originHealthBar.TotalAbsorbBar:SetAlpha(0)
    originHealthBar.OverAbsorbGlow:SetAlpha(0)
    originHealthBar.OverHealAbsorbGlow:SetAlpha(0)
    originHealthBar.HealAbsorbBar:SetAlpha(0)
    targetFrameContentMain.HealthBarsContainer.TempMaxHealthLoss:SetAlpha(0)

    localHealthBar:SetPoint("CENTER", FocusFrame, "CENTER", -30, 8)

    -- Dead text and the texts of the bar
    self:SetHealthBarTextsPosition()

    -- ManaBar
    EasyFrames.Utils.FitTargetManaBar(targetFrameContentMain.ManaBar, FocusFrame.TargetFrameContainer)

    -- Native text anchors (CENTER x=-4, RIGHT x=-13) are offset for Blizzard's art, where the
    -- bar runs under the portrait; with the bar fitted to its slot the text goes back to the
    -- middle / a small inset from the edges (the bar runs MANABAR_ART_EDGE under the border).
    local manaBar = targetFrameContentMain.ManaBar
    local textInset = 2 + EasyFrames.Const.MANABAR_ART_EDGE
    CoreModule:MoveRegion(manaBar.TextString, "CENTER", manaBar, "CENTER", 0, 0)
    CoreModule:MoveRegion(manaBar.LeftText, "LEFT", manaBar, "LEFT", textInset, 0)
    CoreModule:MoveRegion(manaBar.RightText, "RIGHT", manaBar, "RIGHT", -textInset, 0)
    -- The level of the container, not of the art's parent (the art moved to a frame above the portrait aura).
    targetFrameContentMain.ManaBar:SetFrameLevel(FocusFrame.TargetFrameContainer:GetFrameLevel())

    -- FocusFrameToT
    FocusFrameToT:ClearAllPoints()
    FocusFrameToT:SetPoint("CENTER", FocusFrame, "CENTER", 84, -50)

    FocusFrameToT.FrameTexture:SetTexture(Media:Fetch("frames", "targetoftarget"))
    FocusFrameToT.FrameTexture:SetTexCoord(0, 0.97, 0, 0.8)
    FocusFrameToT.FrameTexture:ClearAllPoints()
    FocusFrameToT.FrameTexture:SetPoint("CENTER", FocusFrameToT, "CENTER", 0, EasyFrames.Const.TOT_ART_Y)

    -- Over the dragon of the frame; the bars below follow the level of the frame.
    EasyFrames.Utils.RaiseTargetOfTargetFrame(FocusFrame, FocusFrameToT)
    FocusFrameToT.HealthBar:SetFrameLevel(FocusFrameToT.FrameTexture:GetParent():GetFrameLevel())
    FocusFrameToT.ManaBar:SetFrameLevel(FocusFrameToT.FrameTexture:GetParent():GetFrameLevel())
    EasyFrames.Utils.UnmaskManaFill(FocusFrameToT.ManaBar)

    FocusFrameToT.HealthBar:GetStatusBarTexture():SetDrawLayer("BACKGROUND")

    --FocusFrameToT.name:ClearAllPoints();
    --FocusFrameToT.name:SetPoint("CENTER", FocusFrameToT, "CENTER", 18, 15);
end

function Focus:UpdateFocusPortraitAuraIcon()
    local portraitBuffsFontOptions = {
        family = db.focus.portraitBuffsFontFamily,
        style = db.focus.portraitBuffsFontStyle,
        size = db.focus.portraitBuffsFontSize,
    }

    -- With every filter off the portrait container is taken down.
    local auraFilters = {
        {
            enabled = db.focus.showBigDefensiveBuffs,
            filter = "HELPFUL|BIG_DEFENSIVE",
        },
        {
            enabled = db.focus.showCCDebuffs,
            filter = "HARMFUL|CROWD_CONTROL",
        },
        {
            enabled = db.focus.showExternalDefensiveBuffs,
            filter = "HELPFUL|EXTERNAL_DEFENSIVE",
        },
    }

    UpdatePortraitAuraIcon(FocusFrame, "focus", portraitBuffsFontOptions, auraFilters)
end

function Focus:UpdateFocusPortraitAuraIconFont()
    if db.focus.showBigDefensiveBuffs or db.focus.showCCDebuffs or db.focus.showExternalDefensiveBuffs then
        local portraitBuffsFontOptions = {
            family = db.focus.portraitBuffsFontFamily,
            style = db.focus.portraitBuffsFontStyle,
            size = db.focus.portraitBuffsFontSize,
        }

        ApplyPortraitAuraFontOptions(FocusFrame, portraitBuffsFontOptions)
    end
end

function Focus:CheckClassification()
    local texture = Media:Fetch("statusbar", db.general.barTexture)
    local healthBar = EasyFrames.Utils.GetFocusHealthBar()

    healthBar:SetStatusBarTexture(texture)

    FocusFrame.TargetFrameContainer.FrameTexture:SetTexture(Media:Fetch("frames", "target-frame"))
    FocusFrame.TargetFrameContainer.Flash:SetTexture(Media:Fetch("misc", "player-status-flash"))

    FocusFrameToT.ManaBar:GetStatusBarTexture():SetDrawLayer("BACKGROUND")

    EasyFrames.Utils.UpdateLevelBackground(FocusFrame)

    if db.focus.focusNameColorByClass then
        self:SetFrameNameColor()
    end
end

function Focus:CheckClassificationForNonEFMode(frame)
    local healthBar = frame.TargetFrameContent.TargetFrameContentMain.HealthBarsContainer.HealthBar

    healthBar:SetStatusBarTexture(Media:Fetch("statusbar", db.general.barTexture))
    healthBar:GetStatusBarTexture():SetDrawLayer("BACKGROUND", 0)

    if db.focus.focusNameColorByClass then
        self:SetFrameNameColor()
    end
end

function Focus:ManaBar_SetStatusBarTexture(manaBar)
    manaBar:GetStatusBarTexture():SetDrawLayer("BACKGROUND")
end

function Focus:MakeClassPortraits(frame)
    if frame and frame.portrait and (frame.unit == "focus" or frame.unit == "focustarget") then
        if db.focus.portrait == "2" then
            SetClassPortraitsOldSyle(frame)
        elseif db.focus.portrait == "3" then
            SetClassPortraitsNewStyle(frame)
        else
            DefaultPortraits(frame)
        end
    end
end

function Focus:UpdateHealthBarTextString(frame)
    if frame.unit == "focus" then
        UpdateHealthValues(targetFrameContentMain.HealthBarsContainer.HealthBar, db.focus)
    end
end

function Focus:UpdateManaBarTextString(frame)
    if frame.unit == "focus" then
        UpdateManaValues(targetFrameContentMain.ManaBar, db.focus)
    end
end

function Focus:ShowFocusFrameToT()
    if db.focus.showToTFrame then
        FocusFrame.totFrame:SetAlpha(1)
    else
        FocusFrame.totFrame:SetAlpha(0)
    end
end

function Focus:ShowName(value)
    if value then
        FocusFrame.name:Show()
    else
        FocusFrame.name:Hide()
    end

    self:ShowNameInsideFrame()
end

-- The option "Show the name inside the frame": the name goes down into the health bar and the texts of the bar make room.
local function IsNameInsideFrame()
    return db.general.useEFTextures and db.focus.showName and db.focus.showNameInsideFrame
end

-- The texts of the health bar on our bar; with the name inside the frame they are lower, so that the name and the numbers
-- do not overlap.
function Focus:SetHealthBarTextsPosition()
    local originHealthBar = targetFrameContentMain.HealthBarsContainer.HealthBar
    local localHealthBar = GetFocusHealthBar()
    local yOffset = IsNameInsideFrame() and -EasyFrames.Const.NAME_INSIDE_FRAME_TEXT_SHIFT or 0
    local inset = EasyFrames.Const.HEALTHBAR_TEXT_INSET

    CoreModule:MoveRegion(targetFrameContentMain.HealthBarsContainer.DeadText, "CENTER", localHealthBar, "CENTER", 0, yOffset, true)
    CoreModule:MoveRegion(originHealthBar.TextString, "CENTER", localHealthBar, "CENTER", 0, yOffset, true)
    CoreModule:MoveRegion(originHealthBar.RightText, "RIGHT", localHealthBar, "RIGHT", -inset, yOffset, true)
    CoreModule:MoveRegion(originHealthBar.LeftText, "LEFT", localHealthBar, "LEFT", inset, yOffset, true)
end

function Focus:SetThreatPlatePosition()
    EasyFrames.Utils.PlaceThreatPlate(FocusFrame, GetFocusHealthBar(), IsNameInsideFrame())
end

function Focus:ShowNameInsideFrame()
    if not db.general.useEFTextures then
        return
    end

    self:SetThreatPlatePosition()

    local yOffset = -13
    if IsNameInsideFrame() then
        yOffset = yOffset - EasyFrames.Const.NAME_INSIDE_FRAME_NAME_SHIFT
    end

    FocusFrame.name:SetJustifyH("CENTER")
    FocusFrame.name:SetWidth(108)
    FocusFrame.name:SetPoint("TOPLEFT", 36, yOffset)

    self:SetHealthBarTextsPosition()
end

function Focus:SetHealthBarsFont()
    local fontSize = db.focus.healthBarFontSize
    local fontFamily = Media:Fetch("font", db.focus.healthBarFontFamily)
    local fontStyle = db.focus.healthBarFontStyle

    local healthBar = targetFrameContentMain.HealthBarsContainer.HealthBar

    healthBar.TextString:SetFont(fontFamily, fontSize, fontStyle)
    healthBar.RightText:SetFont(fontFamily, fontSize, fontStyle)
    healthBar.LeftText:SetFont(fontFamily, fontSize, fontStyle)
end

function Focus:SetManaBarsFont()
    local fontSize = db.focus.manaBarFontSize
    local fontFamily = Media:Fetch("font", db.focus.manaBarFontFamily)
    local fontStyle = db.focus.manaBarFontStyle

    local manaBar = targetFrameContentMain.ManaBar

    manaBar.TextString:SetFont(fontFamily, fontSize, fontStyle)
    manaBar.RightText:SetFont(fontFamily, fontSize, fontStyle)
    manaBar.LeftText:SetFont(fontFamily, fontSize, fontStyle)
end

function Focus:SetFrameNameFont()
    local fontFamily = Media:Fetch("font", db.focus.focusNameFontFamily)
    local fontSize = db.focus.focusNameFontSize
    local fontStyle = db.focus.focusNameFontStyle

    FocusFrame.name:SetFont(fontFamily, fontSize, fontStyle)
end

function Focus:SetFrameNameColor()
    local color = db.focus.focusNameColor
    local classColor = EasyFrames.Utils.GetColorByClass(FocusFrame)

    if db.focus.focusNameColorByClass and classColor then
        EasyFrames.Utils.SetTextColor(FocusFrame.name, classColor)
    else
        EasyFrames.Utils.SetTextColor(FocusFrame.name, color)
    end
end

function Focus:ResetFrameNameColor()
    EasyFrames.db.profile.focus.focusNameColor = { unpack(EasyFrames.Const.DEFAULT_FRAMES_NAME_COLOR) }
end

function Focus:ReverseDirectionLosingHP(value)
    local healthBar = GetFocusHealthBar()
    local manaBar = targetFrameContentMain.ManaBar

    healthBar:SetReverseFill(value)
    manaBar:SetReverseFill(value)
end

function Focus:SetAttackBackgroundOpacity(value)
    FocusFrame.TargetFrameContainer.Flash:SetAlpha(value)
end

function Focus:ShowAttackBackground(value)
    local frame = FocusFrame.TargetFrameContainer.Flash
    SetElementVisibility(self, frame, value, function()
        return UnitAffectingCombat("focus")
    end)
end

function Focus:ShowCastbar(value)
    EasyFrames.Utils.ShowCastbar(FocusFrame.spellbar, value)
end

-- Forever's only PvP indicator is the faction icon next to the level (PvpBackgroundIcon):
-- there is no prestige art, and the Mainline PvpIcon is never shown. Hidden by alpha: Blizzard
-- shows it through TextureMetatable.SetShown, which a hook on the icon's Show never sees.
function Focus:ShowPVPIcon(value)
    FocusFrame.TargetFrameContent.TargetFrameContentContextual.PvpBackgroundIcon:SetAlpha(value and 1 or 0)
end
