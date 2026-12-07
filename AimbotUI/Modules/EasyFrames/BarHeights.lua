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
  height), so they never cover the mana bar; mana bars grow down from their top edge. On the
  Player / Target / Focus frames the frame art's box grows with them (2.42.0, see below), and
  the whole bar block moves by half the growth so the box stays centred on the portrait (2.42.3). Party frames keep the game's own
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
        if unit == "player" or unit == "target" or unit == "focus" then
            section.portraitOffset = 0      -- 2.42.7: the portrait nudged up (+) / down (-), frame units
        end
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
-- 2.42.3: keepBottom = true for health bars (they grow up), false for mana bars (they grow down);
-- shift = how far down the whole bar block moves so that, on the frames whose art grows (player,
-- target, focus), the box stays centred on the portrait: (health's extra height - mana's) / 2.
local function PlaceBar(bar, base, h, keepBottom, shift)
    local ok, point, rel, relPoint, x, y = pcall(bar.GetPoint, bar, 1)
    if not ok or not point or not Num(x) or not Num(y) then return end
    local last = ourPoint[bar]
    local isOurs = last and last[1] == point and last[2] == rel and last[3] == relPoint
        and math.abs(last[4] - x) < 0.01 and math.abs(last[5] - y) < 0.01
    if not isOurs then basePoint[bar] = { point, rel, relPoint, x, y } end
    local b = basePoint[bar]
    if not b then return end
    local d = h - base
    local frac = 0                                   -- where the anchor sits on the bar: 1 top, 0.5 middle, 0 bottom
    if b[1]:find("TOP") then frac = 1
    elseif not b[1]:find("BOTTOM") then frac = 0.5 end
    local up = keepBottom and (frac * d) or ((frac - 1) * d)
    local ny = b[5] + up - (shift or 0)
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

local function SetBarHeight(bar, value)
    if not Valid(bar) then return end
    if original[bar] == nil then
        local ok, h = pcall(bar.GetHeight, bar)
        if ok and type(h) == "number" and not (NS.IsSecret and NS.IsSecret(h)) and h > 0 then original[bar] = h end
    end
    local h = (value and value > 0) and value or original[bar]
    if h then
        pcall(bar.SetHeight, bar, h)
        BH.applied = BH.applied + 1
    end
end

local function Usable()
    local db = DB()
    return EF.running and db and db.general and db.general.useEFTextures
end


----------------------------------------------------------------------
-- 2.42.0: the frame art grows with the bars (Player, Target, Focus)
-- Easy Frames' art (UI-TargetingFrame-V3 / -Target-V3, 256x120) is a box for the bars joined to the
-- round portrait ring. While a bar height differs from Easy Frames' own, the art is drawn as six
-- pieces of the same image instead: the ring and the middle band of the box stay put, the top of
-- the box moves up by the health bar's extra height and the bottom moves down by the mana bar's,
-- and a 1-pixel row of the box's sides is stretched over each gap. The ring is never stretched.
-- Image rows / columns (measured from the image): box | ring split at x 172, cuts at y 64 (inside
-- the health window) and y 88 (inside the mana window). The pieces copy the art's colour,
-- desaturation and shown state, and follow Easy Frames' texture coordinates (the player's art is
-- mirrored). Our own textures on the art's parent; the game's art is only faded (SetAlpha 0) while
-- the pieces show, and back to 1 when the heights are Easy Frames' again.
----------------------------------------------------------------------
local ART = {
    player = { path = function() return EF.Media:Fetch("frames", "default") end,
               tex = function() return PlayerFrame and PlayerFrame.PlayerFrameContainer and PlayerFrame.PlayerFrameContainer.FrameTexture end,
               frame = function() return rawget(_G, "PlayerFrame") end },
    target = { path = function() return EF.Media:Fetch("frames", "target-frame") end,
               tex = function() return TargetFrame and TargetFrame.TargetFrameContainer and TargetFrame.TargetFrameContainer.FrameTexture end,
               frame = function() return rawget(_G, "TargetFrame") end },
    focus  = { path = function() return EF.Media:Fetch("frames", "target-frame") end,
               tex = function() return FocusFrame and FocusFrame.TargetFrameContainer and FocusFrame.TargetFrameContainer.FrameTexture end,
               frame = function() return rawget(_G, "FocusFrame") end },
}
local RING_TEX = {      -- 2.42.5: the ring alone (the box's borders cut away), 256x128 (the art + 8 empty rows)
    player = "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\TargetingFrame\\UI-TargetingFrame-V3-Ring",
    target = "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\TargetingFrame\\UI-TargetingFrame-Target-V3-Ring",
    focus  = "Interface\\AddOns\\AimbotUI\\media\\EasyFrames\\TargetingFrame\\UI-TargetingFrame-Target-V3-Ring",
}
local RING_VSCALE = 120 / 128
local IMG_W, IMG_H = 256, 120
local SPLIT_U = 172 / IMG_W     -- (2.42.0 - 2.42.4) where the box ended and the ring began
local BOX_U = 166 / IMG_W       -- 2.42.5: the box pieces end here (left of the ring's edge and its shadow) ...
local RING_U0 = 160 / IMG_W     -- ... and the ring piece (ring-only texture) starts here
local PLAIN_U0, PLAIN_U1 = 100 / IMG_W, 140 / IMG_W   -- a plain stretch of the box's borders
local FILL_U0, FILL_U1 = 150 / IMG_W, 205 / IMG_W     -- 2.42.6: the black fill, from under the bars to under the portrait
local FILL_TOP_ROW, FILL_BOT_ROW = 48.5, 95           -- 2.42.7: its top / bottom edge, inside the top / bottom border
-- the box's three borders: image rows (top, bottom, centre row) of the art
local BORDER = { top = { 44, 51, 47.5 }, sep = { 77, 84, 80.5 }, bot = { 92, 101, 96.5 } }
-- where the ring's band starts on its left side, per image row 34..112 (measured from the art; the
-- same in both textures). A border joins the ring 4 px into the band, under the ring.
local BAND_FIRST = 34
local BAND = { 202, 198, 196, 194, 192, 190, 189, 187, 186, 185, 183, 182, 180, 179, 179, 178, 177, 177, 176, 175,
    175, 174, 174, 173, 173, 173, 172, 172, 172, 172, 171, 171, 171, 171, 171, 171, 171, 170, 170, 170,
    170, 170, 170, 171, 170, 171, 171, 171, 171, 171, 172, 172, 172, 173, 173, 173, 174, 174, 175, 175,
    176, 177, 177, 178, 179, 180, 181, 181, 182, 184, 185, 186, 187, 189, 190, 192, 194, 197, 200 }
local function BandEndU(row)
    row = math.max(34, math.min(112, row))
    local r0 = math.floor(row)
    local r1 = math.min(112, r0 + 1)
    local x0, x1 = BAND[r0 - BAND_FIRST + 1], BAND[r1 - BAND_FIRST + 1]
    local x = x0 + (x1 - x0) * (row - r0)
    return (x + 4) / IMG_W
end
BH._BandEndU = BandEndU
local CUT1_V, CUT2_V = 64 / IMG_H, 88 / IMG_H
local ROW_V = 1 / IMG_H
local MAX_SHRINK1_V = (64 - 53) / IMG_H     -- a shorter health bar: the box top may come down to the health window
local MAX_SHRINK2_V = (88 - 85) / IMG_H     -- a shorter mana bar: the box bottom may come up to the mana window
local PIECES = { "ring", "top", "s1", "mid", "s2", "bot", "btop", "bsep", "bbot" }
local BRIDGE = { btop = true, bsep = true, bbot = true }

local artState = {}            -- unit -> { tex, pieces = {}, on = bool, dh, dm, hooked }
BH._artState = artState

local function ArtTexCoords(tex)
    local ok, ulx, uly, llx, lly, urx, ury = pcall(tex.GetTexCoord, tex)
    if not ok or not Num(ulx) or not Num(uly) or not Num(lly) or not Num(urx) then return end
    return ulx, urx, uly, lly     -- left u, right u, top v, bottom v (the player's art: left u > right u)
end

local function SyncLook(st)
    local tex = st.tex
    local okc, r, g, b, a = pcall(tex.GetVertexColor, tex)
    local okd, desat = pcall(tex.IsDesaturated, tex)
    local oks, shown = pcall(tex.IsShown, tex)
    for _, name in ipairs(PIECES) do
        local p = st.pieces[name]
        if p then
            -- 2.42.2: r, g, b only. A texture's alpha IS its vertex colour's alpha, and the game's art
            -- is faded to 0 while the pieces show: copying that alpha made every piece invisible.
            if okc and Num(r) then p:SetVertexColor(r, g, b, 1) end
            p:SetAlpha(1)
            if okd then p:SetDesaturated(desat and true or false) end
        end
    end
    st.shown = (not oks) or shown
end

local function Layout(st)
    local tex = st.tex
    local l, r, t, b = ArtTexCoords(tex)
    local okw, w = pcall(tex.GetWidth, tex)
    local okh, h = pcall(tex.GetHeight, tex)
    if not l or not okw or not okh or not Num(w) or not Num(h) or w <= 0 or h <= 0 or r == l or b == t then return false end
    local uMin, uMax = math.min(l, r), math.max(l, r)
    local function X(u) return (u - l) / (r - l) * w end
    local function Y(v) return (v - t) / (b - t) * h end
    local pxPerV = h / (b - t)
    -- the gaps, in frame units (negative: the box gets shorter, limited to its windows)
    local dh = math.max(st.dh, -MAX_SHRINK1_V * pxPerV)
    local dm = math.max(st.dm, -MAX_SHRINK2_V * pxPerV)
    local up = st.shift or 0       -- 2.42.4: the ring (with the portrait) moves up by this, centred on the box
    local rowU = pxPerV / IMG_H    -- frame units per image row
    -- 2.42.5: the ring piece is the ring alone; each box border is carried on by a plain border
    -- strip ("bridge", under the ring) from the box to the ring's band at the height where it now
    -- meets the ring, so the box stays joined to the portrait whatever the heights.
    local function Bridge(which, move)          -- move: how far the border moved up (frame units)
        local bd = BORDER[which]
        local rowInRing = bd[3] - (move - up) / rowU
        return { BOX_U, BandEndU(rowInRing), bd[1] / IMG_H, bd[2] / IMG_H, Y(bd[1] / IMG_H) - move, Y(bd[2] / IMG_H) - move,
                 PLAIN_U0, PLAIN_U1 }
    end
    local spec = {
        ring = { RING_U0, uMax, t, b, Y(t) - up, Y(b) - up, nil, nil, st.ringPath, RING_VSCALE },
        top  = { uMin, BOX_U, t, CUT1_V, Y(t) - dh, Y(CUT1_V) - dh },
        s1   = { uMin, BOX_U, CUT1_V, CUT1_V + ROW_V, Y(CUT1_V) - dh, Y(CUT1_V) },
        mid  = { uMin, BOX_U, CUT1_V, CUT2_V, Y(CUT1_V), Y(CUT2_V) },
        s2   = { uMin, BOX_U, CUT2_V, CUT2_V + ROW_V, Y(CUT2_V), Y(CUT2_V) + dm },
        bot  = { uMin, BOX_U, CUT2_V, b, Y(CUT2_V) + dm, Y(b) + dm },
        btop = Bridge("top", dh),
        bsep = Bridge("sep", 0),
        bbot = Bridge("bot", -dm),
    }
    if not st.ringPath then spec.ring = { SPLIT_U, uMax, t, b, Y(t) - up, Y(b) - up } end   -- (no ring-only texture)
    local parent = tex:GetParent()
    local layer, sub = tex:GetDrawLayer()
    sub = sub or 0
    local bridgeSub = (sub > -8) and (sub - 1) or sub     -- the bridges go under the ring
    local path = st.path
    for _, name in ipairs(PIECES) do
        local p = st.pieces[name]
        if not p then
            p = parent:CreateTexture(nil, layer or "ARTWORK", nil, sub or 0)
            st.pieces[name] = p
        end
        if p:GetParent() ~= parent then p:SetParent(parent) end
        local sp = spec[name]
        p:SetDrawLayer(layer or "ARTWORK", BRIDGE[name] and bridgeSub or sub)
        p:SetTexture(sp[9] or path)
        local ua, ub, v0, v1, yTop, yBot = sp[1], sp[2], sp[3], sp[4], sp[5], sp[6]
        local tua, tub = sp[7] or ua, sp[8] or ub
        local vs = sp[10] or 1
        local xa, xb = X(ua), X(ub)
        local left, right, tl, tr = xa, xb, tua, tub
        if xb < xa then left, right, tl, tr = xb, xa, tub, tua end
        p:ClearAllPoints()
        p:SetPoint("TOPLEFT", tex, "TOPLEFT", left, -yTop)
        p:SetPoint("BOTTOMRIGHT", tex, "TOPLEFT", right, -yBot)
        p:SetTexCoord(tl, tr, v0 * vs, v1 * vs)
        local gapPiece = (name == "s1" and dh <= 0) or (name == "s2" and dm <= 0)
        local noBridge = BRIDGE[name] and not st.ringPath
        p:SetShown(st.shown and not gapPiece and not noBridge)
    end
    -- 2.42.6: the gaps between the box and the ring (above and below where they meet) filled with
    -- black. One black rectangle on a frame of ours in the BACKGROUND stratum (a child of the unit
    -- frame, so it hides with it), under everything of the unit frame: it only shows through where
    -- the frame is see-through, between the box's top and bottom borders, from under the bars to
    -- under the portrait.
    local holder = st.fillParent
    if holder and type(CreateFrame) == "function" then
        local f = st.fill
        if not f then
            local okf, fr = pcall(CreateFrame, "Frame", nil, holder)
            if not okf or not fr then return true end
            pcall(fr.SetFrameStrata, fr, "BACKGROUND")
            pcall(fr.SetFrameLevel, fr, 0)
            fr:Show()
            st.fillFrame = fr
            f = fr:CreateTexture(nil, "BACKGROUND", nil, -8)
            if not f then return true end
            st.fill = f
        end
        f:SetColorTexture(0, 0, 0, 1)
        -- 2.42.7: offsets are in the fill frame's units: it gets the art's scale (the unit frame and
        -- the art's container need not have the same one), else the black block came out too big
        local fr = st.fillFrame
        local okA, sA = pcall(function() return tex:GetEffectiveScale() end)
        local okP, sP = pcall(function() return fr:GetParent():GetEffectiveScale() end)
        if okA and okP and Num(sA) and Num(sP) and sA > 0 and sP > 0 then pcall(function() fr:SetScale(sA / sP) end) end
        local xa, xb = X(FILL_U0), X(FILL_U1)
        -- top / bottom edge inside the borders (their inner halves), so a pixel off never shows
        local yTop = Y(FILL_TOP_ROW / IMG_H) - dh
        local yBot = Y(FILL_BOT_ROW / IMG_H) + dm
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT", tex, "TOPLEFT", math.min(xa, xb), -yTop)
        f:SetPoint("BOTTOMRIGHT", tex, "TOPLEFT", math.max(xa, xb), -yBot)
        f:SetShown(st.shown and st.ringPath and true or false)
    end
    return true
end

local function HidePieces(st)
    for _, name in ipairs(PIECES) do
        local p = st.pieces[name]
        if p then p:Hide() end
    end
    if st.fill then st.fill:Hide() end
end

local function SetArtAlpha(st, a)
    st.settingAlpha = true
    pcall(st.tex.SetAlpha, st.tex, a)
    st.settingAlpha = false
end

local function Refresh(unit)
    local st = artState[unit]
    if not st then return end
    if st.on then
        SyncLook(st)                -- shown state first (Layout uses it)
        if Layout(st) then
            SyncLook(st)            -- colour / greying on every piece, new ones included
            SetArtAlpha(st, 0)
        else
            HidePieces(st)
            SetArtAlpha(st, 1)
        end
    else
        HidePieces(st)
    end
end

local function HookArt(unit, st)
    if st.hooked then return end
    st.hooked = true
    local tex = st.tex
    local function again() if st.on then Refresh(unit) end end
    for _, m in ipairs({ "SetVertexColor", "SetDesaturated", "Show", "Hide", "SetShown", "SetTexCoord", "SetSize", "SetWidth", "SetHeight", "SetParent" }) do
        if type(tex[m]) == "function" then hooksecurefunc(tex, m, again) end
    end
    -- the game's art stays faded while our pieces show
    if type(tex.SetAlpha) == "function" then
        hooksecurefunc(tex, "SetAlpha", function(_, a)
            if st.on and not st.settingAlpha and a and a > 0 then SetArtAlpha(st, 0) end
        end)
    end
end

-- 2.42.1: what /aimbot diag shows about the frame art (to see in the game what the pieces do)
local function F(v) return Num(v) and string.format("%.1f", v) or tostring(v) end
local function RegionLine(r)
    if not r then return "none" end
    local function call(m, ...) if type(r[m]) ~= "function" then return nil end local ok, a, b, c, d = pcall(r[m], r, ...) if ok then return a, b, c, d end end
    local layer, sub = call("GetDrawLayer")
    local cr, cg, cb = call("GetVertexColor")
    local p = call("GetParent")
    local pname = p and (call("GetName") and nil) or nil
    if p and p.GetName then local ok, n = pcall(p.GetName, p); pname = ok and n or nil end
    local plevel
    if p and p.GetFrameLevel then local ok, l = pcall(p.GetFrameLevel, p); plevel = ok and l or nil end
    return string.format("shown %s vis %s alpha %s  L %s B %s T %s R %s  layer %s/%s  color %s,%s,%s  desat %s  parent %s(lvl %s)  tex %s",
        tostring(call("IsShown")), tostring(call("IsVisible")), F(call("GetAlpha")),
        F(call("GetLeft")), F(call("GetBottom")), F(call("GetTop")), F(call("GetRight")),
        tostring(layer), tostring(sub), F(cr), F(cg), F(cb), tostring(call("IsDesaturated")),
        tostring(pname or "?"), tostring(plevel), tostring(call("GetTexture")))
end
function BH.DiagLines()
    local out = {}
    local db = DB()
    out[#out + 1] = string.format("bar heights: running %s  textures %s  applied %d  deferred %s",
        tostring(EF.running and true or false), tostring(db and db.general and db.general.useEFTextures), BH.applied, tostring(BH.deferred))
    for _, unit in ipairs({ "player", "target", "focus" }) do
        local s = db and db[unit] or {}
        local spec = ART[unit]
        local tex = spec and spec.tex()
        local st = artState[unit]
        out[#out + 1] = string.format("%s: health %s mana %s  art on %s  dh %s dm %s", unit, tostring(s.healthBarHeight),
            tostring(s.manaBarHeight), tostring(st and st.on), F(st and st.dh), F(st and st.dm))
        if tex then
            local l, r, t, b = ArtTexCoords(tex)
            local okw, w = pcall(tex.GetWidth, tex)
            local okh, h = pcall(tex.GetHeight, tex)
            out[#out + 1] = string.format("  art size %s x %s  coords %s %s %s %s", F(okw and w), F(okh and h), F(l), F(r), F(t), F(b))
            out[#out + 1] = "  art: " .. RegionLine(tex)
        end
        local frame = FramesOf(unit)[1]
        if frame then
            local health, mana = BarsOf(unit, frame)
            out[#out + 1] = "  health bar: " .. RegionLine(health)
            out[#out + 1] = "  mana bar: " .. RegionLine(mana)
        end
        if BH.PortraitList then
            out[#out + 1] = "  portrait up " .. F(BH._portraitUp[unit] or 0)
            local list = BH.PortraitList(unit) or {}
            for i = 1, 6 do
                if list[i] then out[#out + 1] = "  portrait part " .. i .. ": " .. RegionLine(list[i]) end
            end
        end
        if st then
            for _, name in ipairs(PIECES) do
                if st.pieces[name] then out[#out + 1] = "  piece " .. name .. ": " .. RegionLine(st.pieces[name]) end
            end
            if st.fill then out[#out + 1] = "  gap fill: " .. RegionLine(st.fill) end
        end
    end
    return out
end

-- 2.42.4: the portrait moves with the ring, so it stays centred on the box: the portrait and its
-- mask, the level number (Easy Frames' level circle is anchored to it), the level skull, the
-- elite / rare dragon (player: Easy Frames' own). Each keeps its anchors; their y offsets move up.
-- A region anchored to another region of the list follows it and is not moved itself. Easy Frames
-- placing one again (a loading screen, the dragon option) becomes the new base.
local function Path(root, ...)
    local o = root
    for i = 1, select("#", ...) do
        if type(o) ~= "table" then return nil end
        o = o[select(i, ...)]
    end
    return o
end
local PORTRAIT = {
    player = function()
        local dragon
        local P = EF.modules.Player
        if P and P.GetDragonTexture then dragon = P:GetDragonTexture() end
        return {
            Path(PlayerFrame, "PlayerFrameContainer", "PlayerPortrait"),
            Path(PlayerFrame, "PlayerFrameContainer", "PlayerPortraitMask"),
            rawget(_G, "PlayerLevelText"),
            dragon,
        }
    end,
}
for _, unit in ipairs({ "target", "focus" }) do
    PORTRAIT[unit] = function()
        local f = (unit == "target") and TargetFrame or FocusFrame
        return {
            Path(f, "TargetFrameContainer", "Portrait"),
            Path(f, "TargetFrameContainer", "PortraitMask"),
            Path(f, "TargetFrameContent", "TargetFrameContentMain", "LevelText"),
            Path(f, "TargetFrameContent", "TargetFrameContentContextual", "HighLevelTexture"),
            Path(f, "TargetFrameContainer", "BossPortraitFrameTexture"),
        }
    end
end

function BH.PortraitList(unit)
    local ok, list = pcall(function() return PORTRAIT[unit] and PORTRAIT[unit]() end)
    return ok and list or nil
end

local regionBase = setmetatable({}, { __mode = "k" })   -- region -> Easy Frames' / the game's anchors
local regionOurs = setmetatable({}, { __mode = "k" })   -- region -> the anchors we last set

local function ReadPoints(r)
    local okn, n = pcall(r.GetNumPoints, r)
    if not okn or not Num(n) then return nil end
    local pts = {}
    for i = 1, n do
        local ok, p, rel, rp, x, y = pcall(r.GetPoint, r, i)
        if not ok or not p or not Num(x) or not Num(y) then return nil end
        pts[i] = { p, rel, rp, x, y }
    end
    return pts
end

local function SamePoints(a, b)
    if not a or not b or #a ~= #b then return false end
    for i = 1, #a do
        local p, q = a[i], b[i]
        if p[1] ~= q[1] or p[2] ~= q[2] or p[3] ~= q[3] or math.abs(p[4] - q[4]) > 0.01 or math.abs(p[5] - q[5]) > 0.01 then
            return false
        end
    end
    return true
end

local function ShiftRegion(r, up, moving)
    if type(r) ~= "table" or type(r.GetPoint) ~= "function" or type(r.SetPoint) ~= "function" then return end
    local now = ReadPoints(r)
    if not now or #now == 0 then return end
    if not SamePoints(now, regionOurs[r]) then regionBase[r] = now end
    local base = regionBase[r]
    local new = {}
    for i, pt in ipairs(base) do
        local dy = moving[pt[2]] and 0 or up          -- anchored to another moved region: it follows that one
        new[i] = { pt[1], pt[2], pt[3], pt[4], pt[5] + dy }
    end
    pcall(r.ClearAllPoints, r)
    for _, pt in ipairs(new) do pcall(r.SetPoint, r, pt[1], pt[2], pt[3], pt[4], pt[5]) end
    regionOurs[r] = new
end

local portraitUp = {}
BH._portraitUp = portraitUp
function BH.MovePortrait(unit, up)
    local list = PORTRAIT[unit] and PORTRAIT[unit]()
    if not list then return end
    up = up or 0
    if math.abs(up) < 0.01 and not portraitUp[unit] then return end    -- never moved: nothing to put back
    local moving = {}
    for i = 1, 6 do if list[i] then moving[list[i]] = true end end
    for i = 1, 6 do if list[i] then ShiftRegion(list[i], up, moving) end end
    portraitUp[unit] = (math.abs(up) >= 0.01) and up or nil
end

-- dh / dm: how much taller the health / mana bar is than Easy Frames' own (frame units)
function BH.ApplyArt(unit, dh, dm, shift)
    local spec = ART[unit]
    if not spec then return end
    local tex = spec.tex()
    if not (tex and tex.GetTexCoord and tex.GetParent) then return end
    local st = artState[unit]
    if not st or st.tex ~= tex then
        st = { tex = tex, pieces = {} }
        artState[unit] = st
    end
    st.path = spec.path()
    st.ringPath = RING_TEX[unit]
    st.fillParent = spec.frame and spec.frame() or nil
    st.dh, st.dm, st.shift = dh or 0, dm or 0, shift or 0
    local want = math.abs(st.dh) > 0.01 or math.abs(st.dm) > 0.01 or math.abs(st.shift) > 0.01
    if want then
        HookArt(unit, st)
        st.on = true
        Refresh(unit)
    elseif st.on then
        st.on = false
        HidePieces(st)
        SetArtAlpha(st, 1)
    end
end

function BH.ApplyUnit(unit)
    if not Usable() then
        if artState[unit] and artState[unit].on then pcall(BH.ApplyArt, unit, 0, 0) end
        return
    end
    if InCombatLockdown and InCombatLockdown() then
        BH.deferred = true
        return
    end
    local s = DB()[unit]
    if not s then return end
    for _, frame in ipairs(FramesOf(unit)) do
        local health, mana, extras = BarsOf(unit, frame)
        SetBarHeight(health, s.healthBarHeight)
        for _, x in ipairs(extras) do SetBarHeight(x, s.healthBarHeight) end
        SetBarHeight(mana, s.manaBarHeight)
        local dh = (s.healthBarHeight and s.healthBarHeight > 0 and Valid(health) and original[health]) and (s.healthBarHeight - original[health]) or 0
        local dm = (s.manaBarHeight and s.manaBarHeight > 0 and Valid(mana) and original[mana]) and (s.manaBarHeight - original[mana]) or 0
        -- 2.42.4: the health bar grows up (its bottom stays), the mana bar grows down (its top stays);
        -- neither moves otherwise. The portrait moves instead (below).
        if Valid(health) and original[health] and health.GetPoint and health.SetPoint then
            PlaceBar(health, original[health], original[health] + dh, true, 0)
        end
        if Valid(mana) and original[mana] and mana.GetPoint and mana.SetPoint then
            PlaceBar(mana, original[mana], original[mana] + dm, false, 0)
        end
        -- the frame art grows with the bars, and the portrait moves to stay centred on the box
        if ART[unit] then
            -- 2.42.7: plus the user's own nudge (the "Portrait position" slider)
            local up = (dh - dm) / 2 + (tonumber(s.portraitOffset) or 0)
            local ok, err = pcall(BH.ApplyArt, unit, dh, dm, up)
            if not ok then NS.ReportError("Easy Frames frame art", err) end
            ok, err = pcall(BH.MovePortrait, unit, up)
            if not ok then NS.ReportError("Easy Frames frame art", err) end
        end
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
    { "Player", "SetDragon", "player" },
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
                name = "Height of the health and mana bars (Aimbot UI addition). On the Player, Target and Focus "
                    .. "frames the frame's box grows with the bars and the round portrait moves to stay centred on it; "
                    .. "\"Portrait position\" nudges it up or down from there. Pet and Boss frames: the bars only. "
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
            portraitOffset = ART[unit] and {
                type = "range", order = 3.5, name = "Portrait position",
                desc = "Moves the round portrait up (more than 0) or down (less than 0), in pixels, to line it up "
                    .. "with the bars the way you like. 0: centred on the frame's box.",
                min = -20, max = 20, step = 1,
                get = function()
                    local s = DB() and DB()[unit]
                    return s and tonumber(s.portraitOffset) or 0
                end,
                set = function(_, value)
                    local s = DB() and DB()[unit]
                    if not s then return end
                    s.portraitOffset = math.floor((tonumber(value) or 0) + 0.5)
                    BH.ApplyUnit(unit)
                end,
            } or nil,
            reset = {
                type = "execute", order = 4, name = "Easy Frames' heights",
                desc = "Put both bars back to Easy Frames' own heights (and the portrait in its place).",
                func = function()
                    local s = DB() and DB()[unit]
                    if not s then return end
                    s.healthBarHeight, s.manaBarHeight = 0, 0
                    if s.portraitOffset ~= nil then s.portraitOffset = 0 end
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
