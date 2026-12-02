-- WhatTheWhisper -- What we can honestly know about the other player.
--
-- WoW gives an addon no lookup for "tell me about this name". What it does give:
--   * the sender GUID on every chat event   -> class, race, (faction by race)
--   * the guild roster                      -> class, level, online
--   * the friends list                      -> class, level, online
--   * units currently in range              -> class, level
--   * an explicit /who, user-initiated only -> class, level, guild, zone
--
-- Everything below is one of those. Nothing is invented, and any field we do not
-- know stays nil so the UI can leave it out instead of showing a placeholder.

local _, ns = ...
local Compat = ns.Compat

local PlayerInfo = {}
ns.PlayerInfo = PlayerInfo

local cache = {}
local cacheCount = 0
local CACHE_LIMIT = 600


local function entry(fullName, create)
	if not fullName then return nil end
	local e = cache[fullName]
	if e then
		e.touched = GetTime()
		return e
	end
	if not create then return nil end
	if cacheCount >= CACHE_LIMIT then
		-- Drop the least recently touched quarter rather than clearing outright.
		-- Never somebody the player is watching: losing their "offline" would
		-- swallow the next "is now online", and a busy Trade channel brings in
		-- hundreds of new names an hour.
		local ordered = {}
		for name, info in pairs(cache) do
			if not PlayerInfo.WatchedAtAll(name) then
				ordered[#ordered + 1] = { name = name, t = info.touched or 0 }
			end
		end
		table.sort(ordered, function(a, b) return a.t < b.t end)
		for i = 1, math.floor(#ordered / 4) do
			cache[ordered[i].name] = nil
			cacheCount = cacheCount - 1
		end
	end
	e = { touched = GetTime() }
	cache[fullName] = e
	cacheCount = cacheCount + 1
	return e
end

-- Defined with the throttle it resets, further down.
local lastVerifiedClear

local function changed(fullName)
	ns.Bus.Fire(ns.EV.PLAYER_INFO_UPDATED, fullName)
end

--------------------------------------------------------------------------------
-- Recording
--------------------------------------------------------------------------------

-- Called for every incoming and outgoing whisper. The GUID is the most reliable
-- source we ever get, so it wins over everything else.
function PlayerInfo.Observe(fullName, guid)
	if not fullName then return end
	local e = entry(fullName, true)
	local dirty = false
	if guid and guid ~= "" and e.guid ~= guid then
		e.guid = guid
		local class, race, _, _, _, localizedRace = Compat.GetPlayerInfoByGUID(guid)
		if class and class ~= e.class then e.class = class dirty = true end
		if race and race ~= e.race then
			e.race = race
			-- The English name is what the faction table is keyed on; the
			-- localized one is what a German player expects to read.
			e.raceName = localizedRace or race
			local faction = Compat.FactionForRace(race)
			if faction then e.faction = faction end
			dirty = true
		end
	end
	if not e.class then
		local class, level = Compat.ClassFromVisibleUnit(fullName)
		if class then
			e.class = class
			if level and level > 0 then e.level = level end
			dirty = true
		end
	end
	e.lastSeen = time()
	if dirty then changed(fullName) end
end

function PlayerInfo.Set(fullName, fields)
	if not fullName or not fields then return end
	local e = entry(fullName, true)
	local dirty = false
	for k, v in pairs(fields) do
		if v ~= nil and e[k] ~= v then
			e[k] = v
			dirty = true
		end
	end
	-- Presence carries its own provenance, separate from where the profile data
	-- came from: how long an answer stays true depends on whether the client
	-- will tell us when it changes.
	if fields.online ~= nil then
		e.presenceAt = time()
		e.presenceSource = fields.presenceSource or fields.source or "observed"
	end
	if dirty then changed(fullName) end
end

--------------------------------------------------------------------------------
-- Presence
--------------------------------------------------------------------------------

-- Sources the client keeps up to date on its own: the guild roster and the
-- friends list both push an event when somebody logs in or out, so what they
-- last told us stays true until they tell us otherwise.
local LIVE_SOURCES = { guild = true, friend = true, bnet = true }

-- Everything else is a single observation at a point in time. Somebody who
-- whispered you was unquestionably online *then*; ten minutes later that is a
-- guess, and a green dot that is a guess is worse than no dot -- so it expires
-- back to "unknown" rather than going stale.
local PRESENCE_TTL = 180

-- The strongest presence evidence there is, and the one the addon was throwing
-- away: a message from somebody means they are online, and the server accepting
-- a message to them means the same. Every conversation has at least one.
function PlayerInfo.NoteActivity(fullName)
	if not fullName then return end
	local e = entry(fullName, true)
	-- What was on screen, not what was stored: an answer that has expired shows
	-- no dot, and being online again is a change.
	local wasOnline = PlayerInfo.IsOnline(fullName)
	-- A friend or guildmate the client already reports as online stays on that
	-- answer, which is kept up to date. Replaced by this one, it ran out after
	-- three minutes and the dot went with it.
	if not (wasOnline and LIVE_SOURCES[e.presenceSource]) then
		e.presenceSource = "message"
	end
	e.online = true
	e.presenceAt = time()
	e.lastSeen = e.presenceAt
	if not wasOnline then changed(fullName) end
end

function PlayerInfo.Get(fullName)
	return entry(fullName, false)
end

function PlayerInfo.GetClass(fullName)
	local e = cache[fullName]
	return e and e.class
end

-- true, false, or nil for "the client has not told us". nil is a real answer
-- and the UI draws nothing for it.
function PlayerInfo.IsOnline(fullName)
	local e = cache[fullName]
	if not e or e.online == nil then return nil end
	if LIVE_SOURCES[e.presenceSource] then return e.online end
	if not e.presenceAt then return e.online end
	if (time() - e.presenceAt) > PRESENCE_TTL then return nil end
	return e.online
end

PlayerInfo.PRESENCE_TTL = PRESENCE_TTL

--------------------------------------------------------------------------------
-- Roster scanning
--------------------------------------------------------------------------------

-- Writes one roster row into a cached entry and says whether anything a player
-- could see changed: the class, the level, or the answer to "online?". The time
-- of the sighting always moves, and so can which roster it came from -- someone
-- in the guild and on the friends list is seen by both -- but on their own
-- neither is news.
--
-- The zone comes with the row when the roster has one, and goes when they log
-- off: where somebody was is not where they are. A call without one (Verify)
-- leaves the last one alone.
--
-- Coming online is announced here, from false to true and nothing else. From
-- "unknown" it is the first sighting after login, and a list of everybody who
-- was already online is not news.
local function note(key, e, class, level, online, source, zone)
	local wasOnline = PlayerInfo.IsOnline(key)
	local oldZone = e.zone
	local anyChanged = (class and e.class ~= class) or (level and e.level ~= level)
	e.class = class or e.class
	e.level = level or e.level
	e.online = online
	e.presenceAt = time()
	e.presenceSource = source
	if online == false then
		if e.zone ~= nil then anyChanged = true end
		e.zone = nil
	elseif zone then
		if e.zone ~= zone then anyChanged = true end
		e.zone = zone
	end
	local isOnline = PlayerInfo.IsOnline(key)
	if wasOnline == false and isOnline == true and PlayerInfo.IsWatched(key) then
		ns.Bus.Fire(ns.EV.PLAYER_CAME_ONLINE, key)
	end
	-- A move, seen while online on both sides of it. The first zone after a
	-- login is where they are, not where they went.
	if wasOnline == true and isOnline == true and oldZone and oldZone ~= ""
		and zone and zone ~= "" and zone ~= oldZone and PlayerInfo.IsZoneWatched(key) then
		ns.Bus.Fire(ns.EV.PLAYER_ZONE_CHANGED, key, zone)
	end
	return anyChanged or isOnline ~= wasOnline
end

--------------------------------------------------------------------------------
-- Online alerts
--------------------------------------------------------------------------------

-- People the player asked to hear about when they log in, by conversation id.
-- Only friends, guildmates and Battle.net friends can be watched: the client
-- says when they log in. For anybody else it never does, and an alert that can
-- never fire is worse than none.
local function watchStore()
	return ns.db and ns.db.profile and ns.db.profile.watch
end

function PlayerInfo.IsWatched(id)
	local store = watchStore()
	return store ~= nil and id ~= nil and store[id] == true
end

-- Watched for either reason: their entry is kept and the rosters track them.
function PlayerInfo.WatchedAtAll(id)
	return PlayerInfo.IsWatched(id) or PlayerInfo.IsZoneWatched(id)
end

function PlayerInfo.CanWatch(conv)
	if not conv then return false end
	if conv.isBN then return conv.battleTag ~= nil end
	return Compat.IsFriend(conv.id) or Compat.IsGuildMember(conv.id)
end

-- Watching starts from what is true now, so the next login is the first alert.
function PlayerInfo.SetWatched(id, watched)
	local store = watchStore()
	if not store or not id then return end
	store[id] = watched and true or nil
	if watched and not Compat.IsBattleNet(id) then
		entry(id, true)
		lastVerifiedClear(id)
		PlayerInfo.Verify(id)
	end
end

-- People the player asked to hear about when they change zone. Same people as
-- above: the client only says where friends, guildmates and Battle.net friends
-- are. A guild roster is only as fresh as its last update, so a guildmate's
-- move can be told a little late.
local function zoneStore()
	return ns.db and ns.db.profile and ns.db.profile.watchZone
end

function PlayerInfo.IsZoneWatched(id)
	local store = zoneStore()
	return store ~= nil and id ~= nil and store[id] == true
end

-- Battle.net friends' zones, as last seen, for the ones being watched. Their
-- zone is read from the friends list live rather than kept in the cache.
local bnZones = {}

function PlayerInfo.SetZoneWatched(id, watched)
	local store = zoneStore()
	if not store or not id then return end
	store[id] = watched and true or nil
	bnZones[id] = nil
	if watched and not Compat.IsBattleNet(id) then
		entry(id, true)
		lastVerifiedClear(id)
		PlayerInfo.Verify(id)
	elseif watched then
		bnZones[id] = PlayerInfo.Zone(ns.ConversationManager.Get(id))
	end
end

-- A Battle.net friend's details changed: tell about the watched ones who moved.
function PlayerInfo.CheckBNZones()
	local store = zoneStore()
	if not store then return end
	for id in pairs(store) do
		if Compat.IsBattleNet(id) then
			local zone = PlayerInfo.Zone(ns.ConversationManager.Get(id))
			local old = bnZones[id]
			bnZones[id] = zone
			if old and zone and zone ~= old then
				ns.Bus.Fire(ns.EV.PLAYER_ZONE_CHANGED, id, zone)
			end
		end
	end
end

-- Where somebody is right now, or nil. Only while they are known to be online,
-- for the same reason the roster drops it when they log off.
function PlayerInfo.Zone(conv)
	if not conv then return nil end
	if conv.isBN then
		if not conv.bnetAccountID then return nil end
		local _, _, online, _, area = Compat.GetBNAccountInfoByID(conv.bnetAccountID)
		return online and area or nil
	end
	if PlayerInfo.IsOnline(conv.id) ~= true then return nil end
	local e = cache[conv.id]
	local zone = e and e.zone
	if zone and zone ~= "" then return zone end
	return nil
end

-- Both rosters are rescanned whole on every update, and in a large guild that
-- update arrives every few seconds -- another addon asking for the roster is
-- enough. Announcing each scan redrew the sidebar, the header and the details
-- panel every time whether or not anyone in them had changed, so only a scan
-- that changed something is announced.
local function scanGuild()
	local n = Compat.GetNumGuildMembers()
	if n == 0 then return end
	local anyChanged = false
	for i = 1, n do
		local name, level, classFile, online, zone = Compat.GetGuildRosterInfo(i)
		if name then
			local key = Compat.NormalizeName(name)
			-- Somebody watched is tracked whether or not they have said anything
			-- this session: their login is the thing being waited for.
			local e = cache[key] or (PlayerInfo.WatchedAtAll(key) and entry(key, true))
			if e then
				if e.source ~= "guild" then anyChanged = true end
				e.source = "guild"
				if note(key, e, classFile, level, online, "guild", zone) then anyChanged = true end
			end
		end
	end
	if anyChanged then ns.Bus.Fire(ns.EV.PLAYER_INFO_UPDATED, nil) end
end

local function scanFriends()
	local n = Compat.GetNumFriends()
	local anyChanged = false
	for i = 1, n do
		local name, level, _, connected, zone = Compat.GetFriendInfo(i)
		if name then
			local key = Compat.NormalizeName(name)
			local e = cache[key] or (PlayerInfo.WatchedAtAll(key) and entry(key, true))
			if e then
				if not e.source then
					e.source = "friend"
					anyChanged = true
				end
				if note(key, e, nil, level, connected, "friend", zone) then anyChanged = true end
			end
		end
	end
	if anyChanged then ns.Bus.Fire(ns.EV.PLAYER_INFO_UPDATED, nil) end
end

PlayerInfo.ScanGuild = scanGuild
PlayerInfo.ScanFriends = scanFriends

-- Asks the client, right now, whether somebody is online -- for the people it
-- can answer for: friends, the guild, and the group. Everybody else is a
-- stranger, and the client has no lookup for a stranger (/who is closed to
-- addons), so for them the answer stays whatever their messages and the
-- server's replies have shown, which expires.
--
-- Once per person per VERIFY_INTERVAL: the guild answer is a walk down the
-- roster, and a window being redrawn is not a reason to repeat it.
local VERIFY_INTERVAL = 5
local lastVerified = {}

lastVerifiedClear = function(id) lastVerified[id] = nil end

function PlayerInfo.Verify(fullName)
	if not fullName or Compat.IsBattleNet(fullName) then return nil end
	local now = GetTime()
	if lastVerified[fullName] and now - lastVerified[fullName] < VERIFY_INTERVAL then
		return PlayerInfo.IsOnline(fullName)
	end
	lastVerified[fullName] = now

	local online, source = Compat.GetLivePresence(fullName)
	if online == nil then return PlayerInfo.IsOnline(fullName) end
	local e = entry(fullName, true)
	if note(fullName, e, nil, nil, online, source) then changed(fullName) end
	return online
end

--------------------------------------------------------------------------------
-- /who results the player asked for
--------------------------------------------------------------------------------

-- The addon never sends a /who. C_FriendList.SendWho is restricted on every
-- supported client and blocked outright from addon code, click or no click,
-- with an ADDON_ACTION_BLOCKED warning naming this addon. But when the player
-- types /who themselves, the answer is there for anyone to read, and it is the
-- only source of a stranger's guild and zone -- so every result that names
-- somebody this addon has a thread with is taken in. Nobody else is recorded.
function PlayerInfo.HandleWhoResults()
	local anyChanged = false
	for i = 1, Compat.GetNumWhoResults() do
		local name, level, classFile, guild, zone = Compat.GetWhoInfo(i)
		local key = name and Compat.NormalizeName(name)
		if key and (cache[key] or ns.ConversationManager.Get(key)) then
			PlayerInfo.Set(key, {
				level = level, class = classFile, guild = guild,
				zone = zone, online = true, source = "who",
				presenceSource = "who",
			})
			anyChanged = true
		end
	end
	return anyChanged
end

--------------------------------------------------------------------------------
-- Display helpers
--------------------------------------------------------------------------------

-- One line for the conversation header, built only out of what the client has
-- actually told us: "Level 70 Shaman - <Wildhammer Clan> - Stormwind City".
-- Anything unknown is simply absent; nothing here is a placeholder.
function PlayerInfo.StatusLine(fullName, isBN)
	if isBN then
		return nil
	end
	local e = cache[fullName]
	local parts = {}
	if e then
		if e.level and e.level > 0 then
			parts[#parts + 1] = string.format(_G.LEVEL and (_G.LEVEL .. " %d") or "Level %d", e.level)
		end
		if e.class then
			local localized = _G.LOCALIZED_CLASS_NAMES_MALE and _G.LOCALIZED_CLASS_NAMES_MALE[e.class]
			parts[#parts + 1] = localized or e.class
		end
		-- Guild and zone come from a /who, are recorded, and were never shown.
		if e.guild and e.guild ~= "" then
			parts[#parts + 1] = "<" .. e.guild .. ">"
		end
		if e.zone and e.zone ~= "" then
			parts[#parts + 1] = e.zone
		end
	end
	if Compat.IsCrossRealm(fullName) then
		parts[#parts + 1] = Compat.RealmOf(fullName)
	end
	if #parts == 0 then return nil end
	return table.concat(parts, " \194\183 ")   -- middle dot
end

-- The shortest honest line about somebody: what they are doing right now if the
-- client has said, otherwise the one fact most worth the space. Used under the
-- name when the details panel is already spelling everything else out, so that
-- the header carries something rather than nothing.
function PlayerInfo.ShortLine(fullName, isBN)
	if isBN then return nil end
	local online = PlayerInfo.IsOnline(fullName)
	if online ~= nil then return online and "online" or "offline" end
	local e = cache[fullName]
	if e and e.class then
		local names = _G.LOCALIZED_CLASS_NAMES_MALE
		return "class", (names and names[e.class]) or e.class
	end
	if Compat.IsCrossRealm(fullName) then
		return "text", Compat.RealmOf(fullName)
	end
	return nil
end

-- The word for the status dot, so a tooltip can say what the colour means.
function PlayerInfo.PresenceLabel(fullName)
	local online = PlayerInfo.IsOnline(fullName)
	if online == nil then return nil end
	return online and "online" or "offline"
end

function PlayerInfo.Wipe()
	wipe(cache)
	wipe(lastVerified)
	cacheCount = 0
end
