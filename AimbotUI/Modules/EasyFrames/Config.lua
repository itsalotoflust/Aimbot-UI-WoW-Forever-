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
-- The texts: EasyFrames:GetTexts() (the language of the game, or English), taken in SetupOptions.
local L
local Media = NS.EF.Media

-- A localized format string with the frame noun: LF("%s name", L["Player"]).
local function LF(key, ...)
    return string.format(L[key], ...)
end

local unpack, type = unpack, type

local function getOpt(info)
    local ns = info.arg
    local key = info[#info]
    local val = EasyFrames.db.profile[ns][key]

    if type(val) == "table" then
        return unpack(val)
    else
        return val
    end
end

local function setOpt(info, value)
    local ns = info.arg
    local key = info[#info]
    EasyFrames.db.profile[ns][key] = value
end

local function getColor(info)
    return getOpt(info)
end

local function setColor(info, r, g, b)
    local ns = info.arg
    local key = info[#info]
    local color = { r, g, b }
    EasyFrames.db.profile[ns][key] = color
end

local function getOptionName(name)
    return "Easy Frames" .. " - " .. name
end

local generalOptions, playerOptions, targetOptions, focusOptions, petOptions, partyOptions, bossOptions

-- The tables of the options are built when Easy Frames initializes (after the saved settings exist), not when
-- the file loads: the texts depend on the Language option.
local function buildOptionTables()
    -- The text formats of the health, mana and alternate power bars.
    local barTextFormat = {
        ["Current_max"] = L["Current + Max"],
        ["Current_max_abbr"] = L["Current + Max (abbreviated)"],
        ["custom"] = L["Custom"],
    }

    local fontStyle = {
        [""] = L["None"],
        ["OUTLINE"] = L["Outline"],
        ["THICKOUTLINE"] = L["Thick outline"],
        ["MONOCHROME"] = L["Monochrome"],
    }

    local portrait = {
        ["1"] = L["Default"],
        ["2"] = L["Class portraits (old style)"],
        ["3"] = L["Class portraits (new style)"],
    }

    local portraitForNotPlayer = {
        ["1"] = L["Default"],
        ["2"] = L["Class portraits (old style)"],
        ["3"] = L["Class portraits (new style)"],
    }

    local MIN_RANGE = 6
    local MAX_RANGE = 18

    -- The options of the custom text format of a bar (health or mana): the same group in the options of
    -- every frame; only the key of the profile (section) and the way the texts are refreshed differ.
    -- The thresholds of the own number shortening (keys of the profile), from the smallest.
    local customFormatThresholds = {
        { key = "gt1T", name = L["From 1 000"] },
        { key = "gt100T", name = L["From 100 000"] },
        { key = "gt1M", name = L["From 1 000 000"] },
        { key = "gt10M", name = L["From 10 000 000"] },
        { key = "gt100M", name = L["From 100 000 000"] },
        { key = "gt1B", name = L["From 1 000 000 000"] },
    }

    local customFormatDecimals = {
        [0] = "0",
        [1] = "1",
        [2] = "2",
    }

    local customFormatKinds = {
        health = {
            groupOrder = 5,
            formatKey = "healthFormat",
            patternKey = "customHealthFormat",
            fullValuesKey = "useHealthFormatFullValues",
            customShorteningKey = "useHealthFormatCustomShortening",
            thresholdsKey = "customHealthFormatThresholds",
            header = L["Custom health bar text"],
            -- stylua: ignore
            patternDesc = L["These words are replaced by values:\n\n" ..
                    "%CURRENT% - current health\n" ..
                    "%MAX% - maximum health\n" ..
                    "%PERCENT% - health in percent\n" ..
                    "%PERCENT_DECIMAL% - health in percent with one decimal\n\n" ..
                    "Example: %CURRENT% / %MAX% (%PERCENT%%)"],
        },
        mana = {
            groupOrder = 6,
            formatKey = "manaFormat",
            patternKey = "customManaFormat",
            fullValuesKey = "useManaFormatFullValues",
            customShorteningKey = "useManaFormatCustomShortening",
            thresholdsKey = "customManaFormatThresholds",
            header = L["Custom mana bar text"],
            -- stylua: ignore
            patternDesc = L["These words are replaced by values:\n\n" ..
                    "%CURRENT% - current mana\n" ..
                    "%MAX% - maximum mana\n" ..
                    "%PERCENT% - mana in percent\n" ..
                    "%PERCENT_DECIMAL% - mana in percent with one decimal\n\n" ..
                    "Example: %CURRENT% / %MAX% (%PERCENT%%)"],
        },
        -- The alternate power bar of the player (its format applies to the mana one only).
        altPowerBar = {
            groupOrder = 6.5,
            formatKey = "altPowerBarFormat",
            patternKey = "customAltPowerBarFormat",
            fullValuesKey = "useAltPowerBarFormatFullValues",
            customShorteningKey = "useAltPowerBarFormatCustomShortening",
            thresholdsKey = "customAltPowerBarFormatThresholds",
            header = L["Custom alternate power bar text"],
        },
    }
    customFormatKinds.altPowerBar.patternDesc = customFormatKinds.mana.patternDesc

    -- kind: "health" or "mana"; section: the key of the profile ("player", "boss", ...); refresh: updates
    -- the texts of the bar after an option changed; order: the place of the group (the default of its kind
    -- if omitted).
    local function buildCustomFormatGroup(kind, section, refresh, order)
        local k = customFormatKinds[kind]

        local function profile()
            return EasyFrames.db.profile[section]
        end

        local function set(info, value)
            setOpt(info, value)
            EasyFrames.Utils.ClearCustomFormatCache()
            refresh()
        end

        -- A threshold has two options, "<key>Suffix" and "<key>Decimals": returns the key and the field.
        local function thresholdField(info)
            local key, field = string.match(info[#info], "^(.-)(%u%l+)$")
            return key, string.lower(field)
        end

        local function getThreshold(info)
            local key, field = thresholdField(info)
            return profile()[k.thresholdsKey][key][field]
        end

        local function setThreshold(info, value)
            local key, field = thresholdField(info)
            profile()[k.thresholdsKey][key][field] = value
            EasyFrames.Utils.ClearCustomFormatCache()
            refresh()
        end

        local thresholds = {}
        for index, threshold in ipairs(customFormatThresholds) do
            thresholds[threshold.key .. "Suffix"] = {
                type = "input",
                order = index * 3,
                name = threshold.name,
                desc = L["Text after the shortened number, for example k or M."],
            }
            thresholds[threshold.key .. "Decimals"] = {
                type = "select",
                order = index * 3 + 1,
                width = "half",
                name = L["Decimal places"],
                desc = L["Digits after the decimal point. The extra digits are cut off, and a zero at the end is not shown: 495.0k is shown as 495k."],
                values = customFormatDecimals,
            }
            thresholds[threshold.key .. "NewLine"] = {
                type = "description",
                order = index * 3 + 2,
                name = "",
            }
        end

        return {
            type = "group",
            order = order or k.groupOrder,
            inline = true,
            name = "",
            hidden = function()
                return profile()[k.formatKey] ~= "custom"
            end,
            args = {
                header = {
                    type = "header",
                    order = 1,
                    name = k.header,
                },

                [k.patternKey] = {
                    type = "input",
                    order = 2,
                    width = "double",
                    name = L["Text"],
                    desc = k.patternDesc,
                    set = set,
                    arg = section,
                },

                newLine = {
                    type = "description",
                    order = 3,
                    name = "",
                },

                [k.fullValuesKey] = {
                    type = "toggle",
                    order = 4,
                    name = L["Show full numbers"],
                    desc = L["Don't shorten the numbers: 1 234 567 instead of 1.2M. The thresholds are not used."],
                    set = set,
                    arg = section,
                },

                [k.customShorteningKey] = {
                    type = "toggle",
                    order = 5,
                    name = L["Custom number shortening"],
                    -- stylua: ignore
                    desc = L["Off: numbers are shortened the way the game does it in the language of your client, " ..
                            "for example K and M. On: use your own thresholds and suffixes below."],
                    disabled = function()
                        return profile()[k.fullValuesKey]
                    end,
                    set = set,
                    arg = section,
                },

                [k.thresholdsKey] = {
                    type = "group",
                    order = 6,
                    inline = true,
                    name = "",
                    hidden = function()
                        return profile()[k.fullValuesKey] or not profile()[k.customShorteningKey]
                    end,
                    get = getThreshold,
                    set = setThreshold,
                    args = thresholds,
                },
            },
        }
    end

    -- The three font options (style, family, size) of a text; apply() refreshes the texts after a change.
    local function fontStyleOption(order, section, desc, apply)
        return {
            type = "select",
            order = order,
            name = L["Font style"],
            desc = desc,
            values = fontStyle,
            set = function(info, value)
                setOpt(info, value)
                apply()
            end,
            arg = section,
        }
    end

    local function fontFamilyOption(order, section, desc, apply)
        return {
            order = order,
            name = L["Font family"],
            desc = desc,
            type = "select",
            dialogControl = "LSM30_Font",
            values = Media:HashTable("font"),
            set = function(info, value)
                setOpt(info, value)
                apply()
            end,
            arg = section,
        }
    end

    local function fontSizeOption(order, section, desc, apply)
        return {
            type = "range",
            order = order,
            name = L["Font size"],
            desc = desc,
            min = MIN_RANGE,
            max = MAX_RANGE,
            step = 1,
            set = function(info, value)
                setOpt(info, value)
                apply()
            end,
            arg = section,
        }
    end

    -- The "Health and mana bars" group of the options of a frame: the text format and the fonts of the health
    -- bar and of the mana bar. section: the key of the profile; options:
    --   module        name of the module of the frame (its SetHealthBarsFont / SetManaBarsFont are called)
    --   noun, nounLower   name of the frame for the texts: L["Boss"], L["boss"]
    --   order         the place of the group
    --   refreshHealth, refreshMana   update the texts of the bar after the format changed
    --   extraArgs     further options of the group (a table, optional)
    local function buildHpManaFormatGroup(section, options)
        local module = options.module

        local function setHealthBarsFont()
            EasyFrames:GetModule(module):SetHealthBarsFont()
        end

        local function setManaBarsFont()
            EasyFrames:GetModule(module):SetManaBarsFont()
        end

        local args = {
            header = {
                type = "header",
                order = 1,
                name = L["Health and mana bars"],
            },

            healthFormat = {
                type = "select",
                order = 2,
                name = LF("%s health bar text format", options.noun),
                desc = LF("Set the text format of the %s health bar.", options.nounLower),
                values = barTextFormat,
                set = function(info, value)
                    setOpt(info, value)
                    options.refreshHealth()
                end,
                arg = section,
            },

            newLine = {
                type = "description",
                order = 3,
                name = "",
            },

            healthBarFontStyle = fontStyleOption(4, section, L["Health bar font style."], setHealthBarsFont),
            healthBarFontFamily = fontFamilyOption(5, section, L["Health bar font family."], setHealthBarsFont),
            healthBarFontSize = fontSizeOption(6, section, L["Health bar font size."], setHealthBarsFont),

            manaFormat = {
                type = "select",
                order = 7,
                name = LF("%s mana bar text format", options.noun),
                desc = LF("Set the text format of the %s mana bar.", options.nounLower),
                values = barTextFormat,
                set = function(info, value)
                    setOpt(info, value)
                    options.refreshMana()
                end,
                arg = section,
            },

            newLine2 = {
                type = "description",
                order = 8,
                name = "",
            },

            manaBarFontStyle = fontStyleOption(9, section, L["Mana bar font style."], setManaBarsFont),
            manaBarFontFamily = fontFamilyOption(10, section, L["Mana bar font family."], setManaBarsFont),
            manaBarFontSize = fontSizeOption(11, section, L["Mana bar font size."], setManaBarsFont),
        }

        for key, option in pairs(options.extraArgs or {}) do
            args[key] = option
        end

        return {
            type = "group",
            order = options.order,
            inline = true,
            name = "",
            args = args,
        }
    end

    -- The options of the name of a frame (show, fonts, color): the group is built from the texts of the
    -- frame; the keys of the profile are <section>NameFontStyle, <section>NameColor and so on. options:
    --   module            name of the module of the frame
    --   order             the place of the group
    --   header            the title of the group
    --   showName          { name, desc }
    --   insideFrame       { name, desc, apply() }        (optional: the name inside the frame)
    --   fontDescs         { style, family, size }
    --   colorByClass      { name, desc }                 (optional)
    --   color             { name, width }                (width optional)
    --   orders            overrides of the default places of the options (see below)
    local frameNameOrders = {
        showName = 2,
        insideFrame = 3,
        newLine = 4,
        fontStyle = 5,
        fontFamily = 6,
        fontSize = 7,
        colorByClass = 8,
        color = 9,
        reset = 10,
    }

    local function buildFrameNameGroup(section, options)
        local module = options.module

        local function orderOf(name)
            return (options.orders and options.orders[name]) or frameNameOrders[name]
        end

        local function setFrameNameFont()
            EasyFrames:GetModule(module):SetFrameNameFont()
        end

        -- The buffs on top leave room for the name (General:UpdateAuraContainerPadding): lay them out again.
        local function refreshAuras()
            if section == "target" or section == "focus" then
                EasyFrames:GetModule("General"):UpdateFrames()
            end
        end

        local function setFrameNameColor()
            EasyFrames:GetModule(module):SetFrameNameColor()
        end

        -- The options of the name are disabled while the name is hidden.
        local function disabledWhenNameHidden()
            local hidden = EasyFrames.db.profile[section].showName
            if hidden == false then
                return true
            end
        end

        local function withDisabled(option)
            option.disabled = disabledWhenNameHidden
            return option
        end

        local args = {
            header = {
                type = "header",
                order = 1,
                name = options.header,
            },

            showName = {
                type = "toggle",
                order = orderOf("showName"),
                width = options.showName.width,
                name = options.showName.name,
                desc = options.showName.desc,
                set = function(info, value)
                    setOpt(info, value)
                    EasyFrames:GetModule(module):ShowName(value)
                    refreshAuras()
                end,
                arg = section,
            },

            newLine = {
                type = "description",
                order = orderOf("newLine"),
                name = "",
            },

            [section .. "NameFontStyle"] = withDisabled(
                fontStyleOption(orderOf("fontStyle"), section, options.fontDescs.style, setFrameNameFont)
            ),
            [section .. "NameFontFamily"] = withDisabled(
                fontFamilyOption(orderOf("fontFamily"), section, options.fontDescs.family, setFrameNameFont)
            ),
            [section .. "NameFontSize"] = withDisabled(
                fontSizeOption(orderOf("fontSize"), section, options.fontDescs.size, setFrameNameFont)
            ),

            [section .. "NameColor"] = withDisabled({
                type = "color",
                order = orderOf("color"),
                width = options.color.width,
                name = options.color.name,
                desc = L["Set the name color."],
                get = getColor,
                set = function(info, r, g, b)
                    setColor(info, r, g, b)
                    setFrameNameColor()
                end,
                arg = section,
            }),

            [section .. "NameColorReset"] = withDisabled({
                type = "execute",
                order = orderOf("reset"),
                name = L["Reset color to default"],

                func = function()
                    EasyFrames:GetModule(module):ResetFrameNameColor()
                    setFrameNameColor()
                end,
            }),
        }

        if options.insideFrame then
            args.showNameInsideFrame = {
                type = "toggle",
                order = orderOf("insideFrame"),
                name = options.insideFrame.name,
                desc = options.insideFrame.desc,
                set = function(info, value)
                    setOpt(info, value)
                    options.insideFrame.apply()
                    refreshAuras()
                end,
                -- Only the Easy Frames style has the room for it; Blizzard's frame keeps the name where it is.
                hidden = function()
                    return not EasyFrames.db.profile.general.useEFTextures
                end,
                -- With the name hidden there is nothing to move inside the frame.
                disabled = disabledWhenNameHidden,
                arg = section,
            }
        end

        if options.colorByClass then
            args[section .. "NameColorByClass"] = withDisabled({
                type = "toggle",
                order = orderOf("colorByClass"),
                name = options.colorByClass.name,
                desc = options.colorByClass.desc,
                set = function(info, value)
                    setOpt(info, value)
                    setFrameNameColor()
                end,
                arg = section,
            })
        end

        return {
            type = "group",
            order = options.order,
            inline = true,
            name = "",
            args = args,
        }
    end

    -- "Show or hide some frame elements": the options that repeat on several frames are built here, the ones
    -- that belong to one frame come in options.extra. options.orders holds the order of every shared option
    -- the frame has.
    local function buildShowHideGroup(section, options)
        local module = options.module
        local noun = options.noun
        local orders = options.orders

        local function frameModule()
            return EasyFrames:GetModule(module)
        end

        local args = {
            header = {
                type = "header",
                order = 1,
                name = L["Show or hide some frame elements"],
            },
        }

        if orders.showHitIndicator then
            args.showHitIndicator = {
                type = "toggle",
                order = orders.showHitIndicator,
                width = "double",
                name = L["Show hit indicators"],
                desc = LF("Show or hide the damage/heal numbers taken by the %s on its frame.", noun),
                set = function(info, value)
                    setOpt(info, value)
                    frameModule():ShowHitIndicator(value)
                end,
                arg = section,
            }
        end

        if orders.showStatusTexture then
            args.showStatusTexture = {
                type = "toggle",
                order = orders.showStatusTexture,
                width = "double",
                name = LF("Show %s status texture (inside the frame)", noun),
                desc = options.statusTextureDesc,
                set = function(info, value)
                    setOpt(info, value)
                    frameModule():ShowStatusTexture(value)
                end,
                arg = section,
            }
        end

        if orders.showToTFrame then
            args.showToTFrame = {
                type = "toggle",
                order = orders.showToTFrame,
                width = "double",
                name = LF("Show target of %s frame", noun),
                desc = LF("Show or hide the frame that displays the %s's target.", noun),
                set = function(info, value)
                    setOpt(info, value)
                    frameModule()[options.toTMethod](frameModule())
                end,
                arg = section,
            }
        end

        if orders.showAttackBackground then
            args.showAttackBackground = {
                type = "toggle",
                order = orders.showAttackBackground,
                width = "double",
                name = LF("Show %s combat texture (outside the frame)", noun),
                desc = LF("Show or hide the %s combat texture (a blinking red glow outside the frame in combat).", noun),
                set = function(info, value)
                    setOpt(info, value)
                    frameModule():ShowAttackBackground(value)
                end,
                arg = section,
            }

            args.attackBackgroundOpacity = {
                type = "range",
                order = orders.attackBackgroundOpacity,
                name = L["Opacity"],
                desc = L["Opacity of the combat texture."],
                min = 0.1,
                max = 1,
                step = 0.01,
                set = function(info, value)
                    setOpt(info, value)
                    frameModule():SetAttackBackgroundOpacity(value)
                end,
                disabled = function()
                    local disabled = EasyFrames.db.profile[section].showAttackBackground
                    if disabled == false then
                        return true
                    end
                end,
                isPercent = true,
                arg = section,
            }
        end

        if orders.showCastbar then
            args[options.castbarKey] = {
                type = "toggle",
                order = orders.showCastbar,
                width = "double",
                name = LF("Show Blizzard's %s cast bar", noun),
                desc = LF("Show or hide the Blizzard cast bar under the %s frame.", noun),
                set = function(info, value)
                    setOpt(info, value)
                    frameModule():ShowCastbar(value)
                end,
                arg = section,
            }
        end

        if orders.showPVPIcon then
            args.showPVPIcon = {
                type = "toggle",
                order = orders.showPVPIcon,
                width = "double",
                name = LF("Show %s PvP icon", noun),
                desc = LF("Show or hide the %s PvP icon.", noun),
                set = function(info, value)
                    setOpt(info, value)
                    frameModule():ShowPVPIcon(value)
                end,
                arg = section,
            }
        end

        for key, option in pairs(options.extra or {}) do
            args[key] = option
        end

        return {
            type = "group",
            order = options.order,
            inline = true,
            name = "",
            args = args,
        }
    end

    -- "Buffs and debuffs in the portrait" of Target and Focus: which auras show as the icon in the portrait and
    -- the font of its cooldown. options: module (the name of the module of the frame, its
    -- Update<Module>PortraitAuraIcon and ...IconFont are called), order (the place of the group).
    local function buildPortraitAurasGroup(section, options)
        local module = options.module
        local updateIconMethod = "Update" .. module .. "PortraitAuraIcon"
        local updateFontMethod = updateIconMethod .. "Font"

        local function updateIcon()
            EasyFrames:GetModule(module)[updateIconMethod](EasyFrames:GetModule(module))
        end

        local function updateFont()
            EasyFrames:GetModule(module)[updateFontMethod](EasyFrames:GetModule(module))
        end

        -- The font options are disabled while all the aura kinds are off.
        local function disabledWhenNoAuras()
            local profile = EasyFrames.db.profile[section]
            local disabled = profile.showBigDefensiveBuffs or profile.showCCDebuffs or profile.showExternalDefensiveBuffs
            if disabled == false then
                return true
            end
        end

        local function withDisabled(option)
            option.disabled = disabledWhenNoAuras
            return option
        end

        local function auraToggle(order, name, desc)
            return {
                type = "toggle",
                order = order,
                name = name,
                desc = desc,
                arg = section,
                set = function(info, value)
                    setOpt(info, value)
                    updateIcon()
                end,
            }
        end

        return {
            type = "group",
            order = options.order,
            inline = true,
            name = "",
            args = {
                header = {
                    type = "header",
                    order = 1,
                    name = L["Buffs and debuffs in the portrait"],
                },

                showBigDefensiveBuffs = auraToggle(
                    2,
                    L["Show big defensive buffs"],
                    L["Show big defensive buffs (like Divine Shield) as an icon in the portrait."]
                ),

                showCCDebuffs = auraToggle(
                    3,
                    L["Show crowd control effects"],
                    L["Show crowd control effects (like Hammer of Justice) as an icon in the portrait."]
                ),

                showExternalDefensiveBuffs = auraToggle(
                    4,
                    L["Show external defensive buffs"],
                    L["Show external defensive buffs (like Blessing of Sacrifice) as an icon in the portrait."]
                ),

                newLine = {
                    type = "description",
                    order = 5,
                    name = "",
                },

                portraitBuffsFontStyle = withDisabled(
                    fontStyleOption(6, section, L["Font style of the countdown on the icon."], updateFont)
                ),
                portraitBuffsFontFamily = withDisabled(
                    fontFamilyOption(7, section, L["Font family of the countdown on the icon."], updateFont)
                ),
                portraitBuffsFontSize = withDisabled(fontSizeOption(8, section, L["Font size of the countdown on the icon."], updateFont)),
            },
        }
    end

    -- The description at the top of the options of a frame.
    local function frameDescription()
        return {
            type = "description",
            order = 1,
            name = L["Frame settings: text formats of the bars, fonts, names, shown elements and more."],
        }
    end

    -- Party and Boss: the switch to the native Blizzard texture (reloads the UI).
    local function useBlizzardTextureOption(section, noun)
        return {
            type = "toggle",
            order = 3.1,
            name = L["Use the Blizzard texture"],
            desc = LF("Use the native Blizzard texture for %s frames.", noun),
            set = function(info, value)
                setOpt(info, value)
                ReloadUI()
            end,
            confirm = true,
            confirmText = L["Changing this option requires a UI reload.\n\nReload the UI now?"],
            arg = section,
        }
    end

    -- The disabled functions of the general options.
    local function disabledWhenNotHiding()
        local hiding = EasyFrames.db.profile.general.hideOutOfCombat
        if hiding == false then
            return true
        end
    end

    -- The Language option does nothing for an English client: the language of the game is English already.
    -- Aimbot UI: the port has the English texts only, so the Language option is never shown.
    local function hiddenForEnglishClient()
        return true
    end

    -- The note about the AI translations is shown while the translations are in use.
    local function hiddenWhenNotTranslated()
        return hiddenForEnglishClient() or EasyFrames.db.global.language == EasyFrames.LANGUAGE_ENGLISH
    end

    local function disabledWhenNoCustomBuffSize()
        local custom = EasyFrames.db.profile.general.customBuffSize
        if custom == false then
            return true
        end
    end

    -- The default health bar color of the friendly, enemy or neutral frames and the button that resets it.
    local function defaultColorOption(order, noun)
        return {
            type = "color",
            order = order,
            width = "double",
            name = LF("Default %s health bar color", noun),
            desc = LF("Set the default health bar color of %s frames.", noun),
            arg = "general",
        }
    end

    local function defaultColorResetOption(order, resetMethod)
        return {
            type = "execute",
            order = order,
            name = L["Reset color to default"],

            func = function()
                EasyFrames:GetModule("General")[resetMethod](EasyFrames:GetModule("General"))
                EasyFrames:GetModule("General"):SetFramesColored()
            end,
        }
    end

    generalOptions = {
        name = getOptionName(L["Main options"]),
        desc = L["Main options"],
        type = "group",
        args = {
            desc = {
                type = "description",
                order = 1,
                name = L["Global settings: colored frames, buffs and more."],
            },

            languageGroup = {
                type = "group",
                order = 1.5,
                inline = true,
                name = "",
                hidden = hiddenForEnglishClient,
                args = {
                    language = {
                        type = "select",
                        order = 1,
                        name = L["Language"],
                        desc = L["Language of the addon: the language of the game, or English (the original text)."],
                        values = {
                            [EasyFrames.LANGUAGE_GAME] = L["Game language"],
                            [EasyFrames.LANGUAGE_ENGLISH] = "English",
                        },
                        get = function()
                            return EasyFrames.db.global.language
                        end,
                        set = function(_, value)
                            EasyFrames.db.global.language = value
                            ReloadUI()
                        end,
                        confirm = true,
                        confirmText = L["Changing this option requires a UI reload.\n\nReload the UI now?"],
                    },

                    languageNote = {
                        type = "description",
                        order = 2,
                        name = L["The translations were made with AI and may contain mistakes. English is the original text."],
                        hidden = hiddenWhenNotTranslated,
                    },
                },
            },

            framesGroup = {
                type = "group",
                order = 2,
                name = "",
                inline = true,
                get = getOpt,
                set = setOpt,
                args = {
                    header = {
                        type = "header",
                        order = 1,
                        name = L["Frames"],
                    },

                    description = {
                        type = "description",
                        order = 2,
                        name = L["Settings for all unit frames."],
                    },

                    useEFTextures = {
                        type = "toggle",
                        order = 3,
                        name = L["Use the Easy Frames style"],
                        desc = L["When off, the standard Blizzard style and textures (introduced in Dragonflight) are used, with the Easy Frames features applied."],
                        set = function(info, value)
                            setOpt(info, value)
                            ReloadUI()
                        end,
                        confirm = true,
                        confirmText = L["Changing this option requires a UI reload.\n\nReload the UI now?"],
                        arg = "general",
                    },

                    classColored = {
                        type = "toggle",
                        order = 4,
                        name = L["Class-colored health bars"],
                        desc = L['Color the health bars by class.\n\nCannot be used together with "Color health bars by current health".'],
                        disabled = function()
                            if EasyFrames.db.profile.general.colorBasedOnCurrentHealth then
                                return true
                            end
                        end,
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("General"):SetFramesColored()
                        end,
                        arg = "general",
                    },

                    colorBasedOnCurrentHealth = {
                        type = "toggle",
                        order = 5,
                        disabled = function()
                            if EasyFrames.db.profile.general.classColored then
                                return true
                            end
                        end,
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("General"):SetFramesColored()
                        end,
                        name = L["Color health bars by current health"],
                        desc = L['Change the health bar color depending on the current health.\n\nCannot be used together with "Class-colored health bars".'],
                        arg = "general",
                    },

                    hideOutOfCombatGroup = {
                        type = "group",
                        order = 6,
                        inline = true,
                        name = "",
                        args = {
                            hideOutOfCombat = {
                                type = "toggle",
                                order = 1,
                                name = L["Hide frames out of combat"],
                                desc = L["Hide the frames when you are out of combat (for example, while resting)."],
                                set = function(info, value)
                                    setOpt(info, value)
                                    EasyFrames:GetModule("General"):HideFramesOutOfCombat()
                                end,
                                arg = "general",
                            },

                            hideOutOfCombatOpacity = {
                                type = "range",
                                order = 2,
                                name = L["Opacity of frames"],
                                desc = L["Opacity of the frames while they are hidden out of combat."],
                                min = 0,
                                max = 1,
                                step = 0.01,
                                set = function(info, value)
                                    setOpt(info, value)
                                    EasyFrames:GetModule("General"):HideFramesOutOfCombat()
                                end,
                                disabled = disabledWhenNotHiding,
                                isPercent = true,
                                arg = "general",
                            },

                            hideOutOfCombatButShowIfTargetExists = {
                                type = "toggle",
                                order = 4,
                                name = L["Keep frames visible while you have a target"],
                                desc = L["Do not hide the frames out of combat while you have a target."],
                                set = function(info, value)
                                    setOpt(info, value)
                                    EasyFrames:GetModule("General"):HideFramesOutOfCombatTargetChangedEvent()
                                end,
                                disabled = disabledWhenNotHiding,
                                arg = "general",
                            },
                        },
                    },

                    newLine2 = {
                        type = "description",
                        order = 9,
                        name = "",
                    },

                    -- The bars: their texture and the layer behind their empty part.
                    barsHeader = {
                        type = "header",
                        order = 9.5,
                        name = L["Bars"],
                    },

                    barTexture = {
                        type = "select",
                        order = 10,
                        dialogControl = "LSM30_Statusbar",
                        name = L["Texture"],
                        desc = L["Set the texture of the frame bars."],
                        values = Media:HashTable("statusbar"),
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("General"):SetFrameBarTexture(value)
                        end,
                        arg = "general",
                    },

                    barBackgroundOpacity = {
                        type = "range",
                        order = 10.5,
                        name = L["Bar background opacity"],
                        desc = L["Set the opacity of the dark layer behind the empty part of the bars: 0% is transparent, 100% is black."],
                        min = 0,
                        max = 1,
                        step = 0.05,
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("General"):SetBarBackgroundOpacity(value)
                        end,
                        isPercent = true,
                        arg = "general",
                    },

                    -- The border of the frames. The custom color is the last of the row: nothing moves when it appears.
                    frameBorderHeader = {
                        type = "header",
                        order = 10.8,
                        name = L["Frame border"],
                    },

                    frameBorderColor = {
                        type = "select",
                        order = 11.1,
                        name = L["Frame border color"],
                        desc = L["Set the color of the frame border. Default keeps the colors of the art; the brightness darkens any color."],
                        values = {
                            default = L["Default"],
                            silver = L["Silver"],
                            oldgold = L["Old gold"],
                            bronze = L["Bronze"],
                            tarnishedgold = L["Tarnished gold"],
                            copper = L["Copper"],
                            custom = L["Custom"],
                        },
                        sorting = { "default", "silver", "oldgold", "bronze", "tarnishedgold", "copper", "custom" },
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("General"):UpdateFramesBorderColor()
                        end,
                        arg = "general",
                    },

                    brightFrameBorder = {
                        type = "range",
                        order = 11.2,
                        name = L["Frame border brightness"],
                        desc = L["Set the brightness of the frame border: 0% is dark, 100% is bright."],
                        min = 0,
                        max = 1,
                        step = 0.01,
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("General"):UpdateFramesBorderColor()
                        end,
                        isPercent = true,
                        arg = "general",
                    },

                    dragonBrightness = {
                        type = "range",
                        order = 11.25,
                        name = L["Dragon brightness"],
                        desc = L["Set the brightness of the dragon around the portrait of the target, the focus and the player: 0% is dark, 100% is bright."],
                        min = 0,
                        max = 1,
                        step = 0.01,
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("General"):UpdateDragonsBrightness()
                        end,
                        isPercent = true,
                        arg = "general",
                    },

                    frameBorderCustomColor = {
                        type = "color",
                        order = 11.3,
                        name = L["Custom color"],
                        desc = L["Set your own color of the frame border."],
                        get = getColor,
                        set = function(info, r, g, b)
                            setColor(info, r, g, b)
                            EasyFrames:GetModule("General"):UpdateFramesBorderColor()
                        end,
                        hidden = function()
                            return EasyFrames.db.profile.general.frameBorderColor ~= "custom"
                        end,
                        arg = "general",
                    },

                    -- The level circle.
                    levelCircleHeader = {
                        type = "header",
                        order = 12,
                        name = L["Level circle"],
                        hidden = function()
                            return not EasyFrames.db.profile.general.useEFTextures
                        end,
                    },

                    levelBackgroundAlways = {
                        type = "toggle",
                        order = 13,
                        name = L["Always show the level circle"],
                        desc = L["Show the round background under the level number of the player, target and focus all the time, not only with a dragon around the portrait."],
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("General"):UpdateLevelBackgrounds()
                        end,
                        -- The circle is drawn only in the Easy Frames style (Blizzard's frame has its own).
                        hidden = function()
                            return not EasyFrames.db.profile.general.useEFTextures
                        end,
                        arg = "general",
                    },

                    levelBackgroundSize = {
                        type = "range",
                        order = 14,
                        name = L["Level circle size"],
                        desc = L["Set the diameter of the round background under the level number."],
                        min = 22,
                        max = 28,
                        step = 1,
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("General"):SetLevelBackgroundSize(value)
                        end,
                        hidden = function()
                            return not EasyFrames.db.profile.general.useEFTextures
                        end,
                        arg = "general",
                    },
                },
            },

            buffsGroup = {
                type = "group",
                order = 3,
                inline = true,
                name = "",
                get = getOpt,
                set = setOpt,
                args = {
                    header = {
                        type = "header",
                        order = 1,
                        name = L["Buffs"],
                    },

                    description = {
                        type = "description",
                        order = 2,
                        name = L["Buff size and the number of buffs and debuffs shown on the Target and Focus frames."],
                    },

                    customBuffSize = {
                        type = "toggle",
                        order = 3,
                        name = L["Use a custom buff size"],
                        desc = L["Use a custom size for the buffs and debuffs on the Target and Focus frames."],
                        --disabled = true,
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("General"):SetCustomBuffSize(value)
                        end,
                        arg = "general",
                    },

                    buffSize = {
                        type = "range",
                        order = 4,
                        name = L["Buff size"],
                        desc = L["Size of the buffs and debuffs cast by other units."],
                        min = 10,
                        max = 40,
                        step = 1,
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("General"):SetCustomBuffSize(true)
                        end,
                        disabled = disabledWhenNoCustomBuffSize,
                        arg = "general",
                    },

                    selfBuffSize = {
                        type = "range",
                        order = 5,
                        name = L["Own buff size"],
                        desc = L["Size of the buffs and debuffs cast by you or your pet."],
                        min = 10,
                        max = 40,
                        step = 1,
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("General"):SetCustomBuffSize(true)
                        end,
                        disabled = disabledWhenNoCustomBuffSize,
                        arg = "general",
                    },

                    limitBuffsDebuffs = {
                        -- Aimbot UI: left out (works by writing fields of the game's TargetFrame / FocusFrame)
                        hidden = true,
                        type = "toggle",
                        order = 9,
                        name = L["Limit the number of buffs and debuffs"],
                        desc = L["Limit the number of buffs and debuffs shown on the Target and Focus frames."],
                        set = function(info, value)
                            setOpt(info, value)

                            if value then
                                EasyFrames:GetModule("General"):SetMaxBuffCount(EasyFrames.db.profile.general.maxBuffCount)
                                EasyFrames:GetModule("General"):SetMaxDebuffCount(EasyFrames.db.profile.general.maxDebuffCount)
                            else
                                EasyFrames:GetModule("General"):ResetMaxBuffDebuffCount()
                            end
                        end,
                        arg = "general",
                    },

                    maxBuffCount = {
                        -- Aimbot UI: left out (works by writing fields of the game's TargetFrame / FocusFrame)
                        hidden = true,
                        type = "range",
                        order = 10,
                        name = L["Max buffs"],
                        desc = L["Maximum number of buffs shown on the Target and Focus frames."],
                        min = 0,
                        max = 32,
                        step = 1,
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("General"):SetMaxBuffCount(value)
                        end,
                        disabled = function()
                            if not EasyFrames.db.profile.general.limitBuffsDebuffs then
                                return true
                            end
                        end,
                        arg = "general",
                    },

                    maxDebuffCount = {
                        -- Aimbot UI: left out (works by writing fields of the game's TargetFrame / FocusFrame)
                        hidden = true,
                        type = "range",
                        order = 11,
                        name = L["Max debuffs"],
                        desc = L["Maximum number of debuffs shown on the Target and Focus frames."],
                        min = 0,
                        max = 16,
                        step = 1,
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("General"):SetMaxDebuffCount(value)
                        end,
                        disabled = function()
                            if not EasyFrames.db.profile.general.limitBuffsDebuffs then
                                return true
                            end
                        end,
                        arg = "general",
                    },

                    showOnlyMyDebuff = {
                        type = "toggle",
                        order = 12,
                        name = L["Show only my debuffs"],
                        desc = L["Show only the debuffs that you cast on the target."]
                            .. "\n\n"
                            .. L["Changing this option requires a UI reload (it is a Blizzard setting).\n\nCommand: /reload"],
                        set = function(info, value)
                            setOpt(info, value)

                            SetCVar("noBuffDebuffFilterOnTarget", not value)
                        end,
                        arg = "general",
                    },
                },
            },

            framesCorolsGroup = {
                type = "group",
                order = 4,
                inline = true,
                name = "",
                get = getColor,
                set = function(info, r, g, b)
                    setColor(info, r, g, b)
                    EasyFrames:GetModule("General"):SetFramesColored()
                end,
                disabled = function()
                    if EasyFrames.db.profile.general.colorBasedOnCurrentHealth then
                        return true
                    end
                end,
                args = {
                    header = {
                        type = "header",
                        order = 1,
                        name = L["Frame colors"],
                    },

                    description = {
                        type = "description",
                        order = 2,
                        name = L["Default health bar colors of friendly, enemy and neutral frames."],
                    },

                    friendlyFrameDefaultColors = defaultColorOption(3, L["friendly"]),
                    friendlyFrameDefaultColorsReset = defaultColorResetOption(4, "ResetFriendlyFrameDefaultColors"),

                    enemyFrameDefaultColors = defaultColorOption(5, L["enemy"]),
                    enemyTargetDefaultColorsReset = defaultColorResetOption(6, "ResetEnemyFrameDefaultColors"),

                    neutralFrameDefaultColors = defaultColorOption(7, L["neutral"]),
                    neutralTargetDefaultColorsReset = defaultColorResetOption(8, "ResetNeutralFrameDefaultColors"),
                },
            },

            otherGroup = {
                type = "group",
                order = 5,
                inline = true,
                name = "",
                get = getOpt,
                set = setOpt,
                args = {
                    header = {
                        type = "header",
                        order = 1,
                        name = L["Other"],
                    },

                    description = {
                        type = "description",
                        order = 2,
                        name = L["Miscellaneous settings."],
                    },

                    showWelcomeMessage = {
                        type = "toggle",
                        order = 3,
                        name = L["Show welcome message"],
                        desc = L["Print a welcome message in chat when the addon loads."],
                        arg = "general",
                    },
                },
            },
        },
    }

    playerOptions = {
        name = getOptionName(L["Player"]),
        type = "group",
        get = getOpt,
        set = setOpt,
        args = {
            desc = frameDescription(),

            portrait = {
                type = "select",
                order = 3,
                name = L["Portrait"],
                desc = LF("Set the %s's portrait.", L["player"]),
                values = portrait,
                set = function(info, value)
                    setOpt(info, value)
                    EasyFrames:GetModule("Player"):MakeClassPortraits(PlayerFrame)
                end,
                arg = "player",
            },

            dragon = {
                type = "select",
                order = 3.5,
                name = L["Dragon around the portrait"],
                desc = LF("Show a dragon around the %s's portrait, like the one of elite and boss targets.", L["player"]),
                values = {
                    none = L["None"],
                    elite = L["Elite"],
                    rareelite = L["Rare elite"],
                    boss = L["Boss"],
                },
                sorting = { "none", "elite", "rareelite", "boss" },
                set = function(info, value)
                    setOpt(info, value)
                    EasyFrames:GetModule("Player"):SetDragon()
                end,
                arg = "player",
            },

            HPManaFormatOptions = buildHpManaFormatGroup("player", {
                module = "Player",
                noun = L["Player"],
                nounLower = L["player"],
                order = 4,
                refreshHealth = function()
                    EasyFrames:GetModule("Player"):UpdateHealthBarTextString(PlayerFrame)
                end,
                refreshMana = function()
                    EasyFrames:GetModule("Player"):UpdateManaBarTextString(PlayerFrame)
                end,
                extraArgs = {
                    altPowerBarFormat = {
                        type = "select",
                        order = 12,
                        name = L["Alternate power bar text format"],
                        desc = L["Set the text format of the alternate power bar."],
                        values = barTextFormat,
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("Player"):UpdateAltPowerBarTextStrings()
                        end,
                        arg = "player",
                    },
                    newLine3 = {
                        type = "description",
                        order = 13,
                        name = "",
                    },
                    altPowerBarFontStyle = {
                        type = "select",
                        order = 14,
                        name = L["Font style"],
                        desc = L["Alternate power bar font style."],
                        values = fontStyle,
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("Player"):SetAltPowerBarsFont()
                        end,
                        arg = "player",
                    },
                    altPowerBarFontFamily = {
                        order = 15,
                        name = L["Font family"],
                        desc = L["Alternate power bar font family."],
                        type = "select",
                        dialogControl = "LSM30_Font",
                        values = Media:HashTable("font"),
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("Player"):SetAltPowerBarsFont()
                        end,
                        arg = "player",
                    },
                    altPowerBarFontSize = {
                        type = "range",
                        order = 16,
                        name = L["Font size"],
                        desc = L["Alternate power bar font size."],
                        min = MIN_RANGE,
                        max = MAX_RANGE,
                        step = 1,
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("Player"):SetAltPowerBarsFont()
                        end,
                        arg = "player",
                    },
                },
            }),

            HPFormat = buildCustomFormatGroup("health", "player", function()
                EasyFrames:GetModule("Player"):UpdateHealthBarTextString(PlayerFrame)
            end),

            manaFormat = buildCustomFormatGroup("mana", "player", function()
                EasyFrames:GetModule("Player"):UpdateManaBarTextString(PlayerFrame)
            end),

            altPowerBarCustomFormat = buildCustomFormatGroup("altPowerBar", "player", function()
                EasyFrames:GetModule("Player"):UpdateAltPowerBarTextStrings()
            end),

            frameName = buildFrameNameGroup("player", {
                module = "Player",
                order = 7,
                header = LF("%s name", L["Player"]),
                showName = {
                    name = LF("Show %s name", L["player"]),
                    desc = LF("Show or hide the %s name.", L["player"]),
                },
                insideFrame = {
                    name = LF("Show %s name inside the frame", L["player"]),
                    desc = LF("Show the %s name inside the frame instead of above it.", L["player"]),
                    apply = function()
                        EasyFrames:GetModule("Player"):ShowNameInsideFrame()
                    end,
                },
                fontDescs = {
                    style = LF("Set the font style of the %s name.", L["player"]),
                    family = LF("Set the font family of the %s name.", L["player"]),
                    size = LF("Set the font size of the %s name.", L["player"]),
                },
                colorByClass = {
                    name = LF("Class-colored %s name", L["player"]),
                    desc = LF("Color the %s name by class.", L["player"]),
                },
                color = {
                    name = LF("%s name color", L["Player"]),
                },
            }),

            showHideElements = buildShowHideGroup("player", {
                module = "Player",
                noun = L["player"],
                order = 8,
                orders = {
                    showHitIndicator = 2,
                    showStatusTexture = 6,
                    showAttackBackground = 7,
                    attackBackgroundOpacity = 8,
                    showPVPIcon = 11,
                },
                statusTextureDesc = L["Show or hide the player status texture (a blinking glow inside the frame when you are resting or in combat)."],
                extra = {
                    showSpecialbar = {
                        type = "toggle",
                        order = 3,
                        width = "double",
                        name = LF("Show %s class resource bar", L["player"]),
                        desc = L["Show or hide the class resource bar, such as Paladin's Holy Power, Monk's Chi or Warlock's Soul Shards."],
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("Player"):ShowSpecialbar(value)
                        end,
                        arg = "player",
                    },

                    specialbarFixPosition = {
                        type = "toggle",
                        order = 4,
                        name = L["Allow Easy Frames to fix the position of the class resource bar"],
                        -- stylua: ignore
                        desc = L["If enabled, Easy Frames moves the class resource bar closer to the player frame. " ..
                            "Otherwise, other addons can change its position and Easy Frames will not block that."] ..
                            "\n\n" .. L["Changing this option requires a UI reload.\n\nCommand: /reload"],
                        set = function(info, value)
                            setOpt(info, value)
                        end,
                        arg = "player",
                    },

                    showRestIcon = {
                        type = "toggle",
                        order = 5,
                        width = "double",
                        name = LF("Show %s resting icon", L["player"]),
                        desc = L["Show or hide the resting icon when you are resting (e.g. in a tavern or a capital city)."],
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("Player"):ShowRestIcon(value)
                        end,
                        arg = "player",
                    },

                    showGroupIndicator = {
                        type = "toggle",
                        order = 9,
                        width = "double",
                        name = LF("Show %s group number", L["player"]),
                        desc = L["Show or hide the group number when you are in a raid group (over the portrait)."],
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("Player"):ShowGroupIndicator(value)
                        end,
                        arg = "player",
                    },

                    showRoleIcon = {
                        type = "toggle",
                        order = 10,
                        width = "double",
                        name = LF("Show %s role icon", L["player"]),
                        desc = L["Show or hide the role icon when you are in a group."],
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("Player"):ShowRoleIcon(value)
                        end,
                        arg = "player",
                    },
                },
            }),
        },
    }

    targetOptions = {
        name = getOptionName(L["Target"]),
        type = "group",
        get = getOpt,
        set = setOpt,
        args = {
            desc = frameDescription(),

            portrait = {
                type = "select",
                order = 3,
                name = L["Portrait"],
                desc = LF("Set the %s's portrait.", L["target"]),
                values = portraitForNotPlayer,
                set = function(info, value)
                    setOpt(info, value)
                    EasyFrames:GetModule("Target"):MakeClassPortraits(TargetFrame)
                    EasyFrames:GetModule("Target"):MakeClassPortraits(TargetFrameToT) -- @TODO move targettarget to its own settings module.
                end,
                arg = "target",
            },

            buffsInPortrait = buildPortraitAurasGroup("target", {
                module = "Target",
                order = 4,
            }),

            HPManaFormatOptions = buildHpManaFormatGroup("target", {
                module = "Target",
                noun = L["Target"],
                nounLower = L["target"],
                order = 5,
                refreshHealth = function()
                    EasyFrames:GetModule("Target"):UpdateHealthBarTextString(TargetFrame)
                end,
                refreshMana = function()
                    EasyFrames:GetModule("Target"):UpdateManaBarTextString(TargetFrame)
                end,
                extraArgs = {
                    reverseDirectionLosingHP = {
                        type = "toggle",
                        order = 12,
                        width = "double",
                        name = L["Reverse the health/mana loss direction"],
                        desc = L["By default the bar empties from right to left. When enabled, it empties from left to right."],
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("Target"):ReverseDirectionLosingHP(value)
                        end,
                        arg = "target",
                    },
                },
            }),

            HPFormat = buildCustomFormatGroup("health", "target", function()
                EasyFrames:GetModule("Target"):UpdateHealthBarTextString(TargetFrame)
            end, 6),

            manaFormat = buildCustomFormatGroup("mana", "target", function()
                EasyFrames:GetModule("Target"):UpdateManaBarTextString(TargetFrame)
            end, 7),

            frameName = buildFrameNameGroup("target", {
                module = "Target",
                order = 8,
                header = LF("%s name", L["Target"]),
                showName = {
                    name = LF("Show %s name", L["target"]),
                    desc = LF("Show or hide the %s name.", L["target"]),
                },
                insideFrame = {
                    name = LF("Show %s name inside the frame", L["target"]),
                    desc = LF("Show the %s name inside the frame instead of above it.", L["target"]),
                    apply = function()
                        EasyFrames:GetModule("Target"):ShowNameInsideFrame()
                    end,
                },
                fontDescs = {
                    style = LF("Set the font style of the %s name.", L["target"]),
                    family = LF("Set the font family of the %s name.", L["target"]),
                    size = LF("Set the font size of the %s name.", L["target"]),
                },
                colorByClass = {
                    name = LF("Class-colored %s name", L["target"]),
                    desc = LF("Color the %s name by class.", L["target"]),
                },
                color = {
                    name = LF("%s name color", L["Target"]),
                },
            }),

            showHideElements = buildShowHideGroup("target", {
                module = "Target",
                noun = L["target"],
                order = 9,
                orders = {
                    showToTFrame = 2,
                    showCastbar = 3,
                    showAttackBackground = 4,
                    attackBackgroundOpacity = 5,
                    showPVPIcon = 6,
                },
                castbarKey = "showTargetCastbar",
                toTMethod = "ShowTargetFrameToT",
            }),
        },
    }

    focusOptions = {
        name = getOptionName(L["Focus"]),
        type = "group",
        get = getOpt,
        set = setOpt,
        args = {
            desc = frameDescription(),

            portrait = {
                type = "select",
                order = 3,
                name = L["Portrait"],
                desc = LF("Set the %s's portrait.", L["focus"]),
                values = portraitForNotPlayer,
                set = function(info, value)
                    setOpt(info, value)
                    EasyFrames:GetModule("Focus"):MakeClassPortraits(FocusFrame)
                    EasyFrames:GetModule("Focus"):MakeClassPortraits(FocusFrameToT) -- @TODO move focustarget to its own settings module.
                end,
                arg = "focus",
            },

            buffsInPortrait = buildPortraitAurasGroup("focus", {
                module = "Focus",
                order = 4,
            }),

            HPManaFormatOptions = buildHpManaFormatGroup("focus", {
                module = "Focus",
                noun = L["Focus"],
                nounLower = L["focus"],
                order = 5,
                refreshHealth = function()
                    EasyFrames:GetModule("Focus"):UpdateHealthBarTextString(FocusFrame)
                end,
                refreshMana = function()
                    EasyFrames:GetModule("Focus"):UpdateManaBarTextString(FocusFrame)
                end,
                extraArgs = {
                    reverseDirectionLosingHP = {
                        type = "toggle",
                        order = 12,
                        width = "double",
                        name = L["Reverse the health/mana loss direction"],
                        desc = L["By default the bar empties from right to left. When enabled, it empties from left to right."],
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("Focus"):ReverseDirectionLosingHP(value)
                        end,
                        arg = "focus",
                    },
                },
            }),

            HPFormat = buildCustomFormatGroup("health", "focus", function()
                EasyFrames:GetModule("Focus"):UpdateHealthBarTextString(FocusFrame)
            end, 6),

            manaFormat = buildCustomFormatGroup("mana", "focus", function()
                EasyFrames:GetModule("Focus"):UpdateManaBarTextString(FocusFrame)
            end, 7),

            frameName = buildFrameNameGroup("focus", {
                module = "Focus",
                order = 8,
                header = LF("%s name", L["Focus"]),
                showName = {
                    name = LF("Show %s name", L["focus"]),
                    desc = LF("Show or hide the %s name.", L["focus"]),
                },
                insideFrame = {
                    name = LF("Show %s name inside the frame", L["focus"]),
                    desc = LF("Show the %s name inside the frame instead of above it.", L["focus"]),
                    apply = function()
                        EasyFrames:GetModule("Focus"):ShowNameInsideFrame()
                    end,
                },
                fontDescs = {
                    style = LF("Set the font style of the %s name.", L["focus"]),
                    family = LF("Set the font family of the %s name.", L["focus"]),
                    size = LF("Set the font size of the %s name.", L["focus"]),
                },
                colorByClass = {
                    name = LF("Class-colored %s name", L["focus"]),
                    desc = LF("Color the %s name by class.", L["focus"]),
                },
                color = {
                    name = LF("%s name color", L["Focus"]),
                },
            }),

            showHideElements = buildShowHideGroup("focus", {
                module = "Focus",
                noun = L["focus"],
                order = 9,
                orders = {
                    showToTFrame = 2,
                    showCastbar = 3,
                    showAttackBackground = 4,
                    attackBackgroundOpacity = 5,
                    showPVPIcon = 6,
                },
                castbarKey = "showFocusCastbar",
                toTMethod = "ShowFocusFrameToT",
            }),
        },
    }

    petOptions = {
        name = getOptionName(L["Pet"]),
        type = "group",
        get = getOpt,
        set = setOpt,
        args = {
            desc = frameDescription(),

            HPManaFormatOptions = buildHpManaFormatGroup("pet", {
                module = "Pet",
                noun = L["Pet"],
                nounLower = L["pet"],
                order = 5,
                refreshHealth = function()
                    EasyFrames:GetModule("Pet"):UpdateHealthBarTextString(PetFrame)
                end,
                refreshMana = function()
                    EasyFrames:GetModule("Pet"):UpdateManaBarTextString(PetFrame)
                end,
            }),

            HPFormat = buildCustomFormatGroup("health", "pet", function()
                EasyFrames:GetModule("Pet"):UpdateHealthBarTextString(PetFrame)
            end, 6),

            manaFormat = buildCustomFormatGroup("mana", "pet", function()
                EasyFrames:GetModule("Pet"):UpdateManaBarTextString(PetFrame)
            end, 7),

            frameName = buildFrameNameGroup("pet", {
                module = "Pet",
                order = 8,
                header = LF("%s name", L["Pet"]),
                showName = {
                    name = LF("Show %s name", L["pet"]),
                    desc = LF("Show or hide the %s name.", L["pet"]),
                    width = "double",
                },
                fontDescs = {
                    style = LF("Set the font style of the %s name.", L["pet"]),
                    family = LF("Set the font family of the %s name.", L["pet"]),
                    size = LF("Set the font size of the %s name.", L["pet"]),
                },
                colorByClass = {
                    name = LF("Class-colored %s name", L["pet"]),
                    desc = LF("Color the %s name by the class of your character.", L["pet"]),
                },
                color = {
                    name = LF("%s name color", L["Pet"]),
                    width = "double",
                },
                orders = { newLine = 3, fontStyle = 4, fontFamily = 5, fontSize = 6, colorByClass = 7, color = 8, reset = 9 },
            }),

            showHideElements = buildShowHideGroup("pet", {
                module = "Pet",
                noun = L["pet"],
                order = 9,
                orders = {
                    showHitIndicator = 2,
                    showStatusTexture = 3,
                    showAttackBackground = 4,
                    attackBackgroundOpacity = 5,
                },
                statusTextureDesc = L["Show or hide the pet status texture (a blinking red glow inside the frame in combat)."],
            }),
        },
    }

    partyOptions = {
        name = getOptionName(L["Party"]),
        type = "group",
        get = getOpt,
        set = setOpt,
        args = {
            desc = frameDescription(),

            portrait = {
                type = "select",
                order = 3,
                name = L["Portrait"],
                desc = L["Set the portrait of the party frames."],
                values = portraitForNotPlayer,
                set = function(info, value)
                    setOpt(info, value)
                    EasyFrames:GetModule("Party"):MakeClassPortraitsIterator()
                end,
                arg = "party",
            },

            useBlizzardTexture = useBlizzardTextureOption("party", L["party"]),

            HPManaFormatOptions = buildHpManaFormatGroup("party", {
                module = "Party",
                noun = L["Party"],
                nounLower = L["party"],
                order = 4,
                refreshHealth = function()
                    local PartyIterator = EasyFrames.Helpers.Iterator(EasyFrames.Utils.GetPartyFrames())
                    PartyIterator(function(frame)
                        EasyFrames:GetModule("Party"):UpdateHealthBarTextString(frame)
                    end)
                end,
                refreshMana = function()
                    local PartyIterator = EasyFrames.Helpers.Iterator(EasyFrames.Utils.GetPartyFrames())
                    PartyIterator(function(frame)
                        EasyFrames:GetModule("Party"):UpdateManaBarTextString(frame)
                    end)
                end,
            }),

            HPFormat = buildCustomFormatGroup("health", "party", function()
                local PartyIterator = EasyFrames.Helpers.Iterator(EasyFrames.Utils.GetPartyFrames())
                PartyIterator(function(frame)
                    EasyFrames:GetModule("Party"):UpdateHealthBarTextString(frame)
                end)
            end),

            manaFormat = buildCustomFormatGroup("mana", "party", function()
                local PartyIterator = EasyFrames.Helpers.Iterator(EasyFrames.Utils.GetPartyFrames())
                PartyIterator(function(frame)
                    EasyFrames:GetModule("Party"):UpdateManaBarTextString(frame)
                end)
            end),

            frameName = buildFrameNameGroup("party", {
                module = "Party",
                order = 7,
                header = LF("%s names", L["Party"]),
                showName = {
                    name = LF("Show %s names", L["party"]),
                    desc = LF("Show or hide the %s names.", L["party"]),
                },
                fontDescs = {
                    style = LF("Set the font style of the %s names.", L["party"]),
                    family = LF("Set the font family of the %s names.", L["party"]),
                    size = LF("Set the font size of the %s names.", L["party"]),
                },
                colorByClass = {
                    name = LF("Class-colored %s names", L["party"]),
                    desc = LF("Color the %s names by class.", L["party"]),
                },
                color = {
                    name = LF("%s names color", L["Party"]),
                },
            }),
        },
    }

    bossOptions = {
        name = getOptionName(L["Boss"]),
        type = "group",
        get = getOpt,
        set = setOpt,
        args = {
            desc = frameDescription(),

            useBlizzardTexture = useBlizzardTextureOption("boss", L["boss"]),

            HPManaFormatOptions = buildHpManaFormatGroup("boss", {
                module = "Boss",
                noun = L["Boss"],
                nounLower = L["boss"],
                order = 4,
                refreshHealth = function()
                    EasyFrames:GetModule("Boss"):UpdateHealthBarTextStrings()
                end,
                refreshMana = function()
                    EasyFrames:GetModule("Boss"):UpdateManaBarTextStrings()
                end,
            }),

            HPFormat = buildCustomFormatGroup("health", "boss", function()
                EasyFrames:GetModule("Boss"):UpdateHealthBarTextStrings()
            end),

            manaFormat = buildCustomFormatGroup("mana", "boss", function()
                EasyFrames:GetModule("Boss"):UpdateManaBarTextStrings()
            end),

            frameName = buildFrameNameGroup("boss", {
                module = "Boss",
                order = 7,
                header = LF("%s names", L["Boss"]),
                showName = {
                    name = LF("Show %s names", L["boss"]),
                    desc = LF("Show or hide the %s names.", L["boss"]),
                },
                fontDescs = {
                    style = LF("Set the font style of the %s names.", L["boss"]),
                    family = LF("Set the font family of the %s names.", L["boss"]),
                    size = LF("Set the font size of the %s names.", L["boss"]),
                },
                color = {
                    name = LF("%s names color", L["Boss"]),
                    width = "double",
                },
                orders = { color = 8, reset = 9 },
            }),

            showHideElements = buildShowHideGroup("boss", {
                module = "Boss",
                noun = L["boss"],
                order = 8,
                orders = {},
                extra = {
                    showThreatIndicator = {
                        type = "toggle",
                        order = 2,
                        width = "double",
                        name = L["Show threat indicator"],
                        desc = LF("Show or hide the threat indicator on the %s frames.", L["boss"]),
                        set = function(info, value)
                            setOpt(info, value)
                            EasyFrames:GetModule("Boss"):ShowThreatIndicator()
                        end,
                        arg = "boss",
                    },
                },
            }),
        },
    }
end

function EasyFrames:ChatCommand(input)
    input = input or ""

    local command, args = input:match("^(%S+)%s*(.*)$")

    if command == "testauras" then
        local buffs, debuffs = args:match("^(%d+)%s*(%d*)$")

        if debuffs == "" then
            debuffs = nil
        end

        EasyFrames.Test:EnableAuras(buffs, debuffs)
        return
    end

    if command == "clearauras" then
        EasyFrames.Test:DisableAuras()
        return
    end

    -- Aimbot UI: the options are a tab of the Aimbot UI window.
    if NS.UI and NS.UI.Show then NS.UI.Show("easyframes") end
end

-- Aimbot UI: the option tables are kept for the Easy Frames tab of the Aimbot UI window
-- (Modules/EasyFrames/Module.lua draws them), in the order of Easy Frames' own pages.
-- Easy Frames' Profiles page is left out: Aimbot UI's profiles cover these settings.
function EasyFrames:SetupOptions()
    L = self:GetTexts()
    buildOptionTables()

    self.optionPages = {
        { key = "EasyFrames", title = "General", options = generalOptions },
        { key = "Player", title = L["Player"], options = playerOptions },
        { key = "Target", title = L["Target"], options = targetOptions },
        { key = "Focus", title = L["Focus"], options = focusOptions },
        { key = "Pet", title = L["Pet"], options = petOptions },
        { key = "Party", title = L["Party"], options = partyOptions },
        { key = "Boss", title = L["Boss"], options = bossOptions },
    }

    if not self.commandsRegistered then
        self.commandsRegistered = true
        self:RegisterChatCommand("easyframes", "ChatCommand")
        self:RegisterChatCommand("ef", "ChatCommand")
    end
end
