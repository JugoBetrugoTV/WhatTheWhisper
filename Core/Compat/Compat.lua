-- WhatTheWhisper -- Cross-client compatibility layer.
--
-- Everything in this file is written against the *smallest* API surface shared by
-- Classic Era 1.15, TBC 2.5.6, MoP Classic 5.5.4 and Retail 12.1. Where a client
-- offers something better, it is detected here (never assumed) and the flavour
-- files in this folder specialise the behaviour.
--
-- Rule for the rest of the codebase: never call a C_* namespace or a version
-- specific global directly. Go through ns.Compat.

local ADDON_NAME, ns = ...

local Compat = {}
ns.Compat = Compat

local _G = _G
local select, type, pcall, tonumber = select, type, pcall, tonumber
local strmatch, strfind, gsub = string.match, string.find, string.gsub

--------------------------------------------------------------------------------
-- Flavour detection
--------------------------------------------------------------------------------

local buildVersion, buildNumber, _, tocVersion = GetBuildInfo()
tocVersion = tonumber(tocVersion) or 0

-- WOW_PROJECT_ID is authoritative where it exists; the interface number is the
-- fallback for anything that predates it or ships it inconsistently.
local projectID = _G.WOW_PROJECT_ID

-- Forever -- "Camelot" in Blizzard's own interface source -- is the one flavour
-- the project ID cannot be trusted for, so it is asked about first.
--
-- Its files sit in the mainline family: Blizzard_BNet ships only a Mainline
-- directory and loads it with [AllowLoadGameType mainline], and that file opens
-- with `WOW_PROJECT_ID = WOW_PROJECT_ID or WOW_PROJECT_MAINLINE`. So a client
-- that is emphatically not Retail can answer WOW_PROJECT_MAINLINE to the
-- question every other flavour answers honestly, and asking the ID first would
-- have named Forever "Retail" and given it Retail's thirteen classes.
--
-- The interface number has no such ambiguity. 1.60.x is Forever and nothing
-- else: Classic Era is 1.13-1.15 (11300-11599) and TBC starts at 20000, so the
-- whole 16xxx-19xxx range belongs to this client line and to no other.
local FOREVER_FLOOR, FOREVER_CEILING = 16000, 20000

local flavor
if tocVersion >= FOREVER_FLOOR and tocVersion < FOREVER_CEILING then
	flavor = "forever"
elseif projectID and _G.WOW_PROJECT_MAINLINE and projectID == _G.WOW_PROJECT_MAINLINE then
	flavor = "retail"
elseif projectID and _G.WOW_PROJECT_CLASSIC and projectID == _G.WOW_PROJECT_CLASSIC then
	flavor = "classic"
elseif projectID and _G.WOW_PROJECT_BURNING_CRUSADE_CLASSIC
	and projectID == _G.WOW_PROJECT_BURNING_CRUSADE_CLASSIC then
	flavor = "tbc"
elseif projectID and _G.WOW_PROJECT_MISTS_CLASSIC
	and projectID == _G.WOW_PROJECT_MISTS_CLASSIC then
	flavor = "mop"
elseif tocVersion >= 100000 then
	flavor = "retail"
elseif tocVersion >= 50000 then
	flavor = "mop"
elseif tocVersion >= 40000 then
	flavor = "cata"
elseif tocVersion >= 30000 then
	flavor = "wrath"
elseif tocVersion >= 20000 then
	flavor = "tbc"
else
	flavor = "classic"
end

Compat.flavor       = flavor
Compat.tocVersion   = tocVersion
Compat.buildVersion = buildVersion
Compat.buildNumber  = tonumber(buildNumber) or 0

Compat.isRetail     = (flavor == "retail")
Compat.isForever    = (flavor == "forever")
Compat.isClassicEra = (flavor == "classic")
Compat.isTBC        = (flavor == "tbc")
Compat.isWrath      = (flavor == "wrath")
Compat.isCata       = (flavor == "cata")
Compat.isMoP        = (flavor == "mop")
-- "Modern" means the 9.0+ Lua API shape (C_ namespaces widely available).
-- Forever is modern by engine and Vanilla by content, which is the whole point
-- of it: the API surface is the current one, the world has nine classes.
Compat.isModern     = Compat.isRetail or Compat.isForever or Compat.isMoP or Compat.isCata
Compat.isClassicLike = not (Compat.isRetail or Compat.isForever)

--------------------------------------------------------------------------------
-- Capability probes
--
-- Probing is done once, at load, against a throwaway frame. Probing beats
-- version checks because Blizzard backports things into Classic without warning.
--------------------------------------------------------------------------------

local probeFrame = CreateFrame("Frame")
probeFrame:Hide()
local probeTex = probeFrame:CreateTexture(nil, "BACKGROUND")
local probeFS  = probeFrame:CreateFontString(nil, "BACKGROUND")

local function has(obj, method)
	return type(obj) == "table" and type(obj[method]) == "function"
end

Compat.hasMasks         = has(probeFrame, "CreateMaskTexture") and has(probeTex, "AddMaskTexture")
Compat.hasClipsChildren = has(probeFrame, "SetClipsChildren")
Compat.hasVertexOffset  = has(probeTex, "SetVertexOffset")
Compat.hasColorTexture  = has(probeTex, "SetColorTexture")
Compat.hasHyperlinks    = has(probeFrame, "SetHyperlinksEnabled")
Compat.hasResizeBounds  = has(probeFrame, "SetResizeBounds")
Compat.hasStringHeight  = has(probeFS, "GetStringHeight")
Compat.hasFontValidate  = has(probeFS, "SetFont")

-- Gradients: Dragonflight replaced SetGradientAlpha(orientation, r,g,b,a, r,g,b,a)
-- with SetGradient(orientation, colorA, colorB). TBC 2.5 still has the old one.
local hasNewGradient = false
if has(probeTex, "SetGradient") and type(_G.CreateColor) == "function" then
	hasNewGradient = pcall(function()
		probeTex:SetGradient("HORIZONTAL", _G.CreateColor(0, 0, 0, 1), _G.CreateColor(1, 1, 1, 1))
	end)
end
local hasOldGradient = has(probeTex, "SetGradientAlpha")
Compat.hasGradient = hasNewGradient or hasOldGradient
-- Which of the two a client has, read each time a gradient is set so a test can
-- play out the other one.
Compat.gradientAPI = (hasNewGradient and "new") or (hasOldGradient and "old") or nil

-- Recorded at load, before any setting exists, so the ring buffer already holds
-- the client's real capabilities by the time anyone types /wtw debug.
ns.Debug.Log("compat",
	"%s toc %s build %s: masks=%s clip=%s gradient=%s(new=%s) hyperlinks=%s resize=%s",
	flavor, tostring(tocVersion), tostring(buildVersion),
	tostring(Compat.hasMasks), tostring(Compat.hasClipsChildren),
	tostring(Compat.hasGradient), tostring(hasNewGradient),
	tostring(Compat.hasHyperlinks), tostring(Compat.hasResizeBounds))

--------------------------------------------------------------------------------
-- Drawing helpers that differ between clients
--------------------------------------------------------------------------------

-- A two-colour gradient on a texture. `orientation` is "VERTICAL" (the first
-- colour at the bottom, the second at the top) or "HORIZONTAL" (left, then
-- right), whichever of the client's two calls is there. With neither, the texture
-- is left the average of the two: flat, but the right colour, so a gradient is
-- always an improvement and never a requirement.
function Compat.SetGradient(texture, orientation, r1, g1, b1, a1, r2, g2, b2, a2)
	local api = Compat.gradientAPI
	if api == "new" then
		local ok = pcall(texture.SetGradient, texture, orientation,
			_G.CreateColor(r1, g1, b1, a1), _G.CreateColor(r2, g2, b2, a2))
		if ok then
			-- The call replaces the vertex colour; a colour a caller set before
			-- would otherwise be multiplied in by clients that keep it.
			return true
		end
	elseif api == "old" then
		if pcall(texture.SetGradientAlpha, texture, orientation,
			r1, g1, b1, a1, r2, g2, b2, a2) then return true end
	end
	texture:SetVertexColor((r1 + r2) / 2, (g1 + g2) / 2, (b1 + b2) / 2, (a1 + a2) / 2)
	return false
end

function Compat.SetClipsChildren(frame, enabled)
	if Compat.hasClipsChildren then
		frame:SetClipsChildren(enabled and true or false)
		return true
	end
	return false
end

function Compat.SetResizeBounds(frame, minW, minH, maxW, maxH)
	if Compat.hasResizeBounds then
		frame:SetResizeBounds(minW, minH, maxW, maxH)
	else
		if frame.SetMinResize then frame:SetMinResize(minW, minH) end
		if frame.SetMaxResize and maxW and maxH then frame:SetMaxResize(maxW, maxH) end
	end
end

--------------------------------------------------------------------------------
-- Pixel perfection
--------------------------------------------------------------------------------

local physicalHeight
function Compat.GetPhysicalHeight()
	if physicalHeight then return physicalHeight end
	if type(_G.GetPhysicalScreenSize) == "function" then
		local ok, _, h = pcall(_G.GetPhysicalScreenSize)
		if ok and h and h > 0 then
			physicalHeight = h
			return h
		end
	end
	physicalHeight = math.max(600, (GetScreenHeight() or 768) * (UIParent:GetEffectiveScale() or 1))
	return physicalHeight
end

-- Invalidate the cached resolution when the display changes.
function Compat.ResetPhysicalHeight()
	physicalHeight = nil
end

--------------------------------------------------------------------------------
-- Names and realms
--------------------------------------------------------------------------------

-- The realm as it appears in "Name-Realm": no spaces, apostrophes or dashes.
local function squeezeRealm(realm)
	if type(realm) ~= "string" then return nil end
	realm = gsub(realm, "%s+", "")
	realm = gsub(realm, "'", "")
	realm = gsub(realm, "%-", "")
	return realm ~= "" and realm or nil
end

-- Your own realm, or "" while the client cannot say yet.
--
-- Early in a login the client can answer with nothing: GetNormalizedRealmName
-- with nil, GetRealmName with "". This used to keep that empty answer for the
-- whole session, and everything built on it went wrong at once. Every name
-- became "Thrall-" with nothing after the dash, which no server accepts, so no
-- whisper went anywhere; and the character's own history key became "Name-",
-- an empty store, so all saved conversations seemed to be gone. Only a real
-- answer is kept now, and each source is asked in turn until one has one.
local myRealm
function Compat.GetRealmName()
	if myRealm then return myRealm end
	local realm
	if type(_G.GetNormalizedRealmName) == "function" then
		local ok, value = pcall(_G.GetNormalizedRealmName)
		if ok and type(value) == "string" and value ~= "" then realm = value end
	end
	if not realm and type(_G.GetRealmName) == "function" then
		local ok, value = pcall(_G.GetRealmName)
		if ok then realm = squeezeRealm(value) end
	end
	if not realm and type(_G.UnitFullName) == "function" then
		local ok, _, value = pcall(_G.UnitFullName, "player")
		if ok then realm = squeezeRealm(value) end
	end
	if not realm then return "" end
	myRealm = realm
	return realm
end

function Compat.RealmKnown()
	return Compat.GetRealmName() ~= ""
end

-- The region the client is playing in: 1 Americas and Oceania, 2 Korea, 3 Europe,
-- 4 Taiwan, 5 China -- or nil where the client cannot say.
function Compat.GetRegion()
	if type(_G.GetCurrentRegion) ~= "function" then return nil end
	local ok, region = pcall(_G.GetCurrentRegion)
	return ok and tonumber(region) or nil
end

-- "Thrall" -> "Thrall-Blackrock"; "Thrall-Draenor" is returned unchanged.
-- Battle.net keys ("BN:tag#1234") pass through untouched.
--
-- A dash with nothing after it is dropped first: it is what an older version
-- left behind when it did not know the realm, and "Thrall-" would otherwise
-- become "Thrall--Blackrock". While the realm is unknown the bare name is
-- returned rather than one with an empty realm; the addon does not start
-- until it knows (Core.lua), so that is a last resort, not a normal key.
function Compat.NormalizeName(name)
	if not name or name == "" then return nil end
	if strfind(name, "^BN:") then return name end
	name = gsub(name, "%-+$", "")
	if name == "" then return nil end
	local base, realm = strmatch(name, "^([^%-]+)%-(.+)$")
	if base then
		realm = gsub(realm, "%s+", "")
		return base .. "-" .. realm
	end
	local own = Compat.GetRealmName()
	if own == "" then return name end
	return name .. "-" .. own
end

-- Display form: drop the realm when it is our own.
function Compat.ShortName(fullName)
	if not fullName then return "" end
	if strfind(fullName, "^BN:") then
		return (gsub(fullName, "^BN:", ""))
	end
	fullName = gsub(fullName, "%-+$", "")
	local base, realm = strmatch(fullName, "^([^%-]+)%-(.+)$")
	if not base then return fullName end
	if realm == Compat.GetRealmName() then return base end
	return base
end

function Compat.RealmOf(fullName)
	if not fullName or strfind(fullName, "^BN:") then return nil end
	local _, realm = strmatch(fullName, "^([^%-]+)%-(.+)$")
	return realm
end

function Compat.IsCrossRealm(fullName)
	local realm = Compat.RealmOf(fullName)
	return realm ~= nil and realm ~= Compat.GetRealmName()
end

-- WoW Forever names a character with a first and a second name ("Matt Loc"),
-- unique in the whole region, and has no realm suffix: there is one realm per
-- ruleset. The client still reports a realm name internally, so this addon's
-- keys keep their "-Realm" like everywhere else -- but it must never reach the
-- server. "Matt Loc-ClassicBetaPvE2" is answered with "No player named ... is
-- currently playing", which is how every whisper sent from the window failed.
Compat.namesHaveRealms = not Compat.isForever

-- A player's name as typed, or as the client handed it over, turned into this
-- addon's key. Every word is capitalised, because a Forever name has two and a
-- key that differs from the one a whisper arrives under only in the case of the
-- second name ("Matt loc") is a second thread with the same person.
function Compat.PlayerID(name)
	if type(name) ~= "string" then return nil end
	name = gsub(gsub(gsub(name, "^%s+", ""), "%s+$", ""), "%s+", " ")
	if name == "" then return nil end
	if strfind(name, "^BN:") then return name end
	local base, realm = strmatch(name, "^([^%-]+)%-(.+)$")
	base = gsub(base or name, "%S+", function(word) return ns.Text.UpperFirst(word) end)
	return Compat.NormalizeName(realm and (base .. "-" .. realm) or base)
end

-- The name as the server wants it for a whisper, an invite or the ignore list.
--
-- Someone on your own realm is addressed without one, which is how the client
-- itself replies and the one form every client accepts. On Forever nobody is
-- addressed with one at all. Anyone else keeps "Name-Realm".
--
-- A name with a space in it is a Forever name whatever the flavour detection
-- concluded: no other client allows a space in a character name, and on the
-- one that does, a realm suffix is exactly what makes the server find nobody.
-- So that shape alone is enough to leave the realm off.
function Compat.WireName(id)
	if type(id) ~= "string" or id == "" then return id end
	if strfind(id, "^BN:") then return id end
	-- "Thrall-", from a session that did not know the realm. The server finds
	-- nobody of that name; "Thrall" is the player on your own realm it meant.
	id = gsub(id, "%-+$", "")
	local base, realm = strmatch(id, "^([^%-]+)%-(.+)$")
	if not base then return id end
	if not Compat.namesHaveRealms or realm == Compat.GetRealmName() then return base end
	if strfind(base, "%s") then return base end
	return id
end

-- The client's own naming rules, applied before anything is sent.
--
-- This is not cosmetic. SendChatMessage accepts any string: whisper a name that
-- cannot exist and the message is added, echoed nowhere, and the only sign that
-- nobody received it is one line in the default chat frame -- which this addon
-- may well be hiding. So a name that the game could never issue is refused at
-- the point the player types it, and the ones that merely turn out not to be
-- online are caught afterwards by the server's reply.
--
-- Returns true, or false plus a reason token the caller turns into text.
local NAME_MIN_CHARS, NAME_MAX_CHARS = 2, 12
local FOREVER_PART_MAX_CHARS = 24
local REALM_MAX_CHARS = 32

function Compat.ValidatePlayerName(name)
	if type(name) ~= "string" then return false, "empty" end
	name = gsub(gsub(name, "^%s+", ""), "%s+$", "")
	if name == "" then return false, "empty" end

	-- A BattleTag is a different namespace with different rules: digits are part
	-- of it, and the discriminator is what makes it unique.
	if strfind(name, "^BN:") or strfind(name, "#") then
		local tag = gsub(name, "^BN:", "")
		local base, discriminator = strmatch(tag, "^([^#]+)#(%d+)$")
		if not base or base == "" then return false, "battletag" end
		if #discriminator < 3 then return false, "battletag" end
		return true
	end

	local base, realm = strmatch(name, "^([^%-]+)%-(.+)$")
	base = base or name

	-- Escape sequences would be interpreted by the chat frame, so they are
	-- rejected before length is even considered.
	if strfind(base, "|") or (realm and strfind(realm, "|")) then
		return false, "name"
	end

	-- A Forever name is two words, and the second one is not optional: the
	-- server finds nobody by a first name alone. Blizzard has not published
	-- length limits for them, so the check is on the shape -- two words of
	-- letters -- with a generous ceiling rather than a guessed exact one.
	if not Compat.namesHaveRealms then
		local first, second = strmatch(gsub(base, "%s+", " "), "^(%S+) (%S+)$")
		if not first then return false, "twoNames" end
		for _, part in ipairs({ first, second }) do
			if strfind(part, "%d") or strfind(part, "%p") then return false, "name" end
			local length = ns.Text.Len(part)
			if length < NAME_MIN_CHARS or length > FOREVER_PART_MAX_CHARS then
				return false, "twoNames"
			end
		end
		return true
	end

	-- Letters only. Bytes above 0x7F are left alone because that is where every
	-- accented letter in a European name lives; what is refused is what the
	-- client refuses -- digits, spaces and punctuation.
	if strfind(base, "%d") or strfind(base, "%s") or strfind(base, "%p") then
		return false, "name"
	end
	local length = ns.Text.Len(base)
	if length < NAME_MIN_CHARS or length > NAME_MAX_CHARS then
		return false, "length"
	end

	if realm then
		realm = gsub(realm, "%s+", "")
		if realm == "" then return false, "realm" end
		if strfind(realm, "%d") then return false, "realm" end
		if ns.Text.Len(realm) > REALM_MAX_CHARS then return false, "realm" end
	end
	return true
end

Compat.NAME_MIN_CHARS, Compat.NAME_MAX_CHARS = NAME_MIN_CHARS, NAME_MAX_CHARS

function Compat.IsBattleNet(key)
	return key and strfind(key, "^BN:") ~= nil
end

-- On Forever UnitName is not a name at all: for other players it answers the
-- first name, with the second name where the realm normally is, and it is not
-- even consistent about the player. GetUnitName(unit, true) is the chat form,
-- "First Last", every time.
local function foreverUnitName(unit)
	if type(_G.GetUnitName) ~= "function" then return nil end
	local ok, name = pcall(_G.GetUnitName, unit, true)
	if not ok then return nil end
	return Compat.ReadableText(name)
end

local myFullName
-- Kept only once the realm is known: an answer made without it is the wrong
-- key for this character's history, and caching it kept it wrong all session.
function Compat.PlayerFullName()
	if myFullName then return myFullName end
	local full = Compat.NormalizeName(Compat.PlayerName() or "")
	if Compat.RealmKnown() then myFullName = full end
	return full
end

-- Your own character, without the realm. Never secret -- the client does not
-- hide you from yourself -- so this one needs no probe.
function Compat.PlayerName()
	if not Compat.namesHaveRealms then
		local name = foreverUnitName("player")
		if name and name ~= "" then return (gsub(name, "%-.*$", "")) end
	end
	return (UnitName("player"))
end

-- A unit's name, spelled the way this addon spells names, or nil.
--
-- UnitName is one of the calls that answers with a *secret value* in restricted
-- content: an arena opponent's name is deliberately not knowable, and reading
-- one -- including comparing it to the empty string, or running gsub over it --
-- is a hard error that taints whatever ran it. An arena target therefore printed
-- an error for every avatar the addon drew.
--
-- nil means "this unit is not one we may identify", which in an arena is the
-- correct answer rather than a fault. Name and realm are probed separately
-- because the client can hide either one on its own.
function Compat.UnitFullName(unit)
	if not Compat.namesHaveRealms then
		local name = foreverUnitName(unit)
		if not name or name == "" then return nil end
		return Compat.NormalizeName(name)
	end
	local ok, name, realm = pcall(UnitName, unit)
	if not ok then return nil end
	name = Compat.ReadableText(name)
	if not name or name == "" then return nil end
	-- A realm takes three answers, not two. Not given means "the same realm as
	-- yours", which is knowable. Given but unreadable means we do not know which
	-- realm, and filling in your own would put a stranger's portrait on a
	-- friend's thread -- so that unit is simply not identified.
	if realm ~= nil then
		realm = Compat.ReadableText(realm)
		if realm == nil then return nil end
		if realm ~= "" then
			return name .. "-" .. gsub(realm, "%s+", "")
		end
	end
	return Compat.NormalizeName(name)
end

--------------------------------------------------------------------------------
-- Chat
--------------------------------------------------------------------------------

-- Chat payloads are not always readable.
--
-- In arenas, rated battlegrounds and other restricted content the client hands
-- out *secret values* instead of strings. An addon may not look inside one: any
-- read is a hard error, and the attempt taints whatever ran it.
--
-- The client has its own answer to "is this one of those", and it is the one to
-- use: `issecretvalue` and `hasanysecretvalues` are globals wherever secret
-- values exist. Older clients have neither, and also have no secret values, so
-- there the answer is simply no.
local issecretvalue = _G.issecretvalue
local hasanysecretvalues = _G.hasanysecretvalues

function Compat.IsSecretValue(value)
	if not issecretvalue then return false end
	local ok, secret = pcall(issecretvalue, value)
	return ok and secret == true
end

-- Whether any of these is one. Asked of a whole event's arguments at once,
-- before anything has looked at any of them.
function Compat.HasAnySecretValues(...)
	if not hasanysecretvalues then return false end
	local ok, any = pcall(hasanysecretvalues, ...)
	return ok and any == true
end

-- Whether the client is withholding chat from addons at all right now. True
-- inside an arena or a rated battleground, false everywhere else. This is the
-- question to ask before putting a message aside, and again before taking it
-- back out.
local inChatLockdown = _G.C_ChatInfo and _G.C_ChatInfo.InChatMessagingLockdown
function Compat.InChatMessagingLockdown()
	if not inChatLockdown then return false end
	local ok, locked = pcall(inChatLockdown)
	return ok and locked == true
end

-- Whether the client is applying secret restrictions right now.
--
-- A third question again, and the broadest one. `issecretvalue` existing says
-- the client *can* withhold values; InChatMessagingLockdown says chat in
-- particular is being withheld; this says the restricted state is switched on
-- at all. All four supported clients ship C_Secrets, so the presence of the
-- function is not a flavour test and must not be used as one -- it is the
-- answer that varies, not the API.
--
-- Returns nil, not false, on a client that does not answer. "I was not told"
-- and "I was told no" read the same in an `if`, and the difference is the whole
-- point of asking: nothing here is allowed to turn into "Classic has no
-- secrets". Nothing in the event path branches on this; it is what a bug report
-- needs in order to say whether the player was under restrictions when the
-- thing went wrong.
function Compat.HasSecretRestrictions()
	local secrets = _G.C_Secrets
	if not secrets or type(secrets.HasSecretRestrictions) ~= "function" then
		return nil
	end
	local ok, restricted = pcall(secrets.HasSecretRestrictions)
	if not ok then return nil end
	return restricted == true
end

-- Whether the client will carry a whisper the player has typed here.
--
-- This asks InChatMessagingLockdown and nothing else, and the reason is worth
-- writing down because getting it wrong shipped once.
--
-- C_ChatInfo.AreOutgoingAddonChatMessagesRestricted looks like the precise
-- answer and is not. Blizzard's own documentation: "Returns false if addons are
-- allowed to send outgoing chat messages. This is controlled on a realm-by-realm
-- basis (tournament realms allow it)". That is about SendAddonMessage -- the
-- hidden channel addons talk to each other on -- and it is a property of the
-- realm, not of where the player is standing. On an ordinary realm it says
-- restricted, permanently, and gating whispers on it refused every message the
-- player ever typed with "Whispers cannot be sent from here."
--
-- So that function is never the gate for anything here. The addon messages
-- this addon does send (Modules/Comm.lua) go through SendAddonWhisper below,
-- which asks InChatMessagingLockdown too and treats any refusal as "not sent".
--
-- InChatMessagingLockdown is the documented signal for player chat: "API
-- security restrictions regarding chat messaging are in effect". It is true in
-- an arena or a rated battleground and false everywhere else.
function Compat.OutgoingChatRestricted()
	return Compat.InChatMessagingLockdown()
end

-- The hidden channel two copies of this addon talk on. Registered once; false
-- where the client has no addon messages at all.
function Compat.RegisterAddonPrefix(prefix)
	local info = _G.C_ChatInfo
	local register = info and info.RegisterAddonMessagePrefix or _G.RegisterAddonMessagePrefix
	if type(register) ~= "function" then return false end
	local ok = pcall(register, prefix)
	return ok
end

-- One addon message to one character. Never in chat lockdown, and anything
-- other than a clean answer counts as not sent: the retail client answers with
-- a result code, older ones with nothing.
function Compat.SendAddonWhisper(prefix, text, target)
	if Compat.InChatMessagingLockdown() then return false end
	local info = _G.C_ChatInfo
	local sendAddon = info and info.SendAddonMessage or _G.SendAddonMessage
	if type(sendAddon) ~= "function" then return false end
	local ok, result = pcall(sendAddon, prefix, text, "WHISPER", Compat.WireName(target))
	if not ok then return false end
	return result == nil or result == true or result == 0
end

-- Whether the client still has anything to say about a chat line. A line ages
-- out of the client's store and never comes back; being told so is the
-- difference between giving up at once and waiting out a timeout for nothing.
-- Returns nil on a client that does not answer, which means "keep asking".
function Compat.IsValidChatLine(lineID)
	local info = _G.C_ChatInfo
	if not info or type(info.IsValidChatLine) ~= "function" then return nil end
	if type(lineID) ~= "number" then return false end
	local ok, valid = pcall(info.IsValidChatLine, lineID)
	if not ok then return nil end
	return valid == true
end

-- Returns the value when it can be read, and nil when it cannot. nil is a normal
-- answer here, not a fault: being in an arena is not an error.
--
-- The fallback path, for a client with no `issecretvalue`, does the reading
-- inside a pcall -- including the comparison, because the result of a read on a
-- secret is itself secret.
function Compat.ReadableText(value)
	if value == nil then return nil end
	if issecretvalue then
		if Compat.IsSecretValue(value) then return nil end
		return type(value) == "string" and value or nil
	end
	local ok, readable = pcall(function()
		return type(value) == "string" and strfind(value, "", 1, true) == 1
	end)
	if not ok or readable ~= true then return nil end
	return value
end

-- The same question for a value that is meant to be a number. A Battle.net
-- account id arrives beside the text and can be withheld on its own; testing it
-- for truth, or using it as a table key, is a read like any other.
function Compat.ReadableNumber(value)
	if value == nil then return nil end
	if Compat.IsSecretValue(value) then return nil end
	return type(value) == "number" and value or nil
end

-- The message the client would not hand over live.
--
-- A chat line's ID is never secret. Keeping it is what makes a withheld message
-- recoverable: once the restriction lifts, the client will answer for that line,
-- and a whisper sent to you in an arena ends up in its conversation after the
-- arena instead of being lost. Returns text, sender, guid -- each nil on its own
-- if the client still will not say.
function Compat.GetChatLine(lineID)
	local info = _G.C_ChatInfo
	if not info or type(lineID) ~= "number" then return nil end
	local function ask(fn)
		if type(fn) ~= "function" then return nil end
		local ok, value = pcall(fn, lineID)
		if not ok then return nil end
		return Compat.ReadableText(value)
	end
	return ask(info.GetChatLineText), ask(info.GetChatLineSenderName),
		ask(info.GetChatLineSenderGUID)
end

-- What the client told us, or nil.
--
-- Two different kinds of "nothing", answered the same way on purpose: a field
-- the client has not resolved yet comes back as an empty string, and one it will
-- not resolve at all -- in an arena, a battleground, any restricted content --
-- comes back as a secret value, where even the test against "" would be a read
-- and a hard error. Both mean "we have not been told", which the rest of the
-- addon already knows how to wait for.
--
-- Every reader below that hands a client string outward goes through these, so
-- that nothing further away has to know restricted content exists.
local function knownText(value)
	value = Compat.ReadableText(value)
	if value == nil or value == "" then return nil end
	return value
end

-- type() reads the tag rather than the contents, so it is safe on a secret.
-- Passing one on as a number would only move the error somewhere harder to find.
local function knownNumber(value)
	if type(value) ~= "number" then return nil end
	return value
end

-- Sending, through whichever door this client leaves open.
--
-- Retail moved chat behind C_ChatInfo and Battle.net behind C_BattleNet; the
-- bare globals are still there on the Classic flavours and still there on Retail
-- as of 12.1, but a function that is being moved is a function to stop reaching
-- for directly. Same arguments either way -- the namespaced versions are the
-- same functions under a new roof -- so this is a lookup, not two code paths.
local function sendChat(...)
	local info = _G.C_ChatInfo
	if info and type(info.SendChatMessage) == "function" then
		return pcall(info.SendChatMessage, ...)
	end
	if type(_G.SendChatMessage) == "function" then
		return pcall(_G.SendChatMessage, ...)
	end
	return false
end

-- Party, raid, instance, guild or officer chat; or a channel, by number.
function Compat.SendGroupChat(text, chatType, channelIndex)
	if not text or text == "" or not chatType then return false end
	return (sendChat(text, chatType, nil, channelIndex))
end

-- A channel's number this session, from its name ("Trade" finds "Trade - City"
-- too). nil when the player is not in it.
function Compat.FindChannelIndex(name)
	if type(name) ~= "string" or name == "" or type(_G.GetChannelList) ~= "function" then
		return nil
	end
	local list = { pcall(_G.GetChannelList) }
	if not list[1] then return nil end
	local lowered = name:lower()
	for i = 2, #list, 3 do
		local index, channel = list[i], list[i + 1]
		if type(channel) == "string" then
			local c = channel:lower()
			if c == lowered or c:sub(1, #lowered + 3) == lowered .. " - " then return index end
		end
	end
	return nil
end

function Compat.SendWhisper(target, text)
	if not target or not text or text == "" then return false end
	return (sendChat(text, "WHISPER", nil, Compat.WireName(target)))
end

-- A call that did not throw is not a message that was sent. Two APIs, two
-- contracts, and merging them would take the weaker promise for both.
--
-- C_BattleNet.SendWhisper returns a boolean saying whether it went. Only true is
-- true: nil from it is not modesty, it is the function not having answered the
-- question it is documented to answer, and reporting that as delivered puts a
-- tick beside a message nobody received.
--
-- BNSendWhisper, the old global, returns nothing at all. There the call coming
-- back without throwing is the best signal there is, and reading its silence as
-- failure would mark every message on a client that only has it as undelivered.
function Compat.SendBNWhisper(bnetAccountID, text)
	if type(bnetAccountID) ~= "number" or not text or text == "" then return false end
	local battlenet = _G.C_BattleNet
	if battlenet and type(battlenet.SendWhisper) == "function" then
		local ok, sent = pcall(battlenet.SendWhisper, bnetAccountID, text)
		return ok and sent == true
	end
	if type(_G.BNSendWhisper) == "function" then
		return (pcall(_G.BNSendWhisper, bnetAccountID, text))
	end
	return false
end

-- Chat message filters. Every supported client keeps the registry on
-- ChatFrameUtil (Blizzard_ChatFrameBase); the ChatFrame_* globals are only
-- aliases of it, defined in Blizzard_DeprecatedChatInfo -- which loads only
-- while the loadDeprecationFallbacks CVar is on, and which Blizzard says will be
-- removed at the next expansion. Relying on the alias meant "keep whispers out
-- of the chat frame" silently did nothing for anyone with that CVar off.
local function chatFilterApi(method, legacy)
	local util = _G.ChatFrameUtil
	if type(util) == "table" and type(util[method]) == "function" then return util[method] end
	if type(_G[legacy]) == "function" then return _G[legacy] end
	return nil
end

Compat.hasChatFilters = chatFilterApi("AddMessageEventFilter", "ChatFrame_AddMessageEventFilter") ~= nil

function Compat.AddMessageEventFilter(event, fn)
	local add = chatFilterApi("AddMessageEventFilter", "ChatFrame_AddMessageEventFilter")
	if add then add(event, fn) end
end

function Compat.RemoveMessageEventFilter(event, fn)
	local remove = chatFilterApi("RemoveMessageEventFilter", "ChatFrame_RemoveMessageEventFilter")
	if remove then remove(event, fn) end
end

-- Registering an event that does not exist on this client raises a Lua error, so
-- every optional event goes through here.
function Compat.RegisterEventSafe(frame, event)
	local ok = pcall(frame.RegisterEvent, frame, event)
	return ok
end

--------------------------------------------------------------------------------
-- Player information
--------------------------------------------------------------------------------

-- Returns englishClass, englishRace, sex, name, realm -- any of them may be nil.
function Compat.GetPlayerInfoByGUID(guid)
	guid = Compat.ReadableText(guid)
	if not guid or guid == "" then return nil end
	if type(_G.GetPlayerInfoByGUID) ~= "function" then return nil end
	local ok, _, englishClass, localizedRace, englishRace, sex, name, realm =
		pcall(_G.GetPlayerInfoByGUID, guid)
	if not ok then return nil end
	return knownText(englishClass), knownText(englishRace), knownNumber(sex),
		knownText(name), knownText(realm), knownText(localizedRace)
end

local CLASS_COLORS = _G.RAID_CLASS_COLORS
function Compat.GetClassColor(classFile)
	if not classFile then return nil end
	local custom = _G.CUSTOM_CLASS_COLORS
	local c = (custom and custom[classFile]) or (CLASS_COLORS and CLASS_COLORS[classFile])
	if c then return c.r, c.g, c.b end
	if type(_G.C_ClassColor) == "table" and _G.C_ClassColor.GetClassColor then
		local ok, col = pcall(_G.C_ClassColor.GetClassColor, classFile)
		if ok and col then return col.r, col.g, col.b end
	end
	return nil
end

-- Class icon atlas coordinates. CLASS_ICON_TCOORDS exists on every client.
function Compat.GetClassIconCoords(classFile)
	local t = _G.CLASS_ICON_TCOORDS
	if t and classFile and t[classFile] then
		local c = t[classFile]
		return c[1], c[2], c[3], c[4]
	end
	return nil
end

Compat.CLASS_ICON_TEXTURE = "Interface\\WorldStateFrame\\Icons-Classes"

-- Race -> faction. Used only as a hint; unknown races report nil rather than a guess.
local RACE_FACTION = {
	Human = "Alliance", Dwarf = "Alliance", NightElf = "Alliance", Gnome = "Alliance",
	Draenei = "Alliance", Worgen = "Alliance", VoidElf = "Alliance", LightforgedDraenei = "Alliance",
	DarkIronDwarf = "Alliance", KulTiran = "Alliance", Mechagnome = "Alliance", EarthenAlliance = "Alliance",
	Orc = "Horde", Scourge = "Horde", Undead = "Horde", Tauren = "Horde", Troll = "Horde",
	BloodElf = "Horde", Goblin = "Horde", Nightborne = "Horde", HighmountainTauren = "Horde",
	MagharOrc = "Horde", ZandalariTroll = "Horde", Vulpera = "Horde", EarthenHorde = "Horde",
}

function Compat.FactionForRace(englishRace)
	if not englishRace then return nil end
	return RACE_FACTION[englishRace]
end

-- Try to read a class from a unit token that currently exists.
local UNIT_SCAN = { "target", "mouseover", "focus" }
function Compat.ClassFromVisibleUnit(fullName)
	if not fullName then return nil end
	local function check(unit)
		if not UnitExists(unit) or not UnitIsPlayer(unit) then return nil end
		local full = Compat.UnitFullName(unit)
		if full ~= fullName then return nil end
		return select(2, UnitClass(unit)), UnitLevel(unit)
	end
	for i = 1, #UNIT_SCAN do
		local class, level = check(UNIT_SCAN[i])
		if class then return class, level end
	end
	local prefix, count
	if IsInRaid() then
		prefix, count = "raid", GetNumGroupMembers and GetNumGroupMembers() or 40
	else
		prefix, count = "party", 4
	end
	for i = 1, count do
		local class, level = check(prefix .. i)
		if class then return class, level end
	end
	return nil
end

function Compat.SetPortraitTexture(texture, unit)
	if type(_G.SetPortraitTexture) == "function" and UnitExists(unit) then
		local ok = pcall(_G.SetPortraitTexture, texture, unit)
		return ok
	end
	return false
end

--------------------------------------------------------------------------------
-- Guild / friends / social actions
--------------------------------------------------------------------------------

function Compat.RequestGuildRoster()
	if type(_G.C_GuildInfo) == "table" and _G.C_GuildInfo.GuildRoster then
		pcall(_G.C_GuildInfo.GuildRoster)
	elseif type(_G.GuildRoster) == "function" then
		pcall(_G.GuildRoster)
	end
end

function Compat.GetNumGuildMembers()
	if type(_G.GetNumGuildMembers) ~= "function" then return 0 end
	local ok, n = pcall(_G.GetNumGuildMembers)
	return (ok and n) or 0
end

-- name, level, classFile, online
function Compat.GetGuildRosterInfo(index)
	if type(_G.GetGuildRosterInfo) ~= "function" then return nil end
	local ok, name, _, _, level, _, zone, _, _, online, _, classFile =
		pcall(_G.GetGuildRosterInfo, index)
	if not ok then return nil end
	name = knownText(name)
	if not name then return nil end
	return name, knownNumber(level), knownText(classFile), online == true, knownText(zone)
end

-- Whether somebody is in the player's guild. The client's own answer first,
-- and the roster as well, because the two are asked in different forms -- the
-- name alone for somebody on your realm, the roster's "Name-Realm" -- and a
-- guildmate the one form misses is still a guildmate.
-- Guild invites are not restricted: C_GuildInfo.Invite is what the client's own
-- /ginvite calls, on every supported client. Whether the player may invite at
-- all is the guild's rank setting, which CanGuildInvite answers.
function Compat.CanGuildInvite()
	if type(_G.IsInGuild) == "function" and not _G.IsInGuild() then return false end
	if type(_G.CanGuildInvite) ~= "function" then return false end
	local ok, can = pcall(_G.CanGuildInvite)
	if not ok or not can then return false end
	local info = _G.C_GuildInfo
	return type(info) == "table" and type(info.Invite) == "function"
end

function Compat.GuildInvite(id)
	local info = _G.C_GuildInfo
	if type(info) ~= "table" or type(info.Invite) ~= "function" then return false end
	return (pcall(info.Invite, Compat.WireName(id)))
end

function Compat.IsGuildMember(id)
	if type(id) ~= "string" or Compat.IsBattleNet(id) then return false end
	if type(_G.IsInGuild) == "function" and not _G.IsInGuild() then return false end
	local info = _G.C_GuildInfo
	if type(info) == "table" and type(info.MemberExistsByName) == "function" then
		local ok, exists = pcall(info.MemberExistsByName, Compat.WireName(id))
		if ok and exists == true then return true end
	end
	for i = 1, Compat.GetNumGuildMembers() do
		local name = Compat.GetGuildRosterInfo(i)
		if name and Compat.NormalizeName(name) == id then return true end
	end
	return false
end

function Compat.GetNumFriends()
	if type(_G.C_FriendList) == "table" and _G.C_FriendList.GetNumFriends then
		local ok, n = pcall(_G.C_FriendList.GetNumFriends)
		return (ok and n) or 0
	end
	if type(_G.GetNumFriends) == "function" then
		return _G.GetNumFriends() or 0
	end
	return 0
end

-- name, level, classFile(localized on old clients), online, zone
function Compat.GetFriendInfo(index)
	if type(_G.C_FriendList) == "table" and _G.C_FriendList.GetFriendInfoByIndex then
		local ok, info = pcall(_G.C_FriendList.GetFriendInfoByIndex, index)
		if ok and info then
			local name = knownText(info.name)
			if not name then return nil end
			return name, knownNumber(info.level), knownText(info.className),
				info.connected == true, knownText(info.area)
		end
		return nil
	end
	if type(_G.GetFriendInfo) == "function" then
		local ok, name, level, class, area, connected = pcall(_G.GetFriendInfo, index)
		name = ok and knownText(name) or nil
		if name then
			return name, knownNumber(level), knownText(class), connected == true,
				knownText(area)
		end
	end
	return nil
end

-- Whether one of the client's game rules is in force -- the ones that switch
-- the friends list or /who off on a given ruleset. nil where the client has no
-- such rule, which means "not switched off".
function Compat.IsGameRuleActive(ruleName)
	local rules, enum = _G.C_GameRules, _G.Enum and _G.Enum.GameRule
	if type(rules) ~= "table" or type(rules.IsGameRuleActive) ~= "function" then return nil end
	if type(enum) ~= "table" or enum[ruleName] == nil then return nil end
	local ok, active = pcall(rules.IsGameRuleActive, enum[ruleName])
	return ok and active or nil
end

local function friendList() return type(_G.C_FriendList) == "table" and _G.C_FriendList or nil end

-- Friends. Blizzard's own "Add friend" menu entries call C_FriendList.AddFriend
-- straight from the click, so that is what this does too. What it must not do is
-- go through a secure macro running /friend: /friend is an ordinary slash command
-- (registered with CheckAddSlashCommand, not the secure variant), and a secure
-- button only runs secure ones -- which is why "Add friend" never did anything.
-- Reading the list and removing somebody from it are not restricted.
function Compat.IsFriend(id)
	local fl = friendList()
	if not fl or type(fl.GetFriendInfo) ~= "function" then return false end
	local ok, info = pcall(fl.GetFriendInfo, Compat.WireName(id))
	return ok and info ~= nil
end

-- Whether somebody is online, as the client itself says it right now -- or nil
-- when they are nobody the client can answer for. Returns online, source, where
-- the source is "friend", "group" or "guild".
--
-- There is deliberately no fourth case. The client has no lookup for a stranger,
-- and the one call that would find one (a /who) is closed to addons.
function Compat.GetLivePresence(id)
	if type(id) ~= "string" or Compat.IsBattleNet(id) then return nil end

	local fl = friendList()
	if fl and type(fl.GetFriendInfo) == "function" then
		local ok, info = pcall(fl.GetFriendInfo, Compat.WireName(id))
		if ok and type(info) == "table" and type(info.connected) == "boolean" then
			return info.connected, "friend"
		end
	end

	if type(_G.UnitIsConnected) == "function" and type(_G.IsInGroup) == "function" and _G.IsInGroup() then
		local prefix, count
		if _G.IsInRaid() then
			prefix, count = "raid", 40
		else
			prefix, count = "party", 4
		end
		for i = 1, count do
			local unit = prefix .. i
			if _G.UnitExists(unit) and _G.UnitIsPlayer(unit) and Compat.UnitFullName(unit) == id then
				return _G.UnitIsConnected(unit) == true, "group"
			end
		end
	end

	if Compat.IsGuildMember(id) then
		for i = 1, Compat.GetNumGuildMembers() do
			local name, _, _, online = Compat.GetGuildRosterInfo(i)
			if name and Compat.NormalizeName(name) == id then return online, "guild" end
		end
	end
	return nil
end

function Compat.RemoveFriend(id)
	local fl = friendList()
	if fl and type(fl.RemoveFriend) == "function" then
		return pcall(fl.RemoveFriend, Compat.WireName(id))
	end
	return false
end

-- Whether "Add friend" can be offered for this player at all.
function Compat.CanAddFriend(id)
	if not id or Compat.IsBattleNet(id) then return false end
	if Compat.IsGameRuleActive("IngameFriendsListDisabled") then return false end
	local fl = friendList()
	if not fl then return false end
	return type(fl.AddFriend) == "function" or type(fl.AddOrRemoveFriend) == "function"
end

-- Asks the client to add this player as a friend. Meant to be called from a click:
-- that is the one place the client accepts it from, same as its own menus.
--
-- A call that did not throw is not a friend added -- a refused one is dropped with
-- a warning rather than an error -- so the caller checks IsFriend a moment later.
-- Passed whole, with no /friend parsing in between: a Forever name has a space in
-- it ("Matt Loc"), which the slash command would split into a name and a note.
function Compat.AddFriend(id)
	if not Compat.CanAddFriend(id) then return false end
	local fl = friendList()
	local name = Compat.WireName(id)
	if type(fl.AddFriend) == "function" then
		return (pcall(fl.AddFriend, name))
	end
	-- Only ever adds: the same call on a friend removes them.
	if not Compat.IsFriend(id) then
		return (pcall(fl.AddOrRemoveFriend, name, ""))
	end
	return false
end

-- Ignoring is not restricted. Add and remove are asked for separately rather
-- than through the client's toggle, so a menu that says "Ignore" never quietly
-- does the opposite.
function Compat.AddIgnore(name)
	name = Compat.WireName(name)
	local fl = friendList()
	if fl and type(fl.AddIgnore) == "function" then return pcall(fl.AddIgnore, name) end
	if fl and type(fl.AddOrDelIgnore) == "function" and not Compat.IsIgnored(name) then
		return pcall(fl.AddOrDelIgnore, name)
	end
	return false
end

function Compat.DelIgnore(name)
	name = Compat.WireName(name)
	local fl = friendList()
	if fl and type(fl.DelIgnore) == "function" then return pcall(fl.DelIgnore, name) end
	if fl and type(fl.AddOrDelIgnore) == "function" and Compat.IsIgnored(name) then
		return pcall(fl.AddOrDelIgnore, name)
	end
	return false
end

function Compat.IsIgnored(name)
	name = Compat.WireName(name)
	local fl = friendList()
	if fl and type(fl.IsIgnored) == "function" then
		local ok, res = pcall(fl.IsIgnored, name)
		return ok and res or false
	end
	return false
end

function Compat.InviteUnit(name)
	name = Compat.WireName(name)
	if type(_G.C_PartyInfo) == "table" and _G.C_PartyInfo.InviteUnit then
		return pcall(_G.C_PartyInfo.InviteUnit, name)
	elseif type(_G.InviteUnit) == "function" then
		return pcall(_G.InviteUnit, name)
	end
	return false
end

-- Number of results from the last /who.
function Compat.GetNumWhoResults()
	if type(_G.C_FriendList) == "table" and _G.C_FriendList.GetNumWhoResults then
		local ok, n = pcall(_G.C_FriendList.GetNumWhoResults)
		return (ok and n) or 0
	end
	if type(_G.GetNumWhoResults) == "function" then
		local ok, n = pcall(_G.GetNumWhoResults)
		return (ok and n) or 0
	end
	return 0
end

-- Returns fullName, level, classFile, guild, zone for one /who result.
-- The modern API hands back a table; the legacy one a positional list.
function Compat.GetWhoInfo(index)
	if type(_G.C_FriendList) == "table" and _G.C_FriendList.GetWhoInfo then
		local ok, info = pcall(_G.C_FriendList.GetWhoInfo, index)
		if ok and info then
			local name = knownText(info.fullName)
			if not name then return nil end
			return name, knownNumber(info.level), knownText(info.filename),
				knownText(info.fullGuildName), knownText(info.area)
		end
		return nil
	end
	if type(_G.GetWhoInfo) == "function" then
		local ok, name, guild, level, _, _, zone = pcall(_G.GetWhoInfo, index)
		name = ok and knownText(name) or nil
		if name then
			return name, knownNumber(level), nil, knownText(guild), knownText(zone)
		end
	end
	return nil
end

Compat.canInvite   = (type(_G.C_PartyInfo) == "table" and _G.C_PartyInfo.InviteUnit ~= nil)
	or type(_G.InviteUnit) == "function"
Compat.canIgnore    = type(_G.C_FriendList) == "table" and (_G.C_FriendList.AddIgnore ~= nil
	or _G.C_FriendList.AddOrDelIgnore ~= nil)

--------------------------------------------------------------------------------
-- Battle.net
--------------------------------------------------------------------------------

-- Three separate questions, because they have three separate answers.
--
-- "Battle.net exists here" is not "the deprecated send alias exists": Retail has
-- moved sending to C_BattleNet.SendWhisper and the old global is on its way out,
-- so defining the whole feature in terms of it would switch Battle.net off on
-- the one client where it matters most. The friend list and the send are asked
-- about apart, and either modern or legacy satisfies each.
local bn = _G.C_BattleNet

-- There is a Battle.net at all: friends can be listed and accounts looked up.
Compat.hasBattleNet = (type(bn) == "table" and
		(type(bn.GetFriendAccountInfo) == "function"
			or type(bn.GetAccountInfoByID) == "function"))
	or type(_G.BNGetNumFriends) == "function"

-- ...and a whisper can be sent to one.
Compat.canSendBattleNet = (type(bn) == "table" and type(bn.SendWhisper) == "function")
	or type(_G.BNSendWhisper) == "function"

-- ...and the friends list can be walked, which is how a withheld account id is
-- recovered from the name beside it.
Compat.canResolveBattleNetFriends =
	(type(bn) == "table" and type(bn.GetFriendAccountInfo) == "function")
	or type(_G.BNGetFriendInfo) == "function"

local function parseLegacyFriend(index)
	-- BNGetFriendInfo's signature changed several times. Rather than depend on a
	-- position, pick the values out of the return list by shape.
	local results = { pcall(_G.BNGetFriendInfo, index) }
	if not results[1] then return nil end
	local id, battleTag, accountName, isOnline
	for i = 2, #results do
		local v = results[i]
		if type(v) == "number" and not id then
			id = v
		elseif type(v) == "string" then
			if strfind(v, "#%d+$") and not battleTag then
				battleTag = v
			elseif not accountName then
				accountName = v
			end
		elseif type(v) == "boolean" and isOnline == nil then
			isOnline = v
		end
	end
	if not id then return nil end
	return id, battleTag, accountName, isOnline
end

-- Returns bnetAccountID, battleTag, accountName, isOnline, characterName, client
function Compat.GetBNFriendInfo(index)
	if type(_G.C_BattleNet) == "table" and _G.C_BattleNet.GetFriendAccountInfo then
		local ok, info = pcall(_G.C_BattleNet.GetFriendAccountInfo, index)
		if ok and info then
			local ga = info.gameAccountInfo
			return info.bnetAccountID, knownText(info.battleTag),
				knownText(info.accountName),
				(ga and ga.isOnline) == true,
				ga and knownText(ga.characterName) or nil,
				ga and knownText(ga.clientProgram) or nil
		end
		return nil
	end
	if type(_G.BNGetFriendInfo) == "function" then
		local id, tag, name, online = parseLegacyFriend(index)
		return id, tag, name, online
	end
	return nil
end

-- A loop whose end depends on the client answering honestly is a loop that can
-- fail to end.
local MAX_BN_FRIENDS = 2000

function Compat.GetNumBNFriends()
	if type(_G.BNGetNumFriends) == "function" then
		local ok, n = pcall(_G.BNGetNumFriends)
		if ok and type(n) == "number" then return n end
	end
	-- No count to ask for: walk the list until it stops answering. This is the
	-- path a client that has dropped the old globals takes, and it is the reason
	-- the count is not allowed to be what decides whether Battle.net exists.
	local battlenet = _G.C_BattleNet
	if type(battlenet) ~= "table"
		or type(battlenet.GetFriendAccountInfo) ~= "function" then
		return 0
	end
	for i = 1, MAX_BN_FRIENDS do
		local ok, info = pcall(battlenet.GetFriendAccountInfo, i)
		if not ok or not info then return i - 1 end
	end
	return MAX_BN_FRIENDS
end

-- Battle.net account IDs are only stable within a session; the BattleTag is the
-- durable key, so conversations store the tag and resolve the ID on demand.
function Compat.ResolveBNAccountID(battleTag)
	if not battleTag or not Compat.canResolveBattleNetFriends then return nil end
	for i = 1, Compat.GetNumBNFriends() do
		local id, tag = Compat.GetBNFriendInfo(i)
		if tag and tag == battleTag then return id end
	end
	return nil
end

-- The account id behind a Battle.net display name.
--
-- The id arrives beside a whisper and is sometimes the one thing the client
-- withholds. It cannot be guessed, but it can be looked up: a Battle.net whisper
-- only comes from somebody on your friends list, and that list has both. Returns
-- nil when no friend matches, which has to mean "do not know" rather than a
-- best guess -- a conversation filed under the wrong person is worse than none.
-- The whole list is walked, not stopped at the first hit.
--
-- The account name is a display name, not an identifier -- the BattleTag with
-- its discriminator is the durable one, and that is exactly what a withheld
-- whisper does not come with. Two friends can present the same display name, and
-- "first match wins" would quietly file the message under whichever of them the
-- client happened to list first.
--
-- Nought matches means nil. One means that one. Two or more means nil as well,
-- because a message in the wrong person's thread is worse than one left in the
-- chat frame, and this is the whole rule the Battle.net path is built on.
function Compat.ResolveBNAccountByName(accountName)
	if type(accountName) ~= "string" or accountName == "" then return nil end
	local found
	for i = 1, Compat.GetNumBNFriends() do
		local id, _, name = Compat.GetBNFriendInfo(i)
		if name and name == accountName and type(id) == "number" then
			if found and found ~= id then return nil end
			found = id
		end
	end
	return found
end

function Compat.GetBNAccountInfoByID(bnetAccountID)
	if not bnetAccountID or not Compat.hasBattleNet then return nil end
	if type(_G.C_BattleNet) == "table" and _G.C_BattleNet.GetAccountInfoByID then
		local ok, info = pcall(_G.C_BattleNet.GetAccountInfoByID, bnetAccountID)
		if ok and info then
			local ga = info.gameAccountInfo
			-- The zone only while they are in WoW: in another Blizzard game the
			-- area is that game's, and in the app there is none.
			local area = ga and ga.clientProgram == (_G.BNET_CLIENT_WOW or "WoW")
				and knownText(ga.areaName) or nil
			return knownText(info.battleTag), knownText(info.accountName),
				(ga and ga.isOnline) == true,
				ga and knownText(ga.characterName) or nil, area
		end
	end
	for i = 1, Compat.GetNumBNFriends() do
		local id, tag, name, online, char = Compat.GetBNFriendInfo(i)
		if id == bnetAccountID then return tag, name, online, char end
	end
	return nil
end

--------------------------------------------------------------------------------
-- Sound
--------------------------------------------------------------------------------

local SOUNDKIT = _G.SOUNDKIT or {}

-- Battle.net presence, which is the one case the client answers directly rather
-- than leaving the addon to infer it. Returns nil when it does not know.
function Compat.IsBNOnline(bnetAccountID)
	if not bnetAccountID then return nil end
	local tag, _, online = Compat.GetBNAccountInfoByID(bnetAccountID)
	if tag == nil then return nil end
	return online and true or false
end

-- Where this client writes its saved variables, in the form a player needs to
-- navigate to it. The account folder is not something an addon can read, so it
-- is named as a placeholder rather than guessed at.
function Compat.SavedVariablesFolder()
	local flavourFolder = ({
		retail = "_retail_", mop = "_classic_", cata = "_classic_",
		wrath = "_classic_", tbc = "_classic_era_", classic = "_classic_era_",
	})[Compat.flavor]
	-- Forever's install folder is not something this addon can know: the client
	-- is still in beta under a borrowed product code, and the name it ships
	-- under is Blizzard's to choose. Naming the wrong folder in an export dialog
	-- sends a player hunting through a directory that is not there, so the
	-- unknown case says it is unknown instead.
	if not flavourFolder then
		return "World of Warcraft\\<version>\\WTF\\Account\\<account>\\SavedVariables"
	end
	return "World of Warcraft\\" .. flavourFolder
		.. "\\WTF\\Account\\<account>\\SavedVariables"
end

function Compat.PlaySoundKit(kitID, channel)
	if not kitID then return false end
	if type(_G.PlaySound) ~= "function" then return false end
	return pcall(_G.PlaySound, kitID, channel or "Master")
end

function Compat.PlaySoundFile(path, channel)
	if not path or path == "" then return false end
	if type(_G.PlaySoundFile) ~= "function" then return false end
	local ok, played = pcall(_G.PlaySoundFile, path, channel or "Master")
	return ok and played ~= false
end

-- Sound kits that exist unchanged on all four clients.
Compat.SOUNDS = {
	TELL_MESSAGE   = SOUNDKIT.TELL_MESSAGE or 3081,
	MENU_OPEN      = SOUNDKIT.IG_MAINMENU_OPEN or 851,
	MENU_CLOSE     = SOUNDKIT.IG_MAINMENU_CLOSE or 854,
	CHARACTER_OPEN = SOUNDKIT.IG_CHARACTER_INFO_OPEN or 839,
	CHARACTER_CLOSE= SOUNDKIT.IG_CHARACTER_INFO_CLOSE or 840,
	QUEST_SELECT   = SOUNDKIT.IG_QUEST_LIST_SELECT or 798,
	MAIL_OPEN      = SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON or 856,
	READY_CHECK    = SOUNDKIT.READY_CHECK or 8960,
	RAID_WARNING   = SOUNDKIT.RAID_WARNING or 8959,
	MAP_PING       = SOUNDKIT.MAP_PING or 3175,
	FRIEND_JOIN    = SOUNDKIT.UI_BNET_TOAST or 18019,
}

--------------------------------------------------------------------------------
-- Fonts
--------------------------------------------------------------------------------

local defaultFont
function Compat.GetDefaultFont()
	if defaultFont then return defaultFont end
	local candidates = { _G.ChatFontNormal, _G.GameFontNormal, _G.SystemFont_Shadow_Med1 }
	for i = 1, #candidates do
		local fo = candidates[i]
		if fo and fo.GetFont then
			local path = fo:GetFont()
			if path and path ~= "" then
				defaultFont = path
				return path
			end
		end
	end
	defaultFont = "Fonts\\FRIZQT__.TTF"
	return defaultFont
end

-- SetFont silently keeps the previous face when the path is unusable, so the
-- only reliable test is to set it and read it back.
local fontProbe = probeFrame:CreateFontString(nil, "BACKGROUND")
fontProbe:SetFont(Compat.GetDefaultFont(), 12, "")

local validatedFonts = {}
function Compat.ValidateFont(path)
	if not path or path == "" then return false end
	local cached = validatedFonts[path]
	if cached ~= nil then return cached end
	local ok = pcall(fontProbe.SetFont, fontProbe, path, 12, "")
	local result = false
	if ok then
		local current = fontProbe:GetFont()
		result = (current == path)
	end
	-- restore so a failed probe cannot leave the probe in a broken state
	pcall(fontProbe.SetFont, fontProbe, Compat.GetDefaultFont(), 12, "")
	validatedFonts[path] = result
	return result
end

-- Fonts that can draw a given writing system, in the order they are preferred.
--
-- A client ships the fonts for its own locale and no others. On a German
-- install there is no Korean or Chinese glyph anywhere: asking the default font
-- for 한국어 gets three empty boxes, which is exactly what the language picker
-- looked like. So the addon asks the client what it has rather than assuming,
-- and what it does not have, it does not try to draw.
--
-- Latin and Cyrillic are absent from this table on purpose: every client draws
-- them with the font it is already using, so there is nothing to look up.
local SCRIPT_FONTS = {
	korean = {
		"Fonts\\2002.TTF", "Fonts\\2002B.TTF",
		"Fonts\\K_Damage.TTF", "Fonts\\K_Pagetext.TTF",
	},
	hans = {
		"Fonts\\ARKai_T.ttf", "Fonts\\ARKai_C.ttf", "Fonts\\ARHei.ttf",
		"Fonts\\ZYKai_T.ttf", "Fonts\\ZYHei.ttf",
	},
	hant = {
		"Fonts\\bLEI00D.TTF", "Fonts\\bHEI00M.TTF", "Fonts\\bHEI01B.TTF",
		"Fonts\\bKAI00M.TTF", "Fonts\\arheiuhk_bd.TTF", "Fonts\\ARKai_T.ttf",
	},
}

local scriptFonts = {}

-- The first font this client actually has for that script, or nil when it has
-- none -- which is a fact about the install, not a failure.
function Compat.FontForScript(script)
	if not script then return nil end
	local cached = scriptFonts[script]
	if cached ~= nil then return cached or nil end
	local candidates = SCRIPT_FONTS[script]
	local found = false
	if candidates then
		for i = 1, #candidates do
			if Compat.ValidateFont(candidates[i]) then
				found = candidates[i]
				break
			end
		end
	end
	scriptFonts[script] = found
	return found or nil
end

-- Every script this addon has strings in is either one the client draws anyway
-- or one it needs a font for. Answering "yes" for the first kind is what keeps
-- the picker from hiding French on a Chinese client.
local ALWAYS_DRAWN = { latin = true, cyrillic = true }

function Compat.CanDrawScript(script)
	if not script or ALWAYS_DRAWN[script] then return true end
	return Compat.FontForScript(script) ~= nil
end

-- Blizzard's own chat filter can hide a line's text and hand the addon a
-- placeholder. That is moderation, not a restriction on addons, and it is not
-- ours to work around: the most an addon may do is show that something is there
-- and let the player ask for it.
function Compat.IsChatLineCensored(lineID)
	local info = _G.C_ChatInfo
	if not info or type(info.IsChatLineCensored) ~= "function" then return false end
	if type(lineID) ~= "number" then return false end
	local ok, censored = pcall(info.IsChatLineCensored, lineID)
	return ok and censored == true
end

-- Only ever from a click. Blizzard's rule, and the right one: revealing a line
-- somebody chose to filter is a decision for the person reading it.
function Compat.UncensorChatLine(lineID)
	local info = _G.C_ChatInfo
	if not info or type(info.UncensorChatLine) ~= "function" then return false end
	if type(lineID) ~= "number" then return false end
	return (pcall(info.UncensorChatLine, lineID))
end

-- Reporting. An addon cannot file a report: Blizzard's report window started
-- from addon code carries the addon's taint into everything the report sets
-- off, and on the current client that includes the chat frame purging the
-- reported player's lines -- which then fails, once per line, blaming whoever
-- started it. The game's own way in is a right click on a name in its chat
-- window, which opens the player menu with Report on it, and that path is
-- Blizzard's from the click onward.
--
-- So the addon hands the player that name: a player link carrying the chat line
-- of the whisper, which is what the menu files the report against. Whether the
-- client would accept a report for the line is asked the same way the menu
-- asks it; a client that cannot say is given the benefit of the doubt, since
-- the menu will simply leave Report out.
function Compat.CanReportChatLine(lineID)
	if type(lineID) ~= "number" then return false end
	local location, report = _G.PlayerLocation, _G.C_ReportSystem
	if type(location) ~= "table" or type(location.CreateFromChatLineID) ~= "function"
		or type(report) ~= "table" or type(report.CanReportPlayer) ~= "function" then
		return true
	end
	local ok, playerLocation = pcall(location.CreateFromChatLineID, location, lineID)
	if not ok or not playerLocation then return true end
	local asked, allowed = pcall(report.CanReportPlayer, playerLocation)
	if not asked then return true end
	return allowed == true
end

-- "|Hplayer:Name:line:WHISPER:Name|h[Name]|h", the link the chat window puts on
-- a whisperer's name -- built by the client's own helper where it has one.
function Compat.PlayerChatLink(name, display, lineID)
	display = "[" .. (display or name) .. "]"
	if type(_G.GetPlayerLink) == "function" then
		local ok, link = pcall(_G.GetPlayerLink, name, display, lineID, "WHISPER", name)
		if ok and type(link) == "string" and link ~= "" then return link end
	end
	return ("|Hplayer:%s:%d:WHISPER:%s|h%s|h"):format(name, lineID or 0, name, display)
end

-- How the game itself presents whispers: "inline" keeps them in the chat frame,
-- "popout" gives each one its own chat tab. Both are handled, but the second
-- means the game opens a window of its own beside this addon's, which is a thing
-- the player should get to decide about knowingly.
function Compat.GetWhisperMode()
	if type(_G.GetCVar) ~= "function" then return nil end
	local ok, mode = pcall(_G.GetCVar, "whisperMode")
	if not ok then return nil end
	return Compat.ReadableText(mode)
end

function Compat.SetWhisperMode(mode)
	if type(_G.SetCVar) ~= "function" then return false end
	return (pcall(_G.SetCVar, "whisperMode", mode))
end

-- The taskbar flash the game does for a whisper when its window is in the
-- background. Ours goes through the same call so a player who has it switched
-- off in the game keeps it switched off here.
function Compat.FlashClientIcon()
	if type(_G.FlashClientIcon) ~= "function" then return false end
	return (pcall(_G.FlashClientIcon))
end

-- The addon compartment: the list behind the button beside the minimap that
-- modern clients keep every addon's entry in. Only there on Retail, and only
-- once -- re-registering the same entry on a reload would give the player two.
--
-- Returns the entry so its text and icon can be changed later, or nil where
-- there is no compartment to register with, which is not a failure.
function Compat.RegisterAddonCompartment(entry)
	local compartment = _G.AddonCompartmentFrame
	if not compartment or type(compartment.RegisterAddon) ~= "function" then
		return nil
	end
	local registered = compartment.registeredAddons
	if type(registered) == "table" then
		for i = 1, #registered do
			if registered[i] == entry or (registered[i] and registered[i].text == entry.text) then
				return entry
			end
		end
	end
	if not pcall(compartment.RegisterAddon, compartment, entry) then return nil end
	return entry
end

function Compat.RefreshAddonCompartment()
	local compartment = _G.AddonCompartmentFrame
	if not compartment or type(compartment.UpdateDisplay) ~= "function" then return end
	pcall(compartment.UpdateDisplay, compartment)
end

--------------------------------------------------------------------------------
-- Colour picker
--------------------------------------------------------------------------------

-- Retail 10.2.5+ takes an options table; everything older assigns fields on the
-- global frame. Both paths are covered because MoP Classic sits in between.
function Compat.ShowColorPicker(r, g, b, a, onChange, onCancel)
	local frame = _G.ColorPickerFrame
	if not frame then return false end

	local prev = { r = r, g = g, b = b, a = a }
	local function changed()
		local nr, ng, nb
		if frame.GetColorRGB then
			nr, ng, nb = frame:GetColorRGB()
		end
		local na = 1
		if _G.OpacitySliderFrame and _G.OpacitySliderFrame.GetValue then
			na = 1 - _G.OpacitySliderFrame:GetValue()
		elseif frame.GetColorAlpha then
			na = frame:GetColorAlpha()
		end
		onChange(nr or r, ng or g, nb or b, na)
	end
	local function cancelled()
		if onCancel then onCancel(prev.r, prev.g, prev.b, prev.a) end
	end

	if frame.SetupColorPickerAndShow then
		local ok = pcall(frame.SetupColorPickerAndShow, frame, {
			r = r, g = g, b = b, opacity = a, hasOpacity = true,
			swatchFunc = changed, opacityFunc = changed, cancelFunc = cancelled,
		})
		if ok then return true end
	end

	frame.func = changed
	frame.opacityFunc = changed
	frame.cancelFunc = cancelled
	frame.hasOpacity = true
	frame.opacity = 1 - (a or 1)
	frame.previousValues = { r, g, b, 1 - (a or 1) }
	if frame.SetColorRGB then frame:SetColorRGB(r, g, b) end
	frame:Hide()
	frame:Show()
	return true
end

--------------------------------------------------------------------------------
-- Misc
--------------------------------------------------------------------------------

-- C_Timer exists on all four clients, but routing it here keeps the rule that
-- nothing outside this file touches a C_ namespace.
function Compat.After(delay, fn)
	if type(_G.C_Timer) == "table" and type(_G.C_Timer.After) == "function" then
		_G.C_Timer.After(delay, fn)
		return true
	end
	return false
end

function Compat.GetServerTime()
	if type(_G.GetServerTime) == "function" then
		local ok, t = pcall(_G.GetServerTime)
		if ok and t then return t end
	end
	return time()
end

function Compat.InstanceType()
	local inInstance, instanceType = IsInInstance()
	if not inInstance then return nil end
	return instanceType
end

function Compat.SetHyperlinksEnabled(frame, enabled)
	if Compat.hasHyperlinks then
		frame:SetHyperlinksEnabled(enabled and true or false)
		return true
	end
	return false
end

-- The kinds of game link an addon may hand to Blizzard's SetItemRef (and to a
-- tooltip). Blizzard's own chat frame calls SetItemRef from secure code, and
-- every handler behind it is written for that. From an addon's click it is
-- insecure code calling in, and a handler that reaches a protected function --
-- a community invitation does, through the ticket calls -- is stopped with
-- ADDON_ACTION_FORBIDDEN, which no pcall can catch: it is the game refusing, not
-- Lua failing, and the player is shown an error for a click that did nothing.
--
-- So the kinds known to be safe go through and the rest do not. A list of what
-- is allowed rather than of what is not: a new kind of link that Blizzard adds
-- is refused, with a word to the player, until somebody has checked it.
local GAME_LINK_KINDS = {
	item = true, spell = true, quest = true, achievement = true, talent = true,
	enchant = true, trade = true, currency = true, battlepet = true,
	battlePetAbil = true, instancelock = true, journal = true, keystone = true,
	mount = true, azessence = true, conduit = true, transmogappearance = true,
	transmogillusion = true, transmogset = true, outfit = true, dungeonScore = true,
	glyph = true, apower = true, mawpower = true, runeforgepower = true,
	garrfollower = true, garrfollowerability = true, garrmission = true,
	garrtalent = true, worldmap = true,
}
-- Names. A left click starts a whisper; a right click opens the game's own menu
-- for a player, which is built from protected calls, so only the first goes.
local NAME_LINK_KINDS = { player = true, BNplayer = true }

function Compat.GameLinkKind(link)
	return type(link) == "string" and link:match("^(%a+)") or nil
end

-- Whether this link, clicked with this button, may go to the game.
function Compat.CanShowGameLink(link, button)
	local kind = Compat.GameLinkKind(link)
	if not kind then return false end
	if GAME_LINK_KINDS[kind] then return true end
	if NAME_LINK_KINDS[kind] then return (button or "LeftButton") == "LeftButton" end
	return false
end

-- Blizzard's handler for real game links (items, spells, achievements...).
-- Returns true when the link was handed on, false and a reason when it was not.
function Compat.ShowGameLink(link, text, button)
	if not Compat.CanShowGameLink(link, button) then return false, "refused" end
	if type(_G.SetItemRef) == "function" then
		pcall(_G.SetItemRef, link, text, button or "LeftButton")
		return true
	end
	return false, "unavailable"
end

-- Every chat frame's input box, now and whenever the client opens a temporary
-- whisper window later, which brings an edit box of its own. `fn` is called
-- once per box per sighting, so it keeps its own record of which it has done.
local function forEachChatEditBox(fn)
	local names = _G.CHAT_FRAMES
	if type(names) == "table" then
		for _, name in pairs(names) do
			local chatFrame = type(name) == "string" and _G[name]
			if type(chatFrame) == "table" then
				fn(chatFrame.editBox or _G[name .. "EditBox"])
			end
		end
	end
	fn(_G.ChatFrame1EditBox)
end

-- Closes the game's own whisper tab for a person, the one the client opens in
-- "new tab" whisper mode. `names` lists the spellings to look for: the tab is
-- named after whatever the client was handed, which is a bare name on the
-- player's own realm and "Name-Realm" elsewhere, and the client compares them
-- in lower case (FCFManager_GetToken). Only a temporary window of that exact
-- whisper is closed -- never the default chat frame, never a tab the player made
-- by hand.
--
-- FCF_Close is what the tab's own "Close" menu entry calls. It hides ordinary,
-- unprotected frames, so it works in combat too. Returns how many were closed.
function Compat.CloseBlizzardWhisper(names)
	local close = _G.FCF_Close
	local frames = _G.CHAT_FRAMES
	if type(close) ~= "function" or type(frames) ~= "table" or type(names) ~= "table" then
		return 0
	end
	local wanted = {}
	for _, name in ipairs(names) do
		if type(name) == "string" and name ~= "" then wanted[strlower(name)] = true end
	end
	local closed = 0
	for _, frameName in pairs(frames) do
		local frame = type(frameName) == "string" and _G[frameName]
		if type(frame) == "table" and frame ~= _G.DEFAULT_CHAT_FRAME
			and frame.isTemporary and frame.inUse
			and (frame.chatType == "WHISPER" or frame.chatType == "BN_WHISPER")
			and type(frame.chatTarget) == "string"
			and wanted[strlower(frame.chatTarget)] then
			if pcall(close, frame) then closed = closed + 1 end
		end
	end
	return closed
end

local function watchChatEditBoxes(fn)
	forEachChatEditBox(fn)
	if type(_G.FCF_OpenTemporaryWindow) == "function" then
		_G.hooksecurefunc("FCF_OpenTemporaryWindow", function() forEachChatEditBox(fn) end)
	end
end

-- Calls back when the player points a chat box at a whisper target, which is
-- what "/w Thrall " does before a single word is typed.
--
-- Blizzard updates that header through each edit box's own method --
-- `editBox:UpdateHeader()`, copied into the box from ChatFrameEditBoxMixin when
-- the box is made. The global ChatEdit_UpdateHeader is only a deprecated alias
-- of the mixin function that nothing of Blizzard's calls any more, so hooking it
-- (as this once did) never fired on any supported client. The hook therefore
-- goes on every chat frame's edit box.
--
-- hooksecurefunc only adds to a function -- nothing of Blizzard's is replaced,
-- so a chat box keeps working exactly as it did. Returns whether any hook could
-- be installed at all.
function Compat.HookWhisperCompose(callback)
	local hook = _G.hooksecurefunc
	if type(hook) ~= "function" then return false end

	local lastTarget
	local function onHeader(editBox)
		if type(editBox) ~= "table" or not editBox.GetAttribute then return end
		local ok, chatType = pcall(editBox.GetAttribute, editBox, "chatType")
		if not ok or chatType ~= "WHISPER" then
			lastTarget = nil
			return
		end
		local gotTarget, target = pcall(editBox.GetAttribute, editBox, "tellTarget")
		if not gotTarget or type(target) ~= "string" or target == "" then return end
		-- The header updates on every keystroke; only a change of target is news.
		if target == lastTarget then return end
		lastTarget = target
		-- This runs inside Blizzard's chat input. Whatever goes wrong on this
		-- side must not travel back into it.
		ns.Guard("Compat.HookWhisperCompose", callback, target)
	end

	local hooked = {}
	watchChatEditBoxes(function(box)
		if type(box) ~= "table" or hooked[box] or type(box.UpdateHeader) ~= "function" then return end
		hooked[box] = true
		hook(box, "UpdateHeader", onHeader)
	end)
	-- A client whose chat still calls the global. On the supported ones it is
	-- the deprecated alias no Blizzard code calls, and a call through it reaches
	-- the unhooked mixin function rather than a box's hooked method, so the two
	-- hooks never both see the same update.
	local legacy = type(_G.ChatEdit_UpdateHeader) == "function"
	if legacy then hook("ChatEdit_UpdateHeader", onHeader) end
	return legacy or next(hooked) ~= nil
end

-- Calls back when the player asks the game to reply to the last whisper: the
-- Reply key, which runs ChatFrameUtil.ReplyTell, or "/r " typed into a chat box,
-- which goes through the box's ProcessChatType with the chat type "REPLY".
--
-- The game only learns who that is from its own chat frame: it records the
-- sender as the reply target *after* the chat filters have run, and a whisper a
-- filter took out of the chat frame never gets that far. With whispers shown in
-- the messenger only, the Reply key therefore went to nobody, or to whoever last
-- whispered while the addon was not hiding anything.
--
-- The target list itself is left alone. Writing it from here would put this
-- addon's values into Blizzard's reply, and SendChatMessage refuses a secret
-- target from tainted code -- the player's own replies would start failing in
-- exactly the places the client hides chat from addons. So the caller is told,
-- and answers in the messenger instead. `callback(editBox)`; editBox is nil for
-- the key, which may not have opened a box at all.
function Compat.HookReply(callback)
	local hook = _G.hooksecurefunc
	if type(hook) ~= "function" then return false end
	local function fire(editBox)
		ns.Guard("Compat.HookReply", callback, editBox)
	end

	local installed = false
	local util = _G.ChatFrameUtil
	if type(util) == "table" and type(util.ReplyTell) == "function" then
		hook(util, "ReplyTell", function() fire(nil) end)
		installed = true
	elseif type(_G.ChatFrame_ReplyTell) == "function" then
		hook("ChatFrame_ReplyTell", function() fire(nil) end)
		installed = true
	end

	local hooked = {}
	watchChatEditBoxes(function(box)
		if type(box) ~= "table" or hooked[box] or type(box.ProcessChatType) ~= "function" then return end
		hooked[box] = true
		hook(box, "ProcessChatType", function(editBox, _, index)
			if index == "REPLY" then fire(editBox) end
		end)
		installed = true
	end)
	return installed
end

-- The game's own chat box that has the keyboard, if one does. Where it exists
-- it is what a shift-clicked link goes into, and nothing else needs to.
function Compat.ActiveChatBox()
	local util = _G.ChatFrameUtil
	local get = (type(util) == "table" and util.GetActiveWindow) or _G.ChatEdit_GetActiveWindow
	if type(get) ~= "function" then return nil end
	local ok, box = pcall(get)
	if ok and type(box) == "table" then return box end
	return nil
end

-- Shift-clicking an item, a spell, a quest or a name in the world sends its link
-- to the game's chat box through ChatFrameUtil.InsertLink (ChatEdit_InsertLink
-- before it, which is still the real function on the Classic clients). The
-- messenger's own box is not one of the game's, so the link goes nowhere unless
-- somebody is told.
--
-- A hook, not a replacement: replacing a Blizzard function taints every secure
-- path that calls it, and the bags and the auction house are among them. The
-- hook runs after the game has had its turn, so it only has to ask whether the
-- game found a box; if it did, the link is already where it belongs.
-- `callback(link)`. Both names are hooked -- on the clients that have both, one
-- calls the other -- so the callback has to cope with hearing about a link twice.
function Compat.HookInsertLink(callback)
	local hook = _G.hooksecurefunc
	if type(hook) ~= "function" then return false end
	local function fire(link)
		if type(link) ~= "string" or link == "" then return end
		if Compat.ActiveChatBox() then return end
		ns.Guard("Compat.HookInsertLink", callback, link)
	end
	local installed = false
	local util = _G.ChatFrameUtil
	if type(util) == "table" and type(util.InsertLink) == "function" then
		hook(util, "InsertLink", fire)
		installed = true
	end
	if type(_G.ChatEdit_InsertLink) == "function" then
		hook("ChatEdit_InsertLink", fire)
		installed = true
	end
	return installed
end

function Compat.SetTooltipHyperlink(tooltip, link)
	-- A tooltip for a kind of link the game does not show one for is a tooltip
	-- the game builds from protected calls, or nothing; and names have none.
	if not GAME_LINK_KINDS[Compat.GameLinkKind(link) or ""] then return false end
	if tooltip and tooltip.SetHyperlink then
		return pcall(tooltip.SetHyperlink, tooltip, link)
	end
	return false
end

ns.ART = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Art\\"

-- The addon's own typeface. Manrope, under the SIL Open Font License (the licence
-- is beside the files): a screen face drawn for interfaces, in the two weights
-- a messenger needs, and with Latin, Cyrillic and Greek. Korean and Chinese are
-- not in it and keep the client's own fonts -- see Theme.
ns.FONTS = "Interface\\AddOns\\" .. ADDON_NAME .. "\\Media\\Fonts\\"
ns.FONT_REGULAR = ns.FONTS .. "Manrope-Regular.ttf"
ns.FONT_STRONG = ns.FONTS .. "Manrope-SemiBold.ttf"
