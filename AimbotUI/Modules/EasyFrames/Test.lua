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

local ipairs = ipairs
local math_max = math.max
local math_min = math.min
local math_random = math.random
local tonumber = tonumber
local CreateFrame = CreateFrame
local wipe = wipe

EasyFrames.Test = EasyFrames.Test or {}

local Test = EasyFrames.Test

Test.State = Test.State or {
    enabled = false,
    buffs = {},
    debuffs = {},
}

local TEST_AURA_SPELL_IDS = {
    17,
    66,
    467,
    1459,
    1022,
    2825,
    5277,
    6940,
    12042,
    22812,
    31884,
    32182,
    47536,
    47788,
    61336,
    86659,
    102342,
    104773,
    114030,
    116849,
}

function Test:CreateAura(auraInstanceID, spellId, isBuff)
    local spellInfo = C_Spell and C_Spell.GetSpellInfo and C_Spell.GetSpellInfo(spellId)
    local name = spellInfo and spellInfo.name or ("Test Aura " .. auraInstanceID)
    local icon = spellInfo and (spellInfo.iconID or spellInfo.originalIconID) or 136243
    local duration = math_random(30, 360)

    return {
        auraInstanceID = auraInstanceID,
        name = name,
        icon = icon,
        applications = math_random(0, 5),
        duration = duration,
        expirationTime = GetTime() + duration,
        sourceUnit = "player",
        canApplyAura = true,
        isBossAura = false,
        isFromPlayerOrPlayerPet = true,
        spellId = spellId,
        isHelpful = isBuff,
        isHarmful = not isBuff,
        debuffType = isBuff and nil or ({ "Magic", "Curse", "Disease", "Poison", nil })[math_random(1, 5)],
    }
end

function Test:BuildAuraList(count, isBuff, startId)
    local list = {}

    for i = 1, count do
        local spellId = TEST_AURA_SPELL_IDS[((i - 1) % #TEST_AURA_SPELL_IDS) + 1]
        list[#list + 1] = self:CreateAura(startId + i, spellId, isBuff)
    end

    return list
end

function Test:EnableAuras(buffCount, debuffCount)
    buffCount = tonumber(buffCount)
    debuffCount = tonumber(debuffCount)

    buffCount = math_min(math_max(1, buffCount or math_random(1, 40)), 40)
    debuffCount = math_min(math_max(1, debuffCount or math_random(1, 40)), 40)

    self.State.enabled = true
    self.State.buffs = self:BuildAuraList(buffCount, true, 100000)
    self.State.debuffs = self:BuildAuraList(debuffCount, false, 200000)

    if TargetFrame and TargetFrame.unit then
        TargetFrame:UpdateAuras()
    end

    print(string.format("|cff0cbd0cEasy Frames|r test auras: buffs=%d, debuffs=%d", buffCount, debuffCount))
end

function Test:DisableAuras()
    self.State.enabled = false
    wipe(self.State.buffs)
    wipe(self.State.debuffs)

    if TargetFrame then
        self:HideAuraFrames(TargetFrame)
    end

    if TargetFrame and TargetFrame.unit then
        TargetFrame:UpdateAuras()
    end

    print("|cff0cbd0cEasy Frames|r test auras cleared")
end

function Test:EnsureAuraFrame(selfFrame, index, size)
    EasyFrames.S(selfFrame).EasyFramesTestAuraFrames = EasyFrames.S(selfFrame).EasyFramesTestAuraFrames or {}

    local frame = EasyFrames.S(selfFrame).EasyFramesTestAuraFrames[index]
    if not frame then
        frame = CreateFrame("Button", nil, selfFrame)
        frame:Hide()
        EasyFrames.S(selfFrame).EasyFramesTestAuraFrames[index] = frame
    end

    frame:SetSize(size, size)

    if not frame.Icon then
        frame.Icon = frame:CreateTexture(nil, "ARTWORK")
        frame.Icon:SetAllPoints()
        frame.Icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    end

    if not frame.Count then
        frame.Count = frame:CreateFontString(nil, "OVERLAY", "NumberFontNormal")
        frame.Count:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 1, 0)
        frame.Count:SetJustifyH("RIGHT")
    end

    if not frame.Border then
        frame.Border = frame:CreateTexture(nil, "OVERLAY")
        frame.Border:SetTexture("Interface\\Buttons\\UI-ActionButton-Border")
        frame.Border:SetBlendMode("ADD")
        frame.Border:SetAlpha(0.9)
        frame.Border:SetPoint("TOPLEFT", frame, "TOPLEFT", -6, 6)
        frame.Border:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 6, -6)
        frame.Border:Hide()
    end

    return frame
end

function Test:HideAuraFrames(selfFrame)
    if not selfFrame or not EasyFrames.S(selfFrame).EasyFramesTestAuraFrames then
        return
    end

    for _, frame in ipairs(EasyFrames.S(selfFrame).EasyFramesTestAuraFrames) do
        frame:Hide()
    end
end

function Test:CollectAuras(selfFrame, auraList, startIndex, size)
    local frames = {}
    startIndex = startIndex or 1

    if not selfFrame or selfFrame.unit ~= "target" or not auraList then
        return frames
    end

    for index, aura in ipairs(auraList) do
        local frame = self:EnsureAuraFrame(selfFrame, startIndex + index - 1, size)
        local color = aura.debuffType and DebuffTypeColor and DebuffTypeColor[aura.debuffType]

        frame.auraInstanceID = aura.auraInstanceID
        frame.Icon:SetTexture(aura.icon)

        if aura.applications and aura.applications > 1 then
            frame.Count:SetText(aura.applications)
            frame.Count:Show()
        else
            frame.Count:SetText("")
            frame.Count:Hide()
        end

        if aura.isHarmful then
            local borderColor = color or (DebuffTypeColor and DebuffTypeColor.Magic) or { r = 1, g = 0, b = 0 }
            frame.Border:SetVertexColor(borderColor.r, borderColor.g, borderColor.b)
            frame.Border:Show()
        else
            frame.Border:Hide()
        end

        frame:Show()
        frames[#frames + 1] = { frame = frame, aura = aura }
    end

    return frames
end
