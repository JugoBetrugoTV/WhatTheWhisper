-- WhatTheWhisper -- Keeping unwanted whispers from interrupting.
--
-- WIM's filters could block a whisper outright. This does less, on purpose: a
-- whisper from a stranger that contains one of the player's words still lands
-- in its thread -- nothing is ever thrown away -- but the thread is marked as
-- filtered, and a filtered thread makes no sound, shows no card, opens no
-- window, counts nothing unread and sits at the bottom of the list. It is taken
-- out of the chat window too, so the gold seller is gone from both places the
-- player looks, and one click ("Not spam") brings the thread back.
--
-- Only strangers are ever filtered: never a friend, a guildmate, a Battle.net
-- friend, or anybody the player has written to. A word list that happened to
-- catch a friend's sentence would otherwise hide a real conversation.

local _, ns = ...
local Compat = ns.Compat

local SpamFilter = {}
ns.SpamFilter = SpamFilter

local lower, gsub, gmatch, find = string.lower, string.gsub, string.gmatch, string.find

-- The player's list, parsed once per change: words or phrases separated by
-- commas, matched as plain text without regard to case. Plain text, not Lua
-- patterns -- a "." or a "%" in somebody's list must mean itself.
local parsedFrom, parsed = nil, {}

local function words()
	local raw = ns.Setting("filter.words")
	if type(raw) ~= "string" then raw = "" end
	if raw ~= parsedFrom then
		parsedFrom, parsed = raw, {}
		for part in gmatch(raw, "[^,\n]+") do
			part = gsub(gsub(part, "^%s+", ""), "%s+$", "")
			if part ~= "" then parsed[#parsed + 1] = lower(part) end
		end
	end
	return parsed
end

function SpamFilter.Words()
	return words()
end

-- Whether the text contains one of the words. ASCII case is ignored; letters
-- outside it are compared as written, since lowering them needs a table of
-- every script and a filter word is typed the way it is spelled anyway.
function SpamFilter.Matches(text)
	if type(text) ~= "string" or text == "" then return false end
	local list = words()
	if #list == 0 then return false end
	local haystack = lower(text)
	for i = 1, #list do
		if find(haystack, list[i], 1, true) then return true end
	end
	return false
end

--------------------------------------------------------------------------------
-- Channel spam
--------------------------------------------------------------------------------

-- Ready-made rules for Trade, General and the other channels, and only those:
-- never a whisper, never guild, party or raid chat. A channel is where the ads
-- are, and a rule that caught a guildmate's sentence would cost far more than
-- the ad it was written for.
--
-- Plain words, matched against the line with its links reduced to their names
-- and without regard to ASCII case. `patterns` are Lua patterns, for the
-- trade abbreviations, which have to stand as words of their own: "wts" is an
-- ad, "outwtsomething" is not.
local CHANNEL_RULES = {
	ads = { plain = {
		"boost", "carry ", "carries", "selling", "piloted", "selfplay", "self play",
		"self-play", "powerlevel", "power level", "power-level", "unsaved",
		"discount", "gold only", "for gold", "cheap", "discord.gg", "www.",
		"verkaufe", "gunstig", "g\195\188nstig",
	} },
	recruit = { plain = {
		"recruit", "rekrut", "join our", "our guild", "guild is looking",
		"unsere gilde", "sucht verst\195\164rkung", "sucht noch",
	} },
	trade = { patterns = {
		"%f[%w]wts%f[%W]", "%f[%w]wtb%f[%W]", "%f[%w]wtt%f[%W]", "%f[%w]lfw%f[%W]",
	} },
}
SpamFilter.CHANNEL_RULES = { "ads", "recruit", "trade", "links" }

-- Link spam: a line that is mostly links, the legendary sword that gets
-- linked for the joke of it, and the joke that goes in front of a link.
local LINK_SPAM_LINKS = 4
local THUNDERFURY = "|Hitem:19019:"

-- The player's own words for channels, parsed once per change like the
-- whisper list above.
local channelFrom, channelParsed = nil, {}

local function channelWords()
	local raw = ns.Setting("filter.channelWords")
	if type(raw) ~= "string" then raw = "" end
	if raw ~= channelFrom then
		channelFrom, channelParsed = raw, {}
		for part in gmatch(raw, "[^,\n]+") do
			part = gsub(gsub(part, "^%s+", ""), "%s+$", "")
			if part ~= "" then channelParsed[#channelParsed + 1] = lower(part) end
		end
	end
	return channelParsed
end

local function ruleOn(name)
	return ns.Setting("filter.rules." .. name) == true
end

-- Whether a channel line is spam by the rules the player has switched on.
-- `text` is the line as the client sent it, links and all.
function SpamFilter.IsChannelSpam(text)
	if type(text) ~= "string" or text == "" then return false end
	if ns.Setting("filter.channelSpam") == "off" then return false end

	if ruleOn("links") then
		local _, links = gsub(text, "|H", "")
		if links >= LINK_SPAM_LINKS or find(text, THUNDERFURY, 1, true) then return true end
	end

	local plain = lower((gsub(gsub(text, "|H.-|h(.-)|h", "%1"), "|c%x%x%x%x%x%x%x%x", "")))
	if ruleOn("links") and find(plain, "%f[%a]anal%s*%[") then return true end

	for name, rule in pairs(CHANNEL_RULES) do
		if ruleOn(name) then
			if rule.plain then
				for i = 1, #rule.plain do
					if find(plain, rule.plain[i], 1, true) then return true end
				end
			end
			if rule.patterns then
				for i = 1, #rule.patterns do
					if find(plain, rule.patterns[i]) then return true end
				end
			end
		end
	end

	local own = channelWords()
	for i = 1, #own do
		if find(plain, own[i], 1, true) then return true end
	end
	return false
end

-- Somebody the player knows, who is never filtered: a friend, a guildmate,
-- anyone they have written to, or a thread they said is not spam. Battle.net
-- never gets this far -- every sender there is on the player's own list.
function SpamFilter.IsKnown(id)
	if not id or Compat.IsBattleNet(id) then return true end
	local conv = ns.ConversationManager.Get(id)
	if conv and conv.notSpam then return true end
	if conv and not conv.filtered then
		local messages = conv.messages or {}
		for i = #messages, 1, -1 do
			if messages[i][ns.MSG_DIR] == ns.DIR_OUT then return true end
		end
	end
	return Compat.IsFriend(id) or Compat.IsGuildMember(id)
end

-- The whole question, for a whisper from `id` saying `text`. A thread already
-- filtered stays filtered whatever the next message says, until the player
-- says otherwise. The second answer says why: "request" for a stranger held
-- under message requests, "spam" for the word list.
--
-- Requests only ever start a thread. Somebody who already has one is somebody
-- the player has been talking to, whether or not the setting was on then.
function SpamFilter.ShouldFilter(id, text)
	if not id then return false end
	local conv = ns.ConversationManager.Get(id)
	if conv and conv.filtered then return true, conv.request and "request" or "spam" end
	if not conv and ns.Setting("filter.requests") and not SpamFilter.IsKnown(id) then
		return true, "request"
	end
	if #words() == 0 then return false end
	if not SpamFilter.Matches(text) then return false end
	if SpamFilter.IsKnown(id) then return false end
	return true, "spam"
end

--------------------------------------------------------------------------------
-- Blocking
--------------------------------------------------------------------------------

-- Unlike the filter, a block throws the whisper away: it is not kept, it makes
-- no sound and it is taken out of the game's chat as well. Kept per id with the
-- time it ends, 0 for never. Only character whispers can be blocked; everyone
-- on Battle.net is somebody on the player's own friends list.
SpamFilter.BLOCK_DAY = 86400
SpamFilter.BLOCK_WEEK = 7 * 86400

local function blockStore()
	return ns.db and ns.db.profile and ns.db.profile.blocked
end

-- When a block ends: a server time, 0 for never, nil when there is none. One
-- that has run out is cleared on the way past.
function SpamFilter.BlockedUntil(id)
	local store = blockStore()
	local value = store and id and store[id]
	if type(value) ~= "number" then return nil end
	if value ~= 0 and value <= Compat.GetServerTime() then
		store[id] = nil
		return nil
	end
	return value
end

function SpamFilter.IsBlocked(id)
	if not id or Compat.IsBattleNet(id) then return false end
	return SpamFilter.BlockedUntil(id) ~= nil
end

local function blockChanged(id)
	local conv = ns.ConversationManager.Get(id)
	if conv then ns.Bus.Fire(ns.EV.CONVERSATION_UPDATED, conv) end
end

-- seconds: how long, or nil for good.
function SpamFilter.Block(id, seconds)
	local store = blockStore()
	if not store or not id or Compat.IsBattleNet(id) then return end
	store[id] = seconds and (Compat.GetServerTime() + seconds) or 0
	blockChanged(id)
end

function SpamFilter.Unblock(id)
	local store = blockStore()
	if not store or not id or store[id] == nil then return end
	store[id] = nil
	blockChanged(id)
end

function SpamFilter.BlockedCount()
	local store = blockStore()
	local n = 0
	if store then
		for id in pairs(store) do
			if SpamFilter.BlockedUntil(id) then n = n + 1 end
		end
	end
	return n
end

function SpamFilter.UnblockAll()
	local store = blockStore()
	if not store then return end
	local ids = {}
	for id in pairs(store) do ids[#ids + 1] = id end
	for i = 1, #ids do SpamFilter.Unblock(ids[i]) end
end
