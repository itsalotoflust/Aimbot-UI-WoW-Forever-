--[[
  Aimbot UI - Game Font
  Puts one font on the whole game interface: unit frames, quest tracker, chat, tooltips,
  bags, menus, nameplates, the damage meter... Comes with two all-lowercase fonts made for
  Aimbot UI (every capital letter is drawn as a small letter, so "Mendo Vern" shows as
  "mendo vern").

  How: the game keeps its text styles in named Font objects (GameFontNormal, ChatFontNormal,
  ObjectiveTrackerFont...). We call SetFont on each of them with our file and keep each
  one's own size and outline. Only methods are called; no fields are written on Blizzard
  objects. The original file of every object is remembered so turning the module off puts
  them back.

  Names above heads (UNIT_NAME_FONT) are read by the game once per login, so that part
  needs a log out to the character select screen and back in.

  The fonts are also offered to addons that use LibSharedMedia (Details!, WeakAuras, ...)
  as "Aimbot Lowercase" and "Aimbot Lowercase Alt", whether this module is on or not.
]]

local ADDON_NAME, NS = ...

local FONT_DIR = "Interface\\AddOns\\" .. ADDON_NAME .. "\\media\\fonts\\"

local FONTS = {
    { "lower1", "Aimbot Lowercase  (bold, condensed)", FONT_DIR .. "lowercase1.ttf" },
    { "lower2", "Aimbot Lowercase Alt  (narrower)",    FONT_DIR .. "lowercase2.ttf" },
}

local M = {
    name  = "Game Font",
    group = "Style",
    desc  = "Use one font on the whole game interface. Comes with two all-lowercase fonts "
        .. "(every capital letter shows as a small letter, like streamer UIs). /reload is enough; "
        .. "names above heads change after you log out to the character select screen and back in.",
    defaults = {
        enabled = false,
        font    = "lower1",
        names   = true,       -- names above heads (UNIT_NAME_FONT)
        combat  = true,       -- 2.46.2: floating combat text over your character (heals, absorbs)
    },
}
NS.RegisterModule("gamefont", M)
M.FONTS = FONTS

local function S() return NS.db.mod.gamefont end
local issecret = NS.IsSecret or function() return false end

local function PathFor(id)
    for _, f in ipairs(FONTS) do
        if f[1] == id then return f[3] end
    end
    return FONTS[1][3]
end
M.PathFor = PathFor

local function NameOf(id)
    for _, f in ipairs(FONTS) do
        if f[1] == id then return f[2] end
    end
    return FONTS[1][2]
end

-- Midnight clients only use font files they registered at start-up (see Damage Font).
-- true / false, or nil when the client has no way to tell.
local function FileKnown(path)
    local A = _G.C_UIFileAsset
    if type(A) ~= "table" then return nil end
    local answered, known = false, false
    for _, fn in ipairs({ "IsLooseFile", "IsKnownFile" }) do
        if type(A[fn]) == "function" then
            local ok, v = pcall(A[fn], path)
            if ok and type(v) == "boolean" then
                answered = true
                if v then known = true end
            end
        end
    end
    if not answered then return nil end
    return known
end

----------------------------------------------------------------------
-- Font objects
----------------------------------------------------------------------
-- Used when the client has no GetFonts(): the font objects most of the interface uses.
local FALLBACK_NAMES = {
    "SystemFont_Tiny", "SystemFont_Small", "SystemFont_Small2", "SystemFont_Med1", "SystemFont_Med2",
    "SystemFont_Med3", "SystemFont_Large", "SystemFont_Huge1", "SystemFont_Huge2",
    "SystemFont_Outline_Small", "SystemFont_Outline", "SystemFont_Shadow_Small", "SystemFont_Shadow_Med1",
    "SystemFont_Shadow_Med2", "SystemFont_Shadow_Med3", "SystemFont_Shadow_Large", "SystemFont_Shadow_Huge1",
    "SystemFont_OutlineThick_Huge2", "SystemFont_OutlineThick_Huge4", "SystemFont_OutlineThick_WTF",
    "SystemFont_NamePlate", "SystemFont_LargeNamePlate", "SystemFont_NamePlateFixed",
    "SystemFont_LargeNamePlateFixed", "SystemFont_World", "SystemFont_World_ThickOutline",
    "GameFontNormal", "GameFontHighlight", "GameFontDisable", "GameFontNormalSmall",
    "GameFontHighlightSmall", "GameFontDisableSmall", "GameFontNormalLarge", "GameFontHighlightLarge",
    "GameFontNormalHuge", "GameFontNormalMed3", "GameFontWhite", "GameFontRed", "GameFontGreen",
    "GameTooltipHeader", "GameTooltipText", "GameTooltipTextSmall", "Tooltip_Med", "Tooltip_Small",
    "ChatFontNormal", "ChatFontSmall", "NumberFontNormal", "NumberFontNormalSmall", "NumberFontNormalLarge",
    "NumberFontNormalHuge", "NumberFont_Outline_Med", "NumberFont_Outline_Large", "NumberFont_Shadow_Small",
    "NumberFont_Shadow_Med", "QuestFont", "QuestFont_Large", "QuestTitleFont", "QuestFontNormalSmall",
    "ObjectiveTrackerFont", "ObjectiveTrackerHeaderFont", "ObjectiveTrackerLineFont",
    "ObjectiveFont", "FriendsFont_Normal", "FriendsFont_Small", "FriendsFont_Large", "FriendsFont_UserText",
    "ErrorFont", "ZoneTextFont", "SubZoneTextFont", "PVPInfoTextFont", "CombatTextFont",
    "TextStatusBarText", "TextStatusBarTextLarge", "WorldMapTextFont", "MailFont_Large",
    "InvoiceFont_Med", "InvoiceFont_Small", "AchievementFont_Small", "DialogButtonNormalText",
    "DialogButtonHighlightText", "BossEmoteNormalHuge", "ReputationDetailFont", "SpellFont_Small",
}

-- Every Font object we can reach: GetFonts() when the client has it, else the list above.
local function EachFont(fn)
    local seen = {}
    local function visit(obj)
        if obj and not seen[obj] and type(obj) ~= "string" then
            seen[obj] = true
            local okT, isFont = pcall(function() return obj.GetFont and obj.SetFont and true end)
            if okT and isFont then fn(obj) end
        end
    end
    local listed = false
    if type(_G.GetFonts) == "function" then
        local ok, list = pcall(_G.GetFonts)
        if ok and type(list) == "table" then
            listed = true
            for _, entry in pairs(list) do
                if type(entry) == "string" then visit(_G[entry]) else visit(entry) end
            end
        end
    end
    if not listed then
        for _, name in ipairs(FALLBACK_NAMES) do visit(_G[name]) end
    end
end
M._EachFont = EachFont   -- for the offline tests

local originals = {}     -- font object -> the file it had before we changed it
local origSize = {}      -- font object -> size before we changed it (combat text only)
local changedCount = 0

local function RestoreAll()
    for obj, file in pairs(originals) do
        local ok, _, size, flags = pcall(obj.GetFont, obj)
        if ok and type(size) == "number" and not issecret(size) and size > 0 then
            pcall(obj.SetFont, obj, file, origSize[obj] or size, flags or "")
        end
    end
    originals = {}
    origSize = {}
    changedCount = 0
end

-- Text styles drawn in the 3D world (floating combat text such as "+856 (absorb)", world
-- text). The game lays these out letter by letter, so another font comes out widely spaced.
-- Combat numbers belong to the Damage Font tab anyway. Left alone, and put back if changed.
local SKIP_PATTERNS = { "^CombatText", "^SystemFont_World", "^WorldFont", "Damage" }

-- Floating combat text over your character ("+856(absorb)", heals). The game sets each line
-- up from CombatTextFont (built at the big world size) and then shrinks it with SetTextHeight.
-- Any font but the game's own comes out wrong that way: spread out (2.46.0) or squashed into a
-- dotted line when the style itself was resized (2.46.2). So the style is left alone and, from
-- 2.46.3, each new non-crit line gets our font directly at the size it is shown at (see the
-- CombatText hook below). Crits keep the game font: they grow and shrink with SetTextHeight.
local function CombatHeight()
    local C = _G.CombatTextConstants
    local h = type(C) == "table" and C.MessageHeight
    if type(h) == "number" and not issecret(h) and h > 0 then return h end
    return 25
end
local function FontName(obj)
    local okN, name = pcall(function() return obj.GetName and obj:GetName() end)
    if not okN or type(name) ~= "string" or issecret(name) then return nil end
    return name
end
local function Skipped(obj)
    local name = FontName(obj)
    if not name then return false end
    for _, pat in ipairs(SKIP_PATTERNS) do
        if name:find(pat) then return true end
    end
    return false
end
M._Skipped = Skipped     -- for the offline tests

local function SetAll(path)
    local count = 0
    EachFont(function(obj)
        if Skipped(obj) then
            if originals[obj] ~= nil then
                local okG, _, size, flags = pcall(obj.GetFont, obj)
                if okG and type(size) == "number" and not issecret(size) and size > 0 then
                    pcall(obj.SetFont, obj, originals[obj], origSize[obj] or size, flags or "")
                end
                originals[obj], origSize[obj] = nil, nil
            end
            return
        end
        local ok, file, size, flags = pcall(obj.GetFont, obj)
        if not ok or issecret(file) or issecret(size) or issecret(flags) then return end
        if type(file) ~= "string" or type(size) ~= "number" or size <= 0 then return end
        if file ~= path then
            if originals[obj] == nil then originals[obj] = file end
            local okS, done = pcall(obj.SetFont, obj, path, size, flags or "")
            if not okS or done == false then
                -- the client refused the file: put this one back as it was
                pcall(obj.SetFont, obj, originals[obj], size, flags or "")
                originals[obj] = nil
                return
            end
        end
        if originals[obj] ~= nil then count = count + 1 end
    end)
    changedCount = count
end

----------------------------------------------------------------------
-- Floating combat text (Blizzard_CombatText)
-- The game's combat text style is "fixed size": any font other than its own gets laid out with
-- wide gaps, whatever size we give it (2.46.0, 2.46.4) or squashed (2.46.2). So since 2.46.5
-- the game's lines are not given our font at all. Instead, after AddMessage (post-hook) each
-- new non-crit line gets a twin: one of OUR font strings, on our own frame, anchored to the
-- game's line, with the same text and colour in the lowercase font at the normal size. The
-- game's line is made see-through (SetTextColor / SetShadowColor alpha 0, method calls) and
-- keeps moving and fading as usual; our twin follows it and copies its fade every frame.
-- Every reuse of a game line goes through AddMessage again, which resets its colour, so a
-- reused line (crit, option off) shows normally and its old twin is hidden first.
----------------------------------------------------------------------
local combatHooked, combatLines = false, 0
local fileMissing                 -- set in Apply (declared here so the hook can see it)

-- 2.46.6: what happened to the last few combat lines, saved in AimbotUIDB on /reload so the
-- cause can be read from the SavedVariables file (and shown by /aimbot diag).
local function Note(entry)
    local db = NS.db and NS.db.mod and NS.db.mod.gamefont
    if not db then return end
    local log = db.combatLog
    if type(log) ~= "table" then log = {}; db.combatLog = log end
    entry.t = GetTime and math.floor(GetTime() * 10) / 10 or 0
    table.insert(log, entry)
    while #log > 12 do table.remove(log, 1) end
end
local function Safe(v)
    if issecret(v) then return "<secret>" end
    if type(v) == "number" then return math.floor(v * 100 + 0.5) / 100 end
    if v == nil then return "nil" end
    return tostring(v)
end

local twinFrame
local twins = {}                  -- game font string -> our twin font string
local live = {}                   -- game font string -> true while its twin is showing

local function UpdateTwins()
    for line in pairs(live) do
        local twin = twins[line]
        local okV, visible = pcall(line.IsVisible, line)
        if not okV or issecret(visible) or not visible then
            twin:Hide()
            live[line] = nil
            if twin._aimbotSince and GetTime and GetTime() - twin._aimbotSince < 0.5 then
                Note({ step = "twin hidden early: game line not visible", visible = Safe(visible), ok = Safe(okV) })
            end
        else
            local okA, a = pcall(line.GetAlpha, line)
            if okA and type(a) == "number" and not issecret(a) then twin:SetAlpha(a) end
        end
    end
end
M._UpdateTwins = UpdateTwins     -- for the offline tests

local function TwinFor(line)
    if not twinFrame then
        twinFrame = CreateFrame("Frame", nil, UIParent)
        twinFrame:SetAllPoints(UIParent)
        twinFrame:SetFrameStrata("MEDIUM")
        twinFrame:SetScript("OnUpdate", UpdateTwins)
    end
    local twin = twins[line]
    if not twin then
        twin = twinFrame:CreateFontString(nil, "OVERLAY")
        twins[line] = twin
    end
    return twin
end

local function DropTwin(line)
    if live[line] then
        twins[line]:Hide()
        live[line] = nil
    end
end

local function OnCombatAdd(frame, message, _, r, g, b, displayType)
    local list = type(frame) == "table" and frame.activeFontStrings
    if type(list) ~= "table" then return end
    local line = list[#list]
    if type(line) ~= "table" or type(line.SetTextColor) ~= "function" then return end
    DropTwin(line)                 -- this game line is being reused: its old twin goes
    local db = NS.db and NS.db.mod and NS.db.mod.gamefont
    if not (db and db.enabled and db.combat ~= false) or fileMissing then return end
    if issecret(displayType) or displayType == "crit" then return end
    if issecret(r) or issecret(g) or issecret(b) then return end
    if type(r) ~= "number" or type(g) ~= "number" or type(b) ~= "number" then return end

    local twin = TwinFor(line)
    local flags = ""
    local base = _G.CombatTextFont
    if base and base.GetFont then
        local okF, _, _, fl = pcall(base.GetFont, base)
        if okF and type(fl) == "string" and not issecret(fl) then flags = fl end
    end
    local okF, done = pcall(twin.SetFont, twin, PathFor(db.font), CombatHeight(), flags)
    if not okF or done == false then
        Note({ step = "twin SetFont refused", ok = Safe(okF), done = Safe(done) })
        return                                            -- leave the game's line as it is
    end
    local okT, errT = pcall(twin.SetText, twin, message)
    if not okT then
        Note({ step = "twin SetText failed", msgSecret = Safe(issecret(message)), err = tostring(errT):sub(1, 120) })
        return
    end
    twin:SetTextColor(r, g, b, 1)
    twin:SetShadowColor(0, 0, 0, 1)
    twin:SetShadowOffset(1, -1)
    twin:ClearAllPoints()
    local okP, errP = pcall(twin.SetPoint, twin, "CENTER", line, "CENTER", 0, 0)
    if not okP then
        Note({ step = "twin SetPoint failed", err = tostring(errP):sub(1, 120) })
        twin:Hide()
        return
    end
    twin:SetAlpha(1)
    twin:Show()

    -- Only hide the game's copy once ours can be seen: shown, has a width, sits on screen.
    local _, vis = pcall(twin.IsVisible, twin)
    local _, w = pcall(twin.GetStringWidth, twin)
    local _, cx, cy = pcall(twin.GetCenter, twin)
    local _, lx, ly = pcall(line.GetCenter, line)
    local _, la = pcall(line.GetAlpha, line)
    local info = { step = "twin set", visible = Safe(vis), width = Safe(w), x = Safe(cx), y = Safe(cy),
        lineX = Safe(lx), lineY = Safe(ly), lineAlpha = Safe(la), msgSecret = Safe(issecret(message)),
        font = PathFor(db.font), flags = flags }
    local good = vis == true and type(w) == "number" and not issecret(w) and w > 0
        and type(cx) == "number" and not issecret(cx)
    if not good then
        info.step = "twin not usable, game line kept"
        Note(info)
        twin:Hide()
        return
    end
    twin._aimbotSince = GetTime and GetTime() or 0
    live[line] = true
    -- hide the game's own copy of the line (it keeps moving and fading underneath)
    pcall(line.SetTextColor, line, r, g, b, 0)
    pcall(line.SetShadowColor, line, 0, 0, 0, 0)
    combatLines = combatLines + 1
    Note(info)
end
M._OnCombatAdd = OnCombatAdd     -- for the offline tests

local function HookCombatText()
    if combatHooked then return end
    local ct = _G.CombatText
    if type(ct) ~= "table" or type(ct.AddMessage) ~= "function" or type(hooksecurefunc) ~= "function" then return end
    local ok = pcall(hooksecurefunc, ct, "AddMessage", function(...)
        local okH, err = pcall(OnCombatAdd, ...)
        if not okH then NS.ReportError("Game Font combat text", err) end
    end)
    if ok then combatHooked = true end
end

----------------------------------------------------------------------
-- Names above heads (read by the game once per login)
----------------------------------------------------------------------
local blizzardNameFont = _G.UNIT_NAME_FONT
local namesAtLoad          -- path that was in place when the game loaded our addon

local function WantedNameFont()
    local s = S()
    if s.enabled and s.names and not fileMissing then return PathFor(s.font) end
    return blizzardNameFont
end

local function SetNameFont()
    local want = WantedNameFont()
    if want and _G.UNIT_NAME_FONT ~= want then _G.UNIT_NAME_FONT = want end
    if namesAtLoad == nil then namesAtLoad = want or false end
end

----------------------------------------------------------------------
-- LibSharedMedia: offer both fonts to other addons
----------------------------------------------------------------------
local lsmDone = false
local function RegisterSharedMedia()
    if lsmDone or (type(_G.LibStub) ~= "table" and type(_G.LibStub) ~= "function") then return end
    local okL, LSM = pcall(_G.LibStub, "LibSharedMedia-3.0", true)
    if not okL or type(LSM) ~= "table" or type(LSM.Register) ~= "function" then return end
    local mask = (LSM.LOCALE_BIT_western or 0) + (LSM.LOCALE_BIT_ruRU or 0)
    if mask == 0 then mask = nil end
    pcall(LSM.Register, LSM, "font", "Aimbot Lowercase", FONTS[1][3], mask)
    pcall(LSM.Register, LSM, "font", "Aimbot Lowercase Alt", FONTS[2][3], mask)
    lsmDone = true
end

----------------------------------------------------------------------
-- Module
----------------------------------------------------------------------
function M:Apply()
    local s = S()
    local path = PathFor(s.font)
    fileMissing = FileKnown(path) == false
    if s.enabled and not fileMissing then
        SetAll(path)
    else
        RestoreAll()
    end
    SetNameFont()
    HookCombatText()
    if M.Refresh then pcall(M.Refresh) end
end

local pending = false
local function ApplySoon()
    if pending then return end
    pending = true
    local after = C_Timer and C_Timer.After
    local function run() pending = false; RegisterSharedMedia(); NS.ApplyModule("gamefont") end
    if after then after(0, run) else run() end
end

-- Runs at ADDON_LOADED (early enough for the names-above-heads font).
function M:Init()
    SetNameFont()
    RegisterSharedMedia()
    -- addons that load after us can create new font objects or reset ours
    HookCombatText()
    NS.On("ADDON_LOADED", function(_, name)
        if name == ADDON_NAME then return end
        if name == "Blizzard_CombatText" then HookCombatText() end
        SetNameFont()
        ApplySoon()
    end)
end

function M:Diagnose()
    local s = S()
    NS.Print("  font selected: " .. NameOf(s.font) .. "   file: " .. PathFor(s.font))
    local known = FileKnown(PathFor(s.font))
    NS.Print("  game knows the font file: " .. (known == nil and "can't tell (no file API)" or tostring(known)))
    NS.Print("  font styles changed: " .. tostring(changedCount)
        .. "   GetFonts available: " .. tostring(type(_G.GetFonts) == "function"))
    NS.Print("  UNIT_NAME_FONT = " .. tostring(_G.UNIT_NAME_FONT))
    NS.Print("  offered to SharedMedia addons: " .. tostring(lsmDone))
    NS.Print("  combat text hooked: " .. tostring(combatHooked) .. "   lines set: " .. tostring(combatLines))
    local log = s.combatLog
    if type(log) == "table" then
        for i = math.max(1, #log - 4), #log do
            local e = log[i]
            local parts = {}
            for k, v in pairs(e) do if k ~= "step" and k ~= "font" then parts[#parts + 1] = k .. "=" .. tostring(v) end end
            table.sort(parts)
            NS.Print("    " .. tostring(e.step) .. "  " .. table.concat(parts, " "))
        end
    end
end

----------------------------------------------------------------------
-- Settings page
----------------------------------------------------------------------
function M.Build(page)
    local options = {}
    for _, f in ipairs(FONTS) do options[#options + 1] = { f[1], f[2] } end

    page:Section("Font", "Which font the whole interface uses")
    page:Cycle("Font", options,
        function() return S().font end,
        function(v) S().font = v; NS.ApplyModule("gamefont") end)
    page:Check("Names above heads too", function() return S().names end,
        function(v) S().names = v; NS.ApplyModule("gamefont") end,
        "Player and NPC names in the world. Needs a log out to the character select screen and back in.")
    page:Check("Floating combat text too", function() return S().combat ~= false end,
        function(v) S().combat = v; NS.ApplyModule("gamefont") end,
        "Heals, absorbs and shields over your character, like \"+856(absorb)\". Crits keep the game font.")

    page:Section("Preview", "How it looks", { pinned = true })
    local box = page:Container()
    box:SetContentHeight(70)
    local big = box:CreateFontString(nil, "OVERLAY")
    big:SetPoint("TOPLEFT", box, "TOPLEFT", 4, -4)
    big:SetTextColor(1, 0.82, 0)
    local small = box:CreateFontString(nil, "OVERLAY")
    small:SetPoint("TOPLEFT", big, "BOTTOMLEFT", 0, -6)
    small:SetTextColor(1, 1, 1)

    local status = page:Note("")
    local warn = page:Note("")
    warn:SetTextColor(1, 0.6, 0.3)

    function M.Refresh()
        local path = PathFor(S().font)
        if not big:SetFont(path, 22, "OUTLINE") then big:SetFont(STANDARD_TEXT_FONT, 22, "OUTLINE") end
        if not small:SetFont(path, 15, "OUTLINE") then small:SetFont(STANDARD_TEXT_FONT, 15, "OUTLINE") end
        big:SetText("The Wild King Must Die (Raid)")
        small:SetText("Damage Done   1. Mendo Vern  1,806 (602)   Warsong Lumber Mill")
        if not S().enabled then
            status:SetText("Off: the game's own fonts are in use. Turn the module on to apply this font everywhere.")
        else
            status:SetText("On: " .. changedCount .. " text styles use this font. "
                .. "Names above heads change after you log out to the character select screen and back in.")
        end
        if fileMissing then
            warn:SetText("The game does not recognise the font file yet, so nothing was changed. "
                .. "Fully quit World of Warcraft (not just log out) and start it again once - "
                .. "files copied in while the game was running are only registered on a fresh start.")
        else
            warn:SetText("")
        end
        page:Reflow()
    end
    table.insert(page.refreshers, M.Refresh)
    M.Refresh()

    page:Section("Notes", "Other addons")
    page:Note("Addons that pick their own font (Details!, WeakAuras, ElvUI, ...) keep it. In their font "
        .. "setting choose \"Aimbot Lowercase\" - both fonts are added to their lists automatically.")
    page:Note("The damage numbers over enemies are set in the Damage Font tab. The Aimbot UI window has its "
        .. "own font setting too (Window tab -> Look -> Font).")
    page:Note("Fonts: Roboto Condensed and Barlow Condensed (SIL Open Font License), changed so every "
        .. "capital letter is drawn as a small letter. Licences are in media\\fonts.")
end

-- Live preview at the top of this tab (Sharp window style). Drawn on our own frames only.
function M.LivePreview(stage)
    local fs = stage:CreateFontString(nil, "OVERLAY")
    fs:SetPoint("CENTER", stage, "CENTER", 0, -2)
    return function()
        local path = PathFor(NS.Mod("gamefont").font)
        if not fs:SetFont(path, 26, "OUTLINE") then fs:SetFont(STANDARD_TEXT_FONT, 26, "OUTLINE") end
        fs:SetTextColor(1, 0.82, 0)
        fs:SetText("Aimbot from Ascension")
    end
end
