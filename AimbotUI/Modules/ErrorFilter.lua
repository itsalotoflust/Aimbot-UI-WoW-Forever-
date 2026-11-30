--[[
  Aimbot UI - Error Filter
  Drops the recurring scrambled iMorph errors before BugGrabber / BugSack (or the game's own
  error window) ever see them. Every other error passes through untouched.

  How: the game has one error handler (geterrorhandler / seterrorhandler). BugGrabber installs
  its handler when it loads; Aimbot UI loads after it and puts a small handler in front that
  passes everything on to whatever handler was there before, except iMorph's errors.
  Nothing of BugGrabber is read or changed (it is All Rights Reserved).

  What counts as an iMorph error: the error comes from code with an empty name, which the game
  prints as  [string ""]:LINE:  (or  []:LINE:). iMorph runs its scrambled code that way; addons
  that load code normally have a file name or a code snippet there instead. Only errors where
  that empty-name location is the place the error happened are dropped.
]]

local ADDON_NAME, NS = ...

local M = {
    name = "Error Filter",
    group = "QoL",
    desc = "Hides the recurring scrambled \"[string \"\"]\" errors that come from iMorph, so BugSack "
        .. "stops counting and announcing them. Real errors from other addons still show.",
    defaults = {
        enabled = true,
    },
}
NS.RegisterModule("errfilter", M)

local IsSecret = NS.IsSecret

M.stats = {
    hidden = 0, passed = 0, lastHidden = nil, lastHiddenAt = nil,
    installed = false, installs = 0, refused = false, lostTo = nil,
    handlerErrors = 0,
}

local function Enabled()
    -- before saved settings load (very early errors) the default applies: on
    local db = NS.db and NS.db.mod and NS.db.mod.errfilter
    if not db then return true end
    return db.enabled and true or false
end

-- Is this an iMorph error? Only the message's own location is looked at.
local function IsIMorphError(msg)
    if type(msg) ~= "string" or IsSecret(msg) then return false end
    if msg:find('^%[string ""%]:%d+:') then return true end
    if msg:find('^%[%]:%d+:') then return true end
    return false
end
M.IsIMorphError = IsIMorphError

local previous            -- the handler that was installed before ours (BugGrabber's, normally)
local ours                -- our handler

local function Handler(msg, ...)
    local okCheck, drop = pcall(function() return Enabled() and IsIMorphError(msg) end)
    if not okCheck then
        M.stats.handlerErrors = M.stats.handlerErrors + 1
        drop = false
    end
    if drop then
        M.stats.hidden = M.stats.hidden + 1
        M.stats.lastHidden = msg
        M.stats.lastHiddenAt = GetTime and GetTime() or 0
        return
    end
    M.stats.passed = M.stats.passed + 1
    if previous then return previous(msg, ...) end
end
ours = Handler

local function Install()
    if not geterrorhandler or not seterrorhandler then
        M.stats.refused = "the game has no error-handler functions"
        return false
    end
    local current = geterrorhandler()
    if current == ours then
        M.stats.installed = true
        return true
    end
    previous = current
    pcall(seterrorhandler, ours)
    if geterrorhandler() == ours then
        M.stats.installed = true
        M.stats.installs = M.stats.installs + 1
        M.stats.refused = false
        return true
    end
    -- something won't let another handler in front of it
    previous = nil
    M.stats.installed = false
    M.stats.refused = "another addon keeps the error handler to itself"
    return false
end
M._Install = Install

-- Install as soon as this file loads, so errors while other addons load are filtered too.
Install()

-- If another addon later puts its own handler in place, step in front of it again (a few times
-- at most, so two addons never fight over it forever).
local MAX_REINSTALLS = 5
local function Check()
    if not geterrorhandler then return end
    if geterrorhandler() ~= ours then
        M.stats.lostTo = "replaced after Aimbot UI loaded"
        if M.stats.installs <= MAX_REINSTALLS then Install() else M.stats.installed = false end
    end
end
M._Check = Check

function M:Init()
    NS.On("PLAYER_LOGIN", function() Check() end)
    NS.On("PLAYER_ENTERING_WORLD", function()
        Check()
        if C_Timer then C_Timer.After(5, Check) end
    end)
end

function M:Apply()
    -- Turning the module off doesn't remove the handler (that could undo someone else's);
    -- it simply passes every error on.
    Check()
end

function M:Diagnose()
    local P = NS.Print
    local st = M.stats
    -- check right now, not just what happened at login
    local okG, cur = pcall(geterrorhandler)
    local frontNow = okG and cur == ours
    if not frontNow and st.installed then
        st.installed = false
        st.lostTo = "another addon took the error handler back after Aimbot UI stepped in front"
    end
    if st.installed then
        P("  in front of the error handler: |cff55ff55yes|r" .. (st.installs > 1 and ("  (stepped back in " .. (st.installs - 1) .. "x)") or ""))
    else
        P("  in front of the error handler: |cffff5555no|r  " .. tostring(st.refused or st.lostTo or "?"))
    end
    P(string.format("  iMorph errors hidden: %d   other errors passed on: %d%s", st.hidden, st.passed,
        st.handlerErrors > 0 and ("   filter hiccups: " .. st.handlerErrors) or ""))
    if st.lastHidden then
        local short = st.lastHidden:gsub("\n.*", "")
        if #short > 140 then short = short:sub(1, 140) .. "..." end
        P("  last hidden: " .. short)
    end
end

function M.Build(page)
    page:Section("iMorph errors")
    page:Note("iMorph runs scrambled code that keeps throwing errors like  [string \"\"]:1: ... (execution tainted "
        .. "by 'SomeAddon')  - the addon named there only touched the game first; the error is iMorph's and "
        .. "can't be fixed from outside. With this on, those errors are dropped before BugSack or the game's "
        .. "error window sees them. Errors from every other addon still show as normal.")
    page:Note("/aimbot diag shows how many were hidden and the last one.")
end
