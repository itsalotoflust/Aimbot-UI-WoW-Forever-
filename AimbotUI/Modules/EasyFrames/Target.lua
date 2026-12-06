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

local MODULE_NAME = "Target"
local Target = EasyFrames:NewModule(MODULE_NAME)
local CoreModule = EasyFrames:GetModule("Core")

local db

local UpdateHealthValues = EasyFrames.Utils.UpdateHealthValues
local UpdateManaValues = EasyFrames.Utils.UpdateManaValues
local SetClassPortraitsOldSyle = EasyFrames.Utils.SetClassPortraitsOldSyle
local SetClassPortraitsNewStyle = EasyFrames.Utils.SetClassPortraitsNewStyle
local SetElementVisibility = EasyFrames.Utils.SetElementVisibility
local DefaultPortraits = EasyFrames.Utils.DefaultPortraits

local targetFrameContentMain = EasyFrames.Utils.GetTargetFrameContentMain()
local GetTargetHealthBar = EasyFrames.Utils.GetTargetHealthBar
local UpdatePortraitAuraIcon = EasyFrames.Utils.UpdatePortraitAuraIcon
local ApplyPortraitAuraFontOptions = EasyFrames.Utils.ApplyPortraitAuraFontOptions

function Target:OnInitialize()
    self.db = EasyFrames.db
    db = self.db.profile
end

function Target:OnEnable()
    if db.general.useEFTextures then
        CoreModule:CreateHealthBarFor(TargetFrame)
        -- The bars of Blizzard that stay (the mana, the target of the target) get the same dark layer.
        -- The mana bars are hidden for the units without mana, but the slot stays in the art.
        CoreModule:CreateBarBackground(targetFrameContentMain.ManaBar, true)
        CoreModule:CreateBarBackground(TargetFrameToT.HealthBar)
        CoreModule:CreateBarBackground(TargetFrameToT.ManaBar, true)
        -- After the health bar (it sets the glow clip levels this moves above the art).
        EasyFrames.Utils.RaiseFrameArtAbovePortraitAura(TargetFrame)

        self:RegisterEvent("PLAYER_ENTERING_WORLD", "PlayerEnteringWorld")
        -- The aura container of the portrait follows the unit's auras by itself (see
        -- Utils.UpdatePortraitAuraIcon); it only has to be told that the target changed.
        self:RegisterEvent("PLAYER_TARGET_CHANGED", "UpdateTargetPortraitAuraIcon")

        hooksecurefunc(TargetFrame, "CheckClassification", function()
            self:CheckClassification(TargetFrame)
        end)

        hooksecurefunc(TargetFrame.TargetFrameContent.TargetFrameContentMain.ManaBar, "SetStatusBarTexture", function(manaBar)
            self:ManaBar_SetStatusBarTexture(manaBar)
            EasyFrames.Utils.UseStraightManaBarArt(manaBar)
        end)

        hooksecurefunc(TargetFrameToT.ManaBar, "SetStatusBarTexture", function(manaBar)
            self:ManaBar_SetStatusBarTexture(manaBar)
        end)
    else
        hooksecurefunc(TargetFrame, "CheckClassification", function()
            self:CheckClassificationForNonEFMode(TargetFrame)
        end)
    end

    self:ApplySettings()

    hooksecurefunc(targetFrameContentMain.HealthBarsContainer.HealthBar, "UpdateTextString", function()
        self:UpdateHealthBarTextString(TargetFrame)
    end)

    hooksecurefunc(targetFrameContentMain.ManaBar, "UpdateTextString", function()
        self:UpdateManaBarTextString(TargetFrame)
    end)

    self:SecureHook("UnitFramePortrait_Update", "MakeClassPortraits")
end

function Target:OnProfileChanged(newDB)
    self.db = newDB
    db = self.db.profile

    self:ApplySettings()

    self:UpdateHealthBarTextString(TargetFrame)
    self:UpdateManaBarTextString(TargetFrame)
    self:UpdateTargetPortraitAuraIcon()
end

function Target:ApplySettings()
    self:MakeClassPortraits(TargetFrame)
    EasyFrames.Utils.UpdateLevelBackground(TargetFrame)

    self:ShowTargetFrameToT()
    self:ShowName(db.target.showName)
    self:SetFrameNameFont()
    self:SetFrameNameColor()
    self:SetHealthBarsFont()
    self:SetManaBarsFont()

    self:ReverseDirectionLosingHP(db.target.reverseDirectionLosingHP)

    self:ShowAttackBackground(db.target.showAttackBackground)
    self:SetAttackBackgroundOpacity(db.target.attackBackgroundOpacity)
    self:ShowPVPIcon(db.target.showPVPIcon)
    self:ShowCastbar(db.target.showTargetCastbar)
    self:UpdateTargetPortraitAuraIcon()
end

function Target:PlayerEnteringWorld()
    local reputationBar = targetFrameContentMain.ReputationColor
    reputationBar:Hide()

    -- FrameTexture
    TargetFrame.TargetFrameContainer.FrameTexture:SetTexCoord(0.024, 0.99, 0.25, 1)

    TargetFrame.TargetFrameContainer.Flash:SetTexCoord(0.01, 0.985, 0.24, 1)
    TargetFrame.TargetFrameContainer.Flash:SetPoint("CENTER", TargetFrame.TargetFrameContainer.Flash:GetParent(), "CENTER", 0, 0)

    -- Level: the text and the skull go into the level ring of our frame art. The native circle
    -- (LevelBackgroundCircle) would sit under it, so it's hidden by alpha: Blizzard shows/hides it itself.
    -- The font is Midnight's: Forever's WhiteLargeNumberFont is too big for the ring.
    local ringX, ringY = EasyFrames.Const.TARGET_LEVEL_RING_X, EasyFrames.Const.TARGET_LEVEL_RING_Y
    targetFrameContentMain.LevelBackgroundCircle:SetAlpha(0)
    targetFrameContentMain.LevelText:SetFontObject(GameNormalNumberFont)
    targetFrameContentMain.LevelText:ClearAllPoints()
    targetFrameContentMain.LevelText:SetPoint("CENTER", ringX, ringY)
    TargetFrame.TargetFrameContent.TargetFrameContentContextual.HighLevelTexture:ClearAllPoints()
    TargetFrame.TargetFrameContent.TargetFrameContentContextual.HighLevelTexture:SetPoint("CENTER", ringX, ringY)
    TargetFrame.TargetFrameContent.TargetFrameContentContextual.HighLevelTexture:SetSize(
        EasyFrames.Const.LEVEL_SKULL_WIDTH,
        EasyFrames.Const.LEVEL_SKULL_HEIGHT
    )

    -- PetBattleIcon
    local point, relativeTo, relativePoint, xOffset, yOffset =
        TargetFrame.TargetFrameContent.TargetFrameContentContextual.PetBattleIcon:GetPoint()
    TargetFrame.TargetFrameContent.TargetFrameContentContextual.PetBattleIcon:ClearAllPoints()
    TargetFrame.TargetFrameContent.TargetFrameContentContextual.PetBattleIcon:SetPoint(
        point,
        relativeTo,
        relativePoint,
        xOffset + 5,
        yOffset + 20
    )

    -- Threat Frame
    local numericalThreat = TargetFrame.TargetFrameContent.TargetFrameContentContextual.NumericalThreat
    numericalThreat:SetScale(0.8)
    -- The position and the frame level: Target:SetThreatPlatePosition.
    TargetFrameBG:Hide()

    -- HealthBar
    local originHealthBar = targetFrameContentMain.HealthBarsContainer.HealthBar
    local localHealthBar = GetTargetHealthBar()

    -- Something like permanent hide.
    originHealthBar:GetStatusBarTexture():SetAlpha(0)
    originHealthBar.MyHealPredictionBar:SetAlpha(0)
    originHealthBar.OtherHealPredictionBar:SetAlpha(0)
    originHealthBar.TotalAbsorbBar:SetAlpha(0)
    originHealthBar.OverAbsorbGlow:SetAlpha(0)
    originHealthBar.OverHealAbsorbGlow:SetAlpha(0)
    originHealthBar.HealAbsorbBar:SetAlpha(0)
    targetFrameContentMain.HealthBarsContainer.TempMaxHealthLoss:SetAlpha(0)

    localHealthBar:SetPoint("CENTER", TargetFrame, "CENTER", -30, 8)
    --localHealthBar:SetPoint("CENTER", TargetFrame, "CENTER", 180, 8); -- DEBUG;

    -- Dead text and the texts of the bar
    self:SetHealthBarTextsPosition()

    -- ManaBar
    EasyFrames.Utils.FitTargetManaBar(targetFrameContentMain.ManaBar, TargetFrame.TargetFrameContainer)

    -- Native text anchors (CENTER x=-4, RIGHT x=-13) are offset for Blizzard's art, where the
    -- bar runs under the portrait; with the bar fitted to its slot the text goes back to the
    -- middle / a small inset from the edges (the bar runs MANABAR_ART_EDGE under the border).
    local manaBar = targetFrameContentMain.ManaBar
    local textInset = 2 + EasyFrames.Const.MANABAR_ART_EDGE
    CoreModule:MoveRegion(manaBar.TextString, "CENTER", manaBar, "CENTER", 0, 0)
    CoreModule:MoveRegion(manaBar.LeftText, "LEFT", manaBar, "LEFT", textInset, 0)
    CoreModule:MoveRegion(manaBar.RightText, "RIGHT", manaBar, "RIGHT", -textInset, 0)
    -- The level of the container, not of the art's parent (the art moved to a frame above the portrait aura).
    targetFrameContentMain.ManaBar:SetFrameLevel(TargetFrame.TargetFrameContainer:GetFrameLevel())
    -- ManaBarMask stays shown, but FitTargetManaBar takes it off the fill (Forever's mask cuts our bar).

    -- TargetFrameToT
    TargetFrameToT:ClearAllPoints()
    TargetFrameToT:SetPoint("CENTER", TargetFrame, "CENTER", 84, -50)

    TargetFrameToT.FrameTexture:SetTexture(Media:Fetch("frames", "targetoftarget"))
    TargetFrameToT.FrameTexture:SetTexCoord(0, 0.97, 0, 0.8)
    TargetFrameToT.FrameTexture:ClearAllPoints()
    TargetFrameToT.FrameTexture:SetPoint("CENTER", TargetFrameToT, "CENTER", 0, EasyFrames.Const.TOT_ART_Y)

    -- Over the dragon of the frame; the bars below follow the level of the frame.
    EasyFrames.Utils.RaiseTargetOfTargetFrame(TargetFrame, TargetFrameToT)
    TargetFrameToT.HealthBar:SetFrameLevel(TargetFrameToT.FrameTexture:GetParent():GetFrameLevel())
    TargetFrameToT.ManaBar:SetFrameLevel(TargetFrameToT.FrameTexture:GetParent():GetFrameLevel())
    EasyFrames.Utils.UnmaskManaFill(TargetFrameToT.ManaBar)

    TargetFrameToT.HealthBar:GetStatusBarTexture():SetDrawLayer("BACKGROUND")

    --TargetFrameToT.name:ClearAllPoints();
    --TargetFrameToT.name:SetPoint("CENTER", TargetFrameToT, "CENTER", 18, 15);
end

function Target:CheckClassification()
    local texture = Media:Fetch("statusbar", db.general.barTexture)
    local healthBar = EasyFrames.Utils.GetTargetHealthBar()

    healthBar:SetStatusBarTexture(texture)

    TargetFrame.TargetFrameContainer.FrameTexture:SetTexture(Media:Fetch("frames", "target-frame"))
    TargetFrame.TargetFrameContainer.Flash:SetTexture(Media:Fetch("misc", "player-status-flash"))

    TargetFrameToT.ManaBar:GetStatusBarTexture():SetDrawLayer("BACKGROUND")

    EasyFrames.Utils.UpdateLevelBackground(TargetFrame)

    if db.target.targetNameColorByClass then
        self:SetFrameNameColor()
    end
end

function Target:CheckClassificationForNonEFMode(frame)
    local healthBar = frame.TargetFrameContent.TargetFrameContentMain.HealthBarsContainer.HealthBar

    healthBar:SetStatusBarTexture(Media:Fetch("statusbar", db.general.barTexture))
    healthBar:GetStatusBarTexture():SetDrawLayer("BACKGROUND", 0)

    if db.target.targetNameColorByClass then
        self:SetFrameNameColor()
    end
end

function Target:ManaBar_SetStatusBarTexture(manaBar)
    manaBar:GetStatusBarTexture():SetDrawLayer("BACKGROUND")
end

function Target:MakeClassPortraits(frame)
    if frame and frame.portrait and (frame.unit == "target" or frame.unit == "targettarget") then
        if db.target.portrait == "2" then
            SetClassPortraitsOldSyle(frame)
        elseif db.target.portrait == "3" then
            SetClassPortraitsNewStyle(frame)
        else
            DefaultPortraits(frame)
        end
    end
end

function Target:UpdateHealthBarTextString(frame)
    if frame.unit == "target" then
        UpdateHealthValues(targetFrameContentMain.HealthBarsContainer.HealthBar, db.target)
    end
end

function Target:UpdateManaBarTextString(frame)
    if frame.unit == "target" then
        UpdateManaValues(targetFrameContentMain.ManaBar, db.target)
    end
end

function Target:ShowTargetFrameToT()
    if db.target.showToTFrame then
        TargetFrame.totFrame:SetAlpha(1)
    else
        TargetFrame.totFrame:SetAlpha(0)
    end
end

function Target:ShowName(value)
    if value then
        TargetFrame.name:Show()
    else
        TargetFrame.name:Hide()
    end

    self:ShowNameInsideFrame()
end

-- The option "Show the name inside the frame": the name goes down into the health bar and the texts of the bar make room.
local function IsNameInsideFrame()
    return db.general.useEFTextures and db.target.showName and db.target.showNameInsideFrame
end

-- The texts of the health bar on our bar; with the name inside the frame they are lower, so that the name and the numbers
-- do not overlap.
function Target:SetHealthBarTextsPosition()
    local originHealthBar = targetFrameContentMain.HealthBarsContainer.HealthBar
    local localHealthBar = GetTargetHealthBar()
    local yOffset = IsNameInsideFrame() and -EasyFrames.Const.NAME_INSIDE_FRAME_TEXT_SHIFT or 0
    local inset = EasyFrames.Const.HEALTHBAR_TEXT_INSET

    CoreModule:MoveRegion(targetFrameContentMain.HealthBarsContainer.DeadText, "CENTER", localHealthBar, "CENTER", 0, yOffset, true)
    CoreModule:MoveRegion(originHealthBar.TextString, "CENTER", localHealthBar, "CENTER", 0, yOffset, true)
    CoreModule:MoveRegion(originHealthBar.RightText, "RIGHT", localHealthBar, "RIGHT", -inset, yOffset, true)
    CoreModule:MoveRegion(originHealthBar.LeftText, "LEFT", localHealthBar, "LEFT", inset, yOffset, true)
end

function Target:SetThreatPlatePosition()
    EasyFrames.Utils.PlaceThreatPlate(TargetFrame, GetTargetHealthBar(), IsNameInsideFrame())
end

function Target:ShowNameInsideFrame()
    if not db.general.useEFTextures then
        return
    end

    self:SetThreatPlatePosition()

    local yOffset = -14
    if IsNameInsideFrame() then
        yOffset = yOffset - EasyFrames.Const.NAME_INSIDE_FRAME_NAME_SHIFT
    end

    TargetFrame.name:SetJustifyH("CENTER")
    TargetFrame.name:SetWidth(108)
    TargetFrame.name:SetPoint("TOPLEFT", 36, yOffset)

    self:SetHealthBarTextsPosition()
end

function Target:SetHealthBarsFont()
    local fontSize = db.target.healthBarFontSize
    local fontFamily = Media:Fetch("font", db.target.healthBarFontFamily)
    local fontStyle = db.target.healthBarFontStyle

    local healthBar = targetFrameContentMain.HealthBarsContainer.HealthBar

    healthBar.TextString:SetFont(fontFamily, fontSize, fontStyle)
    healthBar.RightText:SetFont(fontFamily, fontSize, fontStyle)
    healthBar.LeftText:SetFont(fontFamily, fontSize, fontStyle)
end

function Target:SetManaBarsFont()
    local fontSize = db.target.manaBarFontSize
    local fontFamily = Media:Fetch("font", db.target.manaBarFontFamily)
    local fontStyle = db.target.manaBarFontStyle

    local manaBar = targetFrameContentMain.ManaBar

    manaBar.TextString:SetFont(fontFamily, fontSize, fontStyle)
    manaBar.RightText:SetFont(fontFamily, fontSize, fontStyle)
    manaBar.LeftText:SetFont(fontFamily, fontSize, fontStyle)
end

function Target:SetFrameNameFont()
    local fontFamily = Media:Fetch("font", db.target.targetNameFontFamily)
    local fontSize = db.target.targetNameFontSize
    local fontStyle = db.target.targetNameFontStyle

    TargetFrame.name:SetFont(fontFamily, fontSize, fontStyle)
end

function Target:SetFrameNameColor()
    local color = db.target.targetNameColor
    local classColor = EasyFrames.Utils.GetColorByClass(TargetFrame)

    if db.target.targetNameColorByClass and classColor then
        EasyFrames.Utils.SetTextColor(TargetFrame.name, classColor)
    else
        EasyFrames.Utils.SetTextColor(TargetFrame.name, color)
    end
end

function Target:ResetFrameNameColor()
    EasyFrames.db.profile.target.targetNameColor = { unpack(EasyFrames.Const.DEFAULT_FRAMES_NAME_COLOR) }
end

function Target:ReverseDirectionLosingHP(value)
    local healthBar = GetTargetHealthBar()
    local manaBar = targetFrameContentMain.ManaBar

    healthBar:SetReverseFill(value)
    manaBar:SetReverseFill(value)
end

function Target:ShowAttackBackground(value)
    local frame = TargetFrame.TargetFrameContainer.Flash
    SetElementVisibility(self, frame, value, function()
        return UnitAffectingCombat("target")
    end)
end

function Target:SetAttackBackgroundOpacity(value)
    TargetFrame.TargetFrameContainer.Flash:SetAlpha(value)
end

function Target:ShowCastbar(value)
    EasyFrames.Utils.ShowCastbar(TargetFrame.spellbar, value)
end

-- Forever's only PvP indicator is the faction icon next to the level (PvpBackgroundIcon):
-- there is no prestige art, and the Mainline PvpIcon is never shown. Hidden by alpha: Blizzard
-- shows it through TextureMetatable.SetShown, which a hook on the icon's Show never sees.
function Target:ShowPVPIcon(value)
    TargetFrame.TargetFrameContent.TargetFrameContentContextual.PvpBackgroundIcon:SetAlpha(value and 1 or 0)
end

function Target:UpdateTargetPortraitAuraIcon()
    local portraitBuffsFontOptions = {
        family = db.target.portraitBuffsFontFamily,
        style = db.target.portraitBuffsFontStyle,
        size = db.target.portraitBuffsFontSize,
    }

    -- With every filter off the portrait container is taken down.
    local auraFilters = {
        {
            enabled = db.target.showBigDefensiveBuffs,
            filter = "HELPFUL|BIG_DEFENSIVE",
        },
        {
            enabled = db.target.showCCDebuffs,
            filter = "HARMFUL|CROWD_CONTROL",
        },
        {
            enabled = db.target.showExternalDefensiveBuffs,
            filter = "HELPFUL|EXTERNAL_DEFENSIVE",
        },
    }

    UpdatePortraitAuraIcon(TargetFrame, "target", portraitBuffsFontOptions, auraFilters)
end

function Target:UpdateTargetPortraitAuraIconFont()
    if db.target.showBigDefensiveBuffs or db.target.showCCDebuffs or db.target.showExternalDefensiveBuffs then
        local portraitBuffsFontOptions = {
            family = db.target.portraitBuffsFontFamily,
            style = db.target.portraitBuffsFontStyle,
            size = db.target.portraitBuffsFontSize,
        }

        ApplyPortraitAuraFontOptions(TargetFrame, portraitBuffsFontOptions)
    end
end
