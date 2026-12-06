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

local MODULE_NAME = "Party"
local Party = EasyFrames:NewModule(MODULE_NAME)

local db

local PartyIterator = EasyFrames.Helpers.Iterator(EasyFrames.Utils.GetPartyFrames())
local UpdateHealthValues = EasyFrames.Utils.UpdateHealthValues
local UpdateManaValues = EasyFrames.Utils.UpdateManaValues
local SetClassPortraitsOldSyle = EasyFrames.Utils.SetClassPortraitsOldSyle
local SetClassPortraitsNewStyle = EasyFrames.Utils.SetClassPortraitsNewStyle
local DefaultPortraits = EasyFrames.Utils.DefaultPortraits

-- TOPLEFT of our party frame art: Blizzard's (1, -2) moved 1 down after the bars (see ToPlayerArt below).
local PARTY_ART_X = 1
local PARTY_ART_Y = -3
-- TOPLEFT of the status glow and of the combat flash, both picked in game (the files gave 0.7, -2 for the status and
-- -1, -1 for the flash, and the flash stuck out up and to the left), see ToPlayerArt below.
local PARTY_FLASH_X = 0
local PARTY_FLASH_Y = -2
local PARTY_STATUS_X = 0
local PARTY_STATUS_Y = -2

function Party:OnInitialize()
    self.db = EasyFrames.db
    db = self.db.profile
end

function Party:OnEnable()
    self:ShowName(db.party.showName)
    self:SetFrameNameFont()
    self:SetFrameNameColor()
    self:SetHealthBarsFont()
    self:SetManaBarsFont()

    PartyIterator(function(frame)
        if db.general.useEFTextures and not db.party.useBlizzardTexture then
            EasyFrames:GetModule("Core"):CreateBarBackground(frame.HealthBarContainer.HealthBar)
            EasyFrames:GetModule("Core"):CreateBarBackground(frame.ManaBar, true)
        end

        hooksecurefunc(frame.HealthBarContainer.HealthBar, "UpdateTextString", function()
            self:UpdateHealthBarTextString(frame)
        end)

        hooksecurefunc(frame.ManaBar, "UpdateTextString", function()
            self:UpdateManaBarTextString(frame)
        end)

        -- Create a dedicated overlay frame once. It exists purely to host our
        -- custom border texture at the same FrameLevel as the health/mana bars,
        -- so ordering against their fill and text is resolved via DrawLayer,
        -- not by touching their native FrameLevel values.
        if not EasyFrames.S(frame).EFOverlayFrame then
            EasyFrames.S(frame).EFOverlayFrame = CreateFrame("Frame", nil, frame)
        end

        hooksecurefunc(frame, "ToPlayerArt", function(memberFrame)
            -- HealthBar Texture
            memberFrame.HealthBarContainer.HealthBar:SetStatusBarTexture(Media:Fetch("statusbar", db.general.barTexture))

            -- Frame Texture itself
            if memberFrame.Texture and db.general.useEFTextures and not db.party.useBlizzardTexture then
                local sameLevel = math.max(memberFrame.HealthBarContainer:GetFrameLevel(), memberFrame.ManaBar:GetFrameLevel())
                EasyFrames.S(memberFrame).EFOverlayFrame:SetFrameLevel(sameLevel)
                memberFrame.Texture:SetParent(EasyFrames.S(memberFrame).EFOverlayFrame)

                memberFrame.Texture:SetTexture(Media:Fetch("frames", "targetoftarget"))
                memberFrame.Texture:SetTexCoord(0, 0.97, 0, 0.8)

                -- Forever's party layout (ArtLayoutInfo.Player) puts the health and mana bars 1 lower
                -- than Midnight did. The bars are protected (SecureFrameParentPropagationTemplate), so
                -- our art follows them instead: it is on our own frame, safe in combat.
                memberFrame.Texture:ClearAllPoints()
                memberFrame.Texture:SetPoint("TOPLEFT", memberFrame, "TOPLEFT", PARTY_ART_X, PARTY_ART_Y)

                -- The glows of the frame (the combat flash and the status) are drawn for Blizzard's own art and
                -- stand at (1, -1) and (-1, -1) by Blizzard (ArtLayoutInfo.Player); left alone they stuck out above
                -- the art that we moved down, and at the art's own place (1, -3) they stuck out below it. The
                -- pictures are Blizzard's (there is no glow of ours for these frames), only the place is ours.
                memberFrame.Flash:ClearAllPoints()
                memberFrame.Flash:SetPoint("TOPLEFT", memberFrame, "TOPLEFT", PARTY_FLASH_X, PARTY_FLASH_Y)
                memberFrame.PartyMemberOverlay.Status:ClearAllPoints()
                memberFrame.PartyMemberOverlay.Status:SetPoint("TOPLEFT", memberFrame, "TOPLEFT", PARTY_STATUS_X, PARTY_STATUS_Y)

                EasyFrames.Utils.UnmaskManaFill(memberFrame.ManaBar)

                -- Sits above the bar fill but below the HP/mana text within the same FrameLevel
                memberFrame.Texture:SetDrawLayer("ARTWORK", 1)
            end
        end)
    end)

    self:SecureHook("UnitFramePortrait_Update", "MakeClassPortraits")
end

function Party:OnProfileChanged(newDB)
    self.db = newDB
    db = self.db.profile

    self:MakeClassPortraitsIterator()
    self:ShowName(db.party.showName)
    self:SetFrameNameFont()
    self:SetFrameNameColor()
    self:SetHealthBarsFont()
    self:SetManaBarsFont()

    PartyIterator(function(frame)
        self:UpdateHealthBarTextString(frame)
        self:UpdateManaBarTextString(frame)
    end)
end

function Party:MakeClassPortraits(frame)
    local unit = frame.unitToken
    if frame.portrait and unit and (unit == "party1" or unit == "party2" or unit == "party3" or unit == "party4") then
        --if (frame.unit == "vehicle") then
        --    DefaultPortraits(frame);
        --
        --    return
        --end

        if db.party.portrait == "2" then
            SetClassPortraitsOldSyle(frame)
        elseif db.party.portrait == "3" then
            SetClassPortraitsNewStyle(frame)
        else
            DefaultPortraits(frame)
        end
    end
end

function Party:MakeClassPortraitsIterator()
    PartyIterator(function(frame)
        self:MakeClassPortraits(frame)
    end)
end

function Party:UpdateHealthBarTextString(frame)
    local unit = frame.unitToken
    if unit == "party1" or unit == "party2" or unit == "party3" or unit == "party4" then
        UpdateHealthValues(frame.HealthBarContainer.HealthBar, db.party)
    end
end

function Party:UpdateManaBarTextString(frame)
    local unit = frame.unitToken
    if unit == "party1" or unit == "party2" or unit == "party3" or unit == "party4" then
        UpdateManaValues(frame.ManaBar, db.party)
    end
end

function Party:ShowName(value)
    PartyIterator(function(frame)
        if value then
            frame.name:Show()
        else
            frame.name:Hide()
        end
    end)
end

function Party:SetHealthBarsFont()
    local fontSize = db.party.healthBarFontSize
    local fontFamily = Media:Fetch("font", db.party.healthBarFontFamily)
    local fontStyle = db.party.healthBarFontStyle

    PartyIterator(function(frame)
        local healthBar = frame.HealthBarContainer.HealthBar

        healthBar.TextString:SetFont(fontFamily, fontSize, fontStyle)
        healthBar.RightText:SetFont(fontFamily, fontSize, fontStyle)
        healthBar.LeftText:SetFont(fontFamily, fontSize, fontStyle)
    end)
end

function Party:SetManaBarsFont()
    local fontSize = db.party.manaBarFontSize
    local fontFamily = Media:Fetch("font", db.party.manaBarFontFamily)
    local fontStyle = db.party.manaBarFontStyle

    PartyIterator(function(frame)
        local manaBar = frame.ManaBar

        manaBar.TextString:SetFont(fontFamily, fontSize, fontStyle)
        manaBar.RightText:SetFont(fontFamily, fontSize, fontStyle)
        manaBar.LeftText:SetFont(fontFamily, fontSize, fontStyle)
    end)
end

function Party:SetFrameNameFont()
    local fontFamily = Media:Fetch("font", db.party.partyNameFontFamily)
    local fontSize = db.party.partyNameFontSize
    local fontStyle = db.party.partyNameFontStyle

    PartyIterator(function(frame)
        frame.name:SetFont(fontFamily, fontSize, fontStyle)
    end)
end

function Party:SetFrameNameColor()
    local color = db.party.partyNameColor

    PartyIterator(function(frame)
        local classColor = EasyFrames.Utils.GetColorByClass(frame)

        if db.party.partyNameColorByClass and classColor then
            EasyFrames.Utils.SetTextColor(frame.name, classColor)
        else
            EasyFrames.Utils.SetTextColor(frame.name, color)
        end
    end)
end

function Party:ResetFrameNameColor()
    EasyFrames.db.profile.party.partyNameColor = { unpack(EasyFrames.Const.DEFAULT_FRAMES_NAME_COLOR) }
end
