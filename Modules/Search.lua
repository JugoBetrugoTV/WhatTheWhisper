-- WhatTheWhisper -- Searching names and message bodies.
--
-- Name filtering is instant. Full-text search over a large history is chunked
-- across frames so that searching 200 000 stored messages never produces a
-- visible hitch; each tick has a fixed message budget and yields.

local _, ns = ...
local CM, Text = ns.ConversationManager, ns.Text

local Search = {}
ns.Search = Search

-- Shorter than this matches too much to be an answer.
Search.MIN_QUERY = 2

local BUDGET = 2500
-- A word that common is not a search yet, and every result is a string to keep.
local MAX_RESULTS = 200
-- A list row shows about one short line, so the match has to come early in it.
local SNIPPET_BEFORE = 12
local SNIPPET_AFTER = 72

local activeToken = 0

-- What a message reads as, which for one the game is hiding is the fact that it
-- is hidden. Searching the placeholder the client handed over would find things
-- the player cannot see, and show them a snippet of it as the answer. Markup goes
-- too: nobody is looking for the colour code inside an item link.
local function plainBody(m)
	local text = CM.MessageText(m)
	if text:find("|", 1, true) then return Text.Strip(text) end
	return text
end

function Search.Matches(msg, query)
	return Text.Contains(plainBody(msg), query)
end

--------------------------------------------------------------------------------
-- Conversation names
--------------------------------------------------------------------------------

function Search.FilterConversations(query, out)
	out = out or {}
	wipe(out)
	local list = CM.Ordered()
	if not query or query == "" then
		for i = 1, #list do out[i] = list[i] end
		return out
	end
	for i = 1, #list do
		local conv = list[i]
		if Text.Contains(conv.name, query)
			or Text.Contains(conv.id, query)
			or Text.Contains(CM.GetAlias(conv.id), query)
			or Text.Contains(CM.GetNote(conv.id), query)
			or (conv.realm and Text.Contains(conv.realm, query))
			or (conv.battleTag and Text.Contains(conv.battleTag, query)) then
			out[#out + 1] = conv
		end
	end
	return out
end

--------------------------------------------------------------------------------
-- Message bodies
--------------------------------------------------------------------------------

local function snippet(plain, query)
	plain = plain:gsub("%s+", " ")
	local s = Text.Fold(plain):find(Text.Fold(query), 1, true)
	if not s then return plain end
	local from = math.max(1, s - SNIPPET_BEFORE)
	local to = math.min(#plain, s + #query + SNIPPET_AFTER)
	-- find() returned a byte offset, so both ends are snapped to character
	-- boundaries before cutting.
	from = Text.ByteFloor(plain, from)
	to = Text.ByteCeil(plain, to)
	local out = plain:sub(from, to)
	if from > 1 then out = Text.ELLIPSIS .. out end
	if to < #plain then out = out .. Text.ELLIPSIS end
	return out
end

-- onProgress(results, done) is called after every chunk so the UI can render
-- partial results while the scan continues. results.truncated says it stopped at
-- MAX_RESULTS. A result holds the message itself rather than its position, which
-- trimming or resending can change while the list is on screen.
function Search.Messages(query, scopeID, onProgress)
	activeToken = activeToken + 1
	local token = activeToken
	local results = {}

	if not query or #query < Search.MIN_QUERY then
		onProgress(results, true)
		return token
	end

	local queue = {}
	if scopeID then
		local conv = CM.Get(scopeID)
		if conv then queue[1] = conv end
	else
		local list = CM.Ordered()
		for i = 1, #list do queue[i] = list[i] end
	end

	local qi, mi = 1, 0

	local function step()
		if token ~= activeToken then return end   -- superseded by a newer search
		local budget = BUDGET
		while qi <= #queue and budget > 0 do
			local conv = queue[qi]
			local messages = conv.messages
			if mi == 0 then mi = #messages end    -- newest first
			while mi >= 1 and budget > 0 do
				local m = messages[mi]
				if m then
					local plain = plainBody(m)
					if Text.Contains(plain, query) then
						results[#results + 1] = {
							conv = conv,
							msg = m,
							snippet = snippet(plain, query),
						}
						if #results >= MAX_RESULTS then
							results.truncated = true
							qi = #queue
							mi = 0
							break
						end
					end
				end
				mi = mi - 1
				budget = budget - 1
			end
			if mi < 1 then
				qi = qi + 1
				mi = 0
			end
		end

		local done = qi > #queue
		onProgress(results, done)
		if not done then
			ns.Anim.After(0, step)
		end
	end

	step()
	return token
end

function Search.Cancel()
	activeToken = activeToken + 1
end
