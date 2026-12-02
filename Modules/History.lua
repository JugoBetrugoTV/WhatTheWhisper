-- WhatTheWhisper -- Message persistence.
--
-- History lives in its own SavedVariable (WhatTheWhisperHistoryDB) so profile
-- copies, resets and imports can never duplicate or destroy it.
--
-- The in-memory message list *is* the saved table while history is enabled, so
-- appending a message is a single insert with no second copy. Turning history
-- off or on migrates between the saved table and a volatile one.

local _, ns = ...
local Compat = ns.Compat

local History = {}
ns.History = History

local wipe = wipe
local floor, max = math.floor, math.max

local MSG_TS, MSG_TEXT = ns.MSG_TS, ns.MSG_TEXT

local root      -- WhatTheWhisperHistoryDB
local charStore -- root.chars[playerKey]

--------------------------------------------------------------------------------
-- Setup
--------------------------------------------------------------------------------

-- Read one history setting.
--
-- Deliberately per key rather than "grab the table once": AceDB strips values
-- that equal their default out of the profile during PLAYER_LOGOUT so they are
-- not written to the SavedVariables file, and handler order at logout is not
-- defined. Pruning runs at logout, so it has to survive reading a stripped
-- table -- hence the explicit fallback to the shipped defaults.
local function setting(key)
	local db = ns.db
	local profile = db and db.profile and db.profile.history
	local value = profile and profile[key]
	if value == nil then value = ns.defaults.profile.history[key] end
	return value
end
History.Setting = setting

function History.IsPersistent()
	local r = setting("retention")
	return r ~= "off" and r ~= "session"
end

function History.Init()
	root = _G.WhatTheWhisperHistoryDB
	if type(root) ~= "table" then
		root = {}
		_G.WhatTheWhisperHistoryDB = root
	end
	-- Structural repair first: a file damaged mid-write must not take the
	-- migration runner (or the first render) down with it.
	local repaired = ns.Migrations.Repair(root)
	if repaired > 0 then
		ns.SoftError("History", ("repaired %d damaged entries"):format(repaired))
	end
	local stored, current, migrated = ns.Migrations.Run(ns.db, root)
	ns.Debug.Log("history", "schema %s -> %s (migrated=%s)",
		tostring(stored), tostring(current), tostring(migrated))

	local key = Compat.PlayerFullName()
	local stores, threads = History.RepairRealmless(root, key)
	if stores > 0 or threads > 0 then
		ns.Debug.Log("history", "rejoined %d realmless stores and %d realmless threads",
			stores, threads)
	end
	local store = root.chars[key]
	if type(store) ~= "table" then
		store = { conv = {} }
		root.chars[key] = store
	end
	store.conv = store.conv or {}
	store.lastLogin = time()
	charStore = store

	local removedMessages, removedConversations = History.Prune()
	ns.Debug.Log("history",
		"init for %s: pruned %d messages and %d conversations, retention=%s",
		key, removedMessages, removedConversations, tostring(setting("retention")))
end

function History.GetCharStore()
	return charStore
end

--------------------------------------------------------------------------------
-- Keys written without a realm
--------------------------------------------------------------------------------

-- An older version could start before the client knew the realm, and then
-- wrote that whole session under keys with nothing after the dash: the
-- character's own store as "Name-", every thread in it as "Thrall-". (A
-- hand-patched copy going round wrote them with no dash at all.) The real
-- history was never touched, only hidden behind the new, empty store. This
-- puts the two back together the first time the realm is known.

local strfind, strmatch, gsub = string.find, string.match, string.gsub

-- The name in a key written without a realm, or nil for a proper one.
local function realmless(id)
	-- Battle.net and group threads have no realm to lose.
	if type(id) ~= "string" or strfind(id, "^BN:") or strfind(id, "^CH:") then return nil end
	local base = gsub(id, "%-+$", "")
	if base == "" or strfind(base, "%-") then return nil end
	return base
end

-- Folds record `from` into `into`: messages in time order, the later activity,
-- both unread counts, and anything `into` did not have yet.
local function mergeRecord(into, from)
	local list = into.msgs
	local extra = type(from.msgs) == "table" and from.msgs or {}
	if #extra > 0 then
		for i = 1, #extra do list[#list + 1] = extra[i] end
		-- Ordered by time, keeping the stored order where two share a second.
		local order = {}
		for i = 1, #list do order[i] = i end
		table.sort(order, function(a, b)
			local ta, tb = list[a][MSG_TS] or 0, list[b][MSG_TS] or 0
			if ta ~= tb then return ta < tb end
			return a < b
		end)
		local sorted = {}
		for i = 1, #order do sorted[i] = list[order[i]] end
		for i = 1, #sorted do list[i] = sorted[i] end
	end
	into.t = max(into.t or 0, from.t or 0)
	local unread = (into.u or 0) + (from.u or 0)
	into.u = unread > 0 and unread or nil
	for k, v in pairs(from) do
		if into[k] == nil and k ~= "msgs" then into[k] = v end
	end
end

local function moveRecord(conv, id, rec)
	local existing = conv[id]
	if type(existing) == "table" then
		if type(existing.msgs) ~= "table" then existing.msgs = {} end
		mergeRecord(existing, rec)
	else
		conv[id] = rec
	end
end

-- Returns how many stores and how many threads were put back.
function History.RepairRealmless(history, key)
	local realm = Compat.GetRealmName()
	local chars = history and history.chars
	if realm == "" or type(chars) ~= "table" or type(key) ~= "string" then return 0, 0 end
	local stores, threads = 0, 0

	-- The character's own realmless store, and only its own: another
	-- character's may be on another realm entirely, and is put right when that
	-- one logs in.
	local own = realmless(key) == nil and strmatch(key, "^(.-)%-") or nil
	if own then
		local target = chars[key]
		for storeKey, store in pairs(chars) do
			if storeKey ~= key and realmless(storeKey) == own and type(store) == "table" then
				if type(target) ~= "table" then
					target = { conv = {} }
					chars[key] = target
				end
				if type(target.conv) ~= "table" then target.conv = {} end
				for id, rec in pairs(type(store.conv) == "table" and store.conv or {}) do
					if type(rec) == "table" then moveRecord(target.conv, id, rec) end
				end
				target.lastLogin = max(target.lastLogin or 0, store.lastLogin or 0)
				stores = stores + 1
			end
		end
		-- Removed in a second walk, so the one above only ever reads.
		for storeKey in pairs(chars) do
			if storeKey ~= key and realmless(storeKey) == own then chars[storeKey] = nil end
		end
	end

	-- Threads in this character's store. A name without a realm was always
	-- somebody on your own realm: that is the realm this addon would have
	-- added had it known it.
	local store = chars[key]
	local conv = type(store) == "table" and store.conv
	if type(conv) == "table" then
		local broken = {}
		for id in pairs(conv) do
			if realmless(id) then broken[#broken + 1] = id end
		end
		for i = 1, #broken do
			local id = broken[i]
			local rec = conv[id]
			conv[id] = nil
			moveRecord(conv, realmless(id) .. "-" .. realm, rec)
			threads = threads + 1
		end
	end

	-- Nicknames are kept in the profile under the same keys. One already on the
	-- proper key wins.
	local aliases = ns.db and ns.db.profile and ns.db.profile.aliases
	if type(aliases) == "table" then
		local broken = {}
		for id in pairs(aliases) do
			if realmless(id) then broken[#broken + 1] = id end
		end
		for i = 1, #broken do
			local id = broken[i]
			local fixed = realmless(id) .. "-" .. realm
			if aliases[fixed] == nil then aliases[fixed] = aliases[id] end
			aliases[id] = nil
		end
	end

	return stores, threads
end

--------------------------------------------------------------------------------
-- Records
--------------------------------------------------------------------------------

-- Returns the persistent record for a conversation, creating it on demand.
-- Returns nil when history is disabled -- callers then keep messages in memory.
function History.GetRecord(id, create)
	if not charStore then return nil end
	local rec = charStore.conv[id]
	if rec then return rec end
	if not create then return nil end
	rec = { msgs = {}, t = 0, u = 0 }
	charStore.conv[id] = rec
	return rec
end

function History.AllRecords()
	if not charStore then return nil end
	return charStore.conv
end

--------------------------------------------------------------------------------
-- Appending and trimming
--------------------------------------------------------------------------------

-- Removing one element at a time from the front of a 2000 entry array on every
-- single message would be quadratic. Instead the list is allowed to overshoot
-- and then trimmed in one pass.
local TRIM_SLACK = 0.10

function History.Trim(messages, limit)
	limit = limit or setting("maxPerConversation")
	if limit <= 0 then return end
	local n = #messages
	local ceiling = limit + max(16, floor(limit * TRIM_SLACK))
	if n <= ceiling then return end
	local drop = n - limit
	for i = 1, limit do
		messages[i] = messages[i + drop]
	end
	for i = limit + 1, n do
		messages[i] = nil
	end
end

function History.Append(conv, message)
	local list = conv.messages
	list[#list + 1] = message
	History.Trim(list, setting("maxPerConversation"))
	local rec = conv.record
	if rec then
		rec.t = max(rec.t or 0, message[MSG_TS])
		-- Pruning can take the record of a thread that is still open out of the
		-- store. Written to again, it is wanted again -- without this, everything
		-- said in it from here on was gone at logout.
		if charStore and charStore.conv[conv.id] == nil then charStore.conv[conv.id] = rec end
	end
end

--------------------------------------------------------------------------------
-- Pruning
--------------------------------------------------------------------------------

local function retentionCutoff()
	local seconds = ns.RETENTION_SECONDS[setting("retention")]
	if not seconds or seconds < 0 then return nil end   -- forever / session
	if seconds == 0 then return math.huge end           -- off: drop everything
	-- The server's clock, not the computer's: every stored message is stamped
	-- with the server's, and a PC clock a few days out would otherwise keep
	-- messages past their window or drop them early.
	return Compat.GetServerTime() - seconds
end

-- Drops messages older than the retention window and conversations that are
-- empty or beyond the conversation cap. Runs at login and when the retention
-- setting changes; never on a message event. `leaving` is the one at logout.
function History.Prune(leaving)
	if not charStore then return 0, 0 end
	local conv = charStore.conv
	local cutoff = retentionCutoff()
	local removedMessages, removedConversations = 0, 0
	local limit = setting("maxPerConversation")

	for _, rec in pairs(conv) do
		local msgs = rec.msgs
		if type(msgs) ~= "table" then
			msgs = {}
			rec.msgs = msgs
		end
		if cutoff == math.huge then
			removedMessages = removedMessages + #msgs
			wipe(msgs)
		elseif cutoff then
			local first = 1
			local n = #msgs
			while first <= n do
				local m = msgs[first]
				if type(m) ~= "table" or (m[MSG_TS] or 0) >= cutoff then break end
				first = first + 1
			end
			if first > 1 then
				removedMessages = removedMessages + (first - 1)
				local write = 1
				for i = first, n do
					msgs[write] = msgs[i]
					write = write + 1
				end
				for i = write, n do msgs[i] = nil end
			end
		end
		History.Trim(msgs, limit)
	end

	-- Conversation cap: keep pinned threads and the most recently active ones.
	local maxConv = setting("maxConversations") or 0
	local ordered = {}
	for convID, rec in pairs(conv) do
		ordered[#ordered + 1] = { id = convID, rec = rec }
	end
	if maxConv > 0 and #ordered > maxConv then
		table.sort(ordered, function(a, b)
			local pa, pb = a.rec.p and 1 or 0, b.rec.p and 1 or 0
			if pa ~= pb then return pa > pb end
			return (a.rec.t or 0) > (b.rec.t or 0)
		end)
		for i = maxConv + 1, #ordered do
			local entry = ordered[i]
			if not entry.rec.p then
				conv[entry.id] = nil
				removedConversations = removedConversations + 1
			end
		end
	end

	-- Empty, unpinned records carry no value -- unless the thread is open right
	-- now, when a pin or a draft may be about to be written to it.
	local CM = not leaving and ns.ConversationManager or nil
	for id, rec in pairs(conv) do
		if (not rec.msgs or #rec.msgs == 0) and not rec.p and not rec.dr
			and not (CM and CM.Get(id)) then
			conv[id] = nil
			removedConversations = removedConversations + 1
		end
	end

	return removedMessages, removedConversations
end

-- Called when the retention setting changes: moves messages between the saved
-- table and volatile memory so the change takes effect immediately.
function History.ApplyRetention()
	local persistent = History.IsPersistent()
	local CM = ns.ConversationManager
	if not CM then return end

	for _, conv in pairs(CM.All()) do
		if persistent then
			local rec = History.GetRecord(conv.id, true)
			if conv.messages ~= rec.msgs then
				-- adopt the in-memory list; it is the newer one
				wipe(rec.msgs)
				for i = 1, #conv.messages do rec.msgs[i] = conv.messages[i] end
				conv.messages = rec.msgs
			end
			conv.record = rec
			History.WriteMeta(conv)
		else
			if conv.record and conv.messages == conv.record.msgs then
				local copy = {}
				for i = 1, #conv.messages do copy[i] = conv.messages[i] end
				conv.messages = copy
			end
			conv.record = nil
		end
	end

	if not persistent and charStore then
		wipe(charStore.conv)
	else
		History.Prune()
	end
end

--------------------------------------------------------------------------------
-- Metadata
--------------------------------------------------------------------------------

function History.WriteMeta(conv)
	local rec = conv.record
	if not rec then return end
	-- Never a Battle.net name token: it would draw somebody else's name in a
	-- later session. One left by an older version is cleared on the way past.
	local Text = ns.Text
	if not Text.IsNameToken(conv.name) then
		rec.n = conv.name
	elseif Text.IsNameToken(rec.n) then
		rec.n = nil
	end
	rec.c = conv.class
	rec.lv = conv.level
	rec.f = conv.faction
	rec.bt = not Text.IsNameToken(conv.battleTag) and conv.battleTag or nil
	rec.t = conv.lastActivity
	rec.u = conv.unread > 0 and conv.unread or nil
	rec.p = conv.pinned or nil
	rec.m = conv.muted or nil
	rec.fl = conv.filtered or nil
	rec.rq = conv.filtered and conv.request or nil
	rec.ns = conv.notSpam or nil
end

--------------------------------------------------------------------------------
-- Clearing
--------------------------------------------------------------------------------

function History.Clear(id)
	local CM = ns.ConversationManager
	local conv = CM and CM.Get(id)
	local removed = 0
	if conv then
		removed = #conv.messages
		wipe(conv.messages)
	end
	local rec = History.GetRecord(id, false)
	if rec and rec.msgs and rec.msgs ~= (conv and conv.messages) then
		removed = max(removed, #rec.msgs)
		wipe(rec.msgs)
	end
	ns.Bus.Fire(ns.EV.HISTORY_CLEARED, id)
	return removed
end

function History.ClearAll()
	local CM = ns.ConversationManager
	local removed = 0
	if CM then
		for _, conv in pairs(CM.All()) do
			removed = removed + #conv.messages
			wipe(conv.messages)
		end
	end
	if charStore then
		for _, rec in pairs(charStore.conv) do
			if rec.msgs then wipe(rec.msgs) end
		end
	end
	ns.Bus.Fire(ns.EV.HISTORY_CLEARED, nil)
	return removed
end

--------------------------------------------------------------------------------
-- Statistics
--------------------------------------------------------------------------------

-- Rough byte estimate of what this history will cost in the SavedVariables
-- file. Used by the settings panel so nobody discovers a 40 MB Lua file the
-- hard way.
function History.Stats()
	local conversations, messages, bytes = 0, 0, 0
	if charStore then
		for id, rec in pairs(charStore.conv) do
			conversations = conversations + 1
			bytes = bytes + #id + 48
			local msgs = rec.msgs
			if msgs then
				local n = #msgs
				messages = messages + n
				for i = 1, n do
					local m = msgs[i]
					if type(m) == "table" then
						bytes = bytes + 28 + #(m[MSG_TEXT] or "")
					end
				end
			end
		end
	end
	return conversations, messages, bytes
end
