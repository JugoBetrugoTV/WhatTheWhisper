-- WhatTheWhisper -- The conversation model.
--
-- One thread per player. This module owns the data; the UI only reads it and
-- listens for the bus events fired here.

local _, ns = ...
local Compat, History, PlayerInfo = ns.Compat, ns.History, ns.PlayerInfo

local CM = {}
ns.ConversationManager = CM

local MSG_TS, MSG_DIR, MSG_TEXT, MSG_STATUS =
	ns.MSG_TS, ns.MSG_DIR, ns.MSG_TEXT, ns.MSG_STATUS

local conversations = {}
local orderCache = {}
local orderDirty = true
local selectedID

-- How long the same refusal stays quiet after it has been said once. A player
-- who cannot send presses Enter again, and again -- that is what people do --
-- and repeating the explanation once per press fills the chat frame with the
-- addon's own voice at the exact moment the addon is being unhelpful.
local REFUSAL_QUIET_SECONDS = 30
local lastRefusalAt
local totalUnread = 0

local sort, wipe = table.sort, wipe

--------------------------------------------------------------------------------
-- Creation
--------------------------------------------------------------------------------

-- A Battle.net name token is only good for the session it was handed out in, so
-- it is never what a thread is called on disk; see Text.IsNameToken. Anything
-- else is a name that can be kept.
local function durable(value)
	if type(value) ~= "string" or value == "" or ns.Text.IsNameToken(value) then return nil end
	return value
end

-- What a Battle.net thread is called before the client has said whose it is, or
-- when it never does (a friend since removed): the BattleTag's name, which is
-- theirs and nobody else's, without the number.
local function bnFallbackName(battleTag)
	if not battleTag then return ns.L["Battle.net friend"] end
	return battleTag:match("^(.-)#%d+$") or battleTag
end

local function newConversation(id, opts)
	opts = opts or {}
	local isBN = Compat.IsBattleNet(id)
	local isGroup = ns.GroupChat.IsGroupID(id)
	-- Threads used to be keyed by a token when the BattleTag was missing. Those
	-- keys say nothing about who the thread is with, so they are not read as a tag.
	local tagFromID = isBN and durable((id:gsub("^BN:", ""))) or nil
	local battleTag = durable(opts.battleTag) or tagFromID
	local conv = {
		id           = id,
		isBN         = isBN,
		-- A party, guild or channel thread: many people, no one to whisper.
		isGroup      = isGroup or nil,
		name         = durable(opts.name)
			or (isGroup and ns.GroupChat.Label(id))
			or (isBN and bnFallbackName(battleTag) or Compat.ShortName(id)),
		-- This session's token for their name, when that is all the client gave.
		-- Never saved.
		liveName     = isBN and ns.Text.IsNameToken(opts.name) and opts.name or nil,
		fullName     = not isBN and not isGroup and id or nil,
		realm        = not isBN and not isGroup and Compat.RealmOf(id) or nil,
		battleTag    = battleTag,
		bnetAccountID = opts.bnetAccountID,
		class        = opts.class,
		level        = opts.level,
		faction      = opts.faction,
		messages     = nil,
		record       = nil,
		unread       = 0,
		lastActivity = 0,
		pinned       = false,
		muted        = false,
		draft        = "",
		lastSoundAt  = 0,
		scrollPinned = true,
		scrollOffset = 0,
		open         = false,   -- has a tab / popout
		poppedOut    = false,
	}

	local rec = History.IsPersistent() and History.GetRecord(id, true) or nil
	if rec then
		conv.record = rec
		conv.messages = rec.msgs
		-- Older versions saved Battle.net names as tokens. Read back in a later
		-- session, a token draws whichever friend holds its number now, which is
		-- how a thread came to wear somebody else's name.
		conv.battleTag = durable(rec.bt) or conv.battleTag
		conv.name = durable(rec.n) or durable(opts.name)
			or (isBN and bnFallbackName(conv.battleTag))
			or conv.name
		conv.class = rec.c or conv.class
		conv.level = rec.lv or conv.level
		conv.faction = rec.f or conv.faction
		conv.lastActivity = rec.t or 0
		conv.unread = rec.u or 0
		conv.pinned = rec.p and true or false
		conv.muted = rec.m and true or false
		conv.filtered = rec.fl and true or false
		conv.request = conv.filtered and rec.rq and true or nil
		conv.notSpam = rec.ns and true or false
		-- Half a message, left in the box when the game was closed or reloaded.
		if type(rec.dr) == "string" then conv.draft = rec.dr end
	else
		conv.messages = {}
	end

	if conv.class then
		PlayerInfo.Set(id, { class = conv.class, level = conv.level })
	end
	return conv
end

function CM.Get(id)
	return conversations[id]
end

function CM.GetOrCreate(id, opts)
	if not id then return nil end
	local conv = conversations[id]
	if conv then
		if opts then
			if opts.class and not conv.class then conv.class = opts.class end
			if opts.bnetAccountID then conv.bnetAccountID = opts.bnetAccountID end
			if opts.name and conv.isBN then
				if ns.Text.IsNameToken(opts.name) then
					conv.liveName = opts.name
				elseif opts.name ~= "" then
					conv.name = opts.name
				end
			end
		end
		return conv
	end
	conv = newConversation(id, opts)
	conversations[id] = conv
	totalUnread = totalUnread + conv.unread
	orderDirty = true
	ns.Debug.Log("events", "conversation created: %s", tostring(id))
	ns.Bus.Fire(ns.EV.CONVERSATION_ADDED, conv)
	return conv
end

function CM.All()
	return conversations
end

function CM.Count()
	local n = 0
	for _ in pairs(conversations) do n = n + 1 end
	return n
end

--------------------------------------------------------------------------------
-- Loading persisted threads at login
--------------------------------------------------------------------------------

function CM.LoadPersisted()
	local records = History.AllRecords()
	if not records then return end
	for id, rec in pairs(records) do
		if type(rec) == "table" and rec.msgs then
			local conv = CM.GetOrCreate(id)
			-- unread counts do not survive a session: you have seen them by now
			if conv.unread > 0 then
				totalUnread = totalUnread - conv.unread
				conv.unread = 0
				if conv.record then conv.record.u = nil end
			end
			-- A chat line id means nothing in a new session. The fact that a
			-- message is hidden is kept; the way to ask about it is not, so the
			-- reveal is simply not offered for anything from before the reload.
			for i = 1, #rec.msgs do
				local msg = rec.msgs[i]
				if type(msg) == "table" then
					msg[ns.MSG_LINE] = nil
					-- Nobody is waiting for this one's answer any more. "Sent" is
					-- what is known about it; a late echo can still upgrade it.
					if msg[MSG_STATUS] == ns.SEND_PENDING then msg[MSG_STATUS] = ns.SEND_SENT end
				end
			end
		end
	end
	orderDirty = true
	ns.Debug.Log("history", "loaded %d persisted conversations", CM.Count())
	ns.Bus.Fire(ns.EV.UNREAD_CHANGED, totalUnread)
end

--------------------------------------------------------------------------------
-- Ordering
--------------------------------------------------------------------------------

local function compare(a, b)
	if a.pinned ~= b.pinned then return a.pinned end
	-- Group chats after the people, before the quiet end of the list.
	if (a.filtered or false) == (b.filtered or false) and (a.isGroup or false) ~= (b.isGroup or false) then
		return not a.isGroup
	end
	-- Filtered threads go to the bottom, where they are there if wanted and
	-- out of the way if not.
	if (a.filtered or false) ~= (b.filtered or false) then return not a.filtered end
	-- Among those, a request from a stranger is above the spam: it may well be
	-- somebody worth answering.
	if (a.request or false) ~= (b.request or false) then return a.request or false end
	if a.lastActivity ~= b.lastActivity then return a.lastActivity > b.lastActivity end
	return a.name < b.name
end

-- Sorted list: pinned first, then most recent activity. Rebuilt lazily, so a
-- burst of ten messages costs one sort, not ten.
function CM.Ordered()
	if orderDirty then
		wipe(orderCache)
		for _, conv in pairs(conversations) do
			orderCache[#orderCache + 1] = conv
		end
		sort(orderCache, compare)
		orderDirty = false
	end
	return orderCache
end

function CM.Invalidate()
	orderDirty = true
end

--------------------------------------------------------------------------------
-- Messages
--------------------------------------------------------------------------------

-- What a message reads as, which is not always what was stored.
--
-- The game's own chat filter can hide a line. The addon has the placeholder the
-- client handed over, not the words, and it is not the addon's business to work
-- around somebody else's moderation -- so the message says plainly that it is
-- hidden, and offers the player the one thing the client allows: asking for it.
--
-- Once the player has asked, the client answers for that line and the real text
-- takes its place, so this checks rather than caches.
function CM.MessageText(msg)
	if not msg then return "" end
	-- The durable flag alone, never the chat line. An id that has gone stale
	-- must not turn a hidden message back into the placeholder the client handed
	-- over, which is what the player would then read as the message.
	if msg[ns.MSG_CENSORED] then
		return ns.L["Message hidden by the game's chat filter."]
	end
	return msg[MSG_TEXT] or ""
end

-- Whether there is still something to ask the client about. False after a
-- reload, when the id is meaningless, and false once the line has aged out.
function CM.CanReveal(msg)
	if not msg or not msg[ns.MSG_CENSORED] then return false end
	local line = msg[ns.MSG_LINE]
	if type(line) ~= "number" then return false end
	if Compat.IsValidChatLine(line) == false then return false end
	return Compat.IsChatLineCensored(line)
end

-- The player asked to see one. Only ever from a click: revealing a line somebody
-- chose to filter is their decision, not ours, and the client enforces that too.
--
-- Returns true only when real text actually arrived. Asking and getting nothing
-- back leaves the message hidden, because the alternative is showing the raw
-- placeholder as though it were what they wrote.
function CM.RevealMessage(conv, msg)
	if not CM.CanReveal(msg) then return false end
	local line = msg[ns.MSG_LINE]
	Compat.UncensorChatLine(line)

	-- UncensorChatLine says nothing about whether it worked, so the client is
	-- asked again rather than taken on trust. A line the client still calls
	-- censored has not been revealed, whatever text it hands over -- and that
	-- text is the placeholder, which must never be promoted into the durable
	-- record as though it were what somebody wrote.
	if Compat.IsChatLineCensored(line) then
		ns.Debug.Log("events", "chat line %d is still censored after asking", line)
		return false
	end

	local text = Compat.GetChatLine(line)
	if not text or text == "" then
		ns.Debug.Log("events", "uncensoring chat line %d gave nothing back", line)
		return false
	end
	msg[MSG_TEXT] = text
	msg[ns.MSG_CENSORED] = nil
	msg[ns.MSG_LINE] = nil
	CM.InvalidatePreview(msg)
	if conv then ns.Bus.Fire(ns.EV.CONVERSATION_UPDATED, conv) end
	return true
end

-- The client's chat line behind each message that arrived this session. The
-- line is what a report is filed against, and it means nothing after a reload,
-- so it is kept beside the message rather than in it: nothing here reaches the
-- saved variables, and a message that goes away takes its entry with it.
local chatLines = setmetatable({}, { __mode = "k" })

function CM.ChatLineOf(msg)
	return msg and chatLines[msg] or nil
end

-- Whether a message can be reported through the game's own menu: one somebody
-- sent the player this session, from a character -- Blizzard's chat link for a
-- Battle.net whisper carries no line to report -- on a line the client still
-- has, and one the client itself says it would take a report for.
function CM.CanReport(conv, msg)
	if not conv or not msg or msg[ns.MSG_DIR] ~= ns.DIR_IN then return false end
	if conv.isBN or Compat.IsBattleNet(conv.id) then return false end
	local line = chatLines[msg]
	if type(line) ~= "number" then return false end
	if Compat.IsValidChatLine(line) == false then return false end
	return Compat.CanReportChatLine(line)
end

-- The newest message in a thread that can be reported, or nil.
function CM.LatestReportable(conv)
	local messages = conv and conv.messages
	if not messages then return nil end
	for i = #messages, 1, -1 do
		if CM.CanReport(conv, messages[i]) then return messages[i] end
	end
	return nil
end

function CM.AddMessage(id, direction, text, kind, timestamp, status, opts)
	local conv = CM.GetOrCreate(id, opts)
	if not conv then return nil end

	local msg = { timestamp or Compat.GetServerTime(), direction, text, kind or ns.MSG_WHISPER }
	if status then msg[MSG_STATUS] = status end
	if opts and opts.chatLine then chatLines[msg] = opts.chatLine end
	-- Only for a line the game's own filter is hiding: that it is hidden, which
	-- outlives the session, and which line to ask about, which does not.
	if opts and opts.censoredLine then
		msg[ns.MSG_CENSORED] = true
		msg[ns.MSG_LINE] = opts.censoredLine
	end
	if opts and type(opts.reply) == "table" then msg[ns.MSG_REPLY] = opts.reply end
	if opts and type(opts.sender) == "string" then msg[ns.MSG_SENDER] = opts.sender end

	-- A whisper the spam filter caught marks its whole thread. The message is
	-- kept like any other; the thread just stops asking for attention.
	if opts and opts.filtered and not conv.filtered then
		conv.filtered = true
		conv.request = opts.request and true or nil
		if conv.record then
			conv.record.fl = true
			conv.record.rq = conv.request
		end
	end

	History.Append(conv, msg)

	-- Never backwards: a message held back during an arena comes in stamped with
	-- when it was sent, which can be before the newest one already here.
	conv.lastActivity = math.max(conv.lastActivity or 0, msg[MSG_TS])
	orderDirty = true

	if direction == ns.DIR_IN then
		-- They wrote, so they exist and they are online: whatever the server
		-- said about the name earlier is stale.
		conv.notFound = nil
		if not conv.filtered and not (opts and opts.quiet) and
			(selectedID ~= id or not ns.UI or not ns.UI.IsConversationVisible(id)) then
			conv.unread = conv.unread + 1
			totalUnread = totalUnread + 1
			ns.Bus.Fire(ns.EV.UNREAD_CHANGED, totalUnread)
		end
	end

	if conv.record then History.WriteMeta(conv) end

	ns.Bus.Fire(ns.EV.MESSAGE_ADDED, conv, msg, #conv.messages)
	ns.Bus.Fire(ns.EV.CONVERSATION_UPDATED, conv)
	return msg, #conv.messages
end

function CM.UpdateMessageStatus(conv, index, status)
	local msg = conv and conv.messages[index]
	if not msg then return end
	if msg[MSG_STATUS] == status then return end
	msg[MSG_STATUS] = status
	ns.Bus.Fire(ns.EV.MESSAGE_UPDATED, conv, msg, index)
end

-- Marks the most recent outgoing message as not delivered.
--
-- The server's "no player named" answer arrives after the client has already
-- echoed the whisper back, so by then the bubble usually says sent. Only ever
-- touching pending messages would leave a delivered-looking bubble for a message
-- nobody received, which is the one thing delivery state exists to prevent.
--
-- Exactly one message is failed per call, because the server sends one error per
-- whisper -- a long message split into parts produces one error for each part.
function CM.FailLastOutgoing(conv, maxAge)
	if not conv then return nil end
	local list = conv.messages
	if not list then return nil end
	local now = Compat.GetServerTime()
	for i = #list, math.max(1, #list - 20), -1 do
		local m = list[i]
		if m and m[MSG_DIR] == ns.DIR_OUT
			and m[MSG_STATUS] ~= ns.SEND_FAILED
			and (now - (m[MSG_TS] or 0)) <= (maxAge or 30) then
			m[MSG_STATUS] = ns.SEND_FAILED
			ns.Bus.Fire(ns.EV.MESSAGE_UPDATED, conv, m, i)
			return m, i
		end
	end
	return nil
end

-- Finds the most recent outgoing message matching `text` that is still pending.
function CM.FindPendingOutgoing(conv, text)
	if not conv then return nil end
	local list = conv.messages
	for i = #list, math.max(1, #list - 12), -1 do
		local m = list[i]
		if m and m[MSG_DIR] == ns.DIR_OUT
			and (m[MSG_STATUS] == ns.SEND_PENDING or m[MSG_STATUS] == ns.SEND_SENT
				or m[MSG_STATUS] == nil)
			and m[MSG_TEXT] == text then
			return i, m
		end
	end
	return nil
end

-- How long a quote may be. It is a reminder of what is being answered, not a
-- second copy of it.
local QUOTE_MAX_CHARS = 90

-- The quote for an answer to `msg` in `conv`: its words as plain text, cut to
-- a line's worth, and the name of whoever said them. nil for something that is
-- no message of anybody's, or one the game's filter is hiding.
function CM.QuoteOf(conv, msg)
	if not conv or type(msg) ~= "table" or msg[ns.MSG_CENSORED] then return nil end
	local Text = ns.Text
	-- Plain words: a link keeps its visible name, colours and pictures go.
	local plain = CM.MessageText(msg) or ""
	plain = Text.StripColors((plain:gsub("|H.-|h(.-)|h", "%1")))
	plain = plain:gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("%s+", " ")
	plain = Text.Trim(plain)
	if plain == "" then return nil end
	if Text.Len(plain) > QUOTE_MAX_CHARS then
		plain = Text.Sub(plain, 1, QUOTE_MAX_CHARS - 1) .. "\226\128\166"
	end
	-- In a group chat it is whoever said it, not the name of the chat.
	local sender = msg[ns.MSG_SENDER]
	local who
	if msg[ns.MSG_DIR] == ns.DIR_OUT then
		who = ns.L["You"]
	elseif conv.isGroup and type(sender) == "string" then
		who = Compat.ShortName(sender)
	else
		who = CM.DisplayName(conv)
	end
	return { t = plain, n = who }
end

-- The reactions on a message, as a table with m (yours) and t (theirs), or nil.
function CM.ReactionsOf(msg)
	local r = type(msg) == "table" and msg[ns.MSG_REACT]
	if type(r) ~= "table" then return nil end
	local Comm = ns.Comm
	local mine = type(r.m) == "string" and Comm.IsReaction(r.m) and r.m or nil
	local theirs = type(r.t) == "string" and Comm.IsReaction(r.t) and r.t or nil
	if not mine and not theirs then return nil end
	return { m = mine, t = theirs }
end

-- side: "m" for the player's, "t" for theirs; name nil takes it away.
function CM.SetReaction(conv, msg, side, name)
	if not conv or type(msg) ~= "table" then return end
	local r = type(msg[ns.MSG_REACT]) == "table" and msg[ns.MSG_REACT] or {}
	if r[side] == name then return end
	r[side] = name
	msg[ns.MSG_REACT] = (r.m or r.t) and r or nil
	ns.Bus.Fire(ns.EV.MESSAGE_UPDATED, conv, msg)
end

-- The quote a message carries, if it is one this version can draw.
function CM.ReplyOf(msg)
	local reply = type(msg) == "table" and msg[ns.MSG_REPLY]
	if type(reply) ~= "table" or type(reply.t) ~= "string" or reply.t == "" then return nil end
	return reply
end

function CM.LastMessage(conv)
	local list = conv.messages
	return list[#list]
end

--------------------------------------------------------------------------------
-- Read state
--------------------------------------------------------------------------------

-- `opening` is the thread being read by being opened, as opposed to marked read
-- from a menu: only then is there a place for the "New messages" line to go.
function CM.MarkRead(id, opening)
	local conv = conversations[id]
	if not conv or conv.unread == 0 then return end
	-- Where the unread run began. Read once by the view that shows the thread
	-- (see CM.TakeUnreadMarker); never saved.
	if opening then
		local list = conv.messages
		conv.unreadMarker = list[#list - conv.unread + 1] or conv.unreadMarker
	end
	totalUnread = totalUnread - conv.unread
	if totalUnread < 0 then totalUnread = 0 end
	conv.unread = 0
	if conv.record then conv.record.u = nil end
	ns.Bus.Fire(ns.EV.CONVERSATION_UPDATED, conv)
	ns.Bus.Fire(ns.EV.UNREAD_CHANGED, totalUnread)
	if ns.Comm then ns.Comm.NoteRead(conv) end
end

function CM.MarkUnread(id)
	local conv = conversations[id]
	if not conv or conv.unread > 0 then return end
	conv.unread = 1
	totalUnread = totalUnread + 1
	if conv.record then conv.record.u = 1 end
	ns.Bus.Fire(ns.EV.CONVERSATION_UPDATED, conv)
	ns.Bus.Fire(ns.EV.UNREAD_CHANGED, totalUnread)
end

function CM.TotalUnread()
	return totalUnread
end

-- The first message the player had not seen when they opened the thread, or nil.
-- Selecting a thread marks it read before any view hears about it, so the place
-- is noted by MarkRead and handed over here, once. With "mark as read when
-- opened" switched off nothing was cleared, and the count still says where.
function CM.TakeUnreadMarker(conv)
	if not conv then return nil end
	local marker = conv.unreadMarker
	conv.unreadMarker = nil
	if not marker and conv.unread > 0 then
		local list = conv.messages
		marker = list[#list - conv.unread + 1]
	end
	-- Only what they wrote: a marker on the player's own message would be telling
	-- them that something they said themselves is new.
	if marker and marker[MSG_DIR] ~= ns.DIR_IN then return nil end
	return marker
end

--------------------------------------------------------------------------------
-- Selection
--------------------------------------------------------------------------------

-- Selecting a thread is the player looking at it, so it clears the unread mark
-- -- unless they have asked it not to. That setting had a checkbox and no
-- effect: the mark was cleared unconditionally, so switching it off did nothing.
local function markReadIfWanted(id)
	if ns.Setting("messages.markReadOnFocus") then CM.MarkRead(id, true) end
end

function CM.Select(id, silent)
	if id and not conversations[id] then return end
	if selectedID == id then
		if id then markReadIfWanted(id) end
		return
	end
	local previous = selectedID
	selectedID = id
	if id then
		markReadIfWanted(id)
		-- Looking at somebody is the moment their dot has to be right: ask the
		-- client, for the people it can answer for, instead of showing what a
		-- message said minutes ago.
		if ns.PlayerInfo then ns.PlayerInfo.Verify(id) end
	end
	ns.Bus.Fire(ns.EV.CONVERSATION_SELECTED, id, previous, silent)
end

function CM.Selected()
	return selectedID and conversations[selectedID] or nil
end

function CM.SelectedID()
	return selectedID
end

--------------------------------------------------------------------------------
-- Flags
--------------------------------------------------------------------------------

function CM.SetPinned(id, pinned)
	local conv = conversations[id]
	if not conv then return end
	conv.pinned = pinned and true or false
	if conv.record then conv.record.p = conv.pinned or nil end
	orderDirty = true
	ns.Bus.Fire(ns.EV.CONVERSATION_UPDATED, conv)
	ns.Bus.Fire(ns.EV.LAYOUT_CHANGED)
end

function CM.SetMuted(id, muted)
	local conv = conversations[id]
	if not conv then return end
	conv.muted = muted and true or false
	if conv.record then conv.record.m = conv.muted or nil end
	ns.Bus.Fire(ns.EV.CONVERSATION_UPDATED, conv)
end

-- The player's own verdict on a thread: "Mark as spam" or "Not spam". Lifting
-- it is also what the filter respects afterwards -- a thread the player said
-- is not spam is known, and is not filtered again for the same words.
function CM.SetFiltered(id, filtered)
	local conv = conversations[id]
	if not conv then return end
	filtered = filtered and true or false
	if conv.filtered == filtered then return end
	conv.filtered = filtered
	-- Let in or marked as spam, it is not waiting for an answer any more.
	conv.request = nil
	if conv.record then
		conv.record.fl = filtered or nil
		conv.record.rq = nil
	end
	if filtered and conv.unread > 0 then
		totalUnread = math.max(0, totalUnread - conv.unread)
		conv.unread = 0
		if conv.record then conv.record.u = nil end
		ns.Bus.Fire(ns.EV.UNREAD_CHANGED, totalUnread)
	end
	conv.notSpam = not filtered
	if conv.record then conv.record.ns = conv.notSpam or nil end
	orderDirty = true
	ns.Bus.Fire(ns.EV.CONVERSATION_UPDATED, conv)
	ns.Bus.Fire(ns.EV.LAYOUT_CHANGED)
end

-- The longest draft that is kept: four whispers' worth. Anything past that is
-- somebody pasting a document, and a document is not something to carry in a
-- saved-variables file between sessions. It is not cut short to fit either --
-- half a message with a link sliced open is worse than none.
local DRAFT_KEEP_BYTES = 1100

function CM.SetDraft(id, text)
	local conv = conversations[id]
	if not conv then return end
	text = text or ""
	conv.draft = text
	if conv.record then
		-- Kept with the thread so that a reload does not lose it. Whitespace on
		-- its own is not a draft.
		local keep = ns.Text.Trim(text) ~= "" and #text <= DRAFT_KEEP_BYTES
		conv.record.dr = keep and text or nil
	end
end

--------------------------------------------------------------------------------
-- Removal
--------------------------------------------------------------------------------

function CM.Remove(id)
	local conv = conversations[id]
	if not conv then return end
	if conv.unread > 0 then
		totalUnread = math.max(0, totalUnread - conv.unread)
		ns.Bus.Fire(ns.EV.UNREAD_CHANGED, totalUnread)
	end
	conversations[id] = nil
	orderDirty = true
	local records = History.AllRecords()
	if records then records[id] = nil end
	if selectedID == id then
		selectedID = nil
		local ordered = CM.Ordered()
		CM.Select(ordered[1] and ordered[1].id or nil)
	end
	ns.Bus.Fire(ns.EV.CONVERSATION_REMOVED, id)
end

--------------------------------------------------------------------------------
-- Sending
--------------------------------------------------------------------------------

-- The client refuses chat sent by an addon in an arena or a rated battleground.
-- What somebody typed stays where it is, because dropping it silently is the one
-- outcome worse than not being able to send it.
--
-- Said out loud the first time and then not again for a while. The refusal is the
-- same every time and the player has already read it; what they need after that
-- is the text still sitting where they left it, which they have.
local function sendingRefused()
	if not Compat.OutgoingChatRestricted() then
		-- Sending works, so the next refusal is news again.
		lastRefusalAt = nil
		return false
	end
	local now = Compat.GetServerTime()
	if not lastRefusalAt or (now - lastRefusalAt) >= REFUSAL_QUIET_SECONDS then
		lastRefusalAt = now
		ns.Print(ns.L["Whispers cannot be sent from here. Use the game's own chat box."])
	end
	return true
end

-- Splits over-long input into whisper-legal chunks, sends each, and records a
-- pending bubble so delivery state can be reconciled from the server's echo.
-- opts.reply: the quote from CM.QuoteOf, carried by the first part only -- the
-- rest of a long message is the same answer continued.
function CM.SendMessage(id, text, opts)
	local conv = CM.GetOrCreate(id)
	if not conv then return false end
	text = ns.Text.Trim(text or "")
	if text == "" then return false end
	if sendingRefused() then return false end
	-- Answering a request is accepting it.
	if conv.request then CM.SetFiltered(id, false) end

	local parts = ns.Text.SplitForSend(text, ns.MAX_MESSAGE_BYTES)
	local sentAny = false

	-- Every attempt starts from a clean slate: they may have logged in since
	-- the last one. If they still are not there, the server says so again.
	conv.notFound = nil
	if not conv.isBN and not conv.isGroup and ns.PlayerInfo then ns.PlayerInfo.Verify(conv.id) end

	for i = 1, #parts do
		local part = parts[i]
		local ok
		if conv.isGroup then
			-- Confirmed by its own echo, which arrives as the group's message; the
			-- pending queue only ends the wait when none comes.
			ok = ns.GroupChat.Send(conv, part)
		elseif conv.isBN then
			local accountID = conv.bnetAccountID or Compat.ResolveBNAccountID(conv.battleTag)
			if accountID then
				conv.bnetAccountID = accountID
				ok = Compat.SendBNWhisper(accountID, part)
			else
				ok = false
			end
		else
			ok = Compat.SendWhisper(conv.id, part)
		end

		local kind = conv.isBN and ns.MSG_BNET or ns.MSG_WHISPER
		if ok then
			sentAny = true
			-- The bubble appears immediately; the server echo upgrades it from
			-- pending to sent, or the "no player named" error marks it failed.
			local msg = CM.AddMessage(conv.id, ns.DIR_OUT, part, kind, nil, ns.SEND_PENDING,
				i == 1 and opts and opts.reply and { reply = opts.reply } or nil)
			ns.ChatEvents.RegisterPending(conv.id, part, msg)
		else
			CM.AddMessage(conv.id, ns.DIR_OUT, part, kind, nil, ns.SEND_FAILED,
				i == 1 and opts and opts.reply and { reply = opts.reply } or nil)
		end
	end

	if sentAny and #parts > 1 then
		ns.Bus.Fire(ns.EV.CONVERSATION_UPDATED, conv)
	end
	return sentAny, #parts
end

-- Only your own message, and only one the server turned down.
function CM.CanResend(msg)
	return msg ~= nil and msg[MSG_DIR] == ns.DIR_OUT and msg[MSG_STATUS] == ns.SEND_FAILED
end

-- Tries a refused message again. It moves to the end of the thread, because that
-- is when it is being said now, and left in place the reply to it would read as
-- coming before it. The old bubble only goes once sending is known to be allowed,
-- so a refusal here cannot lose the text.
-- Takes `msg` out of the thread, found by identity: positions move whenever a
-- message arrives, a table does not. The thread is the saved record's own list,
-- so this is also what reaches the saved history.
local function removeMessage(conv, msg)
	local list = conv.messages
	for i = #list, 1, -1 do
		if list[i] == msg then
			table.remove(list, i)
			orderDirty = true
			ns.Bus.Fire(ns.EV.MESSAGE_REMOVED, conv, msg)
			return true
		end
	end
	return false
end

function CM.ResendMessage(conv, msg)
	if not conv or not CM.CanResend(msg) then return false end
	if sendingRefused() then return false end
	if not removeMessage(conv, msg) then return false end
	-- What it was an answer to goes with it.
	local reply = CM.ReplyOf(msg)
	return CM.SendMessage(conv.id, msg[MSG_TEXT], reply and { reply = reply } or nil)
end

-- Deletes one message from this side of the conversation. Only this side: a
-- whisper that went out has arrived or not, and nothing an addon does reaches
-- the other person's chat.
function CM.DeleteMessage(conv, msg)
	if not conv or not msg then return false end
	if not removeMessage(conv, msg) then return false end
	-- The sidebar previews the newest message, which may be the one just gone.
	ns.Bus.Fire(ns.EV.CONVERSATION_UPDATED, conv)
	return true
end

--------------------------------------------------------------------------------
-- Display name
--------------------------------------------------------------------------------

-- Honours messages.showRealm: never, only for cross-realm players, or always.
-- Computed on render rather than stored, so changing the setting takes effect
-- everywhere at once instead of only for new conversations.
-- A name the player chose for somebody, or nil.
--
-- Display only, and deliberately so: XxlegolasxX-TarrenMill is who the message
-- goes to whatever it says on the thread, and a nickname that quietly changed
-- the recipient would be a nickname that sent a whisper to the wrong person.
function CM.GetAlias(id)
	local db = ns.db
	local aliases = db and db.profile and db.profile.aliases
	local alias = aliases and aliases[id]
	if type(alias) == "string" and alias ~= "" then return alias end
	return nil
end

-- A private note about somebody: what they sold you, which alt they are.
-- Kept beside the nicknames and, like them, never sent to anyone.
function CM.GetNote(id)
	local notes = ns.db and ns.db.profile and ns.db.profile.notes
	local note = notes and notes[id]
	if type(note) == "string" and note ~= "" then return note end
	return nil
end

function CM.SetNote(id, note)
	local store = ns.db and ns.db.profile and ns.db.profile.notes
	if not store or not id then return end
	note = note and ns.Text.Trim(note) or nil
	if note == "" then note = nil end
	if store[id] == note then return end
	store[id] = note
	local conv = CM.Get(id)
	if conv then ns.Bus.Fire(ns.EV.CONVERSATION_UPDATED, conv) end
end

function CM.SetAlias(id, alias)
	-- The real table, not ns.Setting's answer: this one is written to, and
	-- ns.Setting hands back the shipped defaults when the section is gone.
	local store = ns.db and ns.db.profile and ns.db.profile.aliases
	if not store or not id then return end
	alias = alias and ns.Text.Trim(alias) or nil
	if alias == "" then alias = nil end
	if store[id] == alias then return end
	store[id] = alias
	local conv = CM.Get(id)
	if conv then ns.Bus.Fire(ns.EV.CONVERSATION_UPDATED, conv) end
end

-- The icon chosen for a group thread, or nil. A file id or an icon path, as
-- the client's macro icon lists hand them out.
function CM.GetIcon(id)
	local icons = ns.db and ns.db.profile and ns.db.profile.icons
	local icon = icons and icons[id]
	if type(icon) == "number" or (type(icon) == "string" and icon ~= "") then return icon end
	return nil
end

function CM.SetIcon(id, icon)
	local store = ns.db and ns.db.profile and ns.db.profile.icons
	if not store or not id then return end
	if icon == "" then icon = nil end
	if store[id] == icon then return end
	store[id] = icon
	local conv = CM.Get(id)
	if conv then ns.Bus.Fire(ns.EV.CONVERSATION_UPDATED, conv) end
end

-- A Battle.net friend's name for this session: the token the client resolves to
-- their real name, asked for by account id. The id is found from the BattleTag,
-- which is the one thing about them that lasts, so this is right on the first
-- day and every day after. Looked up once per thread, and again only when the
-- friends list changes (CM.ForgetBNNames): the lookup walks the list.
local function bnName(conv)
	if conv.liveName then return conv.liveName end
	if not conv.liveNameTried then
		conv.liveNameTried = true
		local accountID = conv.bnetAccountID or Compat.ResolveBNAccountID(conv.battleTag)
		if accountID then
			conv.bnetAccountID = accountID
			local _, accountName = Compat.GetBNAccountInfoByID(accountID)
			if ns.Text.IsNameToken(accountName) then
				conv.liveName = accountName
				return accountName
			elseif accountName and accountName ~= "" then
				conv.name = accountName
			end
		end
	end
	return conv.name or bnFallbackName(conv.battleTag)
end

-- The friends list changed: a friend who was not on it yet when a thread was
-- drawn may be now. Threads that already have a name for this session keep it.
function CM.ForgetBNNames()
	for _, conv in pairs(conversations) do
		if conv.isBN and not conv.liveName then conv.liveNameTried = nil end
	end
end

-- Their own name, as the settings say to write it, nickname or not.
local function baseName(conv)
	if conv.isBN then return bnName(conv) end
	local base = Compat.ShortName(conv.id)
	-- On Forever the realm is an internal detail the player never sees.
	if not Compat.namesHaveRealms then return base end
	local mode = ns.Setting("messages.showRealm") or "cross"
	if mode == "never" then return base end
	local realm = Compat.RealmOf(conv.id)
	if not realm then return base end
	if mode == "always" then return base .. "-" .. realm end
	if Compat.IsCrossRealm(conv.id) then return base .. "-" .. realm end
	return base
end

-- Who they actually are, for where the nickname is shown on its own. nil when
-- there is no nickname, because then the name already says it.
function CM.RealNameIfAliased(conv)
	if not conv or not CM.GetAlias(conv.id) then return nil end
	if conv.isBN then return conv.battleTag or conv.name end
	return baseName(conv)
end

function CM.DisplayName(conv)
	if not conv then return "" end
	return CM.GetAlias(conv.id) or baseName(conv)
end

-- The name with the nickname, for the places with room for both: the sidebar
-- and the header. How is the player's choice (messages.nicknames):
--   after   "JugoBetrugo aka Jugo"  -- the default
--   before  "Jugo (JugoBetrugo)"    -- the nickname leads, and is what survives
--                                      when the line has to be shortened
--   only    "Jugo"
-- Without a nickname it is just the name.
--
-- `withRealName` asks for a form that names who the whisper really goes to
-- whatever the setting: "only" then reads as "after". The header's tooltip uses
-- it, so that a nickname standing in for somebody completely still leaves one
-- place that says who they are.
function CM.FullDisplayName(conv, withRealName)
	if not conv then return "" end
	local alias = CM.GetAlias(conv.id)
	if not alias then return baseName(conv) end
	local style = ns.Setting("messages.nicknames") or "after"
	if style == "only" then
		if not withRealName then return alias end
		style = "after"
	end
	local real = CM.RealNameIfAliased(conv) or baseName(conv)
	if style == "before" then return ("%s (%s)"):format(alias, real) end
	return ("%s %s %s"):format(real, ns.L["aka"], alias)
end

--------------------------------------------------------------------------------
-- Preview text for the sidebar
--------------------------------------------------------------------------------

local previewCache = setmetatable({}, { __mode = "k" })

-- Forgets one line of the sidebar. Called when a message's text changes under
-- it, which happens exactly once in this addon's life: when the player reveals
-- something the game was hiding.
function CM.InvalidatePreview(msg)
	if msg then previewCache[msg] = nil end
end

function CM.Preview(conv)
	local msg = CM.LastMessage(conv)
	if not msg then return nil end
	local cached = previewCache[msg]
	if cached then return cached, msg[MSG_DIR] end
	-- What the bubble says, not what is stored: a message the game is hiding
	-- reads as hidden in the sidebar too, rather than as the placeholder.
	local text = ns.Text.Strip(CM.MessageText(msg))
	text = text:gsub("%s+", " ")
	-- In a group, whose it was.
	local sender = msg[ns.MSG_SENDER]
	if conv.isGroup and msg[MSG_DIR] == ns.DIR_IN and type(sender) == "string" then
		text = Compat.ShortName(sender) .. ": " .. text
	end
	previewCache[msg] = text
	return text, msg[MSG_DIR]
end
