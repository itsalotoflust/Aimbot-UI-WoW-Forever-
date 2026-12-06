--[[
  Aimbot UI - Easy Frames (port) : stand-ins for the libraries Easy Frames was built on.

  Easy Frames by Mirmidonis is used here with the author's permission and under its BSD-style
  license (see the notice at the top of each ported file and CREDITS.txt).

  The original used Ace3 (AceAddon, AceEvent, AceHook, AceDB, AceConfig, AceLocale) and
  LibSharedMedia. This file gives the ported code the small part of those it calls:
    EF:NewModule / GetModule / IterateModules, module:RegisterEvent / UnregisterEvent,
    module:SecureHook / Unhook / IsHooked (post-hooks only, like AceHook's SecureHook),
    EF:RegisterChatCommand, EF:GetTexts (English), EF.Media (Register / Fetch / HashTable / List),
    EF.db.profile / EF.db.global (Aimbot UI's saved settings).
  It also keeps the port's own data about the game's frames in a side table (EF.S), instead of
  fields written on the game's frames.
]]

local ADDON_NAME, NS = ...

local EF = { name = "EasyFrames", modules = {}, orderedModules = {} }
NS.EF = EF

-- Where the port's textures live.
EF.TEXTURE_ROOT = "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\"

----------------------------------------------------------------------
-- Our own data about the game's frames (never written on the frames themselves)
----------------------------------------------------------------------
local state = setmetatable({}, { __mode = "k" })
function EF.S(obj)
    local t = state[obj]
    if not t then
        t = {}
        state[obj] = t
    end
    return t
end

----------------------------------------------------------------------
-- English texts: the key is the text
----------------------------------------------------------------------
local English = setmetatable({}, {
    __index = function(t, k)
        rawset(t, k, k)
        return k
    end,
})
function EF:GetTexts() return English end
EF.English = English

----------------------------------------------------------------------
-- Media (statusbar textures, fonts, frame art)
-- A real LibSharedMedia, when another addon brought one, is used too: its fonts and bar
-- textures show up in the lists, and ours are registered in it.
----------------------------------------------------------------------
local media = { statusbar = {}, font = {}, frames = {}, misc = {} }
local Media = {}
EF.Media = Media

local function LSM()
    if LibStub then
        local ok, lib = pcall(LibStub, "LibSharedMedia-3.0", true)
        if ok then return lib end
    end
end

-- the game's own fonts, so the font lists are never empty
local STANDARD = rawget(_G, "STANDARD_TEXT_FONT") or "Fonts\\FRIZQT__.TTF"
media.font["Friz Quadrata TT"] = "Fonts\\FRIZQT__.TTF"
media.font["Arial Narrow"] = "Fonts\\ARIALN.TTF"
media.font["Morpheus"] = "Fonts\\MORPHEUS.TTF"
media.font["Skurri"] = "Fonts\\SKURRI.TTF"

function Media:Register(kind, name, path)
    media[kind] = media[kind] or {}
    media[kind][name] = path
    if kind == "statusbar" or kind == "font" then
        local lib = LSM()
        if lib then pcall(lib.Register, lib, kind, name, path) end
    end
    return true
end

function Media:Fetch(kind, name)
    local own = media[kind] and media[kind][name]
    if own then return own end
    if kind == "statusbar" or kind == "font" then
        local lib = LSM()
        if lib then
            local ok, path = pcall(lib.Fetch, lib, kind, name, true)
            if ok and path then return path end
        end
    end
    if kind == "font" then return STANDARD end
    if kind == "statusbar" then return media.statusbar["Blizzard"] or "Interface\\TargetingFrame\\UI-StatusBar" end
    return nil
end

function Media:HashTable(kind)
    local out = {}
    for k, v in pairs(media[kind] or {}) do out[k] = v end
    if kind == "statusbar" or kind == "font" then
        local lib = LSM()
        if lib then
            local ok, t = pcall(lib.HashTable, lib, kind)
            if ok and type(t) == "table" then
                for k, v in pairs(t) do if out[k] == nil then out[k] = v end end
            end
        end
    end
    return out
end

function Media:List(kind)
    local out = {}
    for k in pairs(self:HashTable(kind)) do out[#out + 1] = k end
    table.sort(out)
    return out
end

----------------------------------------------------------------------
-- Events (one frame per module)
----------------------------------------------------------------------
local function Dispatch(mod, handler, event, ...)
    local ok, err
    if type(handler) == "string" then
        ok, err = pcall(mod[handler], mod, event, ...)
    else
        ok, err = pcall(handler, event, ...)
    end
    if not ok then NS.ReportError("Easy Frames", err) end
end

local function EventFrame(mod)
    local s = EF.S(mod)
    if not s.events then
        s.events = {}
        s.eventFrame = CreateFrame("Frame")
        s.eventFrame:SetScript("OnEvent", function(_, event, ...)
            local h = s.events[event]
            if h then Dispatch(mod, h, event, ...) end
        end)
    end
    return s
end

----------------------------------------------------------------------
-- Secure post-hooks (AceHook SecureHook semantics: a hook can be turned off with Unhook and
-- turned on again; the game function is never replaced)
----------------------------------------------------------------------
local hookKeys = setmetatable({}, { __mode = "k" })   -- obj -> { [method] = entry }
local globalHooks = {}                                -- name -> entry

local function HookEntry(obj, method)
    local bucket
    if obj then
        bucket = hookKeys[obj]
        if not bucket then bucket = {}; hookKeys[obj] = bucket end
    else
        bucket = globalHooks
    end
    return bucket, bucket[method]
end

----------------------------------------------------------------------
-- Modules
----------------------------------------------------------------------
local ModuleMethods = {}

function ModuleMethods:RegisterEvent(event, handler)
    local s = EventFrame(self)
    s.events[event] = handler or event
    pcall(s.eventFrame.RegisterEvent, s.eventFrame, event)
end

function ModuleMethods:UnregisterEvent(event)
    local s = EventFrame(self)
    s.events[event] = nil
    pcall(s.eventFrame.UnregisterEvent, s.eventFrame, event)
end

-- SecureHook("GlobalFunc", handler) or SecureHook(object, "Method", handler); handler is a
-- method name of the module or a function, called after the game's function with its arguments.
function ModuleMethods:SecureHook(obj, method, handler)
    if type(obj) == "string" then
        obj, method, handler = nil, obj, method
    end
    handler = handler or method
    local mod = self
    local bucket, entry = HookEntry(obj, method)
    if not entry then
        entry = { active = true }
        bucket[method] = entry
        local function run(...)
            if not entry.active then return end
            local h = entry.handler
            local ok, err
            if type(h) == "string" then
                ok, err = pcall(entry.mod[h], entry.mod, ...)
            else
                ok, err = pcall(h, ...)
            end
            if not ok then NS.ReportError("Easy Frames", err) end
        end
        if obj then
            hooksecurefunc(obj, method, run)
        else
            hooksecurefunc(method, run)
        end
    end
    entry.mod, entry.handler, entry.active = mod, handler, true
end

function ModuleMethods:Unhook(obj, method)
    if type(obj) == "string" then obj, method = nil, obj end
    local _, entry = HookEntry(obj, method)
    if entry then entry.active = false end
end

function ModuleMethods:IsHooked(obj, method)
    if type(obj) == "string" then obj, method = nil, obj end
    local _, entry = HookEntry(obj, method)
    return entry and entry.active or false
end

function ModuleMethods:RegisterChatCommand(cmd, handler)
    local key = "AIMBOTUI_EF_" .. cmd:upper()
    _G["SLASH_" .. key .. "1"] = "/" .. cmd
    local mod = self
    SlashCmdList[key] = function(input)
        if type(handler) == "string" then mod[handler](mod, input) else handler(input) end
    end
end

function ModuleMethods:GetName() return self.moduleName end

-- the main object has the same methods
for k, v in pairs(ModuleMethods) do EF[k] = v end

function EF:NewModule(name)
    local mod = setmetatable({ moduleName = name, name = name }, { __index = ModuleMethods })
    self.modules[name] = mod
    self.orderedModules[#self.orderedModules + 1] = mod
    return mod
end

-- While the port is not running (switched off, or the standalone Easy Frames is loaded),
-- options can still be changed: they are saved, and the module calls of their set handlers
-- do nothing. Module.lua sets EF.optionsOnly around those calls. (The parts look each other up
-- when their files load, so GetModule gives the real part at all other times.)
local dormant = setmetatable({}, { __index = function() return function() end end })
function EF:GetModule(name)
    if self.optionsOnly then return dormant end
    return self.modules[name]
end

function EF:IterateModules()
    if self.optionsOnly then return pairs({}) end
    return pairs(self.modules)
end

----------------------------------------------------------------------
-- Reload prompt (used for the options that need one, like Easy Frames' own confirm popups)
----------------------------------------------------------------------
-- 2.39.3: never assign the global StaticPopupDialogs itself (it always exists): writing the global
-- tainted the game's popup list, and Escape (which closes popups before it stops a cast) then hit
-- ADDON_ACTION_FORBIDDEN on SpellStopCasting(). Adding our own entry to the table is fine.
StaticPopupDialogs["AIMBOTUI_EF_CONFIRM"] = {
    text = "%s",
    button1 = YES or "Yes",
    button2 = NO or "No",
    OnAccept = function(_, data) if data and data.func then data.func() end end,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}
function EF.Confirm(message, func)
    if StaticPopup_Show then
        StaticPopup_Show("AIMBOTUI_EF_CONFIRM", message, nil, { func = func })
    end
end
