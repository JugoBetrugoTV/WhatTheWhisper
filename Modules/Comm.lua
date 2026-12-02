-- WhatTheWhisper -- Talking to the same addon on the other end.
--
-- When both sides run WhatTheWhisper, a few things a messenger has can work:
-- "typing...", "Seen" under your message, and reactions on a message. All of it
-- goes over the hidden addon channel, never as chat, so a player without the
-- addon sees nothing at all -- no stray codes in their chat frame.
--
-- Nothing is sent to somebody until they have shown they run it. Each side says
-- hello once per session, and only to somebody who has just proved they are
-- online (a whisper from them, or the server accepting one to them): an addon
-- message to somebody offline makes the client print "No player named ..." in
-- the chat frame, which is exactly the noise this module must never cause.
--
-- Character whispers only. Battle.net friends have a channel of their own that
-- needs the game account they are on, and that is not done yet.
--
-- The client refuses addon messages in restricted content (Mythic+, rated PvP,
-- boss encounters). There this module simply says nothing, and whispers keep
-- working as they always do.

local _, ns = ...
local Compat = ns.Compat

local Comm = {}
ns.Comm = Comm

local PREFIX = "WTW1"
-- How long "typing..." stays up without hearing again. The sender repeats
-- itself while typing goes on, so this only matters when it stops.
local TYPING_TTL = 8
local TYPING_REPEAT = 4
-- At most one "Seen" per thread in this many seconds.
local SEEN_THROTTLE = 3

local peers = {}       -- id -> true: they run it (this session)
local helloSent = {}   -- id -> true: we said hello (this session)
local typingSentAt = {} -- id -> GetTime() of the last "typing" we sent
local seenSentAt = {}  -- id -> GetTime() of the last "Seen" we sent
local lastSentAt = {}  -- id -> GetTime() of the last anything we sent

local function enabled(key)
	return ns.Setting("comm.enabled") ~= false and (key == nil or ns.Setting(key) ~= false)
end

-- A cheap, stable fingerprint of a message's words, so the two sides can name
-- the same message without sharing an id: both hold the same text.
local function fingerprint(text)
	if type(text) ~= "string" then return nil end
	local h = 5381
	for i = 1, #text do
		h = (h * 33 + text:byte(i)) % 4294967296
	end
	-- In two halves: a number past 2^31 is not one every client's %x accepts.
	return ("%04x%04x"):format(math.floor(h / 65536), h % 65536)
end
Comm.Fingerprint = fingerprint

local function send(id, payload)
	if not id or Compat.IsBattleNet(id) then return false end
	local sent = Compat.SendAddonWhisper(PREFIX, payload, id)
	if sent then lastSentAt[id] = GetTime() end
	return sent
end

-- How long the server may take to say that nobody of that name is there.
local ANSWER_SECONDS = 3

-- Whether something of this module's own went to them a moment ago, and a "no
-- player named" line may therefore be the answer to that and not to a whisper.
function Comm.SentRecently(id)
	local at = id and lastSentAt[id]
	return at ~= nil and GetTime() - at <= ANSWER_SECONDS
end

-- The server says they are not there. Nothing more goes to them until they show
-- up again, and then the two sides say hello afresh. When something last went to
-- them is kept: two messages sent close together are answered twice.
function Comm.NoteGone(id)
	if not id then return end
	peers[id], helloSent[id], typingSentAt[id], seenSentAt[id] = nil, nil, nil, nil
end

function Comm.IsPeer(id)
	return id ~= nil and peers[id] == true
end

-- They run it. The first time this session, the thread's header learns it too.
local function markPeer(id)
	if peers[id] then return end
	peers[id] = true
	local conv = ns.ConversationManager.Get(id)
	if conv then ns.Bus.Fire(ns.EV.CONVERSATION_UPDATED, conv) end
end

-- Once per session per person, and only while they are known to be online.
function Comm.Hello(id)
	if not enabled() or not id or helloSent[id] or Compat.IsBattleNet(id) then return end
	if send(id, "H") then helloSent[id] = true end
end

--------------------------------------------------------------------------------
-- Outgoing
--------------------------------------------------------------------------------

-- The composer's text changed. `active` is whether there is anything in it.
-- Repeated while typing goes on, so the other side's indicator does not time
-- out on somebody writing a long message; stopped with one message when the
-- field is cleared without sending.
function Comm.NoteTyping(conv, active, sent)
	if not conv or conv.isBN or not peers[conv.id] or not enabled("comm.typing") then return end
	local id = conv.id
	local now = GetTime()
	if active then
		if not typingSentAt[id] or now - typingSentAt[id] >= TYPING_REPEAT then
			if send(id, "T1") then typingSentAt[id] = now end
		end
	elseif typingSentAt[id] then
		typingSentAt[id] = nil
		-- A message that was just sent ends the indicator on its own.
		if not sent then send(id, "T0") end
	end
end

-- The player has read the thread.
function Comm.NoteRead(conv)
	if not conv or conv.isBN or not peers[conv.id] or not enabled("comm.seen") then return end
	local now = GetTime()
	if seenSentAt[conv.id] and now - seenSentAt[conv.id] < SEEN_THROTTLE then return end
	if send(conv.id, "S") then seenSentAt[conv.id] = now end
end

-- The player reacted to `msg`, or took their reaction back (name nil).
function Comm.SendReaction(conv, msg, name)
	if not conv or conv.isBN or not peers[conv.id] or not enabled() then return end
	local mark = fingerprint(msg and msg[ns.MSG_TEXT])
	if not mark then return end
	send(conv.id, "R" .. mark .. ":" .. (name or ""))
end

-- Called once a whisper from them is stored: they are online, so this is when
-- to say hello; and their message ends their typing.
function Comm.OnWhisperFrom(id)
	Comm.Hello(id)
	local conv = ns.ConversationManager.Get(id)
	if conv and conv.typingUntil then
		conv.typingUntil = nil
		ns.Bus.Fire(ns.EV.TYPING_STATE, conv)
	end
	-- Read as it arrived, when the thread is on screen.
	if conv and ns.UI and ns.UI.IsConversationVisible(id) then
		Compat.After(0.5, function() Comm.NoteRead(conv) end)
	end
end

--------------------------------------------------------------------------------
-- Incoming
--------------------------------------------------------------------------------

local function setTyping(conv, on)
	local untilAt = on and (GetTime() + TYPING_TTL) or nil
	conv.typingUntil = untilAt
	ns.Bus.Fire(ns.EV.TYPING_STATE, conv)
	if on then
		-- Ends on its own if nothing more is heard.
		Compat.After(TYPING_TTL + 0.1, function()
			if conv.typingUntil == untilAt then
				conv.typingUntil = nil
				ns.Bus.Fire(ns.EV.TYPING_STATE, conv)
			end
		end)
	end
end

function Comm.IsTyping(conv)
	return conv ~= nil and conv.typingUntil ~= nil and conv.typingUntil > GetTime()
end

-- Their "Seen": everything of ours up to now has been read.
local function setSeen(conv)
	conv.seenAt = Compat.GetServerTime()
	local messages = conv.messages
	local last = messages[#messages]
	if last and last[ns.MSG_DIR] == ns.DIR_OUT then
		ns.Bus.Fire(ns.EV.MESSAGE_UPDATED, conv, last)
	end
end

-- How far back a reaction may point. Further than that it is a message
-- nobody is looking at any more.
local REACT_SEARCH = 60

local function setTheirReaction(conv, mark, name)
	local messages = conv.messages
	for i = #messages, math.max(1, #messages - REACT_SEARCH), -1 do
		local msg = messages[i]
		if fingerprint(msg[ns.MSG_TEXT]) == mark then
			ns.ConversationManager.SetReaction(conv, msg, "t",
				name ~= "" and ns.Comm.IsReaction(name) and name or nil)
			return
		end
	end
end

local function onAddonMessage(prefix, text, channel, sender)
	if prefix ~= PREFIX or channel ~= "WHISPER" then return end
	text, sender = Compat.ReadableText(text), Compat.ReadableText(sender)
	if not text or not sender or sender == "" then return end
	local id = Compat.NormalizeName(sender)
	if not id or not enabled() then return end
	if ns.SpamFilter.IsBlocked(id) then return end

	local kind = text:sub(1, 1)
	-- H is a hello that wants an answer, h the answer.
	if kind == "H" then
		markPeer(id)
		-- Always answered, with "h", which is never answered in turn: after one
		-- side reloads, its hello is the only one either side will send this
		-- session, and the other side having said hello before the reload must
		-- not leave it unanswered.
		if send(id, "h") then helloSent[id] = true end
		return
	elseif kind == "h" then
		markPeer(id)
		return
	end
	-- Anything else from somebody who did not say hello first is still them
	-- running it; one lost hello should not leave a pair deaf for the session.
	markPeer(id)

	local conv = ns.ConversationManager.Get(id)
	if not conv then return end
	if kind == "T" then
		if enabled("comm.typing") then setTyping(conv, text:sub(2, 2) == "1") end
	elseif kind == "S" then
		if enabled("comm.seen") then setSeen(conv) end
	elseif kind == "R" then
		local mark, name = text:match("^R(%x+):(.*)$")
		if mark then setTheirReaction(conv, mark, name) end
	end
end

--------------------------------------------------------------------------------
-- Reactions
--------------------------------------------------------------------------------

-- The six there are, by emoji name in the atlas. Few on purpose: a reaction is
-- a quick answer, and a picker with forty is a second emoji keyboard.
Comm.REACTIONS = { "ok", "heart", "joy", "surprised", "sad", "fire" }
local reactionSet = {}
for i = 1, #Comm.REACTIONS do reactionSet[Comm.REACTIONS[i]] = true end

function Comm.IsReaction(name)
	return reactionSet[name] == true
end

--------------------------------------------------------------------------------
-- Setup
--------------------------------------------------------------------------------

local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function(_, event, ...)
	if event == "CHAT_MSG_ADDON" then ns.Guard("Comm", onAddonMessage, ...) end
end)

function Comm.Init()
	if not Compat.RegisterAddonPrefix(PREFIX) then
		ns.Debug.Log("compat", "addon messages unavailable; typing, Seen and reactions are off")
		return
	end
	Compat.RegisterEventSafe(frame, "CHAT_MSG_ADDON")
end
