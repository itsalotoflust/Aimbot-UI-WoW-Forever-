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

local MODULE_NAME = "Pet"
local Pet = EasyFrames:NewModule(MODULE_NAME)

local db

local UpdateHealthValues = EasyFrames.Utils.UpdateHealthValues
local UpdateManaValues = EasyFrames.Utils.UpdateManaValues

-- Our own bars are where Midnight's native ones were (PetFrame.xml of the live client), because our frame art
-- is made for them. Forever moves the native ones 1.5 lower (PetFrameMixin:OnLoad in Camelot); they are protected,
-- so they can't be moved, and the art can't follow them without leaving its glow (PetFrameFlash) behind.
-- Health: { point, point of PetPortrait, x, y }; mana hangs under it: { point, point of the health bar, x, y }.
local HEALTHBAR_WIDTH = 70
local HEALTHBAR_HEIGHT = 10
local HEALTHBAR_ANCHOR = { "BOTTOMLEFT", "RIGHT", 2, -3.5 }
-- 76, not Midnight's 74: Forever's mana bar ends further right than the health bar (-3 and 77 wide in Camelot's
-- PetFrameMixin:OnLoad, from the left edge of the health bar), and the art is made for that. 74 left the bar short at
-- the right end, 78 was a little too long (picked in game).
local MANABAR_WIDTH = 76
local MANABAR_HEIGHT = 7
local MANABAR_ANCHOR = { "TOPLEFT", "BOTTOMLEFT", -4, -1 }

local OnShowHookScript = function(frame)
    frame:Hide()
end

local OnSetTextHookScript = function(frame, _, flag)
    if flag ~= "EasyFramesHookSetText" and not db.pet.showHitIndicator then
        frame:SetText(nil, "EasyFramesHookSetText")
    end
end

function Pet:OnInitialize()
    self.db = EasyFrames.db
    db = self.db.profile
end

function Pet:OnEnable()
    if db.general.useEFTextures then
        self:SecureHook("PlayerFrame_UpdateArt", "PlayerFrame_UpdateArt")

        self:CreateOwnBars()

        -- The name: Blizzard puts it at (2, -1) of the top right of the portrait in Forever (PetFrameMixin:OnLoad in
        -- Camelot); a little higher looks better over our art. The position is kept if Blizzard sets it again.
        EasyFrames:GetModule("Core"):MoveRegion(PetName, "TOPLEFT", PetPortrait, "TOPRIGHT", 2, EasyFrames.Const.PET_NAME_Y)
    end

    self:SetHealthBarsFont()
    self:ShowName(db.pet.showName)
    self:SetFrameNameFont()
    self:SetFrameNameColor()
    self:SetManaBarsFont()
    self:ShowHitIndicator(db.pet.showHitIndicator)

    self:ShowStatusTexture(db.pet.showStatusTexture)
    self:ShowAttackBackground(db.pet.showAttackBackground)
    self:SetAttackBackgroundOpacity(db.pet.attackBackgroundOpacity)

    hooksecurefunc(PetFrameHealthBar, "UpdateTextString", function()
        self:UpdateHealthBarTextString(PetFrame)
    end)

    hooksecurefunc(PetFrameManaBar, "UpdateTextString", function()
        self:UpdateManaBarTextString(PetFrame)
    end)
end

function Pet:OnProfileChanged(newDB)
    self.db = newDB
    db = self.db.profile

    self:SetHealthBarsFont()
    self:ShowName(db.pet.showName)
    self:SetFrameNameFont()
    self:SetFrameNameColor()
    self:SetManaBarsFont()
    self:ShowHitIndicator(db.pet.showHitIndicator)

    self:ShowStatusTexture(db.pet.showStatusTexture)
    self:ShowAttackBackground(db.pet.showAttackBackground)
    self:SetAttackBackgroundOpacity(db.pet.attackBackgroundOpacity)

    self:UpdateHealthBarTextString(PetFrame)
    self:UpdateManaBarTextString(PetFrame)
end

-- Our own health and mana bars (like Boss, Core:CreateHealthBarFor / CreateManaBarFor): no protected frame is moved.
-- The native fills stay, gated to alpha 0, and keep working as the source of the texts and of Blizzard's own updates;
-- their texts are moved onto our bars. The background of the bars (Core:CreateBarBackground) comes with ours.
-- Not handled: a vehicle (PetFrame then shows the player), Forever has no vehicles at the moment.
function Pet:CreateOwnBars()
    local Core = EasyFrames:GetModule("Core")

    -- Health.
    Core:CreateHealthBarFor(PetFrame)

    local bars = EasyFrames.S(PetFrame).EasyFrames
    local healthBar = bars.healthbar

    healthBar:SetSize(HEALTHBAR_WIDTH, HEALTHBAR_HEIGHT)
    healthBar:SetPoint(HEALTHBAR_ANCHOR[1], PetPortrait, HEALTHBAR_ANCHOR[2], HEALTHBAR_ANCHOR[3], HEALTHBAR_ANCHOR[4])
    bars.tempMaxHealthLossBar:SetSize(HEALTHBAR_WIDTH, HEALTHBAR_HEIGHT)
    bars.tempMaxHealthLossBar:SetAlpha(0)

    -- The segments are as wide as the whole bar (Core builds them for the player's bar).
    bars.totalAbsorbBar:SetWidth(HEALTHBAR_WIDTH)
    bars.otherHealPredictionBar:SetWidth(HEALTHBAR_WIDTH)
    bars.healAbsorbBar:SetWidth(HEALTHBAR_WIDTH)

    Core:ForceHiddenFill(PetFrameHealthBar:GetStatusBarTexture())
    for _, region in pairs({
        PetFrameMyHealPredictionBar,
        PetFrameOtherHealPredictionBar,
        PetFrameTotalAbsorbBar,
        PetFrameHealAbsorbBar,
        PetFrameOverAbsorbGlow,
        PetFrameOverHealAbsorbGlow,
    }) do
        Core:ForceHiddenFill(region)
    end

    Core:MoveRegion(PetFrameHealthBar.TextString, "CENTER", healthBar, "CENTER", 0, 0)
    Core:MoveRegion(PetFrameHealthBar.RightText, "RIGHT", healthBar, "RIGHT", -2, 0)
    Core:MoveRegion(PetFrameHealthBar.LeftText, "LEFT", healthBar, "LEFT", 2, 0)

    -- Mana: the background stays when the bar is hidden (a pet without mana): the art still has the slot.
    local manaBar = Core:CreateManaBarFor(PetFrame, PetFrameManaBar, true)

    manaBar:SetSize(MANABAR_WIDTH, MANABAR_HEIGHT)
    manaBar:SetPoint(MANABAR_ANCHOR[1], healthBar, MANABAR_ANCHOR[2], MANABAR_ANCHOR[3], MANABAR_ANCHOR[4])

    Core:ForceHiddenFill(PetFrameManaBar:GetStatusBarTexture())
    Core:MoveRegion(PetFrameManaBar.TextString, "CENTER", manaBar, "CENTER", 0, 0)
    Core:MoveRegion(PetFrameManaBar.RightText, "RIGHT", manaBar, "RIGHT", -2, 0)
    Core:MoveRegion(PetFrameManaBar.LeftText, "LEFT", manaBar, "LEFT", 2, 0)

    -- Shown exactly when the native bar is (it is hidden for the units without a power bar).
    local function SyncVisibility()
        manaBar:SetShown(PetFrameManaBar:IsVisible())
    end
    PetFrameManaBar:HookScript("OnShow", SyncVisibility)
    PetFrameManaBar:HookScript("OnHide", SyncVisibility)
    SyncVisibility()

    -- The frame may already show a pet (reload): fill the bars and color the health now.
    if UnitExists(PetFrame.unit) then
        Core:UnitFrame_Update(PetFrame)
        EasyFrames:GetModule("General"):MakeFramesColored(PetFrameHealthBar, PetFrame.unit)
    end
end

function Pet:PlayerFrame_UpdateArt()
    -- Update Pet Textures
    PetFrameTexture:SetTexture(Media:Fetch("frames", "targetoftarget"))
    PetFrameTexture:SetTexCoord(0.01, 0.97, 0, 0.8)

    PetFrameHealthBar:SetFrameLevel(PetFrameTexture:GetParent():GetFrameLevel())
    PetFrameManaBar:SetFrameLevel(PetFrameTexture:GetParent():GetFrameLevel())

    PetFrameTexture:SetDrawLayer("OVERLAY")
end

function Pet:UpdateHealthBarTextString(frame)
    if frame.unit == "pet" then
        UpdateHealthValues(PetFrameHealthBar, db.pet)
    end
end

function Pet:UpdateManaBarTextString(frame)
    if frame.unit == "pet" then
        UpdateManaValues(PetFrameManaBar, db.pet)
    end
end

function Pet:SetHealthBarsFont()
    local fontSize = db.pet.healthBarFontSize
    local fontFamily = Media:Fetch("font", db.pet.healthBarFontFamily)
    local fontStyle = db.pet.healthBarFontStyle

    PetFrameHealthBar.TextString:SetFont(fontFamily, fontSize, fontStyle)
    PetFrameHealthBar.RightText:SetFont(fontFamily, fontSize, fontStyle)
    PetFrameHealthBar.LeftText:SetFont(fontFamily, fontSize, fontStyle)
end

function Pet:SetManaBarsFont()
    local fontSize = db.pet.manaBarFontSize
    local fontFamily = Media:Fetch("font", db.pet.manaBarFontFamily)
    local fontStyle = db.pet.manaBarFontStyle

    PetFrameManaBar.TextString:SetFont(fontFamily, fontSize, fontStyle)
    PetFrameManaBar.RightText:SetFont(fontFamily, fontSize, fontStyle)
    PetFrameManaBar.LeftText:SetFont(fontFamily, fontSize, fontStyle)
end

function Pet:ShowName(value)
    if value then
        PetName:Show()
    else
        PetName:Hide()
    end
end

function Pet:SetFrameNameFont()
    local fontFamily = Media:Fetch("font", db.pet.petNameFontFamily)
    local fontSize = db.pet.petNameFontSize
    local fontStyle = db.pet.petNameFontStyle

    PetName:SetFont(fontFamily, fontSize, fontStyle)
end

-- A pet has no class of its own: its name takes the color of the class of its owner, the player.
function Pet:SetFrameNameColor()
    local color = db.pet.petNameColor
    local classColor = EasyFrames.Utils.GetColorByClass(PlayerFrame)

    if db.pet.petNameColorByClass and classColor then
        EasyFrames.Utils.SetTextColor(PetName, classColor)
    else
        EasyFrames.Utils.SetTextColor(PetName, color)
    end
end

function Pet:ResetFrameNameColor()
    EasyFrames.db.profile.pet.petNameColor = { unpack(EasyFrames.Const.DEFAULT_FRAMES_NAME_COLOR) }
end

function Pet:ShowHitIndicator(value)
    local frame = PetHitIndicator

    if not value then
        frame:SetText(nil)

        if not EasyFrames.S(frame).EasyFramesHookSetText then
            hooksecurefunc(frame, "SetText", OnSetTextHookScript)
            EasyFrames.S(frame).EasyFramesHookSetText = true
        end
    end
end

function Pet:ShowStatusTexture(value)
    local frame = PetAttackModeTexture

    if frame then
        self:Unhook(frame, "Show")

        if value then
            if UnitAffectingCombat("player") then
                frame:Show()
            end
        else
            frame:Hide()

            self:SecureHook(frame, "Show", OnShowHookScript)
        end
    end
end

function Pet:ShowAttackBackground(value)
    local frame = PetFrameFlash

    if frame then
        self:Unhook(frame, "Show")

        if value then
            if UnitAffectingCombat("player") then
                frame:Show()
            end
        else
            frame:Hide()

            self:SecureHook(frame, "Show", OnShowHookScript)
        end
    end
end

function Pet:SetAttackBackgroundOpacity(value)
    PetFrameFlash:SetAlpha(value)
end
