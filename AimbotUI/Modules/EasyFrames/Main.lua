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


local unpack, type, tostring = unpack, type, tostring

local _, NS = ...
local EasyFrames = NS.EF
local GameTexts = NS.EF.English
local Media = NS.EF.Media

-- Values of the Language option (db.global.language): the language of the game, or English.
local LANGUAGE_GAME = "auto"
local LANGUAGE_ENGLISH = "enUS"

-- The English text is the key of every text, so the English "table" just gives the key back.
local EnglishTexts = setmetatable({}, {
    __index = function(texts, key)
        rawset(texts, key, key)

        return key
    end,
})

EasyFrames.LANGUAGE_GAME = LANGUAGE_GAME
EasyFrames.LANGUAGE_ENGLISH = LANGUAGE_ENGLISH

-- The table of the texts to use: the language of the game, or English (the Language option). Call it after
-- EasyFrames:OnInitialize: the saved settings do not exist while the files load.
function EasyFrames:GetTexts()
    if self.db.global.language == LANGUAGE_ENGLISH then
        return EnglishTexts
    end

    return GameTexts
end

local db

local DEFAULT_BAR_FONT_FAMILY = "Friz Quadrata TT"
local DEFAULT_BAR_FONT_SIZE = 10
local DEFAULT_BAR_SMALL_FONT_SIZE = 9
local DEFAULT_BAR_FONT_STYLE = "OUTLINE"
local DEFAULT_PORTRAIT_BUFFS_FONT_SIZE = 18

local DEFAULT_FRAMES_NAME_COLOR = { 1, 0.82, 0 }

-- The dark layer under the empty part of the bars, as in Blizzard's frame art (measured: black, about 40%).
local DEFAULT_BAR_BACKGROUND_OPACITY = 0.4
local DEFAULT_LEVEL_BACKGROUND_SIZE = 24

local DEFAULT_CUSTOM_FORMAT = "%CURRENT% / %MAX% (%PERCENT%%)"
local FORMATS = {
    FORMAT_CURRENT_MAX_ABBR = "Current_max_abbr",
    FORMAT_CUSTOM = "custom",
}

-- The thresholds of the custom number shortening, from the largest: the value is divided by
-- unit when it reaches threshold. Keys are the keys of the profile (and of the old formulas).
local CUSTOM_FORMAT_THRESHOLDS = {
    { key = "gt1B", threshold = 1000000000, unit = 1000000000 },
    { key = "gt100M", threshold = 100000000, unit = 1000000 },
    { key = "gt10M", threshold = 10000000, unit = 1000000 },
    { key = "gt1M", threshold = 1000000, unit = 1000000 },
    { key = "gt100T", threshold = 100000, unit = 1000 },
    { key = "gt1T", threshold = 1000, unit = 1000 },
}
local CUSTOM_FORMAT_MAX_DECIMALS = 2

local DefaultCustomFormatThresholds = function()
    return {
        ["gt1T"] = { suffix = "k", decimals = 0 },
        ["gt100T"] = { suffix = "k", decimals = 0 },
        ["gt1M"] = { suffix = "M", decimals = 1 },
        ["gt10M"] = { suffix = "M", decimals = 0 },
        ["gt100M"] = { suffix = "M", decimals = 0 },
        ["gt1B"] = { suffix = "B", decimals = 0 },
    }
end

-- Before 6.3.0 every threshold had a printf formula ("%.1fM"): Easy Frames divided and formatted
-- the number itself, which 12.x secret values don't allow. Converts the saved formulas of all
-- profiles to thresholds (suffix + decimal places) before AceDB reads them. A saved formula
-- means the user changed it, so the own shortening is turned on; a formula that isn't
-- "%.<digits>f<suffix>" falls back to the default of its threshold.
local function MigrateCustomFormatFormulas(savedVariables)
    if type(savedVariables) ~= "table" or type(savedVariables.profiles) ~= "table" then
        return
    end

    for _, profile in pairs(savedVariables.profiles) do
        for _, section in pairs(profile) do
            if type(section) == "table" then
                for _, kind in ipairs({ "Health", "Mana" }) do
                    local formulasKey = "custom" .. kind .. "FormatFormulas"
                    local formulas = section[formulasKey]

                    if type(formulas) == "table" and next(formulas) then
                        local thresholds = DefaultCustomFormatThresholds()
                        for key, formula in pairs(formulas) do
                            local decimals, suffix = string.match(tostring(formula), "^%%%.(%d*)f(.*)$")
                            if thresholds[key] and decimals then
                                thresholds[key] = {
                                    suffix = suffix,
                                    decimals = math.min(tonumber(decimals) or 0, CUSTOM_FORMAT_MAX_DECIMALS),
                                }
                            end
                        end
                        section["custom" .. kind .. "FormatThresholds"] = thresholds
                        section["use" .. kind .. "FormatCustomShortening"] = true
                    end

                    section[formulasKey] = nil
                    section["useChineseNumerals" .. kind .. "Format"] = nil
                end
            end
        end
    end
end

-- Before 6.7.0 the frame border brightness darkened the dragon of the target too. The dragons have their own brightness now:
-- a darker border of a saved profile is copied to it, so that the dragon does not get bright by itself. Once for the whole
-- saved data (the flag in global is set after AceDB has read it): later a default value is not stored in the profile, and a
-- second run would copy the border brightness again.
local function MigrateDragonBrightness(savedVariables)
    if type(savedVariables) ~= "table" or type(savedVariables.profiles) ~= "table" then
        return
    end

    if savedVariables.global and savedVariables.global.dragonBrightnessMigrated then
        return
    end

    for _, profile in pairs(savedVariables.profiles) do
        local general = profile.general
        if general and general.brightFrameBorder and general.dragonBrightness == nil then
            general.dragonBrightness = general.brightFrameBorder
        end
    end
end

local defaults = {
    global = {
        language = LANGUAGE_GAME,
    },
    profile = {
        general = {
            useEFTextures = true,
            classColored = true,
            colorBasedOnCurrentHealth = false,

            customBuffSize = false,
            buffSize = 22,
            selfBuffSize = 28,
            showOnlyMyDebuff = false,
            limitBuffsDebuffs = false,
            maxBuffCount = 32,
            maxDebuffCount = 16,

            classPortraits = true,
            hideOutOfCombat = false,
            hideOutOfCombatWithFullHP = false,
            hideOutOfCombatOpacity = 0.1,
            hideOutOfCombatButShowIfTargetExists = false,
            barTexture = "Blizzard",
            forceManaBarTexture = false,
            brightFrameBorder = 1,
            dragonBrightness = 1,
            frameBorderColor = "default",
            frameBorderCustomColor = { 1, 0.82, 0.45 },
            barBackgroundOpacity = DEFAULT_BAR_BACKGROUND_OPACITY,
            levelBackgroundAlways = false,
            levelBackgroundSize = DEFAULT_LEVEL_BACKGROUND_SIZE,
            friendlyFrameDefaultColors = { 0, 1, 0 },
            enemyFrameDefaultColors = { 1, 0, 0 },
            neutralFrameDefaultColors = { 1, 1, 0 },

            showWelcomeMessage = false,
        },

        player = {
            scaleFrame = 1.2,
            portrait = "3",
            dragon = "none",
            -- Custom HP format.
            healthFormat = FORMATS.FORMAT_CURRENT_MAX_ABBR,
            healthBarFontStyle = DEFAULT_BAR_FONT_STYLE,
            healthBarFontFamily = DEFAULT_BAR_FONT_FAMILY,
            healthBarFontSize = DEFAULT_BAR_FONT_SIZE,
            useHealthFormatFullValues = false,
            useHealthFormatCustomShortening = false,
            customHealthFormatThresholds = DefaultCustomFormatThresholds(),
            customHealthFormat = DEFAULT_CUSTOM_FORMAT,
            -- Custom mana format.
            manaFormat = FORMATS.FORMAT_CURRENT_MAX_ABBR,
            manaBarFontStyle = DEFAULT_BAR_FONT_STYLE,
            manaBarFontFamily = DEFAULT_BAR_FONT_FAMILY,
            manaBarFontSize = DEFAULT_BAR_FONT_SIZE,
            useManaFormatFullValues = false,
            useManaFormatCustomShortening = false,
            customManaFormatThresholds = DefaultCustomFormatThresholds(),
            customManaFormat = DEFAULT_CUSTOM_FORMAT,
            -- Alternate power bar text (the third bar: mana under Balance/Shadow/Elemental,
            -- Soul Fragments, Ebon Might, Stagger). The format applies to the mana one only.
            altPowerBarFormat = FORMATS.FORMAT_CURRENT_MAX_ABBR,
            useAltPowerBarFormatFullValues = false,
            useAltPowerBarFormatCustomShortening = false,
            customAltPowerBarFormatThresholds = DefaultCustomFormatThresholds(),
            customAltPowerBarFormat = DEFAULT_CUSTOM_FORMAT,
            altPowerBarFontStyle = DEFAULT_BAR_FONT_STYLE,
            altPowerBarFontFamily = DEFAULT_BAR_FONT_FAMILY,
            altPowerBarFontSize = DEFAULT_BAR_FONT_SIZE,
            -- Name
            showName = true,
            showNameInsideFrame = false,
            playerNameFontFamily = DEFAULT_BAR_FONT_FAMILY,
            playerNameFontSize = DEFAULT_BAR_FONT_SIZE,
            playerNameFontStyle = "",
            playerNameColorByClass = false,
            playerNameColor = { unpack(DEFAULT_FRAMES_NAME_COLOR) },

            showHitIndicator = true,
            showSpecialbar = true,
            specialbarFixPosition = true,
            showRestIcon = true,
            showStatusTexture = true,
            showAttackBackground = true,
            attackBackgroundOpacity = 0.7,
            showGroupIndicator = true,
            showRoleIcon = true,
            showPVPIcon = true,
        },

        target = {
            scaleFrame = 1.2,
            portrait = "3",
            -- Buffs and debuffs in the portrait.
            showBigDefensiveBuffs = false,
            showCCDebuffs = false,
            showExternalDefensiveBuffs = false,
            portraitBuffsFontStyle = DEFAULT_BAR_FONT_STYLE,
            portraitBuffsFontFamily = DEFAULT_BAR_FONT_FAMILY,
            portraitBuffsFontSize = DEFAULT_PORTRAIT_BUFFS_FONT_SIZE,
            -- Custom HP format.
            healthFormat = FORMATS.FORMAT_CURRENT_MAX_ABBR,
            healthBarFontStyle = DEFAULT_BAR_FONT_STYLE,
            healthBarFontFamily = DEFAULT_BAR_FONT_FAMILY,
            healthBarFontSize = DEFAULT_BAR_FONT_SIZE,
            useHealthFormatFullValues = false,
            reverseDirectionLosingHP = false,
            useHealthFormatCustomShortening = false,
            customHealthFormatThresholds = DefaultCustomFormatThresholds(),
            customHealthFormat = DEFAULT_CUSTOM_FORMAT,
            -- Custom mana format.
            manaFormat = FORMATS.FORMAT_CURRENT_MAX_ABBR,
            manaBarFontStyle = DEFAULT_BAR_FONT_STYLE,
            manaBarFontFamily = DEFAULT_BAR_FONT_FAMILY,
            manaBarFontSize = DEFAULT_BAR_FONT_SIZE,
            useManaFormatFullValues = false,
            useManaFormatCustomShortening = false,
            customManaFormatThresholds = DefaultCustomFormatThresholds(),
            customManaFormat = DEFAULT_CUSTOM_FORMAT,
            -- Name.
            showName = true,
            showNameInsideFrame = false,
            targetNameFontFamily = DEFAULT_BAR_FONT_FAMILY,
            targetNameFontSize = DEFAULT_BAR_FONT_SIZE,
            targetNameFontStyle = "",
            targetNameColorByClass = false,
            targetNameColor = { unpack(DEFAULT_FRAMES_NAME_COLOR) },

            showToTFrame = true,
            showAttackBackground = true,
            attackBackgroundOpacity = 0.7,
            showTargetCastbar = true,
            showPVPIcon = true,
        },

        focus = {
            scaleFrame = 1.2,
            showFocusCastbar = true,
            portrait = "3",
            -- Buffs and debuffs in the portrait.
            showBigDefensiveBuffs = false,
            showCCDebuffs = false,
            showExternalDefensiveBuffs = false,
            portraitBuffsFontStyle = DEFAULT_BAR_FONT_STYLE,
            portraitBuffsFontFamily = DEFAULT_BAR_FONT_FAMILY,
            portraitBuffsFontSize = DEFAULT_PORTRAIT_BUFFS_FONT_SIZE,
            -- Custom HP format.
            healthFormat = FORMATS.FORMAT_CURRENT_MAX_ABBR,
            healthBarFontStyle = DEFAULT_BAR_FONT_STYLE,
            healthBarFontFamily = DEFAULT_BAR_FONT_FAMILY,
            healthBarFontSize = DEFAULT_BAR_FONT_SIZE,
            useHealthFormatFullValues = false,
            reverseDirectionLosingHP = false,
            useHealthFormatCustomShortening = false,
            customHealthFormatThresholds = DefaultCustomFormatThresholds(),
            customHealthFormat = DEFAULT_CUSTOM_FORMAT,
            -- Custom mana format.
            manaFormat = FORMATS.FORMAT_CURRENT_MAX_ABBR,
            manaBarFontStyle = DEFAULT_BAR_FONT_STYLE,
            manaBarFontFamily = DEFAULT_BAR_FONT_FAMILY,
            manaBarFontSize = DEFAULT_BAR_FONT_SIZE,
            useManaFormatFullValues = false,
            useManaFormatCustomShortening = false,
            customManaFormatThresholds = DefaultCustomFormatThresholds(),
            customManaFormat = DEFAULT_CUSTOM_FORMAT,
            -- Name.
            showName = true,
            showNameInsideFrame = false,
            focusNameFontFamily = DEFAULT_BAR_FONT_FAMILY,
            focusNameFontSize = DEFAULT_BAR_FONT_SIZE,
            focusNameFontStyle = "",
            focusNameColorByClass = false,
            focusNameColor = { unpack(DEFAULT_FRAMES_NAME_COLOR) },

            showToTFrame = true,
            showAttackBackground = true,
            attackBackgroundOpacity = 0.7,
            showPVPIcon = true,
        },

        pet = {
            customOffset = false,
            -- Custom HP format.
            healthFormat = FORMATS.FORMAT_CURRENT_MAX_ABBR,
            healthBarFontStyle = DEFAULT_BAR_FONT_STYLE,
            healthBarFontFamily = DEFAULT_BAR_FONT_FAMILY,
            healthBarFontSize = DEFAULT_BAR_SMALL_FONT_SIZE,
            useHealthFormatFullValues = false,
            useHealthFormatCustomShortening = false,
            customHealthFormatThresholds = DefaultCustomFormatThresholds(),
            customHealthFormat = DEFAULT_CUSTOM_FORMAT,
            -- Custom mana format.
            manaFormat = FORMATS.FORMAT_CURRENT_MAX_ABBR,
            manaBarFontStyle = DEFAULT_BAR_FONT_STYLE,
            manaBarFontFamily = DEFAULT_BAR_FONT_FAMILY,
            manaBarFontSize = DEFAULT_BAR_SMALL_FONT_SIZE,
            useManaFormatFullValues = false,
            useManaFormatCustomShortening = false,
            customManaFormatThresholds = DefaultCustomFormatThresholds(),
            customManaFormat = DEFAULT_CUSTOM_FORMAT,
            -- Name.
            showName = true,
            petNameFontFamily = DEFAULT_BAR_FONT_FAMILY,
            petNameFontSize = DEFAULT_BAR_FONT_SIZE,
            petNameFontStyle = "",
            petNameColorByClass = false,
            petNameColor = { unpack(DEFAULT_FRAMES_NAME_COLOR) },

            showHitIndicator = true,
            showStatusTexture = true,
            showAttackBackground = true,
            attackBackgroundOpacity = 0.7,
        },

        party = {
            scaleFrame = 1.2,
            portrait = "3",
            useBlizzardTexture = false,
            -- Custom HP format.
            healthFormat = FORMATS.FORMAT_CURRENT_MAX_ABBR,
            healthBarFontStyle = DEFAULT_BAR_FONT_STYLE,
            healthBarFontFamily = DEFAULT_BAR_FONT_FAMILY,
            healthBarFontSize = DEFAULT_BAR_SMALL_FONT_SIZE,
            useHealthFormatFullValues = false,
            useHealthFormatCustomShortening = false,
            customHealthFormatThresholds = DefaultCustomFormatThresholds(),
            customHealthFormat = DEFAULT_CUSTOM_FORMAT,
            -- Custom mana format.
            manaFormat = FORMATS.FORMAT_CURRENT_MAX_ABBR,
            manaBarFontStyle = DEFAULT_BAR_FONT_STYLE,
            manaBarFontFamily = DEFAULT_BAR_FONT_FAMILY,
            manaBarFontSize = DEFAULT_BAR_SMALL_FONT_SIZE,
            useManaFormatFullValues = false,
            useManaFormatCustomShortening = false,
            customManaFormatThresholds = DefaultCustomFormatThresholds(),
            customManaFormat = DEFAULT_CUSTOM_FORMAT,
            -- Name.
            showName = true,
            partyNameFontFamily = DEFAULT_BAR_FONT_FAMILY,
            partyNameFontSize = DEFAULT_BAR_FONT_SIZE,
            partyNameFontStyle = "",
            partyNameColorByClass = false,
            partyNameColor = { unpack(DEFAULT_FRAMES_NAME_COLOR) },
        },

        boss = {
            useBlizzardTexture = false,
            -- Custom HP format.
            healthFormat = FORMATS.FORMAT_CURRENT_MAX_ABBR,
            healthBarFontStyle = DEFAULT_BAR_FONT_STYLE,
            healthBarFontFamily = DEFAULT_BAR_FONT_FAMILY,
            healthBarFontSize = DEFAULT_BAR_SMALL_FONT_SIZE,
            useHealthFormatFullValues = false,
            useHealthFormatCustomShortening = false,
            customHealthFormatThresholds = DefaultCustomFormatThresholds(),
            customHealthFormat = DEFAULT_CUSTOM_FORMAT,
            -- Custom mana format.
            manaFormat = FORMATS.FORMAT_CURRENT_MAX_ABBR,
            manaBarFontStyle = DEFAULT_BAR_FONT_STYLE,
            manaBarFontFamily = DEFAULT_BAR_FONT_FAMILY,
            manaBarFontSize = DEFAULT_BAR_SMALL_FONT_SIZE,
            useManaFormatFullValues = false,
            useManaFormatCustomShortening = false,
            customManaFormatThresholds = DefaultCustomFormatThresholds(),
            customManaFormat = DEFAULT_CUSTOM_FORMAT,
            -- Name.
            showName = true,
            bossNameFontFamily = DEFAULT_BAR_FONT_FAMILY,
            bossNameFontSize = DEFAULT_BAR_SMALL_FONT_SIZE,
            bossNameFontStyle = "",
            bossNameColor = { unpack(DEFAULT_FRAMES_NAME_COLOR) },

            showThreatIndicator = true,
        },
    },
}

Media:Register("statusbar", "Ace", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\StatusBarTexture\\Ace")
Media:Register("statusbar", "Aluminium", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\StatusBarTexture\\Aluminium")
Media:Register("statusbar", "Banto", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\StatusBarTexture\\banto")
Media:Register("statusbar", "Blizzard", "Interface\\TargetingFrame\\UI-StatusBar")
Media:Register("statusbar", "Charcoal", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\StatusBarTexture\\Charcoal")
Media:Register("statusbar", "Glaze", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\StatusBarTexture\\glaze")
Media:Register("statusbar", "LiteStep", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\StatusBarTexture\\LiteStep")
Media:Register("statusbar", "Minimalist", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\StatusBarTexture\\Minimalist")
Media:Register("statusbar", "Otravi", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\StatusBarTexture\\otravi")
Media:Register("statusbar", "Perl", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\StatusBarTexture\\perl")
Media:Register("statusbar", "Smooth", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\StatusBarTexture\\smooth")
Media:Register("statusbar", "Striped", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\StatusBarTexture\\striped")
Media:Register("statusbar", "Swag", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\StatusBarTexture\\swag")

Media:Register("frames", "default", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\TargetingFrame\\UI-TargetingFrame-V3")
Media:Register("frames", "default-alternate", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\TargetingFrame\\UI-TargetingFrameAlternate-V3")
Media:Register("frames", "target-frame", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\TargetingFrame\\UI-TargetingFrame-Target-V3") -- Same as "UI-TargetingFrame-V3" but 2px larger.
Media:Register("frames", "targetoftarget", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\TargetingFrame\\UI-TargetingFrame-TargetofTarget-V3")
--Media:Register("frames", "minus", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\TargetingFrame\\UI-TargetingFrame-Minus")
--Media:Register("frames", "elite", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\TargetingFrame\\UI-TargetingFrame-Elite")
--Media:Register("frames", "rareelite", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\TargetingFrame\\UI-TargetingFrame-Rare-Elite")
--Media:Register("frames", "rare", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\TargetingFrame\\UI-TargetingFrame-Rare")
--Media:Register("frames", "nomana", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\TargetingFrame\\UI-SmallTargetingFramex-NoMana")
Media:Register("frames", "boss", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\TargetingFrame\\UI-UnitFrame-Boss")

Media:Register("misc", "player-status", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\TargetingFrame\\UI-Player-Status-V3")
Media:Register("misc", "level-circle", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\TargetingFrame\\UI-LevelCircle")
Media:Register("misc", "player-status-flash", "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\TargetingFrame\\UI-TargetingFrame-Flash-V3")
Media:Register(
    "misc",
    "player-status-flash-forever",
    "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\TargetingFrame\\UI-TargetingFrame-Flash-Player-Forever"
)
Media:Register(
    "misc",
    "player-alternate-status-flash",
    "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\TargetingFrame\\UI-TargetingFrameAlternate-Flash-V3"
)

--	self.threatIndicator:SetTexture("Interface\\TargetingFrame\\UI-UnitFrame-Boss-Flash");
--	self.threatIndicator:SetTexture("Interface\\TargetingFrame\\UI-TargetingFrame-Flash");

-- Aimbot UI: the defaults are the module's defaults (Modules/EasyFrames/Module.lua), so the saved
-- settings (NS.db.mod.easyframes.profile / .global) always have every key.
EasyFrames.defaults = defaults

-- Points EasyFrames.db at Aimbot UI's saved settings (instead of AceDB's EasyFramesDB).
function EasyFrames:BindDB()
    local store = NS.db.mod.easyframes
    local wrapped = { profiles = { store.profile }, global = store.global }
    MigrateCustomFormatFormulas(wrapped)
    MigrateDragonBrightness(wrapped)
    store.global.dragonBrightnessMigrated = true
    self.db = { profile = store.profile, global = store.global }
    db = self.db.profile
    return self.db
end

function EasyFrames:OnInitialize()
    self:BindDB()
    self:SetupOptions()
end

function EasyFrames:OnProfileChanged(_, database)
    self.db = database
    db = self.db.profile

    for _, v in self:IterateModules() do
        if v.OnProfileChanged then
            v:OnProfileChanged(database)
        end
    end
end

EasyFrames.Utils = {}

-- Shows or hides the cast bar of a target or focus frame (spellbar). Blizzard's own check of the
-- "showTargetCastbar" setting (GameRulesUtil.ShouldShowTargetCastBar) is true for any value of the setting,
-- including "0": the setting no longer hides the cast bar. The bar is hidden by its alpha instead. Not through
-- its own fields (showCastbar and the like): they would become tainted, and Blizzard's cast code that reads
-- them then fails on the secret values of a cast in combat.
function EasyFrames.Utils.ShowCastbar(spellbar, value)
    if not EasyFrames.S(spellbar).EasyFramesHookSetAlpha then
        EasyFrames.S(spellbar).EasyFramesHookSetAlpha = true

        hooksecurefunc(spellbar, "SetAlpha", function(bar, _, flag)
            if EasyFrames.S(bar).EasyFramesCastbarHidden and flag ~= "EasyFramesForcedAlpha" then
                bar:SetAlpha(0, "EasyFramesForcedAlpha")
            end
        end)
    end

    -- A cancelled or interrupted cast plays HoldFadeOutAnim (CastingBarMixin:PlayInterruptAnims): an animation of
    -- the alpha of the bar itself, which overrides the alpha above and shows the bar for 1.3 seconds. While the
    -- bar is hidden the animation is stopped right after it starts and the bar is hidden (the next cast shows it).
    if not EasyFrames.S(spellbar).EasyFramesHookInterruptAnims then
        EasyFrames.S(spellbar).EasyFramesHookInterruptAnims = true

        hooksecurefunc(spellbar, "PlayInterruptAnims", function(bar)
            if EasyFrames.S(bar).EasyFramesCastbarHidden and bar.HoldFadeOutAnim then
                -- Stop, not Finish: Finish only ends the group after the current iteration.
                bar.HoldFadeOutAnim:Stop()
                bar:SetAlpha(0, "EasyFramesForcedAlpha")
                bar:Hide()
            end
        end)
    end

    EasyFrames.S(spellbar).EasyFramesCastbarHidden = not value
    spellbar:SetAlpha(value and 1 or 0, "EasyFramesForcedAlpha")

    -- Blizzard fades out and hides a finished cast only when the bar is visible (CastingBarMixin:PlayFadeAnim
    -- needs alpha > 0), so a bar that finished while it was hidden is still shown: do not let the stale
    -- cast appear.
    if value and spellbar:IsShown() and not (spellbar.casting or spellbar.channeling or spellbar.reverseChanneling) then
        spellbar:Hide()
    end
end

-- Aura icon on the portrait (a big defensive, a crowd control or an external defensive aura).
--
-- Since 12.x the aura data of a unit can't be read from addon code in combat
-- (C_UnitAuras.GetAuraDataByIndex raises "Auras cannot be accessed when secret while tainted"),
-- so the auras are not read here at all: Blizzard's own AuraContainer (CustomAuraContainerTemplate)
-- reads them by the filter and fills the icon texture and the cooldown frame we hand it.
-- One slot per enabled filter, all on top of each other on the portrait; the first filter has
-- the highest frame level, so it covers the others when several auras are present.
-- Frame levels between two slots: the cooldown frame inside a slot must stay below the button of
-- the slot above (otherwise the countdown numbers of both would show).
local PORTRAIT_AURA_SLOT_LEVEL_STEP = 4

-- Fitting of the icon and its cooldown to the visible ring of the portrait (by eye): shift of the
-- whole icon (+x right, +y up) and its inset from the portrait's edges on every side.
local PORTRAIT_AURA_OFFSET_X = 1
local PORTRAIT_AURA_OFFSET_Y = -1
local PORTRAIT_AURA_INSET = 1

local function AnchorToPortrait(region, anchorTexture)
    region:SetPoint(
        "TOPLEFT",
        anchorTexture,
        "TOPLEFT",
        PORTRAIT_AURA_OFFSET_X + PORTRAIT_AURA_INSET,
        PORTRAIT_AURA_OFFSET_Y - PORTRAIT_AURA_INSET
    )
    region:SetPoint(
        "BOTTOMRIGHT",
        anchorTexture,
        "BOTTOMRIGHT",
        PORTRAIT_AURA_OFFSET_X - PORTRAIT_AURA_INSET,
        PORTRAIT_AURA_OFFSET_Y + PORTRAIT_AURA_INSET
    )
end

local function ForEachPortraitAuraCooldown(frame, callback)
    local state = EasyFrames.S(frame).EasyFramesAuraIcon
    if not state then
        return
    end

    for _, cooldown in ipairs(state.cooldowns) do
        callback(cooldown)
    end
end

local function ApplyCooldownFont(cooldown, portraitBuffsFontOptions)
    local textRegion = cooldown:GetRegions()
    if not textRegion then
        return
    end

    textRegion:SetFont(Media:Fetch("font", portraitBuffsFontOptions.family), portraitBuffsFontOptions.size, portraitBuffsFontOptions.style)
    textRegion:SetTextColor(1, 1, 1)
end

function EasyFrames.Utils.ApplyPortraitAuraFontOptions(frame, portraitBuffsFontOptions)
    if not portraitBuffsFontOptions then
        return
    end

    ForEachPortraitAuraCooldown(frame, function(cooldown)
        ApplyCooldownFont(cooldown, portraitBuffsFontOptions)
    end)
end

-- Adds the slot of one filter. initializeFrame runs once when the container creates the slot's
-- button, before Blizzard restricts access to it: the icon and the cooldown are made and handed
-- to the button there.
local function CreatePortraitAuraSlot(container, slotKey, filter, frame, frameLevel, portraitBuffsFontOptions)
    local anchorTexture = frame.portrait
    local cooldown

    -- Aimbot UI 2.42.9: the slot button is placed here too. Outside initializeFrame the button is
    -- restricted, and SetPoint / SetFrameLevel on it from addon code were blocked ("Attempt to
    -- access forbidden object from code tainted by an AddOn", once per call); its return value is
    -- not touched any more.
    container:AddAuraSlot(slotKey, filter, {
        initializeFrame = function(button)
            button:SetPoint("TOPLEFT", anchorTexture, "TOPLEFT", 0, 0)
            button:SetPoint("BOTTOMRIGHT", anchorTexture, "BOTTOMRIGHT", 0, 0)
            button:SetFrameLevel(frameLevel)

            local icon = button:CreateTexture(nil, "ARTWORK")
            AnchorToPortrait(icon, anchorTexture)
            if frame.TargetFrameContainer and frame.TargetFrameContainer.PortraitMask then
                icon:AddMaskTexture(frame.TargetFrameContainer.PortraitMask)
            end
            button:SetIcon(icon)

            cooldown = CreateFrame("Cooldown", nil, button, "CooldownFrameTemplate")
            AnchorToPortrait(cooldown, anchorTexture)
            cooldown:SetReverse(true)
            cooldown:SetHideCountdownNumbers(false)
            cooldown:SetDrawEdge(false)
            cooldown:SetSwipeColor(0, 0, 0, 0.8)
            cooldown:SetSwipeTexture("Interface\\CHARACTERFRAME\\TempPortraitAlphaMask")
            button:SetDurationCooldown(cooldown)
            ApplyCooldownFont(cooldown, portraitBuffsFontOptions)
        end,
    })

    return cooldown
end

local function CreatePortraitAuraContainer(frame, unit, filters, signature, portraitBuffsFontOptions)
    local anchorTexture = frame.portrait
    local parent = anchorTexture:GetParent() or frame

    -- A frame one level above the container, so over the portrait; the frame art is moved above
    -- it by RaiseFrameArtAbovePortraitAura. The icon is cut by the portrait's mask.
    local container = CreateFrame("AuraContainer", nil, parent, "CustomAuraContainerTemplate")
    container:SetAllPoints(anchorTexture)
    container:SetFrameLevel(parent:GetFrameLevel() + 1)
    container:SetUnit(unit)
    container:SetEnabled(true)
    container:Show()

    local cooldowns = {}
    for index, filter in ipairs(filters) do
        cooldowns[#cooldowns + 1] = CreatePortraitAuraSlot(
            container,
            "EasyFramesPortraitAura" .. index,
            filter,
            frame,
            container:GetFrameLevel() + (#filters - index) * PORTRAIT_AURA_SLOT_LEVEL_STEP,
            portraitBuffsFontOptions
        )
    end

    container:UpdateAllAuras()

    return { container = container, cooldowns = cooldowns, signature = signature }
end

local function RetirePortraitAuraContainer(frame)
    local state = EasyFrames.S(frame).EasyFramesAuraIcon
    if state then
        -- Frames can't be destroyed: the old container is just turned off.
        state.container:SetEnabled(false)
        state.container:Hide()
        EasyFrames.S(frame).EasyFramesAuraIcon = nil
    end
end

-- The aura icon is a frame above TargetFrameContainer, so it covers the frame art (a region of
-- the container), including the ring and the level badge. To put the art over the icon the art
-- moves to a frame of ours above all the slots (a slot is container level + 1, plus a step per
-- extra slot, plus the cooldown frame inside it); its siblings that belong over the art (level,
-- skull and the other icons of TargetFrameContentContextual) move to a frame above that one.
-- Regions keep their layers and anchors (the new frames have the old parent's rectangle).
local PORTRAIT_AURA_ART_LEVEL_OFFSET = 12

-- The target of target of Target/Focus above the art of its frame. The art (with the dragon of an elite or a boss) is on
-- our frame EFArtOverlay, 12 levels above the container of the frame, and Blizzard puts the target of target only 5
-- above the frame (TargetFrame.lua), so the dragon was drawn over it. Two above the overlay is over the art and the frame
-- on top of it (see RaiseFrameArtAbovePortraitAura). The frame is protected: call it where the level is set, outside of
-- combat (login and loading screens), like the levels of its bars. Call after RaiseFrameArtAbovePortraitAura.
function EasyFrames.Utils.RaiseTargetOfTargetFrame(frame, totFrame)
    local artOverlay = EasyFrames.S(frame).EasyFramesArtOverlay
    if artOverlay then
        totFrame:SetFrameLevel(artOverlay:GetFrameLevel() + 2)
    end
end

-- All the level badges made (the player's, the target's and the focus's), to change their size with the option.
local levelBackgrounds = {}

-- The level badge (hidden) under the level number, on the frame of ours: moved from the center of the number by x, y px, in the
-- given layer; its diameter is the option "Level circle size".
function EasyFrames.Utils.CreateLevelBackground(parent, levelText, layer, subLevel, x, y)
    local levelBackground = parent:CreateTexture(nil, layer, nil, subLevel)
    local size = db.general.levelBackgroundSize

    levelBackground:SetTexture(Media:Fetch("misc", "level-circle"))
    levelBackground:SetSize(size, size)
    levelBackground:SetPoint("CENTER", levelText, "CENTER", x, y)
    levelBackground:Hide()

    levelBackgrounds[#levelBackgrounds + 1] = levelBackground

    return levelBackground
end

function EasyFrames.Utils.SetLevelBackgroundSize(size)
    for _, levelBackground in ipairs(levelBackgrounds) do
        levelBackground:SetSize(size, size)
    end
end

function EasyFrames.Utils.RaiseFrameArtAbovePortraitAura(frame)
    if EasyFrames.S(frame).EasyFramesArtOverlay then
        return
    end

    local container = frame.TargetFrameContainer

    local artOverlay = CreateFrame("Frame", nil, frame)
    artOverlay:SetAllPoints(container)
    artOverlay:SetFrameLevel(container:GetFrameLevel() + PORTRAIT_AURA_ART_LEVEL_OFFSET)

    for _, region in pairs({ container.FrameTexture, container.Flash, container.BossPortraitFrameTexture }) do
        region:SetParent(artOverlay)
    end

    local topOverlay = CreateFrame("Frame", nil, frame)
    topOverlay:SetAllPoints(frame)
    topOverlay:SetFrameLevel(artOverlay:GetFrameLevel() + 1)

    local contentMain = frame.TargetFrameContent.TargetFrameContentMain
    contentMain.LevelText:SetParent(topOverlay)
    for _, region in ipairs({ frame.TargetFrameContent.TargetFrameContentContextual:GetRegions() }) do
        region:SetParent(topOverlay)
    end

    -- The name: with the option "Show the name inside the frame" it sits over the health bar, so it has to be over
    -- our bar and the art too.
    frame.name:SetParent(topOverlay)

    -- The texts of the bars (the art has a glossy part over the mana bar that dims them).
    local healthBarsContainer = contentMain.HealthBarsContainer
    local healthBar = healthBarsContainer.HealthBar
    local manaBar = contentMain.ManaBar
    for _, region in pairs({
        healthBar.TextString,
        healthBar.LeftText,
        healthBar.RightText,
        healthBarsContainer.DeadText,
        healthBarsContainer.UnconsciousText,
        manaBar.TextString,
        manaBar.LeftText,
        manaBar.RightText,
    }) do
        region:SetParent(topOverlay)
    end

    -- The shield glow of our health bar has to be over the art too (see Core:CreateHealthBarFor).
    local bars = EasyFrames.S(frame).EasyFrames
    if bars and bars.overAbsorbGlowClip then
        bars.overAbsorbGlowClip:SetFrameLevel(topOverlay:GetFrameLevel() + 1)
        bars.overAbsorbGlow:SetFrameLevel(bars.overAbsorbGlowClip:GetFrameLevel() + 1)
        bars.overHealAbsorbGlow:SetFrameLevel(bars.overAbsorbGlowClip:GetFrameLevel() + 1)
    end

    -- The background under the level number: the dragon (BossPortraitFrameTexture, in artOverlay) is over the level badge
    -- of the frame art, and the number is in topOverlay, over the dragon: the background is between them, under the number.
    EasyFrames.S(frame).EasyFramesLevelBackground = EasyFrames.Utils.CreateLevelBackground(
        topOverlay,
        contentMain.LevelText,
        "BACKGROUND",
        1,
        EasyFrames.Const.TARGET_LEVEL_BACKGROUND_X,
        EasyFrames.Const.TARGET_LEVEL_BACKGROUND_Y
    )
    EasyFrames.S(frame).EasyFramesArtOverlay = artOverlay
end

-- The level circle is as bright as what it covers: the dragon while it is shown (the dragon brightness), otherwise the level
-- ring of the frame art (the frame border brightness). It keeps its own colors.
function EasyFrames.Utils.SetLevelBackgroundBrightness(levelBackground, overDragon)
    local brightness = db.general.brightFrameBorder
    if overDragon then
        brightness = db.general.dragonBrightness
    end

    levelBackground:SetVertexColor(brightness, brightness, brightness)
end

-- The level background of the target and the focus is shown while the dragon is (after Blizzard's CheckClassification has shown
-- or hidden it), or all the time with the option "Always show the level circle".
function EasyFrames.Utils.UpdateLevelBackground(frame)
    local levelBackground = EasyFrames.S(frame).EasyFramesLevelBackground
    if levelBackground then
        local hasDragon = frame.TargetFrameContainer.BossPortraitFrameTexture:IsShown()
        levelBackground:SetShown(db.general.levelBackgroundAlways or hasDragon)
        EasyFrames.Utils.SetLevelBackgroundBrightness(levelBackground, hasDragon)
    end
end

function EasyFrames.Utils.UpdatePortraitAuraIcon(frame, unit, portraitBuffsFontOptions, auraFilters)
    if not frame or not frame.portrait then
        return
    end

    local filters = {}
    for _, auraFilter in ipairs(auraFilters or {}) do
        if auraFilter.enabled then
            filters[#filters + 1] = auraFilter.filter
        end
    end

    local signature = unit .. ":" .. table.concat(filters, ",")
    local state = EasyFrames.S(frame).EasyFramesAuraIcon

    if state and state.signature == signature then
        -- Same setup (e.g. the target changed): only ask the container to look at the unit again.
        state.container:UpdateAllAuras()
        return
    end

    RetirePortraitAuraContainer(frame)

    -- A setup that failed to build is not tried again until it changes (no error on every
    -- target change).
    if #filters == 0 or EasyFrames.S(frame).EasyFramesAuraIconFailedSignature == signature then
        return
    end

    -- Errors are shown (not swallowed): this relies on a new Blizzard API.
    local success = xpcall(function()
        EasyFrames.S(frame).EasyFramesAuraIcon = CreatePortraitAuraContainer(frame, unit, filters, signature, portraitBuffsFontOptions)
    end, geterrorhandler())

    EasyFrames.S(frame).EasyFramesAuraIconFailedSignature = (not success) and signature or nil
end

-- The parts of a custom text pattern: literal strings and { token = "CURRENT" } entries, cached
-- by the pattern. %PERCENT_DECIMAL% is listed before %PERCENT%, so the longer token wins.
local CUSTOM_FORMAT_TOKENS = { "%CURRENT%", "%MAX%", "%PERCENT_DECIMAL%", "%PERCENT%" }
local customFormatPatternCache = {}

local function ParseCustomFormatPattern(pattern)
    local parts = customFormatPatternCache[pattern]
    if parts then
        return parts
    end

    parts = {}
    local position = 1
    while position <= #pattern do
        local tokenStart, token
        for _, candidate in ipairs(CUSTOM_FORMAT_TOKENS) do
            local found = string.find(pattern, candidate, position, true)
            if found and (not tokenStart or found < tokenStart) then
                tokenStart, token = found, candidate
            end
        end

        if not tokenStart then
            table.insert(parts, string.sub(pattern, position))
            break
        end

        if tokenStart > position then
            table.insert(parts, string.sub(pattern, position, tokenStart - 1))
        end
        table.insert(parts, { token = string.sub(token, 2, -2) })
        position = tokenStart + #token
    end

    customFormatPatternCache[pattern] = parts
    return parts
end

-- The options of AbbreviateNumbers for the own thresholds of a bar, cached by the thresholds
-- table of the profile (a new profile has new tables); Config clears the cache on a change.
local customFormatAbbreviateCache = setmetatable({}, { __mode = "k" })

function EasyFrames.Utils.ClearCustomFormatCache()
    wipe(customFormatAbbreviateCache)
end

local function GetCustomFormatAbbreviateOptions(thresholds)
    local options = customFormatAbbreviateCache[thresholds]
    if options then
        return options
    end

    local breakpointData = {}
    for _, info in ipairs(CUSTOM_FORMAT_THRESHOLDS) do
        local setting = thresholds[info.key]
        local fractionDivisor = 10 ^ math.min(setting.decimals or 0, CUSTOM_FORMAT_MAX_DECIMALS)
        table.insert(breakpointData, {
            breakpoint = info.threshold,
            abbreviation = setting.suffix or "",
            significandDivisor = info.unit / fractionDivisor,
            fractionDivisor = fractionDivisor,
            abbreviationIsGlobal = false,
        })
    end

    options = { breakpointData = breakpointData }
    customFormatAbbreviateCache[thresholds] = options
    return options
end

-- Text of a bar by the custom pattern. value, maxValue and the percent (0..100, from getPercent)
-- may be secret: they are only passed to Blizzard's formatters and concatenated, never compared
-- or calculated. kind is "Health", "Mana" or "AltPowerBar" (the keys of the profile).
local function GetCustomFormatText(settings, kind, value, maxValue, getPercent)
    local useFullNumbers = settings["use" .. kind .. "FormatFullValues"]
    local abbreviateOptions
    if settings["use" .. kind .. "FormatCustomShortening"] then
        abbreviateOptions = GetCustomFormatAbbreviateOptions(settings["custom" .. kind .. "FormatThresholds"])
    end

    local function formatNumber(number)
        if useFullNumbers then
            return BreakUpLargeNumbers(number)
        end
        return AbbreviateNumbers(number, abbreviateOptions)
    end

    local percent
    local text = ""
    for _, part in ipairs(ParseCustomFormatPattern(settings["custom" .. kind .. "Format"])) do
        if type(part) == "string" then
            text = text .. part
        elseif part.token == "CURRENT" then
            text = text .. formatNumber(value)
        elseif part.token == "MAX" then
            text = text .. formatNumber(maxValue)
        else
            percent = percent or getPercent()
            if part.token == "PERCENT" then
                text = text .. C_StringUtil.RoundToNearestString(percent)
            else
                text = text .. string.format("%.1f", percent)
            end
        end
    end

    return text
end

-- Text of a health bar by the format of the frame (settings: db.<frame>).
function EasyFrames.Utils.UpdateHealthValues(healthbar, settings)
    local unit = healthbar.unit

    if UnitIsDead(unit) or GetCVar("statusTextDisplay") == STATUS_TEXT_DISPLAY_MODE.PERCENT then
        return
    end

    local health = UnitHealth(unit)
    local healthMax = UnitHealthMax(unit)

    if settings.healthFormat == FORMATS.FORMAT_CUSTOM then
        healthbar.TextString:SetText(GetCustomFormatText(settings, "Health", health, healthMax, function()
            -- usePredicted = true like UnitHealth above (its default), or the percent lags behind the value.
            return UnitHealthPercent(unit, true, CurveConstants.ScaleTo100)
        end))
    elseif settings.healthFormat == FORMATS.FORMAT_CURRENT_MAX_ABBR then
        healthbar.TextString:SetText(AbbreviateNumbers(health) .. " / " .. AbbreviateNumbers(healthMax))
    else
        healthbar.TextString:SetText(health .. " / " .. healthMax)
    end
end

-- Blizzard's bars of the target and the focus have zeroText = "": with 0 in the bar (isZero) they show an EMPTY
-- text and nothing else, while every other bar (the player's) and the same bar with a value above 0 show "0" in the
-- right text (and "0%" in the left one for a mana). Here the same is shown for 0. Returns true if it did.
local function ShowZeroValueTexts(bar, displayMode)
    if not bar.isZero then
        return false
    end

    if displayMode == STATUS_TEXT_DISPLAY_MODE.PERCENT then
        bar.TextString:SetText("0%")
        return true
    end

    if displayMode == STATUS_TEXT_DISPLAY_MODE.BOTH and bar.LeftText and bar.RightText then
        bar.TextString:Hide()
        bar.RightText:SetText("0")
        bar.RightText:Show()

        if not bar.disablePercentages and (not bar.powerToken or bar.powerToken == "MANA") then
            bar.LeftText:SetText("0%")
            bar.LeftText:Show()
        end

        return true
    end

    return false
end

-- Text of a mana bar by the format of the frame (settings: db.<frame>).
function EasyFrames.Utils.UpdateManaValues(manabar, settings)
    local unit = manabar.unit
    local displayMode = GetCVar("statusTextDisplay")

    if ShowZeroValueTexts(manabar, displayMode) then
        return
    end

    if displayMode == STATUS_TEXT_DISPLAY_MODE.PERCENT then
        return
    end

    local mana = UnitPower(unit)
    local manaMax = UnitPowerMax(unit)

    if settings.manaFormat == FORMATS.FORMAT_CUSTOM then
        manabar.TextString:SetText(GetCustomFormatText(settings, "Mana", mana, manaMax, function()
            return UnitPowerPercent(unit, nil, false, CurveConstants.ScaleTo100)
        end))
    elseif settings.manaFormat == FORMATS.FORMAT_CURRENT_MAX_ABBR then
        manabar.TextString:SetText(AbbreviateNumbers(mana) .. " / " .. AbbreviateNumbers(manaMax))
    else
        manabar.TextString:SetText(mana .. " / " .. manaMax)
    end
end

-- Text of the player mana alternate power bar by the format of the frame (settings: db.player).
-- Unlike UpdateManaValues this reads the value from the bar itself: UnitPower(unit) would be the
-- unit's PRIMARY power, and the alternate bar shows mana (of a Balance Druid whose primary power
-- is Astral Power). The values may be secret: they are only formatted by Blizzard's functions /
-- concatenated, never compared or calculated.
function EasyFrames.Utils.UpdateAltPowerBarValues(bar, settings)
    if not bar.TextString or GetCVar("statusTextDisplay") == STATUS_TEXT_DISPLAY_MODE.PERCENT then
        return
    end

    local _, maxValue = bar:GetMinMaxValues()
    local value = bar:GetValue()
    local format = settings.altPowerBarFormat

    if format == FORMATS.FORMAT_CUSTOM then
        bar.TextString:SetText(GetCustomFormatText(settings, "AltPowerBar", value, maxValue, function()
            return UnitPowerPercent("player", Enum.PowerType.Mana, false, CurveConstants.ScaleTo100)
        end))
    elseif format == FORMATS.FORMAT_CURRENT_MAX_ABBR then
        bar.TextString:SetText(AbbreviateNumbers(value) .. " / " .. AbbreviateNumbers(maxValue))
    else
        bar.TextString:SetText(value .. " / " .. maxValue)
    end
end

function EasyFrames.Utils.CreateBar(parent, name, inheritsFrame)
    local f = CreateFrame("StatusBar", parent:GetName() .. "EasyFrames" .. name, parent, inheritsFrame)
    f.unit = parent.unit
    --f:SetFrameLevel(parent.topFrameLevel or 5)
    f.parent = parent

    return f
end

function EasyFrames.Utils.GetAllFrames()
    return {
        PlayerFrame,

        TargetFrame,
        TargetFrameToT,

        FocusFrame,
        FocusFrameToT,

        PetFrame,

        PartyFrame.MemberFrame1,
        PartyFrame.MemberFrame2,
        PartyFrame.MemberFrame3,
        PartyFrame.MemberFrame4,
    }
end

function EasyFrames.Utils.GetFramesHealthBar()
    return {
        EasyFrames.Utils.GetPlayerHealthBar(),
        EasyFrames.Utils.GetPetHealthBar(),

        EasyFrames.Utils.GetTargetHealthBar(),
        TargetFrameToT.HealthBar,

        EasyFrames.Utils.GetFocusHealthBar(),
        FocusFrameToT.HealthBar,

        PartyFrame.MemberFrame1.HealthBarContainer.HealthBar,
        PartyFrame.MemberFrame2.HealthBarContainer.HealthBar,
        PartyFrame.MemberFrame3.HealthBarContainer.HealthBar,
        PartyFrame.MemberFrame4.HealthBarContainer.HealthBar,

        EasyFrames.Utils.GetHealthBarFor(Boss1TargetFrame),
        EasyFrames.Utils.GetHealthBarFor(Boss2TargetFrame),
        EasyFrames.Utils.GetHealthBarFor(Boss3TargetFrame),
        EasyFrames.Utils.GetHealthBarFor(Boss4TargetFrame),
        EasyFrames.Utils.GetHealthBarFor(Boss5TargetFrame),
    }
end

function EasyFrames.Utils.GetFramesTexture()
    return {
        PlayerFrame.PlayerFrameContainer.FrameTexture,
        PlayerFrame.PlayerFrameContainer.AlternatePowerFrameTexture,
        PetFrameTexture,
        TargetFrame.TargetFrameContainer.FrameTexture,
        TargetFrameToT.FrameTexture,
        FocusFrame.TargetFrameContainer.FrameTexture,
        FocusFrameToT.FrameTexture,

        PartyFrame.MemberFrame1.Texture,
        PartyFrame.MemberFrame2.Texture,
        PartyFrame.MemberFrame3.Texture,
        PartyFrame.MemberFrame4.Texture,

        Boss1TargetFrame.TargetFrameContainer.FrameTexture,
        Boss2TargetFrame.TargetFrameContainer.FrameTexture,
        Boss3TargetFrame.TargetFrameContainer.FrameTexture,
        Boss4TargetFrame.TargetFrameContainer.FrameTexture,
        Boss5TargetFrame.TargetFrameContainer.FrameTexture,
    }
end

-- The pet's health bar: our own one in the Easy Frames style (Pet:CreateOwnBars), Blizzard's otherwise.
function EasyFrames.Utils.GetPetHealthBar()
    if db.general.useEFTextures and EasyFrames.S(PetFrame).EasyFrames then
        return EasyFrames.S(PetFrame).EasyFrames.healthbar
    end

    return PetFrameHealthBar
end

function EasyFrames.Utils.GetPlayerHealthBar()
    if db.general.useEFTextures and EasyFrames.S(PlayerFrame).EasyFrames then
        return EasyFrames.S(PlayerFrame).EasyFrames.healthbar
    end

    return PlayerFrame_GetHealthBar()
end

function EasyFrames.Utils.GetTargetHealthBar()
    return EasyFrames.Utils.GetHealthBarFor(TargetFrame)
end

function EasyFrames.Utils.GetTargetAdditinalHealthBar()
    return EasyFrames.Utils.GeAdditinaltHealthBarFor(TargetFrame)
end

function EasyFrames.Utils.GetFocusHealthBar()
    return EasyFrames.Utils.GetHealthBarFor(FocusFrame)
end

function EasyFrames.Utils.GetFocusAdditinalHealthBar()
    return EasyFrames.Utils.GeAdditinaltHealthBarFor(FocusFrame)
end

function EasyFrames.Utils.GetHealthBarFor(frame)
    local healthBar

    if db.general.useEFTextures and EasyFrames.S(frame).EasyFrames then
        healthBar = EasyFrames.S(frame).EasyFrames.healthbar
    else
        healthBar = frame.TargetFrameContent.TargetFrameContentMain.HealthBarsContainer.HealthBar
    end

    return healthBar
end

function EasyFrames.Utils.GeAdditinaltHealthBarFor(frame)
    if db.general.useEFTextures and EasyFrames.S(frame).EasyFrames then
        -- EF's otherHealPredictionBar is a StatusBar; normalize to its Texture.
        return { EasyFrames.S(frame).EasyFrames.otherHealPredictionBar:GetStatusBarTexture() }
    end

    -- Native My/OtherHealPredictionBar are StatusBarOverlaySegmentTemplate Frames (not
    -- StatusBar/Texture themselves); their actual texture region is the "Fill" child.
    -- Both need retexturing: MyHealPredictionBar covers heals cast by the player,
    -- OtherHealPredictionBar covers heals cast by anyone else on the unit.
    local healthBar = frame.TargetFrameContent.TargetFrameContentMain.HealthBarsContainer.HealthBar

    return { healthBar.MyHealPredictionBar.Fill, healthBar.OtherHealPredictionBar.Fill }
end

-- Takes the native ManaBarMask off the fill of a mana bar (Target/Focus, target of target, party).
-- Forever's mask art is new, with a narrower and shifted window: it cut a few px off the sides
-- (7 off the left of the Target bar) and a row off the top or bottom. In Midnight the window was
-- the bar itself or wider and cut nothing, so no mask is Midnight's look; our frame art covers
-- the bar's edges. A region, not a protected frame: safe in combat.
function EasyFrames.Utils.UnmaskManaFill(manaBar)
    manaBar:GetStatusBarTexture():RemoveMaskTexture(manaBar.ManaBarMask)
end

-- Sets the width of a Target/Focus native mana bar (EasyFrames.Const.TARGET_MANABAR_WIDTH) and
-- places it. The LEFT edge stays where the native 134 wide bar had it (it lines up with the
-- health bar, and the native ManaBarMask is anchored to the bar's TOPLEFT), so the right
-- anchor moves left by the difference. The native width is remembered on the first call:
-- PlayerEnteringWorld runs on every loading screen, and a second call would otherwise see the
-- narrowed bar, compute a zero difference and move it.
-- The bar is anchored to the frame container (TargetFrameContainer), not to the health bars
-- container: Forever makes that one smaller and lower (126x15 at LEFT 147,-9 instead of 126x20
-- at 149,-10), which put the bar 4 lower, half under the frame's bottom border.
function EasyFrames.Utils.FitTargetManaBar(manaBar, frameContainer)
    EasyFrames.S(manaBar).EasyFramesNativeWidth = EasyFrames.S(manaBar).EasyFramesNativeWidth or manaBar:GetWidth()

    EasyFrames.Utils.UnmaskManaFill(manaBar)

    local width = EasyFrames.Const.TARGET_MANABAR_WIDTH
    local edge = EasyFrames.Const.MANABAR_ART_EDGE
    manaBar:SetWidth(width + 2 * edge)
    manaBar:SetPoint(
        "TOPRIGHT",
        frameContainer,
        "LEFT",
        EasyFrames.Const.TARGET_MANABAR_RIGHT - (EasyFrames.S(manaBar).EasyFramesNativeWidth - width) + edge,
        EasyFrames.Const.TARGET_MANABAR_TOP
    )
end

-- The Target/Focus mana atlas ("UI-HUD-UnitFrame-Target-PortraitOn-Bar-Mana", ...) has a
-- diagonal cut at the bottom right built into the art. At 100% the fill shows it as a
-- triangle in the corner of the slot (the native 134 wide bar hid it under the frame border).
-- The Player variant of the same bar has a straight end, so show that one instead. Call it
-- after the native SetStatusBarTexture, which re-applies the Target atlas on every change of
-- target/power type. Only for the main bars: the target-of-target bar keeps its own art.
function EasyFrames.Utils.UseStraightManaBarArt(manaBar)
    local texture = manaBar:GetStatusBarTexture()
    local atlas = texture and texture:GetAtlas()
    if not atlas then
        return
    end

    local playerAtlas = atlas:gsub("^UI%-HUD%-UnitFrame%-%a+%-PortraitOn%-Bar%-", "UI-HUD-UnitFrame-Player-PortraitOn-Bar-")
    if playerAtlas ~= atlas and C_Texture.GetAtlasInfo(playerAtlas) then
        texture:SetAtlas(playerAtlas)
    end
end

function EasyFrames.Utils.GetFramesManaBar()
    local targetFrameContentMain = EasyFrames.Utils.GetTargetFrameContentMain()
    local focusFrameContentMain = EasyFrames.Utils.GetFocusFrameContentMain()

    return {
        PlayerFrame_GetManaBar(),
        PlayerFrame_GetAlternatePowerBar(),
        PetFrameManaBar,

        targetFrameContentMain.ManaBar,
        TargetFrameToT.ManaBar,

        focusFrameContentMain.ManaBar,
        FocusFrameToT.ManaBar,

        PartyFrame.MemberFrame1.ManaBar,
        PartyFrame.MemberFrame2.ManaBar,
        PartyFrame.MemberFrame3.ManaBar,
        PartyFrame.MemberFrame4.ManaBar,

        EasyFrames.Utils.GetBossManaBar(Boss1TargetFrame),
        EasyFrames.Utils.GetBossManaBar(Boss2TargetFrame),
        EasyFrames.Utils.GetBossManaBar(Boss3TargetFrame),
        EasyFrames.Utils.GetBossManaBar(Boss4TargetFrame),
        EasyFrames.Utils.GetBossManaBar(Boss5TargetFrame),
    }
end

function EasyFrames.Utils.GetPartyFrames()
    return {
        PartyFrame.MemberFrame1,
        PartyFrame.MemberFrame2,
        PartyFrame.MemberFrame3,
        PartyFrame.MemberFrame4,
    }
end

function EasyFrames.Utils.GetBossFrames()
    return {
        Boss1TargetFrame,
        Boss2TargetFrame,
        Boss3TargetFrame,
        Boss4TargetFrame,
        Boss5TargetFrame,
    }
end

function EasyFrames.Utils.GetBossHealthBar(bossFrame)
    return bossFrame.TargetFrameContent.TargetFrameContentMain.HealthBarsContainer.HealthBar
end

function EasyFrames.Utils.GetBossManaBar(bossFrame)
    return bossFrame.TargetFrameContent.TargetFrameContentMain.ManaBar
end

function EasyFrames.Utils.GetPlayerFrameContentMain()
    return PlayerFrame.PlayerFrameContent.PlayerFrameContentMain
end

function EasyFrames.Utils.GetTargetFrameContentMain()
    return TargetFrame.TargetFrameContent.TargetFrameContentMain
    --TargetFrame.TargetFrameContent.TargetFrameContentMain.HealthBarsContainer.HealthBar
end

function EasyFrames.Utils.GetFocusFrameContentMain()
    return FocusFrame.TargetFrameContent.TargetFrameContentMain
end

function EasyFrames.Utils.SetTextColor(string, colors)
    string:SetTextColor(colors[1], colors[2], colors[3])
end

function EasyFrames.Utils.GetClassToken(unit)
    local _, englishClass = UnitClass(unit)

    if englishClass then
        return englishClass
    end

    return nil
end

function EasyFrames.Utils.SetClassPortraitsOldSyle(frame)
    local unitClass = EasyFrames.Utils.GetClassToken(frame.unit)

    if unitClass and UnitIsPlayer(frame.unit) then
        frame.portrait:SetTexture("Interface\\TargetingFrame\\UI-Classes-Circles")
        frame.portrait:SetTexCoord(unpack(CLASS_ICON_TCOORDS[string.upper(unitClass)]))
    else
        EasyFrames.Utils.DefaultPortraits(frame)
    end
end

function EasyFrames.Utils.SetClassPortraitsNewStyle(frame, fixPlayerPortraitMask)
    if frame.portrait then
        local class = EasyFrames.Utils.GetClassToken(frame.unit)
        if class and UnitIsPlayer(frame.unit) then
            local classIconAtlas = GetClassAtlas(class)
            if classIconAtlas then
                frame.portrait:SetAtlas(classIconAtlas, false, false, true)

                if fixPlayerPortraitMask and db.general.useEFTextures then
                    PlayerFrame.PlayerFrameContainer.PlayerPortraitMask:SetAtlas("CircleMask")
                end
            end
        else
            EasyFrames.Utils.DefaultPortraits(frame)
        end
    end
end

function EasyFrames.Utils.DefaultPortraits(frame)
    if db.general.useEFTextures then
        SetPortraitTexture(frame.portrait, frame.unit)
        frame.portrait:SetTexCoord(0, 1, 0, 1)
    else
        SetPortraitTexture(frame.portrait, frame.unit, frame.disablePortraitMask)
    end
end

function EasyFrames.Utils.GetColorByClass(frame)
    if UnitIsPlayer(frame.unit) then
        local class = EasyFrames.Utils.GetClassToken(frame.unit)
        local classColor

        if class then
            classColor = C_ClassColor.GetClassColor(class)

            if classColor then
                return { classColor.r, classColor.g, classColor.b }
            end
        end
    end
end

local OnShowHookScript = function(frame)
    frame:Hide()
end

function EasyFrames.Utils.SetElementVisibility(self, frame, shouldShow, canShowPredicate)
    if not frame then
        return
    end

    self:Unhook(frame, "Show")

    if shouldShow then
        if not canShowPredicate or canShowPredicate() then
            frame:Show()
        end
        return
    end

    frame:Hide()
    self:SecureHook(frame, "Show", OnShowHookScript)
end

-- The numeric threat plate (NumericalThreat): with digitsOnly its textures (the colored background
-- and the border) are made transparent and the digits get an outline, so they can be read over the
-- portrait. Without it the plate is as Blizzard made it. Blizzard never sets the alpha of these
-- textures (only the color of the background), so nothing has to be re-asserted.
local function SetThreatPlateDigitsOnly(plate, digitsOnly)
    for _, region in ipairs({ plate:GetRegions() }) do
        if region:GetObjectType() == "Texture" then
            region:SetAlpha(digitsOnly and 0 or 1)
        end
    end

    local text = plate.text
    EasyFrames.S(plate).EasyFramesDigitsFont = EasyFrames.S(plate).EasyFramesDigitsFont or { text:GetFont() }
    local font, size, flags = unpack(EasyFrames.S(plate).EasyFramesDigitsFont)
    text:SetFont(font, size, digitsOnly and "OUTLINE" or flags or "")
end

-- Places the numeric threat plate of Target/Focus. With the name inside the frame it is the whole plate
-- right above our health bar; with the name above the frame (the name is there) only the digits, over
-- the portrait and above the frame art. Called when the option of the name changes, not on every update.
function EasyFrames.Utils.PlaceThreatPlate(frame, healthBar, nameInsideFrame)
    local Core = EasyFrames:GetModule("Core")
    local Const = EasyFrames.Const
    local plate = frame.TargetFrameContent.TargetFrameContentContextual.NumericalThreat

    SetThreatPlateDigitsOnly(plate, not nameInsideFrame)

    if nameInsideFrame then
        plate:SetFrameLevel(frame:GetFrameLevel())
        Core:MoveRegion(plate, "BOTTOMLEFT", healthBar, "TOPLEFT", Const.THREAT_NUMERIC_X, Const.THREAT_NUMERIC_Y, true)
    else
        -- Two levels above the art frame (Utils.RaiseFrameArtAbovePortraitAura) is over the art and the
        -- icons of the frame.
        local artOverlay = EasyFrames.S(frame).EasyFramesArtOverlay
        plate:SetFrameLevel(artOverlay and artOverlay:GetFrameLevel() + 2 or frame:GetFrameLevel())
        Core:MoveRegion(
            plate,
            "BOTTOM",
            frame.TargetFrameContainer.Portrait,
            "TOP",
            Const.THREAT_NUMERIC_PORTRAIT_X,
            Const.THREAT_NUMERIC_PORTRAIT_Y,
            true
        )
    end
end

EasyFrames.Helpers = {}
function EasyFrames.Helpers.Iterator(object)
    local iterator = function(callback)
        for _, value in pairs(object) do
            callback(value)
        end
    end

    return iterator
end

-- Aimbot UI: a StaticPopup of our own (Shim.lua) instead of AceConfigDialog's popup.
function EasyFrames.Helpers.ConfirmPopup(message, func)
    EasyFrames.Confirm(message, func)
end

EasyFrames.Const = {
    DEFAULT_FRAMES_NAME_COLOR = DEFAULT_FRAMES_NAME_COLOR,
    HEALTHBAR_WIDTH = 113,
    HEALTHBAR_WIDTH_BLIZZARD = 124,
    HEALTHBAR_HEIGHT = 24,
    MANABAR_WIDTH = 113,
    MANABAR_HEIGHT = 12,
    -- Width of the Target/Focus mana bar: the slot in the frame art (a little wider than the
    -- health bar). The native bar is 134 wide, which made a 90% fill look full.
    TARGET_MANABAR_WIDTH = 125,
    -- Blizzard's mana fill art has a dark edge of about 2 px at each end. The Player, Target and
    -- Focus mana bars are this much longer on each side, so the edge goes under our frame border.
    MANABAR_ART_EDGE = 2,
    -- TOPRIGHT of the native 134 wide Target/Focus mana bar from the LEFT of the frame container,
    -- as it was in Midnight: the health bars container's TOPRIGHT (149, 10) plus (8, -15).
    TARGET_MANABAR_RIGHT = 157,
    TARGET_MANABAR_TOP = -5,
    -- Our target-of-target art, from the CENTER of the frame. Forever (TargetOfTargetMixin:OnLoad in
    -- Camelot) puts the mana bar and the bottom of the health bar 1.5 lower than Midnight did. The
    -- bars are protected (SecureFrameParentPropagationTemplate), so the art follows them instead.
    -- Measured in game (from the top of the frame): the art -1.5 at 1.5, the health bar -17.5..-28.5, the mana bar
    -- -29.5..-36.5. By the art file the slot of the mana is -29.25..-35.0 at 1.5, so the bar started 0.25 below it
    -- (a gap of a pixel at some UI scales, with the dark top row of the fill art). At -2 the slot is -29.75..-35.5:
    -- the bar covers it on both sides, like the health bar does.
    TOT_ART_Y = -2,
    -- The pet name: Y of its TOPLEFT from the top right of the portrait. Blizzard's Forever has -1; 2 higher.
    PET_NAME_Y = 1,
    TOT_MANABAR_WIDTH = 72,
    TOT_MANABAR_HEIGHT = 10,
    -- How far the left and the right text of a health bar (the percent and the value) are from the edges of the bar.
    HEALTHBAR_TEXT_INSET = 2,
    -- The presets of the option "Frame border color" (r, g, b of the tint of the gray art); "default" (the colors of the art) and
    -- "custom" (the color chosen by the player) are not here.
    FRAME_BORDER_COLORS = {
        silver = { 1, 1, 1 },
        oldgold = { 1, 0.82, 0.45 },
        bronze = { 0.95, 0.65, 0.4 },
        tarnishedgold = { 0.78, 0.68, 0.38 },
        copper = { 1, 0.5, 0.35 },
    },
    -- The level badge (a ring with a dark brown fill, drawn by us: Textures/TargetingFrame/UI-LevelCircle.tga, registered as misc/level-circle) under the level number of the target, the focus and the player while the dragon (elite, rare elite, boss) is
    -- drawn: it covers the level ring of the frame art and the dragon under it (Utils.CreateLevelBackground). The art of the
    -- player and the one of the target and the focus differ (the target and the focus share the art and the constants), so each has its own place of the badge (the diameter is the option "Level circle size") from the
    -- center of the level number (x to the right, y up, px).
    PLAYER_LEVEL_BACKGROUND_X = -0.5,
    PLAYER_LEVEL_BACKGROUND_Y = 0.5,
    TARGET_LEVEL_BACKGROUND_X = -0.5,
    TARGET_LEVEL_BACKGROUND_Y = 1,
    -- The lines of the buffs on top (target and focus) are this much higher while the name is above the frame, so that they do
    -- not touch it; with the name inside the frame (or hidden) there is nothing there.
    AURA_ON_TOP_NAME_EXTRA_Y = 10,
    -- "Show the name inside the frame": the name goes down into the health bar by NAME_SHIFT, the texts of the bar
    -- (numbers) go down by TEXT_SHIFT to make room for it.
    NAME_INSIDE_FRAME_NAME_SHIFT = 16,
    NAME_INSIDE_FRAME_TEXT_SHIFT = 5,
    -- Center of the level ring in our frame art, from the center of the frame. The player's one
    -- is where the Midnight code put the level text (its two anchors in the 232x100 frame).
    PLAYER_LEVEL_RING_X = -81.25,
    PLAYER_LEVEL_RING_Y = -19,
    TARGET_LEVEL_RING_X = 83,
    TARGET_LEVEL_RING_Y = -18,
    -- The numeric threat plate (/console threatShowNumeric 1) of Target and Focus: its BOTTOMLEFT
    -- from the TOPLEFT of our health bar. The plate is scaled by 0.8, so the offsets are in its own
    -- scale (screen units = value * 0.8). Higher Y = higher above the frame.
    -- With the name inside the frame the plate is right above the health bar. With the name above the
    -- frame (the default) the name is there, so the plate is only the digits, BOTTOM of it at the TOP of
    -- the portrait (the offsets are in the plate's scale too).
    THREAT_NUMERIC_X = 60,
    THREAT_NUMERIC_Y = 3,
    THREAT_NUMERIC_PORTRAIT_X = 4,
    THREAT_NUMERIC_PORTRAIT_Y = 2,
    -- Center of the player's PvP icon from the center of the level text: the mirror of where Blizzard
    -- puts the Target's one (measured in game). Blizzard's own place for the player is right against
    -- our level ring. Target and Focus keep Blizzard's place.
    PLAYER_PVP_ICON_X = -13.8,
    PLAYER_PVP_ICON_Y = 5.2,
    -- Size of the high level skull (HighLevelTexture) as in Midnight. Forever's atlas is the bigger
    -- "-c60" variant, 18x23.
    LEVEL_SKULL_WIDTH = 11,
    LEVEL_SKULL_HEIGHT = 14,
    -- The red glow of the player frame when you have threat (FrameFlash), from the center of the frame art. Midnight
    -- had X = 2; in Forever that left the glow too far to the right (measured in game: the art 17..215, the glow
    -- 19..217), and at 0 (Blizzard's own Camelot value) it sticks out on the left instead: the picture of the glow
    -- (UI-TargetingFrame-Flash-V3) is not symmetrical (10 texels of glow on one side of the art, 3 on the other).
    -- 1, 0 is the best of the places tried in game (2, 1.5 and Y = -2 were worse; the size 192x71 at 1.5, -2, which
    -- the files suggested, put the glow far too low). The size stays what Blizzard sets (198x71 in game).
    PLAYER_FLASH_X = 1,
    PLAYER_FLASH_Y = 0,
    -- The window of the picture of the glow (left, right, top, bottom), found in game: it looks even around the art.
    -- Midnight had (0.99, 0, 0.24, 1), which made the glow wide at the sides and thin above and below. Checked in game
    -- on the frame without the alternate power bar; the one with it had the same window in Midnight, so it gets the
    -- same one (not checked: there is no character with that bar yet).
    PLAYER_FLASH_TEXCOORD = { 1, 0, 0.25, 0.98 },
    -- The same window for the frame without the alternate power bar, whose glow is our own picture
    -- (UI-TargetingFrame-Flash-Player-Forever.tga, 256x128): the glow of UI-TargetingFrame-Flash-V3 with the bulge
    -- around the level circle moved 3.5 texels (about 2.7 px) to the right on the player frame (toward the bars) and
    -- 1.25 texels (1 px) up, so that it follows the level circle of our art; the rest of the picture is the same.
    -- The picture is 128 rows high instead of 120, so the top and the bottom of the window are the ones above times
    -- 120 / 128.
    PLAYER_FLASH_FOREVER_TEXCOORD = { 1, 0, 0.234375, 0.91875 },
    -- Gold of the player level text (Mainline's PlayerFrame_GetLevelRGBA; Forever's is white).
    PLAYER_LEVEL_COLOR = { 1.0, 0.82, 0.0, 1.0 },
    -- "Dragon around the portrait" (Player): Blizzard's dragon art of the target frame (TargetFrameMixin:CheckClassification),
    -- flipped to the left side. x is the distance from the left edge of the frame, y from its top (the target frame measures
    -- x from the right edge: -11 for the elite, 8 for the winged boss).
    -- Forever puts the dragons of the target elsewhere than Midnight (GetBossPortraitFrameData in Camelot): the elite at
    -- (0, 1) from the top right, the rare and the rare elite as the silver WINGED one at (8, -7), the boss at (11, -4).
    -- Mirrored to the left, with a correction for the portraits: the target's portrait center is 55 from the right edge
    -- and 48 down, the player's 54 from the left edge and 49 down (Forever's XML), so x = -x_target - 1 and
    -- y = y_target - 1 gives (-1, 0), (-9, -8) and (-12, -5); the numbers below are picked in game (the elite 1 to the
    -- right, the rare 1 to the right). The pictures are not placed the same by Blizzard either: the center of the arc
    -- of each dragon is 1.8 to 2.6 from the center of the portrait on the target frame.
    PLAYER_DRAGONS = {
        elite = { atlas = "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold", x = 0, y = 0 },
        rareelite = { atlas = "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Rare-Silver-Winged", x = -8, y = -8 },
        boss = { atlas = "UI-HUD-UnitFrame-Target-PortraitOn-Boss-Gold-Winged", x = -12, y = -5 },
    },
}
