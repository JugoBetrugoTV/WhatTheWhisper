-- WhatTheWhisper -- Group, guild and channel chats as threads of their own.
--
-- Party, raid, instance, guild and officer chat each become one thread, and so
-- does every channel (Trade, General, LookingForGroup, custom ones) when the
-- player switches channels on. Each message keeps who said it, and the thread
-- shows the name over the first bubble of each run.
--
-- Deliberately apart from the whisper pipeline in ChatEvents.lua: the admission
-- rules and the reply bookkeeping have nothing to do with it. This module
-- listens and keeps a copy; the only lines it ever takes out of the game's chat
-- are a blocked player's and, when asked to, channel spam (see chatFilter).
--
-- Group threads make no sound and show no card unless somebody says the
-- player's name. A channel does not even count as unread unless they do: a busy
-- Trade channel would otherwise be a number that never goes down.
--
-- In restricted content the client hides who said what and what they said;
-- those messages are simply not copied, and the game's chat still has them.

local _, ns = ...
local Compat, CM = ns.Compat, ns.ConversationManager
local L = ns.L

local GroupChat = {}
ns.GroupChat = GroupChat

-- Event -> the chat type a reply goes out on.
local EVENTS = {
	CHAT_MSG_PARTY = "PARTY", CHAT_MSG_PARTY_LEADER = "PARTY",
	CHAT_MSG_RAID = "RAID", CHAT_MSG_RAID_LEADER = "RAID", CHAT_MSG_RAID_WARNING = "RAID",
	CHAT_MSG_INSTANCE_CHAT = "INSTANCE_CHAT", CHAT_MSG_INSTANCE_CHAT_LEADER = "INSTANCE_CHAT",
	CHAT_MSG_GUILD = "GUILD", CHAT_MSG_OFFICER = "OFFICER",
	CHAT_MSG_CHANNEL = "CHANNEL",
}

local LABELS = {
	PARTY = "Party", RAID = "Raid", INSTANCE_CHAT = "Instance",
	GUILD = "Guild", OFFICER = "Officer",
}

local PREFIX = "CH:"
local CHANNEL_PREFIX = "CH:C:"

function GroupChat.IsGroupID(id)
	return type(id) == "string" and id:sub(1, #PREFIX) == PREFIX
end

-- The chat type and, for a channel, its name, read back from a thread id.
function GroupChat.Target(id)
	if not GroupChat.IsGroupID(id) then return nil end
	if id:sub(1, #CHANNEL_PREFIX) == CHANNEL_PREFIX then
		return "CHANNEL", id:sub(#CHANNEL_PREFIX + 1)
	end
	return id:sub(#PREFIX + 1), nil
end

-- What the thread is called: the game's word for the chat, or the channel's
-- own name.
function GroupChat.Label(id)
	local chatType, channel = GroupChat.Target(id)
	if chatType == "CHANNEL" then return channel end
	return LABELS[chatType] and L[LABELS[chatType]] or chatType
end

local function wanted(chatType)
	if chatType == "CHANNEL" then return ns.Setting("chats.channels") == true end
	return ns.Setting("chats.groups") == true
end

-- Sends into a group thread. A channel is addressed by its number, which is
-- this session's and is looked up by name each time.
function GroupChat.Send(conv, text)
	local chatType, channel = GroupChat.Target(conv and conv.id)
	if not chatType then return false end
	if chatType == "CHANNEL" then
		local index = Compat.FindChannelIndex(channel)
		if not index then return false end
		return Compat.SendGroupChat(text, "CHANNEL", index)
	end
	return Compat.SendGroupChat(text, chatType)
end

local function onMessage(event, text, sender, _, _, _, _, _, _, channelBase, _, lineID, guid)
	local chatType = EVENTS[event]
	if not chatType or not wanted(chatType) then return end
	text, sender = Compat.ReadableText(text), Compat.ReadableText(sender)
	if not text or text == "" or not sender or sender == "" then return end

	local id
	if chatType == "CHANNEL" then
		local base = Compat.ReadableText(channelBase)
		if not base or base == "" then return end
		id = CHANNEL_PREFIX .. base
	else
		id = PREFIX .. chatType
	end

	local who = Compat.NormalizeName(sender)
	if not who then return end
	local mine = who == Compat.PlayerFullName()
	-- A blocked player is gone from every chat here, and a channel line the
	-- spam rules catch is never copied.
	if not mine and ns.SpamFilter.IsBlocked(who) then return end
	if not mine and chatType == "CHANNEL" and ns.SpamFilter.IsChannelSpam(text) then return end
	guid = Compat.ReadableText(guid)
	ns.PlayerInfo.Observe(who, guid)

	local conv = CM.GetOrCreate(id, { name = GroupChat.Label(id) })
	if not conv then return end

	if mine then
		-- The echo of something sent from here: it was the bubble already on
		-- screen, now confirmed. Sent from the game's chat box, it is adopted.
		local index = CM.FindPendingOutgoing(conv, text)
		if index then
			CM.UpdateMessageStatus(conv, index, ns.SEND_OK)
			return
		end
		CM.AddMessage(id, ns.DIR_OUT, text, ns.MSG_WHISPER, nil, ns.SEND_OK, { sender = who })
		return
	end

	local mention = ns.ChatEvents.IsMention(text)
	local msg = CM.AddMessage(id, ns.DIR_IN, text, ns.MSG_WHISPER, nil, nil, {
		sender = who,
		chatLine = Compat.ReadableNumber(lineID),
		-- A channel counts as unread only when it is about the player.
		quiet = chatType == "CHANNEL" and not mention or nil,
	})
	if msg and mention then
		ns.Guard("Notifications.OnIncoming", ns.Notifications.OnIncoming, conv, msg, true)
	end
end

local frame = CreateFrame("Frame")
frame:SetScript("OnEvent", function(_, event, ...)
	ns.Guard("GroupChat", onMessage, event, ...)
end)

-- The game's own chat frame. Untouched, except for two things the player asked
-- for: a blocked player's lines, and channel spam when "the game's chat too" is
-- chosen. Behind the same safeguards as hiding whispers, and never while the
-- client is withholding chat: in Mythic+, boss fights and PvP nothing is hidden.
-- This runs whether or not group threads are on -- a block is a block.
local function chatFilter(_, event, text, sender)
	if not EVENTS[event] then return false end
	local db = ns.db
	if not db or not db.profile or not db.profile.enabled or ns.Debug.IsDegraded() then
		return false
	end
	if Compat.InChatMessagingLockdown() then return false end
	if Compat.IsSecretValue(text) or Compat.IsSecretValue(sender) then return false end
	text, sender = Compat.ReadableText(text), Compat.ReadableText(sender)
	if not text or not sender or sender == "" then return false end
	local who = Compat.NormalizeName(sender)
	if not who or who == Compat.PlayerFullName() then return false end
	if ns.SpamFilter.IsBlocked(who) then return true end
	if event == "CHAT_MSG_CHANNEL" and ns.Setting("filter.channelSpam") == "both"
		and ns.SpamFilter.IsChannelSpam(text) then
		return true
	end
	return false
end

local function guardedFilter(...)
	local ok, hide = pcall(chatFilter, ...)
	return ok and hide == true or false
end

function GroupChat.Init()
	for event in pairs(EVENTS) do
		Compat.RegisterEventSafe(frame, event)
		Compat.AddMessageEventFilter(event, guardedFilter)
	end
end
