--[[
  Aimbot UI - Easy Frames
  Easy Frames by Mirmidonis, ported into Aimbot UI with the author's permission (and under its
  BSD-style license, see the other files of this folder and CREDITS.txt): coloured, restyled
  Player, Target, Focus, Pet, Party and Boss frames, with every one of Easy Frames' settings.

  This file is Aimbot UI's side of it:
  - the module (tab "Easy Frames", off until you turn it on; on/off needs a /reload),
  - starting the ported code at login (Easy Frames' OnInitialize / OnEnable of every part),
  - drawing Easy Frames' own option tables (Config.lua) as Aimbot UI controls, setting for setting:
    toggle -> switch, range -> slider, select -> dropdown, color -> colour button,
    input -> text box, execute -> button, header / description -> notes, group -> section.
  The standalone Easy Frames addon and this port must not run together: while it is loaded the
  port stays off (and says so on its tab).
]]

local ADDON_NAME, NS = ...
local EF = NS.EF

local M = {
    name = "Easy Frames",
    group = "Style",
    desc = "Easy Frames' coloured, restyled unit frames (player, target, focus, pet, party, boss), with all of its settings.",
    defaults = {
        enabled = false,
        profile = NS.DeepCopy(EF.defaults.profile),
        global = NS.DeepCopy(EF.defaults.global),
    },
}
NS.RegisterModule("easyframes", M)

local function S() return NS.db.mod.easyframes end

M.stats = { started = false, reason = nil, errors = 0, lastError = nil, options = 0 }

local function StandaloneLoaded()
    local f = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
    if not f then return false end
    local ok, loaded = pcall(f, "EasyFrames")
    return ok and loaded and true or false
end
M._t_StandaloneLoaded = StandaloneLoaded

-- true while the port styles the frames (Frame Style and Lorti step aside for them). Also true at
-- login before it has started, when it is going to: Lorti and Frame Style apply first and must not
-- style these frames in the meantime.
function NS.EasyFramesOn()
    if EF.running then return true end
    if M.stats.decided or not NS.db then return false end
    local s = S()
    return (s and s.enabled and not StandaloneLoaded()) and true or false
end

----------------------------------------------------------------------
-- Starting
----------------------------------------------------------------------
local boundStore            -- the settings table EF.db points at (a reset or a profile switch replaces it)
local reloadNoted = false

local function Call(obj, method, what)
    if type(obj[method]) ~= "function" then return true end
    local ok, err = pcall(obj[method], obj)
    if not ok then
        M.stats.errors = M.stats.errors + 1
        M.stats.lastError = tostring(err)
        NS.ReportError("Easy Frames " .. what, err)
    end
    return ok
end

local function Start()
    M.stats.decided = true
    if EF.running or M.stats.started then return end
    local s = S()
    if not s.enabled then M.stats.reason = "off"; return end
    if StandaloneLoaded() then
        M.stats.reason = "standalone"
        NS.Print("Easy Frames: the standalone Easy Frames addon is loaded, so Aimbot UI's Easy Frames stays off. "
            .. "Turn the standalone one off in the AddOns list to use this one.")
        return
    end
    M.stats.started = true
    M.stats.reason = nil
    EF.running = true
    boundStore = s
    Call(EF, "OnInitialize", "setup")
    for _, mod in ipairs(EF.orderedModules) do Call(mod, "OnInitialize", mod.moduleName .. " setup") end
    Call(EF, "OnEnable", "start")
    for _, mod in ipairs(EF.orderedModules) do Call(mod, "OnEnable", mod.moduleName) end
    -- Aimbot UI's bar heights (BarHeights.lua), once every part has laid out its bars
    if EF.BarHeights then
        local ok, err = pcall(EF.BarHeights.ApplyAll)
        if not ok then NS.ReportError("Easy Frames bar heights", err) end
    end
    -- Easy Frames' slash commands, only while it runs (the standalone addon has the same ones)
    if not EF.commandsRegistered then
        EF.commandsRegistered = true
        pcall(EF.RegisterChatCommand, EF, "easyframes", "ChatCommand")
        pcall(EF.RegisterChatCommand, EF, "ef", "ChatCommand")
    end
end
M._t_Start = Start

function M:Init()
    -- the option tables exist from the start, so the tab can be drawn even while the port is off
    local ok, err = pcall(function()
        EF:BindDB()
        EF:SetupOptions()
    end)
    if not ok then NS.ReportError("Easy Frames options", err) end
end

function M:Apply()
    local s = S()
    if not EF.running then
        -- the first apply after login decides, once, whether the port runs this session
        if not M.stats.decided and IsLoggedIn and IsLoggedIn() then
            if s.enabled then
                Start()
            else
                M.stats.decided = true
                M.stats.reason = "off"
            end
        end
        if not EF.running and EF.db and EF.db.profile ~= s.profile then
            pcall(EF.BindDB, EF)                 -- Reset tab / a profile while off: the options follow
        end
        return
    end
    -- the settings table was replaced (Reset tab, a profile): every part reads the new one
    if boundStore ~= s then
        boundStore = s
        local db = EF:BindDB()
        for _, mod in ipairs(EF.orderedModules) do
            if mod.OnProfileChanged then
                local ok, err = pcall(mod.OnProfileChanged, mod, db)
                if not ok then NS.ReportError("Easy Frames " .. mod.moduleName, err) end
            end
        end
    end
    if not s.enabled and not reloadNoted then
        reloadNoted = true
        NS.Print("Easy Frames: turned off. Type /reload to put the game's own frames back.")
    end
end

----------------------------------------------------------------------
-- Drawing Easy Frames' options (AceConfig tables) as Aimbot UI controls
----------------------------------------------------------------------
local INHERIT = { "get", "set", "func", "arg", "disabled", "hidden", "confirm", "confirmText", "handler" }

local function Info(path, opt, inh, root)
    local info = { options = root, option = opt, arg = inh.arg, handler = inh.handler, type = opt.type }
    for i, k in ipairs(path) do info[i] = k end
    return info
end

local function Eval(v, info, ...)
    if type(v) == "function" then
        local ok, r = pcall(v, info, ...)
        if ok then return r end
        return nil
    end
    return v
end

local function Text(v, info)
    local t = Eval(v, info)
    if t == nil then return "" end
    return tostring(t)
end

local function Sorted(args)
    local list = {}
    for key, opt in pairs(args or {}) do
        if type(opt) == "table" then list[#list + 1] = { key = key, opt = opt } end
    end
    table.sort(list, function(a, b)
        local oa, ob = tonumber(a.opt.order) or 100, tonumber(b.opt.order) or 100
        if oa ~= ob then return oa < ob end
        return tostring(a.key) < tostring(b.key)
    end)
    return list
end

local function HiddenFn(opt, inh, info)
    local own, parent = opt.hidden, inh.hiddenChain
    return function()
        if parent and parent() then return true end
        if own ~= nil and Eval(own, info) then return true end
        return false
    end
end

local function DisabledFn(opt, inh, info)
    local own, parent = opt.disabled, inh.disabledChain
    return function()
        if parent and parent() then return true end
        if own ~= nil and Eval(own, info) then return true end
        return false
    end
end

local function LastRow(page)
    local card = page.current
    return card and card.rows[#card.rows]
end

-- after any change: dependent rows can show / hide or turn on / off
local function AfterChange(page)
    if NS.UI and NS.UI.RefreshAll then pcall(NS.UI.RefreshAll) end
    if page and page.Reflow then pcall(page.Reflow, page) end
end

local function DoSet(opt, setter, info, page, ...)
    local args = { ... }
    local n = select("#", ...)
    local function run()
        EF.optionsOnly = not EF.running        -- port off: save the value, touch no frame
        local ok, err = pcall(setter, info, unpack(args, 1, n))
        EF.optionsOnly = false
        if not ok then
            M.stats.errors = M.stats.errors + 1
            M.stats.lastError = tostring(err)
            NS.ReportError("Easy Frames option " .. tostring(info[#info]), err)
        end
        AfterChange(page)
    end
    if opt.confirm then
        local text = opt.confirmText or "Are you sure?"
        if type(opt.confirm) == "function" then
            local c = Eval(opt.confirm, info, ...)
            if c == false or c == nil then run(); return end
            if type(c) == "string" then text = c end
        end
        EF.Confirm(text, run)
    else
        run()
    end
end

local function ValueList(opt, info)
    local values = Eval(opt.values, info) or {}
    local list = {}
    local lsm = type(opt.dialogControl) == "string" and opt.dialogControl:find("^LSM30_")
    for k, v in pairs(values) do
        list[#list + 1] = { k, lsm and tostring(k) or tostring(v) }
    end
    local sorting = Eval(opt.sorting, info)
    if type(sorting) == "table" then
        local byKey = {}
        for _, e in ipairs(list) do byKey[e[1]] = e end
        list = {}
        for _, k in ipairs(sorting) do if byKey[k] then list[#list + 1] = byKey[k] end end
    else
        table.sort(list, function(a, b) return a[2] < b[2] end)
    end
    return list
end

local Render   -- forward

local function RenderLeaf(page, key, opt, inh, path, root)
    local info = Info(path, opt, inh, root)
    local name = Text(opt.name, info)
    local desc = opt.desc and Text(opt.desc, info) or nil
    -- Easy Frames gives the health and the mana bar fonts the same names ("Font size" twice in one
    -- group, told apart only by their tooltips and their rows in its own window). Here a name used
    -- more than once in a group is replaced by the option's tooltip: "Mana bar font size".
    local generic = (name == "Font style" or name == "Font family" or name == "Font size")
    if (generic or (inh.repeatedNames and inh.repeatedNames[name])) and desc and desc ~= "" and #desc <= 60 then
        name = desc:gsub("%.%s*$", ""):gsub("^Set the (%l)", function(c) return c:upper() end)
    end
    local getter, setter = inh.get, inh.set
    local isHidden = HiddenFn(opt, inh, info)
    local isDisabled = DisabledFn(opt, inh, info)
    local t = opt.type

    local function get(...)
        if not getter then return nil end
        return Eval(getter, info, ...)
    end
    local function guardedSet(...)
        if isDisabled() or not setter then return end
        DoSet(opt, setter, info, page, ...)
    end

    if t == "toggle" then
        page:Check(name, function() return get() and true or false end, function(v) guardedSet(v) end, desc)
    elseif t == "range" then
        local min = opt.softMin or opt.min or 0
        local max = opt.softMax or opt.max or 1
        local step = opt.bigStep or opt.step or ((max - min) / 100)
        local fmt
        if opt.isPercent then
            fmt = function(v) return string.format("%d%%", math.floor((tonumber(v) or 0) * 100 + 0.5)) end
        end
        page:Slider(name, min, max, step, function() return tonumber(get()) or min end,
            function(v) guardedSet(v) end, fmt)
    elseif t == "select" then
        local list = ValueList(opt, info)
        page:Cycle(name, list, function() return get() end, function(v) guardedSet(v) end)
    elseif t == "color" then
        page:Color(name, function()
            if not getter then return { 1, 1, 1, 1 } end
            local ok, r, g, b, a = pcall(getter, info)
            if not ok or type(r) ~= "number" then return { 1, 1, 1, 1 } end
            return { r, g or 1, b or 1, a or 1 }
        end, function(r, g, b, a)
            if opt.hasAlpha then guardedSet(r, g, b, a) else guardedSet(r, g, b) end
        end)
    elseif t == "input" then
        page:TextSetting(name, function() return get() end, function(v) guardedSet(v) end, desc)
    elseif t == "execute" then
        local func = inh.func
        page:Button(name, function()
            if isDisabled() or not func then return end
            if opt.confirm then
                EF.Confirm(opt.confirmText or name, function()
                    EF.optionsOnly = not EF.running
                    pcall(func, info)
                    EF.optionsOnly = false
                    AfterChange(page)
                end)
            else
                EF.optionsOnly = not EF.running
                local ok, err = pcall(func, info)
                EF.optionsOnly = false
                if not ok then NS.ReportError("Easy Frames " .. name, err) end
                AfterChange(page)
            end
        end)
    elseif t == "header" then
        if name ~= "" then page:Note("|cffffd100" .. name .. "|r") else return end
    elseif t == "description" then
        if name == "" then return end
        page:Note(name)
    else
        return
    end

    M.stats.options = M.stats.options + 1
    local row = LastRow(page)
    if row then
        row.visible = function() return not isHidden() end
        if t ~= "header" and t ~= "description" then
            local frame = row.frame
            table.insert(page.refreshers, function()
                frame:SetAlpha(isDisabled() and 0.4 or 1)
            end)
            frame:SetAlpha(isDisabled() and 0.4 or 1)
        end
    end
end

-- group: a section of its own (title: the page, then the group's name); its args in order
function Render(page, opt, inh, path, root, title, isTop)
    local info = Info(path, opt, inh, root)
    local child = {}
    for k, v in pairs(inh) do child[k] = v end
    for _, k in ipairs(INHERIT) do
        if opt[k] ~= nil then child[k] = opt[k] end
    end
    child.hiddenChain = HiddenFn(opt, inh, info)
    child.disabledChain = DisabledFn(opt, inh, info)

    local groupName = Text(opt.name, info)
    local sectionTitle = title
    if not isTop and groupName ~= "" then sectionTitle = title .. ": " .. groupName end
    if isTop or groupName ~= "" then
        page:Section(sectionTitle)
        local card = page.current
        if card then
            local hidden = child.hiddenChain
            card.visible = function() return not hidden() end
        end
    end

    -- names used by more than one option of this group (see RenderLeaf)
    local seen, repeated = {}, {}
    for _, e in ipairs(Sorted(opt.args)) do
        if e.opt.type ~= "group" and e.opt.type ~= "header" and e.opt.type ~= "description" then
            local n = Text(e.opt.name, Info(path, e.opt, child, root))
            if n ~= "" then
                if seen[n] then repeated[n] = true end
                seen[n] = true
            end
        end
    end
    child.repeatedNames = repeated

    for _, e in ipairs(Sorted(opt.args)) do
      if e.opt.hidden ~= true then            -- options left out for good are not drawn at all
        local p = {}
        for i, k in ipairs(path) do p[i] = k end
        p[#p + 1] = e.key
        if e.opt.type == "group" then
            Render(page, e.opt, child, p, root, title, false)
        else
            local leafInh = {}
            for k, v in pairs(child) do leafInh[k] = v end
            for _, k in ipairs(INHERIT) do
                if e.opt[k] ~= nil then leafInh[k] = e.opt[k] end
            end
            local ok, err = pcall(RenderLeaf, page, e.key, e.opt, leafInh, p, root)
            if not ok then NS.ReportError("Easy Frames option " .. tostring(e.key), err) end
        end
      end
    end
end
M._t_Render = Render

function M.Build(page)
    page:Section("Easy Frames", "by Mirmidonis, in Aimbot UI with the author's permission")
    page:Note("Coloured, restyled unit frames: player, target, focus, pet, party and boss. Turning it on or off "
        .. "needs a /reload. While it is on, Frame Style is off and Lorti Style leaves these frames alone.")
    local status = page:Note("")
    local function Status()
        local s = S()
        if EF.running then
            if not s.enabled then return "|cffffa040Turned off: type /reload to put the game's own frames back.|r" end
            return "|cff40ff60Running.|r  /ef opens this tab."
        end
        if StandaloneLoaded() then
            return "|cffffa040The standalone Easy Frames addon is loaded: turn it off in the AddOns list (and /reload) to use this one. "
                .. "Settings changed here are saved for then.|r"
        end
        if s.enabled then return "|cffffa040Turned on: type /reload to start it.|r" end
        return "Off. Turn it on with the switch at the top of this tab, then /reload. Settings changed here are saved for then."
    end
    M._t_Status = Status
    local function upd() status:SetText(Status()) end
    table.insert(page.refreshers, upd)
    status:SetText(Status())
    page:Button("Reload UI", function() ReloadUI() end, 140)

    if not EF.optionPages then
        local ok, err = pcall(function() EF:BindDB(); EF:SetupOptions() end)
        if not ok then NS.ReportError("Easy Frames options", err) end
    end
    M.stats.options = 0
    for _, pg in ipairs(EF.optionPages or {}) do
        local ok, err = pcall(Render, page, pg.options, {}, {}, pg.options, pg.title, true)
        if not ok then NS.ReportError("Easy Frames page " .. tostring(pg.title), err) end
    end
end

function M:Diagnose()
    local s = S()
    NS.Print(string.format("  enabled: %s   running: %s   standalone Easy Frames loaded: %s",
        tostring(s.enabled), tostring(EF.running and true or false), tostring(StandaloneLoaded())))
    if M.stats.reason then NS.Print("  not started: " .. M.stats.reason) end
    local n = 0
    for _ in pairs(EF.modules) do n = n + 1 end
    NS.Print(string.format("  parts: %d   options drawn: %d   errors: %d", n, M.stats.options, M.stats.errors))
    if M.stats.lastError then NS.Print("  last error: " .. M.stats.lastError) end
    if EF.BarHeights and EF.BarHeights.DiagLines then
        local ok, lines = pcall(EF.BarHeights.DiagLines)
        if ok then for _, l in ipairs(lines) do NS.Print("  " .. l) end
        else NS.Print("  bar heights diag error: " .. tostring(lines)) end
    end
end
