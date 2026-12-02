-- WhatTheWhisper -- Game chat events in, conversations out.
--
-- Delivery state is real information, not decoration:
--   * we add an outgoing bubble immediately, marked pending
--   * CHAT_MSG_WHISPER_INFORM is the server echoing the message back, which is
--     the only confirmation the client ever gets -> mark it sent
--   * ERR_CHAT_PLAYER_NOT_FOUND_S means it never arrived -> mark it failed
-- Whispers typed into the default chat frame or sent by another addon are
-- picked up by the same echo, so the thread stays complete either way.

local _, ns = ...
local Compat, CM, PlayerInfo = ns.Compat, ns.ConversationManager, ns.PlayerInfo
local Debug = ns.Debug

local ChatEvents = {}
ns.ChatEvents = ChatEvents

local MSG_STATUS = ns.MSG_STATUS

local frame = CreateFrame("Frame")
local pending = {}
local pendingSweepScheduled = false
local PENDING_TIMEOUT = 12

local myName

--------------------------------------------------------------------------------
-- Pending outgoing messages
--------------------------------------------------------------------------------

function ChatEvents.RegisterPending(id, text, msg)
	pending[#pending + 1] = { id = id, text = text, msg = msg, at = GetTime() }
	if not pendingSweepScheduled then
		pendingSweepScheduled = true
		ns.Anim.After(PENDING_TIMEOUT + 1, ChatEvents.SweepPending)
	end
end

-- Anything still pending after the timeout is one the server never answered, in
-- either direction: no echo, and no "no player named" either. That is not
-- delivery -- "Delivered" is the server's word, not ours -- so it is shown as
-- sent, and a late echo can still upgrade it (see CM.FindPendingOutgoing).
function ChatEvents.SweepPending()
	pendingSweepScheduled = false
	local now = GetTime()
	for i = #pending, 1, -1 do
		local entry = pending[i]
		if now - entry.at > PENDING_TIMEOUT then
			if entry.msg and entry.msg[MSG_STATUS] == ns.SEND_PENDING then
				entry.msg[MSG_STATUS] = ns.SEND_SENT
				local conv = CM.Get(entry.id)
				if conv then ns.Bus.Fire(ns.EV.MESSAGE_UPDATED, conv, entry.msg) end
			end
			table.remove(pending, i)
		end
	end
	if #pending > 0 and not pendingSweepScheduled then
		pendingSweepScheduled = true
		ns.Anim.After(PENDING_TIMEOUT + 1, ChatEvents.SweepPending)
	end
end

local function takePending(id, text)
	for i = 1, #pending do
		local entry = pending[i]
		if entry.id == id and entry.text == text then
			table.remove(pending, i)
			return entry
		end
	end
	return nil
end

-- How long an echo is held back before it counts as proof that somebody is
-- there. The error, when there is one, arrives within a moment of the echo.
local ECHO_GRACE = 1.5

-- Messages the server has just echoed, whose error may still be on its way.
local echoed = {}

local function noteEchoed(id, msg)
	local now = GetTime()
	for i = #echoed, 1, -1 do
		if now - echoed[i].at > ECHO_GRACE then table.remove(echoed, i) end
	end
	if msg then echoed[#echoed + 1] = { id = id, msg = msg, at = now } end
end

local function markFailed(id, msg)
	if not msg then return end
	msg[MSG_STATUS] = ns.SEND_FAILED
	local conv = CM.Get(id)
	if conv then ns.Bus.Fire(ns.EV.MESSAGE_UPDATED, conv, msg) end
end

-- The message one "no player named" line is about, marked as not delivered.
-- First one that was echoed a moment ago: where the client echoes before the
-- error, that is the one being answered, and failing a message still waiting
-- for its own echo instead left that echo with nothing to match -- it was taken
-- for a whisper sent elsewhere and added a second time, as delivered. Otherwise
-- the oldest one waiting: the server answers in the order they were sent.
local function failPendingFor(id)
	local now = GetTime()
	for i = #echoed, 1, -1 do
		local entry = echoed[i]
		if entry.id == id and now - entry.at <= ECHO_GRACE then
			table.remove(echoed, i)
			markFailed(id, entry.msg)
			return true
		end
	end
	for i = 1, #pending do
		local entry = pending[i]
		if entry.id == id then
			table.remove(pending, i)
			markFailed(id, entry.msg)
			return true
		end
	end
	return false
end

--------------------------------------------------------------------------------
-- Helpers
--------------------------------------------------------------------------------

-- Upgrades a pending outgoing message to "sent".
--
-- The in-memory queue is the normal path. After a /reload the queue is empty but
-- the message is already in the stored thread, so the thread itself is checked
-- before adding what would be a duplicate.
local function resolvePending(id, text)
	local conv = CM.Get(id)
	local entry = takePending(id, text)
	if entry and entry.msg then
		entry.msg[MSG_STATUS] = ns.SEND_OK
		noteEchoed(id, entry.msg)
		if conv then ns.Bus.Fire(ns.EV.MESSAGE_UPDATED, conv, entry.msg) end
		return true
	end
	if not conv then return false end
	local index, msg = CM.FindPendingOutgoing(conv, text)
	if index and (Compat.GetServerTime() - (msg[ns.MSG_TS] or 0)) <= 60 then
		CM.UpdateMessageStatus(conv, index, ns.SEND_OK)
		noteEchoed(id, msg)
		return true
	end
	return false
end

-- As a word of its own: a player called Ana is not being talked to by "banana".
local function isMention(text)
	if not myName or not text then return false end
	return ns.Text.ContainsWord(text, myName)
end
ChatEvents.IsMention = isMention

-- Account ids are only stable within a session, so the BattleTag is the durable
-- key. It is cached per account id because a friend who goes offline can stop
-- resolving mid-session, and falling back to the presence name would silently
-- open a second thread for the same person.
local bnKeyCache = {}

-- Who a Battle.net whisper is with, from whatever the client was willing to say.
--
-- The account id arrives beside the text and is sometimes the one thing withheld
-- -- and a withheld value may not be tested for truth, used as a table key, or
-- turned into a string, so it is made readable or discarded before any of that.
-- When it is gone the name is the way back: a Battle.net whisper only comes from
-- somebody on your list, and the list has both.
--
-- Returns nil when neither works. That has to mean "do not know": a thread filed
-- under the wrong person is worse than one that was never opened.
-- The Battle.net account the admissibility check resolved for this event, so the
-- handler files it under the same person the filter decided it could be filed
-- under. Set only for the duration of one handler call.
local admittedBNAccountID

-- Work that happens because a message was stored, rather than in order to store
-- it: a toast, a sound, the window scrolling. None of it can un-store anything,
-- so a failure here is recorded and stepped over -- and, crucially, does not
-- make a replayed message look unstored and get delivered twice.
local function aftermath(label, fn, ...)
	if type(fn) ~= "function" then return end
	ns.Guard(label, fn, ...)
end

-- The account id behind a Battle.net whisper, or nil.
--
-- The id arrives beside the text and is sometimes the one thing withheld -- and
-- a withheld value may not be tested for truth, used as a table key or turned
-- into a string, so it is made readable or discarded before any of that. When it
-- is gone the name is the way back: a Battle.net whisper only comes from
-- somebody on your list, and the list has both.
--
-- nil has to mean "do not know". Everything upstream treats that as a message
-- this addon cannot file, and leaves the player's copy in the chat frame.
function ChatEvents.ResolveBNIdentity(rawSenderID, accountName)
	local bnetAccountID = Compat.ReadableNumber(rawSenderID)
	if bnetAccountID then return bnetAccountID end
	bnetAccountID = Compat.ResolveBNAccountByName(accountName)
	if bnetAccountID then
		Debug.Log("events", "bnet id was withheld; recovered it from %s",
			tostring(accountName))
	end
	return bnetAccountID
end

local function bnIdentity(rawSenderID, accountName)
	local bnetAccountID = admittedBNAccountID
		or ChatEvents.ResolveBNIdentity(rawSenderID, accountName)
	if not bnetAccountID then return nil end

	local cached = bnKeyCache[bnetAccountID]
	if cached then
		return cached.id, cached.name or accountName, cached.tag, bnetAccountID
	end
	local battleTag, name = Compat.GetBNAccountInfoByID(bnetAccountID)
	-- The thread is keyed by what stays theirs. The BattleTag does; the account id
	-- and a name token (Text.IsNameToken) mean somebody else next session, and a
	-- thread keyed by one collected messages from whoever held it at the time.
	-- With neither tag nor plain name there is no honest key, and nil leaves the
	-- message in the chat frame.
	local id = battleTag and ("BN:" .. battleTag)
		or (accountName and accountName ~= "" and not ns.Text.IsNameToken(accountName)
			and ("BN:" .. accountName))
	if not id then return nil end
	local entry = { id = id, name = name or accountName, tag = battleTag }
	if battleTag then bnKeyCache[bnetAccountID] = entry end
	return entry.id, entry.name, entry.tag, bnetAccountID
end

--------------------------------------------------------------------------------
-- Incoming
--------------------------------------------------------------------------------

--------------------------------------------------------------------------------
-- Payloads that cannot be read
--------------------------------------------------------------------------------

-- In arenas, battlegrounds and other restricted content the client delivers chat
-- payloads as secret values rather than strings. Reading one is a hard error
-- that also taints the caller, and the addon was reading every one of them
-- without asking -- which filled the chat frame with errors in an arena and, for
-- a whisper, stopped the message being handled at all.
--
-- Being somewhere restricted is not a fault, so an unreadable payload is not
-- reported as one. It is counted, and `/wtw debug` says how often it happened.
local unreadable = 0
-- Set only while a held message is being put back, so the handlers below store
-- it with the time it was sent instead of the time it was recovered.
local replayTimestamp
-- ...and whether the game was hiding that line when it came back. `false` means
-- "asked, and it was not"; nil means "not a replay".
local replayCensoredLine

function ChatEvents.UnreadableCount()
	return unreadable
end

-- For a system message there is nothing to lose: we read those only to notice
-- "no player named" and friends coming online, and missing one costs nothing.
local function readableOrNil(value)
	local readable = Compat.ReadableText(value)
	if readable == nil and value ~= nil then unreadable = unreadable + 1 end
	return readable
end

-- For a whisper there is everything to lose. If the text cannot be read we
-- cannot store it, and we must not also be the reason it is missing from the
-- chat frame -- so the addon stops suppressing whispers, exactly as it does when
-- it has been erroring, and says so once.
-- The game's own chat filter can hide a line and hand the addon a placeholder.
-- That is moderation, not a restriction on addons, and the most an addon may do
-- is say so and let the player ask. Returns the line to ask about, or nil when
-- there is nothing hidden -- which is almost always.
--
-- On a replayed message the answer was worked out when it was released; asking
-- again could give a different one, because the player may have revealed it in
-- the chat frame in the meantime.
local function censoredLineOf(lineID)
	if replayCensoredLine ~= nil then return replayCensoredLine or nil end
	local line = Compat.ReadableNumber(lineID)
	if line and Compat.IsChatLineCensored(line) then return line end
	return nil
end

local function readableWhisper(value)
	local readable = Compat.ReadableText(value)
	if readable ~= nil then return readable end
	unreadable = unreadable + 1
	Debug.NoteUnreadable()
	return nil
end

-- The spam filter's answer for one whisper, asked by the chat filter and by the
-- handler and remembered per chat line, so the two cannot disagree about a
-- message halfway through being handled -- the handler's own answer changes the
-- thread, and asking again afterwards would see a thread already filtered.
local lastSpam = {}
local function isSpam(id, text, lineID)
	local line = Compat.ReadableNumber(lineID)
	if line and lastSpam.line == line then return lastSpam.value, lastSpam.reason end
	local value, reason = ns.SpamFilter.ShouldFilter(id, text)
	if line then lastSpam.line, lastSpam.value, lastSpam.reason = line, value, reason end
	return value, reason
end

local function onWhisper(text, sender, _, _, _, flags, _, _, _, _, lineID, guid)
	text, sender, guid = readableWhisper(text), readableOrNil(sender), readableOrNil(guid)
	if text == nil or sender == nil or sender == "" then return end
	local censoredLine = censoredLineOf(lineID)
	local id = Compat.NormalizeName(sender)
	local filtered, reason = isSpam(id, text, lineID)
	PlayerInfo.Observe(id, guid)
	local info = PlayerInfo.Get(id)

	local conv = CM.GetOrCreate(id, { class = info and info.class })
	if info then
		conv.class = info.class or conv.class
		conv.level = info.level or conv.level
		conv.faction = info.faction or conv.faction
	end

	local kind = ns.MSG_WHISPER
	flags = Compat.ReadableText(flags)
	if flags == "GM" or flags == "DEV" then kind = ns.MSG_SYSTEM end

	-- They just wrote, so they are online. This is the only presence source
	-- that exists for somebody who is neither a friend nor a guildmate, and it
	-- was being thrown away -- which is why the status dot was almost never
	-- drawn for anybody.
	PlayerInfo.NoteActivity(id)

	-- The commit. Everything above is working out where it goes; this is the
	-- line that means the message exists.
	local msg = CM.AddMessage(id, ns.DIR_IN, text, kind, replayTimestamp, nil,
		{ censoredLine = censoredLine, chatLine = Compat.ReadableNumber(lineID),
			filtered = filtered or nil, request = reason == "request" or nil })
	if not msg then return false end
	Debug.Log("events", "whisper in from %s (%d bytes)%s", id, #(text or ""),
		filtered and ", filtered" or "")
	-- A filtered whisper interrupts nothing, the Reply key included.
	if filtered then return true end
	ChatEvents.NoteIncoming(id)

	-- ...and everything below is what happens because it exists. Guarded on its
	-- own so a toast that throws cannot un-store a stored message: a replayed
	-- one would otherwise be retried and land twice.
	aftermath("Notifications.OnIncoming", ns.Notifications.OnIncoming, conv, msg,
		isMention(text))
	return true
end

local function noteEchoPresence(id)
	-- Whatever the server said about this name before is over: they have just
	-- accepted a whisper. If the error does follow, it sets this again.
	local conv = CM.Get(id)
	if conv then conv.notFound = nil end
	-- One that was held back says they were there then, not that they are now.
	if replayTimestamp then return end
	ns.Anim.After(ECHO_GRACE, function()
		local current = CM.Get(id)
		if current and current.notFound then return end
		PlayerInfo.NoteActivity(id)
		-- Nothing contradicted the echo, so they are online: a safe moment to say
		-- hello. Any earlier, and a hello to somebody offline is a second "no
		-- player named" in the chat frame.
		if ns.Comm then ns.Comm.Hello(id) end
	end)
end

local function onWhisperInform(text, target, _, _, _, _, _, _, _, _, _, guid)
	text, target, guid = readableWhisper(text), readableOrNil(target), readableOrNil(guid)
	if text == nil or target == nil then return end
	if target == "" then return end
	local id = Compat.NormalizeName(target)
	PlayerInfo.Observe(id, guid)
	-- The server echoing a whisper back is the server confirming it had
	-- somebody to give it to -- but on some clients the "no player named" error
	-- follows the echo, so it is only believed once nothing contradicted it.
	noteEchoPresence(id)

	if resolvePending(id, text) then
		-- Matching an echo to a message already on screen is a commit too: the
		-- model changed, and replaying it would mark the same message twice.
		Debug.Log("dedupe", "inform matched a pending message to %s", id)
		return true
	end

	-- Sent from the default chat frame or another addon: adopt it.
	Debug.Log("dedupe", "adopting foreign outgoing whisper to %s", id)
	local msg = CM.AddMessage(id, ns.DIR_OUT, text, ns.MSG_WHISPER, replayTimestamp,
		ns.SEND_OK)
	if not msg then return false end
	noteEchoed(id, msg)
	if ns.Setting("messages.openOnSend") then
		aftermath("UI.EnsureConversationOpen", ns.UI.EnsureConversationOpen, id, true)
	end
	return true
end

local function onBNWhisper(text, accountName, _, _, _, _, _, _, _, _, _, _, bnSenderID)
	text, accountName = readableWhisper(text), readableOrNil(accountName)
	if text == nil then return end
	local id, name, tag, accountID = bnIdentity(bnSenderID, accountName)
	if not id then
		-- Readable text, unknowable account. Counted and left where it is rather
		-- than filed under a guess; the chat frame still has it.
		unreadable = unreadable + 1
		Debug.Log("events", "a bnet whisper arrived with no usable identity")
		return
	end
	local conv = CM.GetOrCreate(id, {
		name = name or accountName, battleTag = tag, bnetAccountID = accountID,
	})
	conv.bnetAccountID = accountID
	local msg = CM.AddMessage(id, ns.DIR_IN, text, ns.MSG_BNET, replayTimestamp)
	if not msg then return false end
	Debug.Log("events", "bnet whisper in on %s", id)
	ChatEvents.NoteIncoming(id)
	aftermath("Notifications.OnIncoming", ns.Notifications.OnIncoming, conv, msg,
		isMention(text))
	return true
end

local function onBNWhisperInform(text, accountName, _, _, _, _, _, _, _, _, _, _, bnSenderID)
	text, accountName = readableWhisper(text), readableOrNil(accountName)
	if text == nil then return end
	local id = select(1, bnIdentity(bnSenderID, accountName))
	if not id then
		unreadable = unreadable + 1
		Debug.Log("events", "a bnet echo arrived with no usable identity")
		return
	end
	if resolvePending(id, text) then
		Debug.Log("dedupe", "bnet inform matched a pending message on %s", id)
		return true
	end
	Debug.Log("dedupe", "adopting foreign outgoing bnet whisper on %s", id)
	return CM.AddMessage(id, ns.DIR_OUT, text, ns.MSG_BNET, replayTimestamp,
		ns.SEND_OK) ~= nil
end

-- The target's away/busy auto-reply. Shown inside the thread, where it belongs.
local function onAutoReply(kind)
	return function(text, sender, _, _, _, _, _, _, _, _, _, guid)
		text, sender, guid = readableWhisper(text), readableOrNil(sender), readableOrNil(guid)
		if text == nil or sender == nil or sender == "" then return end
		local id = Compat.NormalizeName(sender)
		if not CM.Get(id) then return end
		-- An away message is their client answering, which is as good a proof
		-- that they are online as a typed reply -- and it carries the same GUID,
		-- which is where class and race come from. Both were being dropped.
		PlayerInfo.Observe(id, guid)
		PlayerInfo.NoteActivity(id)
		return CM.AddMessage(id, ns.DIR_IN, text, kind, replayTimestamp) ~= nil
	end
end

--------------------------------------------------------------------------------
-- System messages
--------------------------------------------------------------------------------

local notFoundPattern, friendOnlinePattern, friendOfflinePattern

-- Turns one of the client's own format strings into a Lua pattern that reads
-- the name back out of it. Built from the constant rather than hard coded, so
-- it works in every locale the game ships -- and returns nil when the constant
-- is missing, which is how a client without it ends up simply not using it.
local function toPattern(template)
	if type(template) ~= "string" then return nil end
	local escaped = template:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1")
	local pattern, captures = escaped:gsub("%%%%s", "(.-)")
	if captures == 0 then return nil end
	return "^" .. pattern .. "$"
end

local function buildSystemPatterns()
	notFoundPattern = toPattern(_G.ERR_CHAT_PLAYER_NOT_FOUND_S)
	friendOnlinePattern = toPattern(_G.ERR_FRIEND_ONLINE_SS)
	friendOfflinePattern = toPattern(_G.ERR_FRIEND_OFFLINE_S)
end

-- How far back an error is allowed to reach. The server answers within a second
-- or two; anything older than this belongs to a different attempt.
local NOT_FOUND_WINDOW = 30

-- "X has come online" / "X has gone offline". The client announces these for
-- friends and guildmates, and they are the only presence updates that arrive
-- without being asked for, so the status dot follows them live.
local function onFriendPresence(text)
	if not text then return end
	local name, online
	if friendOnlinePattern then
		local first, second = text:match(friendOnlinePattern)
		if first then name, online = second or first, true end
	end
	if not name and friendOfflinePattern then
		local only = text:match(friendOfflinePattern)
		if only then name, online = only, false end
	end
	if not name or name == "" then return end
	-- The online form carries the name inside a player link.
	name = ns.Text.StripColors((name:gsub("|H.-|h", ""):gsub("|h", "")))
	name = name:gsub("^%[", ""):gsub("%]$", "")
	if name == "" then return end
	local id = Compat.PlayerID(name)
	if not id or not CM.Get(id) then return end
	PlayerInfo.Set(id, { online = online, presenceSource = "friend" })
	Debug.Log("events", "%s is now %s", id, online and "online" or "offline")
end

-- The ways a client wraps a name in quotes: straight, typographic, German
-- low-high, and guillemets.
local QUOTE_PAIRS = {
	{ "'", "'" }, { '"', '"' },
	{ "\226\128\152", "\226\128\153" },
	{ "\226\128\158", "\226\128\156" },
	{ "\194\171", "\194\187" },
}

-- Whether one thread has a whisper of ours the server could still be answering.
local function hasRecentOutgoing(conv)
	local list = conv.messages
	if not list then return false end
	local now = Compat.GetServerTime()
	for i = #list, math.max(1, #list - 20), -1 do
		local m = list[i]
		if m and m[ns.MSG_DIR] == ns.DIR_OUT and m[MSG_STATUS] ~= ns.SEND_FAILED
			and (now - (m[ns.MSG_TS] or 0)) <= NOT_FOUND_WINDOW then
			return true
		end
	end
	return false
end

-- The thread a "player not found" line is about, found by what the line says
-- rather than by matching the client's constant.
--
-- The constant is what the client formats the line from, and it is the first
-- thing that should be tried -- but a line the client words differently from
-- the constant (this happened: "Spieler 'X' ist nicht auffindbar.") must not be
-- the difference between "not delivered" and a green tick. So: a system line,
-- naming in quotes somebody we whispered within the last moments, is the
-- server's answer to that whisper. Exactly one thread, or nothing: guessing
-- between two would fail the wrong one.
local function threadNamedInQuotes(text)
	local found
	for _, conv in pairs(CM.All()) do
		if not conv.isBN and hasRecentOutgoing(conv) then
			local wire = Compat.WireName(conv.id)
			local short = Compat.ShortName(conv.id)
			for _, name in ipairs({ wire, short }) do
				for _, pair in ipairs(QUOTE_PAIRS) do
					if text:find(pair[1] .. name .. pair[2], 1, true) then
						if found and found ~= conv then return nil end
						found = conv
					end
				end
			end
		end
	end
	return found
end

local function onSystem(text)
	text = readableOrNil(text)
	if text == nil then return end
	onFriendPresence(text)
	local id, conv
	local name = notFoundPattern and text:match(notFoundPattern)
	if name then
		name = name:gsub("^['\"]", ""):gsub("['\"%.]$", "")
		id = Compat.PlayerID(name)
		if not id then return end
		conv = CM.Get(id)
	else
		conv = threadNamedInQuotes(text)
		if not conv then return end
		id = conv.id
		Debug.Log("events", "system line read as 'player not found' for %s: %s", id, text)
	end
	if not conv then
		-- The server repeats the name as it was typed, which is the wire name:
		-- no realm for somebody on ours, and not always in the capitals this
		-- addon files them under. If exactly one thread has that name, it is that
		-- one; with two, guessing would fail the wrong thread.
		local wanted = Compat.ShortName(id):lower()
		for convID, candidate in pairs(CM.All()) do
			if not candidate.isBN and Compat.ShortName(convID):lower() == wanted then
				if conv then return end
				conv, id = candidate, convID
			end
		end
		if not conv then return end
	end

	-- Two orderings, both real. On some clients the whisper is echoed back
	-- before the error arrives, which consumes the pending entry and leaves the
	-- bubble marked sent; on others the error is all that comes. So the pending
	-- queue is tried first, and if it has nothing left, the message the echo
	-- already marked as delivered is corrected. Without the second half the
	-- player is shown a perfectly ordinary sent message that never arrived.
	--
	-- Unless it was never about a message: "typing" and "Seen" go to the same
	-- name, and one sent to somebody who has just logged off gets the same
	-- answer. Their last message did arrive, and must not be marked otherwise.
	if not failPendingFor(id) and not (ns.Comm and ns.Comm.SentRecently(id)) then
		CM.FailLastOutgoing(conv, NOT_FOUND_WINDOW)
	end
	if ns.Comm then ns.Comm.NoteGone(id) end

	Debug.Log("events", "server reports no player named %s", id)
	conv.notFound = true
	PlayerInfo.Set(id, { online = false, presenceSource = "message" })
	ns.Bus.Fire(ns.EV.CONVERSATION_UPDATED, conv)
end

--------------------------------------------------------------------------------
-- Starting a whisper from the default chat box
--------------------------------------------------------------------------------

-- Opens the thread the player is about to write in, without stealing their
-- keystrokes: the default chat box keeps focus, so typing and pressing Enter
-- works exactly as it did. This only puts the conversation on screen.
function ChatEvents.OnComposeWhisper(target)
	local db = ns.db
	if not db or not db.profile or not db.profile.enabled then return end
	if not ns.Setting("messages.openOnCompose") then return end
	if not target or target == "" then return end

	local id = Compat.PlayerID(target)
	Debug.Log("events", "composing a whisper to %s", id)
	CM.GetOrCreate(id)
	ns.UI.Show()
	CM.Select(id)
	ns.UI.EnsureConversationOpen(id, false)
end

--------------------------------------------------------------------------------
-- Chat frame suppression
--------------------------------------------------------------------------------

-- Can this event be consumed, and how?
--
-- One answer, asked in two places that must never disagree: the chat filter,
-- which decides whether to take the message out of the chat frame, and the
-- dispatcher, which decides what to do with it. The invariant the whole design
-- rests on is that a message is never both missing from here and hidden from
-- there, and the only way to guarantee that is for the same function to decide.
--
--   "store"  the handler can take it now, so the chat frame need not keep it
--   "hold"   it will be put aside and replayed, so the chat frame must keep it
--            until it comes back -- that copy is the only one there is
--   "pass"   it cannot be consumed at all, so the chat frame keeps it. Full stop
--
-- Every field of a chat event is one of three things:
--
--   REQUIRED   the message is not a message without it. Arg 1 is the text and
--              arg 2 is the other person -- the sender on an incoming whisper,
--              the target on the server's echo of an outgoing one.
--   OPTIONAL   fills something in. Arg 12 is the sender's GUID, which colours a
--              name by class. Withheld, it is dropped and the message handled
--              now: holding a whisper back over the decoration would trade the
--              message for the trimmings.
--   UNUSED     everything else. Never read, so never a problem.
--
-- Battle.net is the case that does not fit that pattern. Arg 13 is the account
-- id, and it is the only thing that says whose conversation this is. It is not
-- required, because it can be recovered from the account name beside it -- but
-- when neither works there is no honest answer, and "pass" is the only safe one.
--
-- CHAT_MSG_SYSTEM is absent entirely: those are read only to notice "no player
-- named" and friends coming online, and one missed costs nothing.
local ARG_TEXT, ARG_WHO, ARG_LINE, ARG_BNET = 1, 2, 11, 13
local REQUIRED = {
	CHAT_MSG_WHISPER = true,
	CHAT_MSG_WHISPER_INFORM = true,
	CHAT_MSG_BN_WHISPER = true,
	CHAT_MSG_BN_WHISPER_INFORM = true,
	CHAT_MSG_AFK = true,
	CHAT_MSG_DND = true,
}
local IS_BNET = {
	CHAT_MSG_BN_WHISPER = true,
	CHAT_MSG_BN_WHISPER_INFORM = true,
}
-- These two are only ever added to a conversation that already exists, so an
-- away message from a stranger is one the addon will not store.
local NEEDS_EXISTING = {
	CHAT_MSG_AFK = true,
	CHAT_MSG_DND = true,
}

local ADMIT_STORE, ADMIT_HOLD, ADMIT_PASS = "store", "hold", "pass"
-- A whisper from somebody the player blocked: neither kept nor shown.
local ADMIT_DROP = "drop"

-- The filter and the dispatcher can be called in either order for the same
-- message, and resolving a Battle.net account walks the friends list -- which
-- can change between the two calls. Remembering the last answer keeps them from
-- disagreeing about a message that is halfway through being handled.
local lastAdmission = {}

local function decide(event, ...)
	-- No contract here means nothing to check: the system and roster events read
	-- their own payload and decide for themselves. They are not in the chat
	-- filter either, so this answer only ever reaches the dispatcher.
	if not REQUIRED[event] then return ADMIT_STORE end

	-- 1. Anything the client is withholding that we cannot do without. Asked
	--    before a single one of them has been compared, tested or concatenated.
	local line = Compat.ReadableNumber((select(ARG_LINE, ...)))
	if Compat.IsSecretValue((select(ARG_TEXT, ...)))
		or Compat.IsSecretValue((select(ARG_WHO, ...))) then
		-- Recoverable only if there is a line id to ask the client about later.
		return line and ADMIT_HOLD or ADMIT_PASS
	end

	-- 2. Present, and actually usable. A nil sender, an empty one, or a number
	--    where a name should be is not something this addon can file anywhere.
	local text = Compat.ReadableText((select(ARG_TEXT, ...)))
	if text == nil or text == "" then return ADMIT_PASS end
	local who = Compat.ReadableText((select(ARG_WHO, ...)))
	if who == nil or who == "" then return ADMIT_PASS end

	-- 3. Battle.net: an identity, or nothing.
	if IS_BNET[event] then
		local accountID = ns.ChatEvents.ResolveBNIdentity((select(ARG_BNET, ...)), who)
		if not accountID then return ADMIT_PASS end
		-- ...and a thread it can be filed under. Admitted without one, the copy in
		-- the chat frame was hidden and the handler then had nowhere to put it.
		if not bnIdentity(accountID, who) then return ADMIT_PASS end
		return ADMIT_STORE, accountID
	end

	-- 4. Somebody blocked. Only their whispers to the player: what the player
	--    sends them is still the player's own.
	if event == "CHAT_MSG_WHISPER" and ns.SpamFilter.IsBlocked(Compat.NormalizeName(who)) then
		return ADMIT_DROP
	end

	-- 5. An away message only ever joins a conversation that already exists.
	if NEEDS_EXISTING[event] and not CM.Get(Compat.NormalizeName(who)) then
		return ADMIT_PASS
	end

	return ADMIT_STORE
end

-- The same decision, asked afresh. A held message is reconstructed piece by
-- piece as the client gets round to answering, so each attempt is a different
-- occasion with different arguments: the memo below exists to keep the filter
-- and the live dispatcher agreeing about one event, and reusing it here would
-- answer a question about the message as it arrived rather than as it is now.
function ChatEvents.Reconsider(event, ...)
	return decide(event, ...)
end

-- The answer, memoised per chat line so both callers see the same one.
function ChatEvents.Admit(event, ...)
	local line = Compat.ReadableNumber((select(ARG_LINE, ...)))
	local key = line and (event .. ":" .. line) or nil
	if key and lastAdmission.key == key then
		return lastAdmission.mode, lastAdmission.detail
	end
	local mode, detail = decide(event, ...)
	if key then
		lastAdmission.key, lastAdmission.mode, lastAdmission.detail = key, mode, detail
	end
	return mode, detail
end

local function shouldHide()
	local db = ns.db
	if not db or not db.profile then return false end
	if not db.profile.enabled then return false end
	-- Failsafe: if the addon has been erroring, it stops taking whispers out of
	-- the chat frame. Better a duplicate than a message the player never sees.
	if ns.Debug.IsDegraded() then return false end
	return ns.Setting("messages.hideFromChatFrame")
end

-- The client passes the frame and the event before the payload.
--
-- Only a message this addon will definitely have is taken out of the chat frame.
-- Anything it is merely holding, and anything it cannot use at all, stays where
-- the player can read it -- which for a held message is the only copy there is,
-- and for an unusable one is the only copy there will ever be.
local function suppressFilter(_, event, ...)
	local mode = ChatEvents.Admit(event, ...)
	if mode == ADMIT_DROP then
		-- Out of the chat frame too, behind the same safeguards as hiding at all.
		local db = ns.db
		return db and db.profile and db.profile.enabled and not ns.Debug.IsDegraded() or false
	end
	if mode ~= ADMIT_STORE then return false end
	if shouldHide() then return true end
	-- Whispers are staying in the chat window, but not the ones the spam
	-- filter caught: the addon keeps those in their thread, so this is the
	-- one copy the player can do without. Same safeguards as hiding at all.
	if event ~= "CHAT_MSG_WHISPER" then return false end
	local db = ns.db
	if not db or not db.profile or not db.profile.enabled or ns.Debug.IsDegraded() then
		return false
	end
	local text, sender = ...
	text, sender = Compat.ReadableText(text), Compat.ReadableText(sender)
	if not text or not sender or sender == "" then return false end
	return isSpam(Compat.NormalizeName(sender), text, (select(11, ...)))
end

--------------------------------------------------------------------------------
-- Replying
--------------------------------------------------------------------------------

-- Who the Reply key should answer, as far as the game cannot know it.
--
-- The game records a whisperer as the reply target only once its chat frame
-- has shown the whisper, so a whisper this addon took out of the chat frame is
-- one the Reply key knows nothing about. The two are kept in order with one
-- counter: the last whisper the chat frame never saw, and the last one it did.
-- Only when the hidden one is the newer does the game's own answer need
-- correcting; otherwise it already has the right person.
local INCOMING = { CHAT_MSG_WHISPER = true, CHAT_MSG_BN_WHISPER = true }
local sequence = 0
local hiddenReply = { id = nil, seq = 0 }
local chatReplySeq = 0

local function noteChatKept()
	sequence = sequence + 1
	chatReplySeq = sequence
end

-- Called once a whisper to the player is stored. A replayed one is a whisper
-- the chat frame kept the whole time it was held, so the game already has it.
function ChatEvents.NoteIncoming(id)
	if replayTimestamp ~= nil then return end
	if ns.Comm then ns.Comm.OnWhisperFrom(id) end
	if shouldHide() then
		sequence = sequence + 1
		hiddenReply.id, hiddenReply.seq = id, sequence
	else
		noteChatKept()
	end
end

-- The conversation the Reply key belongs to, or nil when the game's own reply
-- target is already the right one.
function ChatEvents.ReplyTarget()
	if not hiddenReply.id or hiddenReply.seq <= chatReplySeq then return nil end
	if not CM.Get(hiddenReply.id) then return nil end
	return hiddenReply.id
end

-- The Reply key, or "/r " in a chat box. The answer goes into the thread, in
-- the messenger or the conversation's own window: taking the keyboard is also
-- what closes the game's box, which deactivates itself when it loses focus
-- with nothing typed in it.
function ChatEvents.OnReply()
	local db = ns.db
	if not db or not db.profile or not db.profile.enabled then return end
	-- Chat the client is withholding was never hidden here, so the game's
	-- target is the right one; and there is nothing to type into anyway.
	if Compat.InChatMessagingLockdown() then return end
	local id = ChatEvents.ReplyTarget()
	if not id then return end
	Debug.Log("events", "reply goes to %s, whose whisper the chat frame never showed", id)
	ns.UI.Reply(id)
end

--------------------------------------------------------------------------------
-- Event plumbing
--------------------------------------------------------------------------------

local handlers = {
	CHAT_MSG_WHISPER = onWhisper,
	CHAT_MSG_WHISPER_INFORM = onWhisperInform,
	CHAT_MSG_BN_WHISPER = onBNWhisper,
	CHAT_MSG_BN_WHISPER_INFORM = onBNWhisperInform,
	CHAT_MSG_AFK = onAutoReply(ns.MSG_AFK),
	CHAT_MSG_DND = onAutoReply(ns.MSG_DND),
	CHAT_MSG_SYSTEM = onSystem,
}

-- The guild crest on the Guild and Officer threads needs the tabard, which the
-- client may only have once the first roster is in: redraw then, once, and
-- whenever the guild itself changes.
local crestDrawn = false
local function redrawCrest()
	ns.Bus.Fire(ns.EV.PLAYER_INFO_UPDATED, nil)
end

local rosterHandlers = {
	GUILD_ROSTER_UPDATE = function()
		PlayerInfo.ScanGuild()
		if not crestDrawn then
			crestDrawn = true
			redrawCrest()
		end
	end,
	-- The event carries a unit and is not only about the player: it also comes
	-- for other units whose guild changed. Only the player's own guild is the
	-- crest, and each redraw refreshes the whole list.
	PLAYER_GUILD_UPDATE = function(unit)
		if unit ~= nil and unit ~= "player" then return end
		redrawCrest()
	end,
	FRIENDLIST_UPDATE = function() PlayerInfo.ScanFriends() end,
	WHO_LIST_UPDATE = function() PlayerInfo.HandleWhoResults() end,
	BN_FRIEND_INFO_CHANGED = function()
		-- A friend may have arrived on the list since a thread last asked who it is.
		CM.ForgetBNNames()
		PlayerInfo.CheckBNZones()
		ns.Bus.Fire(ns.EV.PLAYER_INFO_UPDATED, nil)
	end,
}

-- A Battle.net friend logged in. Its own path, ahead of the message routing,
-- because it needs the account id the event carries.
local function onBNOnline(accountID)
	local tag = accountID and Compat.GetBNAccountInfoByID(accountID)
	if tag and PlayerInfo.IsWatched("BN:" .. tag) then
		ns.Bus.Fire(ns.EV.PLAYER_CAME_ONLINE, "BN:" .. tag)
	end
	ns.Bus.Fire(ns.EV.PLAYER_INFO_UPDATED, nil)
end

frame:SetScript("OnEvent", function(_, event, ...)
	if event == "BN_FRIEND_ACCOUNT_ONLINE" then
		ns.Guard(event, onBNOnline, ...)
		return
	end
	local db = ns.db
	if not db or not db.profile.enabled then
		-- Roster bookkeeping still runs; message routing does not. A whisper
		-- that arrives now is the chat frame's, and so is the reply to it.
		if INCOMING[event] then noteChatKept() end
		local roster = rosterHandlers[event]
		if roster then ns.Guard(event, roster) end
		return
	end
	local handler = handlers[event] or rosterHandlers[event]
	if not handler then return end

	-- The same decision the chat filter made, from the same function, so the two
	-- cannot disagree about whether this message is anyone's to keep.
	local mode, identity = ChatEvents.Admit(event, ...)

	-- Held or left alone, a whisper to the player stays in the chat frame, and
	-- the game's Reply key learns about it the ordinary way.
	if mode == ADMIT_DROP then
		Debug.Log("events", "%s from a blocked player dropped", event)
		return
	end
	if INCOMING[event] and mode ~= ADMIT_STORE then noteChatKept() end

	if mode == ADMIT_HOLD then
		-- Put aside with its chat line id, and back the moment the client will
		-- answer for that line. This is what makes a whisper sent to you in an
		-- arena end up in its thread instead of only in the chat frame.
		unreadable = unreadable + 1
		if ns.Deferred.Hold(event, ...) then
			Debug.NoteWithheld()
		else
			Debug.NoteUnreadable()
		end
		return
	end

	if mode ~= ADMIT_STORE then
		-- Nothing to file it under. The chat frame was told to keep it, which is
		-- the whole reason declining here is safe.
		unreadable = unreadable + 1
		Debug.Log("events", "%s cannot be filed anywhere; left in the chat frame",
			event)
		return
	end

	admittedBNAccountID = identity
	ns.Guard(event, handler, ...)
	admittedBNAccountID = nil
end)

-- How a message that was put aside gets back in. `args` is the original event's
-- arguments with the three the client withheld filled in from the chat line,
-- and `args.timestamp` is when it actually arrived rather than when we caught
-- up -- a thread that reorders itself after an arena is worse than one that was
-- briefly behind.
-- Returns whether the message was actually committed to the model -- stored, or
-- matched to one already there. Not whether the handler ran without throwing:
-- a handler that threw on its way to AddMessage stored nothing, and treating
-- that as delivered throws the message away.
local function replay(event, args, identity)
	local handler = handlers[event]
	if not handler then return false end
	replayTimestamp = args.timestamp
	replayCensoredLine = args.censored and args.lineID or false
	admittedBNAccountID = identity
	local ran, committed = pcall(handler, unpack(args, 1, 20))
	replayTimestamp, replayCensoredLine, admittedBNAccountID = nil, nil, nil
	if not ran then
		ns.SoftError("Deferred." .. event, committed)
		return false
	end
	return committed == true
end

function ChatEvents.Init()
	myName = Compat.PlayerName()
	buildSystemPatterns()
	ns.Deferred.SetDispatcher(replay)

	for event in pairs(handlers) do
		if not Compat.RegisterEventSafe(frame, event) then
			ns.SoftError("ChatEvents", "event unavailable: " .. event)
		else
			Debug.Log("compat", "registered %s", event)
		end
	end
	for event in pairs(rosterHandlers) do
		Compat.RegisterEventSafe(frame, event)
	end
	Compat.RegisterEventSafe(frame, "BN_FRIEND_ACCOUNT_ONLINE")

	-- Typing "/w Thrall" in the default chat box means the player is about to
	-- write to somebody, which is exactly the moment the thread should be in
	-- front of them -- before the message is sent, not after.
	if not Compat.HookWhisperCompose(ChatEvents.OnComposeWhisper) then
		Debug.Log("compat", "chat compose hook unavailable on this client")
	end
	if not Compat.HookReply(ChatEvents.OnReply) then
		Debug.Log("compat", "reply hook unavailable on this client")
	end
	if not Compat.HookInsertLink(function(link) ns.Composer.InsertLink(link) end) then
		Debug.Log("compat", "link insertion hook unavailable on this client")
	end

	-- Registered once; the filter itself checks the setting so toggling it never
	-- has to add or remove filters (which is where double-registration bugs live).
	Compat.AddMessageEventFilter("CHAT_MSG_WHISPER", suppressFilter)
	Compat.AddMessageEventFilter("CHAT_MSG_WHISPER_INFORM", suppressFilter)
	if Compat.hasBattleNet then
		Compat.AddMessageEventFilter("CHAT_MSG_BN_WHISPER", suppressFilter)
		Compat.AddMessageEventFilter("CHAT_MSG_BN_WHISPER_INFORM", suppressFilter)
	end

	Compat.RequestGuildRoster()
end

function ChatEvents.Shutdown()
	frame:UnregisterAllEvents()
	Compat.RemoveMessageEventFilter("CHAT_MSG_WHISPER", suppressFilter)
	Compat.RemoveMessageEventFilter("CHAT_MSG_WHISPER_INFORM", suppressFilter)
	Compat.RemoveMessageEventFilter("CHAT_MSG_BN_WHISPER", suppressFilter)
	Compat.RemoveMessageEventFilter("CHAT_MSG_BN_WHISPER_INFORM", suppressFilter)
end
