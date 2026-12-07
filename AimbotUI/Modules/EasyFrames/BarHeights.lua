--[[
  Aimbot UI - Easy Frames: bar heights (Aimbot UI's own addition, not part of Easy Frames).

  A health bar height and a mana bar height for the Player, Target, Focus, Pet and Boss frames.
  0 = Easy Frames' own height (nothing is changed). The setting lives in each frame's Easy Frames
  settings (healthBarHeight / manaBarHeight) and shows as a "Bar heights" section on the frame's
  page of the Easy Frames tab.

  What is resized: the bars Easy Frames draws itself (its health bars, the player / pet / boss mana
  bars) with their fixed-height overlays (max health loss bar, heal absorb edges), and the game's
  own Target / Focus mana bar, which Easy Frames already sizes and places (FitTargetManaBar).
  Health bars grow up from their bottom edge (2.41.1: their anchor is moved up by the added
  height), so they never cover the mana bar; mana bars grow down from their top edge. Party frames keep the game's own
  bars, which are fixed inside their frames: not included.

  Heights are put back right after each place where Easy Frames sizes the bars
  (Player:PlayerFrame_ToPlayerArt, Target / Focus:PlayerEnteringWorld, Pet:CreateOwnBars,
  Boss:CreateManaBar), when the port starts and when a setting changes; never in combat (it waits
  for the end of combat). Only while the port runs with Easy Frames' textures (useEFTextures).
]]

local ADDON_NAME, NS = ...
local EF = NS.EF

local UNITS = { "player", "target", "focus", "pet", "boss" }
local PAGE_UNIT = { Player = "player", Target = "target", Focus = "focus", Pet = "pet", Boss = "boss" }
local MIN_H, MAX_H = 4, 40

-- Easy Frames' own heights, shown by the sliders while a bar is not found yet (port off)
local FALLBACK = {
    player = { health = 24, mana = 10 },
    target = { health = 24, mana = 10 },
    focus = { health = 24, mana = 10 },
    pet = { health = 10, mana = 7 },
    boss = { health = 20, mana = 7 },
}

-- the settings (part of Easy Frames' defaults, so Aimbot UI's saved table always has them)
for _, unit in ipairs(UNITS) do
    local section = EF.defaults.profile[unit]
    if section then
        section.healthBarHeight = 0
        section.manaBarHeight = 0
    end
end

local BH = { applied = 0, deferred = false }
EF.BarHeights = BH

local original = setmetatable({}, { __mode = "k" })   -- bar -> Easy Frames' height, before ours
local basePoint = setmetatable({}, { __mode = "k" })  -- bar -> Easy Frames' anchor { point, rel, relPoint, x, y }
local ourPoint = setmetatable({}, { __mode = "k" })   -- bar -> the anchor we last set (to tell it from Easy Frames')

local function Num(v) return type(v) == "number" and not (NS.IsSecret and NS.IsSecret(v)) end

-- 2.41.1: health bars grow UP from their bottom edge, so a taller health bar never covers the mana
-- bar below it. The bar keeps Easy Frames' one anchor; only its y offset moves: by the added height
-- for a top anchor (Player), by half of it for a centre / side anchor (Target, Focus), not at all
-- for a bottom anchor (Pet, Boss: they already grow up). When Easy Frames places the bar again
-- (a loading screen, a shapeshift), its new anchor becomes the base, so the shift never adds up.
local function KeepBottom(bar, base, h)
    local ok, point, rel, relPoint, x, y = pcall(bar.GetPoint, bar, 1)
    if not ok or not point or not Num(x) or not Num(y) then return end
    local last = ourPoint[bar]
    local isOurs = last and last[1] == point and last[2] == rel and last[3] == relPoint
        and math.abs(last[4] - x) < 0.01 and math.abs(last[5] - y) < 0.01
    if not isOurs then basePoint[bar] = { point, rel, relPoint, x, y } end
    local b = basePoint[bar]
    if not b then return end
    local d = h - base
    local up = 0
    if b[1]:find("TOP") then up = d
    elseif not b[1]:find("BOTTOM") then up = d / 2 end
    local ny = b[5] + up
    if pcall(bar.SetPoint, bar, b[1], b[2], b[3], b[4], ny) then
        ourPoint[bar] = { b[1], b[2], b[3], b[4], ny }
    end
end

local function DB() return EF.db and EF.db.profile end

local function FramesOf(unit)
    if unit == "boss" then
        local list = {}
        for i = 1, 5 do
            local f = _G["Boss" .. i .. "TargetFrame"]
            if f then list[#list + 1] = f end
        end
        return list
    end
    local f = ({ player = PlayerFrame, target = TargetFrame, focus = FocusFrame, pet = PetFrame })[unit]
    return f and { f } or {}
end

-- the bars of one frame: health (+ its fixed-height overlays) and mana
local function BarsOf(unit, frame)
    local own = EF.S(frame).EasyFrames
    local health, mana, extras
    if own then
        health = own.healthbar
        mana = own.manabar
        extras = { own.tempMaxHealthLossBar, own.healAbsorbBarLeftShadow, own.healAbsorbBarRightShadow }
    end
    if (unit == "target" or unit == "focus") and not mana then
        local ok, bar = pcall(function() return frame.TargetFrameContent.TargetFrameContentMain.ManaBar end)
        if ok then mana = bar end
    end
    return health, mana, extras or {}
end

local function Valid(bar) return type(bar) == "table" and bar.SetHeight and bar.GetHeight end

local function SetBarHeight(bar, value, growUp)
    if not Valid(bar) then return end
    if original[bar] == nil then
        local ok, h = pcall(bar.GetHeight, bar)
        if ok and type(h) == "number" and not (NS.IsSecret and NS.IsSecret(h)) and h > 0 then original[bar] = h end
    end
    local h = (value and value > 0) and value or original[bar]
    if h then
        pcall(bar.SetHeight, bar, h)
        if growUp and original[bar] and bar.GetPoint and bar.SetPoint then KeepBottom(bar, original[bar], h) end
        BH.applied = BH.applied + 1
    end
end

local function Usable()
    local db = DB()
    return EF.running and db and db.general and db.general.useEFTextures
end

function BH.ApplyUnit(unit)
    if not Usable() then return end
    if InCombatLockdown and InCombatLockdown() then
        BH.deferred = true
        return
    end
    local s = DB()[unit]
    if not s then return end
    for _, frame in ipairs(FramesOf(unit)) do
        local health, mana, extras = BarsOf(unit, frame)
        SetBarHeight(health, s.healthBarHeight, true)
        for _, x in ipairs(extras) do SetBarHeight(x, s.healthBarHeight) end
        SetBarHeight(mana, s.manaBarHeight)
    end
end

function BH.ApplyAll()
    for _, unit in ipairs(UNITS) do
        local ok, err = pcall(BH.ApplyUnit, unit)
        if not ok then NS.ReportError("Easy Frames bar heights", err) end
    end
end

-- the height a slider shows while its setting is 0: Easy Frames' own height
local function CurrentHeight(unit, kind)
    local frame = FramesOf(unit)[1]
    if frame and EF.running then
        local health, mana = BarsOf(unit, frame)
        local bar = (kind == "health") and health or mana
        if Valid(bar) then
            local h = original[bar]
            if not h then
                local ok, v = pcall(bar.GetHeight, bar)
                if ok and type(v) == "number" and not (NS.IsSecret and NS.IsSecret(v)) then h = v end
            end
            if h and h > 0 then return math.floor(h + 0.5) end
        end
    end
    return FALLBACK[unit][kind]
end
BH._CurrentHeight = CurrentHeight

-- end of combat: what waited
local waiter = CreateFrame("Frame")
waiter:RegisterEvent("PLAYER_REGEN_ENABLED")
waiter:SetScript("OnEvent", function()
    if BH.deferred then
        BH.deferred = false
        BH.ApplyAll()
    end
end)

-- put the heights back after Easy Frames sizes the bars (our own hooks on the port's parts)
local HOOKS = {
    { "Player", "PlayerFrame_ToPlayerArt", "player" },
    { "Target", "PlayerEnteringWorld", "target" },
    { "Focus", "PlayerEnteringWorld", "focus" },
    { "Pet", "CreateOwnBars", "pet" },
    { "Boss", "CreateManaBar", "boss" },
}
for _, h in ipairs(HOOKS) do
    local mod = EF.modules[h[1]]
    if mod and type(mod[h[2]]) == "function" then
        local unit = h[3]
        hooksecurefunc(mod, h[2], function()
            local ok, err = pcall(BH.ApplyUnit, unit)
            if not ok then NS.ReportError("Easy Frames bar heights", err) end
        end)
    end
end

----------------------------------------------------------------------
-- Options: a "Bar heights" section on the Player / Target / Focus / Pet / Boss pages
----------------------------------------------------------------------
local function HeightOptions(unit, order)
    local function get(kind)
        return function()
            local s = DB() and DB()[unit]
            local v = s and s[kind .. "BarHeight"] or 0
            if v and v > 0 then return v end
            return CurrentHeight(unit, kind)
        end
    end
    local function set(kind)
        return function(_, value)
            local s = DB() and DB()[unit]
            if not s then return end
            s[kind .. "BarHeight"] = math.floor((tonumber(value) or 0) + 0.5)
            BH.ApplyUnit(unit)
        end
    end
    local function notStyled()
        local db = DB()
        return not (db and db.general and db.general.useEFTextures)
    end
    return {
        type = "group",
        order = order,
        inline = true,
        name = "Bar heights",
        disabled = notStyled,
        args = {
            note = {
                type = "description",
                order = 1,
                name = "Height of the health and mana bars (Aimbot UI addition). Health bars grow upward and mana bars "
                    .. "downward, so they never cover each other. The frame art itself does not stretch (its round portrait "
                    .. "ring would turn oval): to make the whole frame bigger, use the game's Edit Mode (frame size). "
                    .. "Needs Easy Frames' textures (General page).",
            },
            healthBarHeight = {
                type = "range", order = 2, name = "Health bar height",
                desc = "Height of the health bar, in pixels.",
                min = MIN_H, max = MAX_H, step = 1,
                get = get("health"), set = set("health"),
            },
            manaBarHeight = {
                type = "range", order = 3, name = "Mana bar height",
                desc = "Height of the mana (power) bar, in pixels.",
                min = MIN_H, max = MAX_H, step = 1,
                get = get("mana"), set = set("mana"),
            },
            reset = {
                type = "execute", order = 4, name = "Easy Frames' heights",
                desc = "Put both bars back to Easy Frames' own heights.",
                func = function()
                    local s = DB() and DB()[unit]
                    if not s then return end
                    s.healthBarHeight, s.manaBarHeight = 0, 0
                    BH.ApplyUnit(unit)
                end,
            },
        },
    }
end
BH._HeightOptions = HeightOptions

-- right after the health / mana bar text group of the page (or at the end)
local function OrderFor(args)
    local best
    for key, opt in pairs(args or {}) do
        if type(opt) == "table" and opt.type == "group" then
            local name = type(opt.name) == "string" and opt.name:lower() or ""
            if key:lower():find("bar") or name:find("bar") then
                local o = tonumber(opt.order) or 0
                if not best or o > best then best = o end
            end
        end
    end
    return best and (best + 0.5) or 900
end

local function Inject()
    for _, page in ipairs(EF.optionPages or {}) do
        local unit = PAGE_UNIT[page.key]
        local args = unit and page.options and page.options.args
        if args and not args.aimbotBarHeights then
            args.aimbotBarHeights = HeightOptions(unit, OrderFor(args))
        end
    end
end
BH._Inject = Inject

local setupOptions = EF.SetupOptions
function EF:SetupOptions(...)
    setupOptions(self, ...)
    Inject()
end
