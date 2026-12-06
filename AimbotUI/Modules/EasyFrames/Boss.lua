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

local MODULE_NAME = "Boss"
local Boss = EasyFrames:NewModule(MODULE_NAME)

local db

local BossIterator = EasyFrames.Helpers.Iterator(EasyFrames.Utils.GetBossFrames())
local GetBossHealthBar = EasyFrames.Utils.GetBossHealthBar
local GetBossManaBar = EasyFrames.Utils.GetBossManaBar
local UpdateHealthValues = EasyFrames.Utils.UpdateHealthValues
local UpdateManaValues = EasyFrames.Utils.UpdateManaValues

-- The visible part of the "boss" frame texture (256x128, the rest is empty): it is cut out
-- and stretched over the native frame texture's rectangle. Moving or resizing this window
-- fits the art to the native bars and texts (a bigger window = a smaller picture; a window
-- moved down = the picture moved up). The native anchor and size are deliberately not touched.
local FRAME_TEXTURE_LEFT = 27 / 256
local FRAME_TEXTURE_RIGHT = 184 / 256
local FRAME_TEXTURE_TOP = 2 / 128
local FRAME_TEXTURE_BOTTOM = 84 / 128

-- Shift of the texture from its native place (CENTER of TargetFrameContainer). The native bars
-- and the masks that clip them stay where Blizzard puts them, so moving the art up by N
-- looks like moving the bars down by N inside the frame. Positive Y is up.
local FRAME_TEXTURE_OFFSET_X = 0
local FRAME_TEXTURE_OFFSET_Y = 5

-- Combat/threat glow: the old Blizzard texture (Classic uses it for the boss frames), on the same
-- 256x128 canvas as the art. The window shown is the art's one plus FLASH_MARGIN texels around
-- it for the halo, and is sized to the same scale as the art.
local FLASH_TEXTURE = "Interface\\TargetingFrame\\UI-UnitFrame-Boss-Flash"
local FLASH_MARGIN = 10
local FRAME_WIDTH = 115 -- Size of the native frame texture (atlas Boss-Small-PortraitOff).
local FRAME_HEIGHT = 56

-- Own health bar. The native one is 84x10, BOTTOMRIGHT at the LEFT edge of TargetFrameContainer
-- +145, -6 (BossTargetFrameMixin:OnLoad); the bottom edge stays there, a taller bar grows up.
-- 88: at 86 a gap was left between the bar and the art's left border (checked in game).
local HEALTHBAR_WIDTH = 88
local HEALTHBAR_HEIGHT = 20
local HEALTHBAR_ANCHOR = { "BOTTOMRIGHT", "LEFT", 148, -2 }

-- Own mana bar (a mirror of the native one, 84x7 there), hung under our health bar:
-- { point of the mana bar, point of the health bar, x, y }. The native gap is 1px.
local MANABAR_WIDTH = HEALTHBAR_WIDTH
local MANABAR_HEIGHT = 7
local MANABAR_ANCHOR = { "TOPRIGHT", "BOTTOMRIGHT", 0, 0 }

-- Texts, anchored to the frame texture: { point of the text, point of the texture, x, y }.
-- Level: the round socket at the bottom right of the art. Name: above the frame, top left.
-- The center of the socket in the art is at -24.2, 11.6 (measured in the texture).
local LEVEL_ANCHOR = { "CENTER", "BOTTOMRIGHT", -24, 12 }
-- Skull instead of the level number for the units that are too high level to tell ("??").
-- Forever's skull picture sits 0.4 right and 0.5 up inside its own rectangle, hence the anchor
-- a bit left and down of the socket's center.
local SKULL_ANCHOR = { "CENTER", "BOTTOMRIGHT", -24.5, 11 }
local NAME_ANCHOR = { "BOTTOMLEFT", "TOPLEFT", 3, -12 }
-- Native width of the name is 55, which cuts most of the names; there is room above the frame.
local NAME_WIDTH = 42

function Boss:OnInitialize()
    self.db = EasyFrames.db
    db = self.db.profile
end

function Boss:OnEnable()
    self:ShowName(db.boss.showName)
    self:SetFrameNameFont()
    self:SetFrameNameColor()
    self:SetHealthBarsFont()
    self:SetManaBarsFont()
    self:ShowThreatIndicator()

    BossIterator(function(frame)
        hooksecurefunc(GetBossHealthBar(frame), "UpdateTextString", function()
            self:UpdateHealthBarTextString(frame)
        end)

        hooksecurefunc(GetBossManaBar(frame), "UpdateTextString", function()
            self:UpdateManaBarTextString(frame)
        end)

        if db.general.useEFTextures and not db.boss.useBlizzardTexture then
            self:CreateHealthBar(frame)
            self:CreateManaBar(frame)
        end

        self:SetFrameTexture(frame)
    end)
end

function Boss:OnProfileChanged(newDB)
    self.db = newDB
    db = self.db.profile

    self:ShowName(db.boss.showName)
    self:SetFrameNameFont()
    self:SetFrameNameColor()
    self:SetHealthBarsFont()
    self:SetManaBarsFont()
    self:ShowThreatIndicator()

    self:UpdateHealthBarTextStrings()
    self:UpdateManaBarTextStrings()
end

-- Native frame art is set once by Blizzard (BossTargetFrameMixin:OnLoad) and never touched
-- again, so it is replaced once here. Switching the option needs a UI reload.
function Boss:SetFrameTexture(frame)
    if not db.general.useEFTextures or db.boss.useBlizzardTexture then
        return
    end

    -- Our own frame hosts the texture at the level of the bars, so its order against the bar
    -- fill and the text is decided by the draw layer, not by touching native frame levels.
    if not EasyFrames.S(frame).EFOverlayFrame then
        EasyFrames.S(frame).EFOverlayFrame = CreateFrame("Frame", nil, frame)
    end

    local overlay = EasyFrames.S(frame).EFOverlayFrame
    overlay:SetFrameLevel(math.max(GetBossHealthBar(frame):GetParent():GetFrameLevel(), GetBossManaBar(frame):GetFrameLevel()))

    local texture = frame.TargetFrameContainer.FrameTexture
    texture:SetParent(overlay)
    texture:SetTexture(Media:Fetch("frames", "boss"))
    texture:SetTexCoord(FRAME_TEXTURE_LEFT, FRAME_TEXTURE_RIGHT, FRAME_TEXTURE_TOP, FRAME_TEXTURE_BOTTOM)
    texture:SetDrawLayer("ARTWORK", 1)
    -- Only the point is replaced (CENTER): the native size is left alone.
    texture:SetPoint("CENTER", frame.TargetFrameContainer, "CENTER", FRAME_TEXTURE_OFFSET_X, FRAME_TEXTURE_OFFSET_Y)

    -- The reputation (type) bar belongs to the native art only: our texture has no place for it.
    -- Hidden for real (an alpha gate, Core:ForceHiddenFill, did not hide it here) and kept hidden.
    local reputationBar = frame.TargetFrameContent.TargetFrameContentMain.ReputationColor
    reputationBar:Hide()
    if not EasyFrames.S(reputationBar).EasyFramesKeptHidden then
        EasyFrames.S(reputationBar).EasyFramesKeptHidden = true
        hooksecurefunc(reputationBar, "Show", function(region)
            region:Hide()
        end)
        hooksecurefunc(reputationBar, "SetShown", function(region, shown)
            if shown then
                region:Hide()
            end
        end)
    end

    self:SetFlashTexture(frame)

    self:MoveTexts(frame, texture)
end

-- The native glow is drawn for the native art's outline (it showed under our frame as a stray
-- red border), so it gets the old Blizzard texture, cut and placed like our art.
function Boss:SetFlashTexture(frame)
    local flash = frame.TargetFrameContainer.Flash

    local left = math.max(0, FRAME_TEXTURE_LEFT * 256 - FLASH_MARGIN)
    local right = math.min(256, FRAME_TEXTURE_RIGHT * 256 + FLASH_MARGIN)
    local top = math.max(0, FRAME_TEXTURE_TOP * 128 - FLASH_MARGIN)
    local bottom = math.min(128, FRAME_TEXTURE_BOTTOM * 128 + FLASH_MARGIN)

    -- Screen pixels per texel of the art's window, and where the glow window's center is
    -- relative to the art's one (the margin can be cut by the canvas edge, e.g. at the top).
    local scaleX = FRAME_WIDTH / ((FRAME_TEXTURE_RIGHT - FRAME_TEXTURE_LEFT) * 256)
    local scaleY = FRAME_HEIGHT / ((FRAME_TEXTURE_BOTTOM - FRAME_TEXTURE_TOP) * 128)
    local shiftX = ((left + right) / 2 - (FRAME_TEXTURE_LEFT + FRAME_TEXTURE_RIGHT) * 128) * scaleX
    local shiftY = -((top + bottom) / 2 - (FRAME_TEXTURE_TOP + FRAME_TEXTURE_BOTTOM) * 64) * scaleY

    flash:SetTexture(FLASH_TEXTURE)
    flash:SetTexCoord(left / 256, right / 256, top / 128, bottom / 128)
    flash:SetSize((right - left) * scaleX, (bottom - top) * scaleY)
    flash:SetPoint("CENTER", frame.TargetFrameContainer, "CENTER", FRAME_TEXTURE_OFFSET_X + shiftX, FRAME_TEXTURE_OFFSET_Y + shiftY)
end

-- Level and name go where the new art has room for them. Texts are regions, so moving them
-- is safe in combat. The anchors are re-applied by Core:MoveRegion if Blizzard sets them again.
function Boss:MoveTexts(frame, texture)
    local Core = EasyFrames:GetModule("Core")
    local levelText = frame.TargetFrameContent.TargetFrameContentMain.LevelText

    Core:MoveRegion(levelText, LEVEL_ANCHOR[1], texture, LEVEL_ANCHOR[2], LEVEL_ANCHOR[3], LEVEL_ANCHOR[4])
    -- Midnight's font: Forever's WhiteLargeNumberFont is too big for the socket.
    levelText:SetFontObject(GameNormalNumberFont)

    local skull = frame.TargetFrameContent.TargetFrameContentContextual.HighLevelTexture
    Core:MoveRegion(skull, SKULL_ANCHOR[1], texture, SKULL_ANCHOR[2], SKULL_ANCHOR[3], SKULL_ANCHOR[4])
    -- Midnight's size: Forever's skull atlas is the bigger "-c60" variant (see Const.LEVEL_SKULL_WIDTH).
    skull:SetSize(EasyFrames.Const.LEVEL_SKULL_WIDTH, EasyFrames.Const.LEVEL_SKULL_HEIGHT)

    frame.name:SetWidth(NAME_WIDTH)
    Core:MoveRegion(frame.name, NAME_ANCHOR[1], texture, NAME_ANCHOR[2], NAME_ANCHOR[3], NAME_ANCHOR[4])

    -- The level and the skull sit in the art's socket, but their native layers are below our art
    -- (it is on EFOverlayFrame, at the level of the bars): the art cut the top of the digits.
    -- They go to a frame of ours one level above the art, like on Target/Focus
    -- (Utils.RaiseFrameArtAbovePortraitAura).
    if not EasyFrames.S(frame).EFLevelOverlayFrame then
        EasyFrames.S(frame).EFLevelOverlayFrame = CreateFrame("Frame", nil, frame)
        EasyFrames.S(frame).EFLevelOverlayFrame:SetAllPoints(frame)
    end
    EasyFrames.S(frame).EFLevelOverlayFrame:SetFrameLevel(EasyFrames.S(frame).EFOverlayFrame:GetFrameLevel() + 1)
    levelText:SetParent(EasyFrames.S(frame).EFLevelOverlayFrame)
    skull:SetParent(EasyFrames.S(frame).EFLevelOverlayFrame)
end

-- Our own health bar (like Target/Focus, Core:CreateHealthBarFor): freely sized and placed, no
-- protected frame is touched. The native one stays, gated to alpha 0, and keeps working as the
-- source of the texts and of Blizzard's own updates; its texts are moved onto our bar.
function Boss:CreateHealthBar(frame)
    local Core = EasyFrames:GetModule("Core")
    local nativeBar = GetBossHealthBar(frame)

    Core:CreateHealthBarFor(frame)

    local bars = EasyFrames.S(frame).EasyFrames
    local healthBar = bars.healthbar

    healthBar:SetSize(HEALTHBAR_WIDTH, HEALTHBAR_HEIGHT)
    healthBar:SetPoint(HEALTHBAR_ANCHOR[1], frame.TargetFrameContainer, HEALTHBAR_ANCHOR[2], HEALTHBAR_ANCHOR[3], HEALTHBAR_ANCHOR[4])
    bars.tempMaxHealthLossBar:SetSize(HEALTHBAR_WIDTH, HEALTHBAR_HEIGHT)
    -- Invisible until the frame has a unit (Core:UnitFrame_Update shows it): in Edit Mode, with no
    -- unit, it hatches the whole bar.
    bars.tempMaxHealthLossBar:SetAlpha(0)

    -- The segments are as wide as the whole bar (Core builds them for the player's bar).
    bars.totalAbsorbBar:SetWidth(HEALTHBAR_WIDTH)
    bars.otherHealPredictionBar:SetWidth(HEALTHBAR_WIDTH)
    bars.healAbsorbBar:SetWidth(HEALTHBAR_WIDTH)

    Core:ForceHiddenFill(nativeBar:GetStatusBarTexture())
    for _, region in pairs({
        nativeBar.MyHealPredictionBar,
        nativeBar.OtherHealPredictionBar,
        nativeBar.TotalAbsorbBar,
        nativeBar.OverAbsorbGlow,
        nativeBar.OverHealAbsorbGlow,
        nativeBar.HealAbsorbBar,
        nativeBar:GetParent().TempMaxHealthLoss,
    }) do
        Core:ForceHiddenFill(region)
    end

    Core:MoveRegion(nativeBar.TextString, "CENTER", healthBar, "CENTER", 0, 0)
    Core:MoveRegion(nativeBar.RightText, "RIGHT", healthBar, "RIGHT", -2, 0)
    Core:MoveRegion(nativeBar.LeftText, "LEFT", healthBar, "LEFT", 2, 0)
    Core:MoveRegion(nativeBar:GetParent().DeadText, "CENTER", healthBar, "CENTER", 0, 0)

    -- The frame may already show a unit (reload in a fight): fill the bar now.
    if UnitExists(frame.unit) then
        Core:UnitFrame_Update(frame)
    end

    -- The frames shown without a unit (Edit Mode) get a placeholder instead of an empty bar.
    frame:HookScript("OnShow", function()
        self:ShowHealthBarPlaceholder(frame)
    end)
    self:ShowHealthBarPlaceholder(frame)
end

-- A full bar in the color of a hostile unit, like a boss in a fight, so that the frames in Edit
-- Mode don't look broken. Real values and colors replace it as soon as there is a unit.
function Boss:ShowHealthBarPlaceholder(frame)
    if UnitExists(frame.unit) then
        return
    end

    local healthBar = EasyFrames.S(frame).EasyFrames.healthbar
    local color = db.general.enemyFrameDefaultColors

    healthBar:SetMinMaxValues(0, 1)
    healthBar:SetValue(1)
    healthBar:SetStatusBarColor(color[1], color[2], color[3])
end

-- Our own mana bar: value, range, art and color are mirrored from the native one through hooks
-- (Core:CreateManaBarFor), the native fill is gated. Same reason as the health bar: the native
-- one is a protected frame and can't be moved. Call after CreateHealthBar (the bar hangs on it).
function Boss:CreateManaBar(frame)
    local Core = EasyFrames:GetModule("Core")
    local nativeBar = GetBossManaBar(frame)

    -- The background stays when the bar is hidden (no power): the art still has the slot.
    local manaBar = Core:CreateManaBarFor(frame, nativeBar, true)

    manaBar:SetSize(MANABAR_WIDTH, MANABAR_HEIGHT)
    manaBar:SetPoint(MANABAR_ANCHOR[1], EasyFrames.S(frame).EasyFrames.healthbar, MANABAR_ANCHOR[2], MANABAR_ANCHOR[3], MANABAR_ANCHOR[4])

    Core:MoveRegion(nativeBar.TextString, "CENTER", manaBar, "CENTER", 0, 0)
    Core:MoveRegion(nativeBar.RightText, "RIGHT", manaBar, "RIGHT", -2, 0)
    Core:MoveRegion(nativeBar.LeftText, "LEFT", manaBar, "LEFT", 2, 0)

    -- The spark is clipped by the native mask, which stays at the native bar; no spark.
    if nativeBar.Spark then
        Core:ForceHiddenFill(nativeBar.Spark)
    end

    -- Shown exactly when the native bar is (it is hidden for the units without a power bar).
    local function SyncVisibility()
        manaBar:SetShown(nativeBar:IsVisible())
    end
    nativeBar:HookScript("OnShow", SyncVisibility)
    nativeBar:HookScript("OnHide", SyncVisibility)
    SyncVisibility()
end

-- Text refresh for one frame: only for a unit that exists (the frames of the absent bosses
-- are hidden and have nothing to show).
function Boss:UpdateHealthBarTextString(frame)
    local healthBar = GetBossHealthBar(frame)

    if UnitExists(healthBar.unit) then
        UpdateHealthValues(healthBar, db.boss)
    end
end

function Boss:UpdateManaBarTextString(frame)
    local manaBar = GetBossManaBar(frame)

    if UnitExists(manaBar.unit) then
        UpdateManaValues(manaBar, db.boss)
    end
end

function Boss:UpdateHealthBarTextStrings()
    BossIterator(function(frame)
        self:UpdateHealthBarTextString(frame)
    end)
end

function Boss:UpdateManaBarTextStrings()
    BossIterator(function(frame)
        self:UpdateManaBarTextString(frame)
    end)
end

function Boss:ShowName(value)
    BossIterator(function(frame)
        if value then
            frame.name:Show()
        else
            frame.name:Hide()
        end
    end)
end

function Boss:SetHealthBarsFont()
    local fontSize = db.boss.healthBarFontSize
    local fontFamily = Media:Fetch("font", db.boss.healthBarFontFamily)
    local fontStyle = db.boss.healthBarFontStyle

    BossIterator(function(frame)
        local healthBar = GetBossHealthBar(frame)

        healthBar.TextString:SetFont(fontFamily, fontSize, fontStyle)
        healthBar.RightText:SetFont(fontFamily, fontSize, fontStyle)
        healthBar.LeftText:SetFont(fontFamily, fontSize, fontStyle)
    end)
end

function Boss:SetManaBarsFont()
    local fontSize = db.boss.manaBarFontSize
    local fontFamily = Media:Fetch("font", db.boss.manaBarFontFamily)
    local fontStyle = db.boss.manaBarFontStyle

    BossIterator(function(frame)
        local manaBar = GetBossManaBar(frame)

        manaBar.TextString:SetFont(fontFamily, fontSize, fontStyle)
        manaBar.RightText:SetFont(fontFamily, fontSize, fontStyle)
        manaBar.LeftText:SetFont(fontFamily, fontSize, fontStyle)
    end)
end

function Boss:SetFrameNameFont()
    local fontFamily = Media:Fetch("font", db.boss.bossNameFontFamily)
    local fontSize = db.boss.bossNameFontSize
    local fontStyle = db.boss.bossNameFontStyle

    BossIterator(function(frame)
        frame.name:SetFont(fontFamily, fontSize, fontStyle)
    end)
end

function Boss:SetFrameNameColor()
    local color = db.boss.bossNameColor

    BossIterator(function(frame)
        EasyFrames.Utils.SetTextColor(frame.name, color)
    end)
end

function Boss:ResetFrameNameColor()
    EasyFrames.db.profile.boss.bossNameColor = { unpack(EasyFrames.Const.DEFAULT_FRAMES_NAME_COLOR) }
end

function Boss:ShowThreatIndicator()
    local showThreatIndicator = db.boss.showThreatIndicator

    BossIterator(function(frame)
        if showThreatIndicator then
            frame.threatNumericIndicator:SetAlpha(1)
        else
            frame.threatNumericIndicator:SetAlpha(0)
        end
    end)
end
