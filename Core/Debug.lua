-- WhatTheWhisper -- Developer logging and the failsafe health guard.
--
-- Two jobs that belong together: recording what the addon did, and noticing when
-- it has gone wrong often enough that it should stop standing between the player
-- and their whispers.

local _, ns = ...

local Debug = {}
ns.Debug = Debug

local format, tostring = string.format, tostring

Debug.CATEGORIES = {
	events = "events", dedupe = "dedupe", history = "history",
	pool = "pool", compat = "compat", ui = "ui",
}

local COLOURS = {
	events = "|cff7AA2FF", dedupe = "|cffE8B84B", history = "|cff3FBF7F",
	pool = "|cffA07AFF", compat = "|cffE5484D", ui = "|cff8696A0",
}

local ring = {}
local ringSize = 0
local RING_LIMIT = 200

function Debug.IsEnabled()
	return ns.Setting("advanced.debug") and true or false
end

-- Records into a small ring buffer always, prints only when debug is on. The
-- buffer means /wtw diag can show what happened just before a problem even if
-- debug was off at the time.
function Debug.Log(category, message, ...)
	local text = select("#", ...) > 0 and format(message, ...) or message
	ringSize = ringSize + 1
	ring[(ringSize - 1) % RING_LIMIT + 1] = format("[%s] %s", category, text)
	if not Debug.IsEnabled() then return end
	local colour = COLOURS[category] or "|cffA7B0BE"
	ns.Print(format("%s%s|r %s", colour, category, text))
end

function Debug.Recent(count)
	count = math.min(count or 20, RING_LIMIT, ringSize)
	local out = {}
	for i = ringSize - count + 1, ringSize do
		out[#out + 1] = ring[(i - 1) % RING_LIMIT + 1]
	end
	return out
end

function Debug.Toggle(enabled)
	if enabled == nil then enabled = not Debug.IsEnabled() end
	local store = ns.db and ns.db.profile and ns.db.profile.advanced
	if not store then return Debug.IsEnabled() end
	store.debug = enabled and true or false
	return store.debug
end

--------------------------------------------------------------------------------
-- Failsafe
--------------------------------------------------------------------------------

-- Whispers are the player's, not the addon's. If something in here is
-- repeatedly failing we must not also be the reason those whispers are missing
-- from the chat frame, so past a threshold the addon stops suppressing them and
-- says so once.
local ERROR_LIMIT = 12

local errorCount = 0
local degraded = false
local withheldAnnounced = false
local announced = false

-- Degraded because a payload could not be read, as opposed to because the addon
-- kept erroring. That one is a fact about where the player is standing, so it
-- ends when they stop standing there; the error count is a fault in the addon and
-- stays until the player asks for a fresh start.
local unreadableDegraded = false
local lastUnreadableAt = 0
-- Quiet time required after the last unreadable payload before it counts as over,
-- for the case where the client was not reporting a chat lockdown at the time.
local UNREADABLE_RECOVERY_SECONDS = 30

function Debug.IsDegraded()
	if degraded then return true end
	if not unreadableDegraded then return false end
	local Compat = ns.Compat
	if (Compat and Compat.InChatMessagingLockdown())
		or GetTime() - lastUnreadableAt < UNREADABLE_RECOVERY_SECONDS then
		return true
	end
	-- Chat is readable again: whispers go back to being taken out of the chat
	-- frame, and the next restricted stretch is announced afresh.
	unreadableDegraded = false
	announced = false
	return false
end

function Debug.ErrorCount()
	return errorCount
end

function Debug.NoteError(context, err)
	errorCount = errorCount + 1
	Debug.Log("events", "error in %s: %s", tostring(context), tostring(err))
	if degraded or errorCount < ERROR_LIMIT then return end
	degraded = true
	if not announced then
		announced = true
		local L = ns.L
		ns.Print(L["Something went wrong repeatedly, so whispers are being shown in the chat frame again. /wtw debug for details."])
	end
end

-- A message the client would not let us read, but whose chat line it will
-- answer for later. Said once per session: it is a fact about where the player
-- is standing, not a fault, and it stops being true when they leave.
function Debug.NoteWithheld()
	Debug.Log("events", "a whisper was withheld here; held until chat comes back")
	if withheldAnnounced then return end
	withheldAnnounced = true
	ns.Print(ns.L["Whispers here cannot be read by addons yet. They are in the chat frame, and will appear here when you leave."])
end

-- A payload the client would not let us read and will not answer for either.
-- Nothing to wait for, so the chat frame stays the only copy.
function Debug.NoteUnreadable()
	Debug.Log("events", "a chat payload could not be read; restricted content")
	unreadableDegraded = true
	lastUnreadableAt = GetTime()
	if degraded or announced then return end
	announced = true
	ns.Print(ns.L["Whispers here cannot be read by addons, so they are being shown in the chat frame instead."])
end

-- Called when the player explicitly asks for a fresh start.
function Debug.ClearDegraded()
	errorCount = 0
	degraded = false
	unreadableDegraded = false
	announced = false
	withheldAnnounced = false
end
