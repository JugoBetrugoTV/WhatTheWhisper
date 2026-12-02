-- Behaviour tests for the parts that need no game client.
--
--     lua5.1 Tools/test.lua        (from the repository root; CI runs it on every push)
--
-- The real modules are loaded, against the few client functions they call. What
-- a test here cannot say is how anything looks or what the server answers.

os.setlocale("C")           -- the game's string functions know ASCII only

local now = 1000            -- GetTime() and the server's clock, moved by advance()
local timers = {}

local function advance(seconds)
	local target = now + seconds
	while true do
		local index
		for i = 1, #timers do
			if timers[i].at <= target and (not index or timers[i].at < timers[index].at) then
				index = i
			end
		end
		if not index then break end
		local timer = table.remove(timers, index)
		now = math.max(now, timer.at)
		timer.fn()
	end
	now = target
end

local function after(delay, fn)
	timers[#timers + 1] = { at = now + delay, fn = fn }
	return true
end

function wipe(t) for k in pairs(t) do t[k] = nil end return t end
function GetTime() return now end
function GetLocale() return "enUS" end
date, time = os.date, os.time

local scripts = {}
function CreateFrame()
	local frame = {}
	function frame:SetScript(_, fn) scripts[#scripts + 1] = fn end
	function frame:RegisterEvent() end
	return frame
end
ERR_CHAT_PLAYER_NOT_FOUND_S = "No player named '%s' is currently playing."

local settings = { ["comm.enabled"] = true, ["comm.typing"] = true, ["comm.seen"] = true }
local sentAddon = {}

local ns = {
	L = setmetatable({}, { __index = function(_, k) return k end }),
	MSG_TS = 1, MSG_DIR = 2, MSG_TEXT = 3, MSG_KIND = 4, MSG_STATUS = 5,
	MSG_CENSORED = 6, MSG_LINE = 7, MSG_REPLY = 8, MSG_REACT = 9, MSG_SENDER = 10,
	DIR_IN = 0, DIR_OUT = 1,
	MSG_WHISPER = 1, MSG_BNET = 2, MSG_SYSTEM = 3, MSG_AFK = 4, MSG_DND = 5,
	SEND_PENDING = 0, SEND_OK = 1, SEND_FAILED = 2, SEND_SENT = 3,
	MAX_MESSAGE_BYTES = 255,
	RETENTION_SECONDS = { off = 0, session = -1, forever = -1 },
	defaults = { profile = { history = {
		retention = "forever", maxPerConversation = 2000, maxConversations = 200,
	} } },
	db = { global = {}, profile = { enabled = true, blocked = {} } },
}
function ns.Setting(path) return settings[path] end
function ns.SoftError(context, err) error(tostring(context) .. ": " .. tostring(err), 0) end
function ns.Guard(_, fn, ...) return fn(...) end
function ns.Print() end
ns.Anim = { After = after }
ns.Debug = { Log = function() end, IsDegraded = function() return false end,
	NoteUnreadable = function() end, NoteWithheld = function() end }

local function readable(v) return type(v) == "string" and v or nil end
local noop = function() end
ns.Compat = setmetatable({
	ReadableText = readable,
	ReadableNumber = function(v) return type(v) == "number" and v or nil end,
	IsSecretValue = function() return false end,
	IsChatLineCensored = function() return false end,
	IsBattleNet = function(id) return type(id) == "string" and id:sub(1, 3) == "BN:" end,
	NormalizeName = function(n) return n:find("-", 1, true) and n or (n .. "-Realm") end,
	PlayerID = function(n) return n:find("-", 1, true) and n or (n .. "-Realm") end,
	ShortName = function(n) return (n:gsub("%-.*$", "")) end,
	WireName = function(n) return (n:gsub("%-.*$", "")) end,
	RealmOf = function() return "Realm" end,
	PlayerName = function() return "Me" end,
	PlayerFullName = function() return "Me-Realm" end,
	GetRealmName = function() return "Realm" end,
	GetServerTime = function() return now end,
	After = after,
	SendWhisper = function() return true end,
	SendGroupChat = function() return true end,
	OutgoingChatRestricted = function() return false end,
	SendAddonWhisper = function(_, payload, id)
		sentAddon[#sentAddon + 1] = id .. " " .. payload
		return true
	end,
	RegisterAddonPrefix = function() return true end,
	RegisterEventSafe = function() return true end,
	hasBattleNet = false,
}, { __index = function() return noop end })

-- Presence needs rosters and units; only who was noted matters here.
local online = {}
ns.PlayerInfo = {
	Observe = noop, Get = noop, Verify = noop,
	Set = function(id, fields) if fields.online ~= nil then online[id] = fields.online end end,
	NoteActivity = function(id) online[id] = true end,
}
ns.SpamFilter = { IsBlocked = function() return false end, ShouldFilter = function() return false end,
	IsChannelSpam = function() return false end }
ns.Notifications = { OnIncoming = noop }
ns.UI = { IsConversationVisible = function() return false end }
ns.Deferred = { SetDispatcher = noop, Hold = noop }

local function load(path)
	local chunk = assert(loadfile(path))
	chunk("WhatTheWhisper", ns)
end
load("Core/Util/EventBus.lua")
load("Core/Util/Text.lua")
load("Core/Util/Format.lua")
load("Modules/History.lua")
load("Modules/GroupChat.lua") -- needs ConversationManager only when called
load("Modules/ConversationManager.lua")
scripts = {}
load("Modules/ChatEvents.lua")
local chatEvent = scripts[1]
load("Modules/Comm.lua")
load("Modules/Export.lua")
ns.ChatEvents.Init()

local Text, CM, Comm = ns.Text, ns.ConversationManager, ns.Comm
local failures, count = 0, 0
local function equal(what, got, want)
	count = count + 1
	if got ~= want then
		failures = failures + 1
		print(("FAIL %s\n  got  %s\n  want %s"):format(what, tostring(got), tostring(want)))
	end
end

-- The thread's outgoing messages as "text=status", oldest first.
local function states(id)
	local out = {}
	for _, m in ipairs(CM.Get(id).messages) do
		out[#out + 1] = m[ns.MSG_TEXT] .. "=" .. tostring(m[ns.MSG_STATUS])
	end
	return table.concat(out, " ")
end
local function echo(name, text) chatEvent(nil, "CHAT_MSG_WHISPER_INFORM", text, name) end
local function notFound(name)
	chatEvent(nil, "CHAT_MSG_SYSTEM", ERR_CHAT_PLAYER_NOT_FOUND_S:format(name))
end

--------------------------------------------------------------------------- text

local OLD = "|cffa335ee|Hitem:19019::::|h[Thunderfury]|h|r"
local NEW = "|cnIQ4:|Hitem:19019::::|h[Thunderfury]|h|r"
for name, link in pairs({ old = OLD, new = NEW }) do
	equal("strip " .. name, Text.Strip("buy " .. link .. " now"), "buy [Thunderfury] now")
	equal("map " .. name, Text.MapPlain("a " .. link .. " b", string.upper), "A " .. link .. " B")
	equal("truncate " .. name, Text.TruncateVisible(link .. " abc", 15), link .. " a")
	local kinds = {}
	Text.Walk(link, noop, function(_, kind) kinds[#kinds + 1] = kind end)
	equal("walk " .. name, table.concat(kinds, " "), "color link reset")

	local parts = Text.SplitForSend(("x"):rep(230) .. " " .. link .. " tail " .. link .. " end", 255)
	local joined = table.concat(parts, " ")
	equal("split keeps " .. name, select(2, joined:gsub(link:gsub("%p", "%%%0"), "")), 2)
	equal("split spacing " .. name, joined:find(link .. " tail " .. link .. " end", 1, true) ~= nil, true)
	for i = 1, #parts do equal("split size", #parts[i] > 0 and #parts[i] <= 255, true) end
end
equal("strip colors", Text.StripColors("|cnIQ4:a|r|cff112233b|r"), "ab")
equal("unfinished named colour", Text.Strip("|cnfoo bar"), "|cnfoo bar")
equal("byte limit closes a named colour", (Text.SafeByteLimit("|cnIQ4:hello there|r", 12)), "|cnIQ4:hello|r")

equal("mention", Text.ContainsWord("hi ana!", "Ana"), true)
equal("mention in a word", Text.ContainsWord("banana", "Ana"), false)
equal("mention after one in a word", Text.ContainsWord("banana ana", "Ana"), true)
equal("mention beside an accent", Text.ContainsWord("\195\188ana", "Ana"), false)
equal("mention in quotes", Text.ContainsWord("\226\128\158Ana\226\128\156", "Ana"), true)
equal("mention without spaces", Text.ContainsWord("\237\153\141\234\184\184\235\139\152",
	"\237\153\141\234\184\184"), true)

----------------------------------------------------------------- delivery state

-- Three parts to somebody offline, the echo of each followed by its error.
for _, t in ipairs({ "a", "b", "c" }) do CM.SendMessage("Off-Realm", t) end
for _, t in ipairs({ "a", "b", "c" }) do echo("Off", t) notFound("Off") end
equal("echo then error", states("Off-Realm"), "a=2 b=2 c=2")
advance(5)
equal("no hello to somebody offline", #sentAddon, 0)
equal("offline stays offline", online["Off-Realm"], false)

-- The same with only the errors.
for _, t in ipairs({ "a", "b" }) do CM.SendMessage("Err-Realm", t) end
notFound("Err")
equal("the oldest fails first", states("Err-Realm"), "a=2 b=0")
notFound("Err")
equal("errors only", states("Err-Realm"), "a=2 b=2")

-- A delivered message, and a hello once nothing contradicted it.
CM.SendMessage("Pal-Realm", "hi")
echo("Pal", "hi")
equal("delivered", states("Pal-Realm"), "hi=1")
equal("hello waits", #sentAddon, 0)
advance(2)
equal("hello sent", sentAddon[1], "Pal-Realm H")

-- They log off; "typing" gets the error, and the delivered message keeps its state.
scripts[#scripts](nil, "CHAT_MSG_ADDON", "WTW1", "h", "WHISPER", "Pal-Realm")
equal("peer", Comm.IsPeer("Pal-Realm"), true)
advance(5)
Comm.NoteTyping(CM.Get("Pal-Realm"), true)
Comm.NoteRead(CM.Get("Pal-Realm"))
notFound("Pal")
notFound("Pal")
equal("an addon message's error fails nothing", states("Pal-Realm"), "hi=1")
equal("gone", Comm.IsPeer("Pal-Realm"), false)

-- No answer at all ends as "sent", in a group chat too.
CM.SendMessage("CH:GUILD", "gz")
equal("group pending", states("CH:GUILD"), "gz=0")
advance(30)
equal("group gives up waiting", states("CH:GUILD"), "gz=3")

-- Sending again keeps what it was an answer to.
local conv = CM.Get("Off-Realm")
conv.messages[1][ns.MSG_REPLY] = { t = "what?", n = "Off" }
CM.ResendMessage(conv, conv.messages[1])
equal("resend keeps the quote", (CM.ReplyOf(conv.messages[#conv.messages]) or {}).t, "what?")

-- A message from earlier does not move the thread back in time.
local latest = conv.lastActivity
CM.AddMessage("Off-Realm", ns.DIR_IN, "late", ns.MSG_WHISPER, 10)
equal("activity never goes back", conv.lastActivity, latest)

------------------------------------------------------------------------ fingerprint

equal("fingerprint", Comm.Fingerprint("a"), "0002b606")
equal("long fingerprint", Comm.Fingerprint(("xyz"):rep(80)):match("^%x%x%x%x%x%x%x%x$") ~= nil, true)

------------------------------------------------------------------------ history

load("Core/Migrations.lua")
ns.History.Init()
local kept = CM.GetOrCreate("Keep-Realm")
ns.History.Prune()
CM.SetDraft("Keep-Realm", "half a")
equal("an open thread keeps its record", ns.History.AllRecords()["Keep-Realm"], kept.record)
ns.History.AllRecords()["Keep-Realm"] = nil
CM.AddMessage("Keep-Realm", ns.DIR_IN, "hello")
equal("written to again, stored again", ns.History.AllRecords()["Keep-Realm"], kept.record)
CM.GetOrCreate("Empty-Realm")
ns.History.Prune(true)
equal("empty threads go at logout", ns.History.AllRecords()["Empty-Realm"], nil)

------------------------------------------------------------------------- export

CM.AddMessage("CH:GUILD", ns.DIR_IN, "grats", nil, nil, nil, { sender = "Thrall-Realm" })
equal("group export names the speaker",
	ns.Export.Conversation(CM.Get("CH:GUILD"), "bbcode"):find("Thrall:[/b] grats", 1, true) ~= nil, true)

------------------------------------------------------------------------- dates

local noon = os.time({ year = 2026, month = 10, day = 25, hour = 12 })
local early = os.time({ year = 2026, month = 10, day = 25, hour = 0, min = 30 })
equal("one day, one start", ns.Format.DayStart(noon), ns.Format.DayStart(early))

print(("%d checks, %d failed"):format(count, failures))
if failures > 0 then error("tests failed", 0) end
