-- WhatTheWhisper -- Settings schema.
--
-- Declarative on purpose: the settings window renders whatever is described
-- here, so adding an option is one table entry rather than another hand-built
-- row, and every control ends up looking and behaving the same.

local _, ns = ...
local Compat = ns.Compat
local L = ns.L

local Options = {}
ns.Options = Options

--------------------------------------------------------------------------------
-- Path access
--------------------------------------------------------------------------------

-- Scripts the client cannot draw with whatever font it is already using. Latin
-- and Cyrillic are absent because every client draws those.
local SCRIPT_NEEDS_FONT = { korean = true, hans = true, hant = true }

local function resolve(path)
	local node = ns.db.profile
	local last
	for key in string.gmatch(path, "[^%.]+") do
		if last then
			node = node[last]
			if type(node) ~= "table" then return nil end
		end
		last = key
	end
	return node, last
end

function Options.Get(path)
	local node, key = resolve(path)
	if not node then return nil end
	return node[key]
end

function Options.Set(path, value)
	local node, key = resolve(path)
	if not node then return end
	if node[key] == value then return end
	node[key] = value
	Options.Apply(path, value)
	ns.Bus.Fire(ns.EV.SETTINGS_CHANGED, path, value)
end

-- Side effects of a setting change, in one place so nothing is forgotten.
local APPLY = {
	["appearance"] = function() ns.Theme.Refresh() end,
	["links.color"] = function() ns.Theme.Refresh() end,
	["emoticons.style"] = function()
		ns.MessageList.InvalidateMetrics()
		ns.UI.RefreshAll()
	end,
	["emoticons.raidMarkers"] = function()
		ns.MessageList.InvalidateMetrics()
		ns.UI.RefreshAll()
	end,
	["links.detect"] = function()
		ns.MessageList.InvalidateMetrics()
		ns.UI.RefreshAll()
	end,
	-- Every label was resolved from the string table when its frame was built,
	-- so refreshing the windows redraws the old language. The language is the
	-- one setting that has to reach back into them and rewrite the text.
	["appearance.locale"] = function()
		-- The font first: Korean and Chinese are drawn with the font the client
		-- keeps for them, so the language decides the typeface and the typeface
		-- has to be in place before anything is laid out in it.
		ns.Theme.Refresh()
		ns.UI.RefreshLayout()
		ns.UI.RefreshAll()
		ns.UI.Relocalize()
	end,
	["layout"] = function() ns.UI.RefreshLayout() end,
	["history.retention"] = function()
		ns.History.ApplyRetention()
		ns.UI.RefreshAll()
	end,
	-- No entry for the two history limits on purpose. Their sliders set a value for
	-- every step they are dragged over, and for every turn of the wheel while the
	-- page is scrolled past them; pruning on each one threw history away on the way
	-- to the number that was meant. The limits are applied at logout, and to a
	-- thread when its next message arrives.
	["messages"] = function() ns.UI.RefreshAll() end,
	["notifications.position"] = function() ns.Toast.Relayout() end,
	-- Switching toasts off takes the "Move" row away, so a sample still being
	-- dragged would otherwise be left on screen with nothing to put it away.
	["notifications.toasts"] = function()
		if not Options.Get("notifications.toasts") then ns.Toast.StopMoving() end
	end,
	["notifications.scale"] = function()
		ns.Toast.Relayout()
		-- The sample being dragged is drawn at the size it will have.
		if ns.Toast.IsMoving() then ns.Toast.StartMoving() end
	end,
	["advanced.minimap.hide"] = function() ns.Minimap.Update() end,
	["advanced.minimap.free"] = function() ns.Minimap.Update() end,
	["layout.showZone"] = function() ns.UI.RefreshAll() end,
	["layout.strata"] = function() ns.UI.ApplyStrata() end,
}

function Options.Apply(path)
	local exact = APPLY[path]
	if exact then
		ns.Guard("Options.Apply", exact)
		return
	end
	local root = path:match("^([^%.]+)")
	local group = APPLY[root]
	if group then ns.Guard("Options.Apply", group) end
end

-- Every side effect at once, in the order the language needs: typeface, then
-- what is measured in it, then what is laid out from those measurements, then
-- the words. A profile switch, copy or reset replaces every setting underneath
-- the addon without going through Set, so this is what it has to run -- the
-- profile handler used to redo a hand-picked half of APPLY and left the rest
-- drawn with the old profile's values: labels in the old language, bubbles
-- measured for the old emoticon style, toasts in the old corner.
local APPLY_ALL = {
	function() ns.Theme.Refresh() end,
	function() ns.MessageList.InvalidateMetrics() end,
	function() ns.History.ApplyRetention() end,
	function() ns.History.Prune() end,
	function() ns.UI.RefreshLayout() end,
	function() ns.UI.ApplyStrata() end,
	function() ns.UI.RefreshAll() end,
	function() ns.UI.Relocalize() end,
	function() ns.Toast.Relayout() end,
	function() ns.Minimap.Update() end,
	function() if ns.SettingsUI.IsShown() then ns.SettingsUI.Refresh() end end,
}

function Options.ApplyAll()
	-- Each step on its own: one that fails must not leave the rest undone.
	for i = 1, #APPLY_ALL do ns.Guard("Options.ApplyAll", APPLY_ALL[i]) end
end

--------------------------------------------------------------------------------
-- Option lists
--------------------------------------------------------------------------------

-- Every language the client ships in, named in itself -- a menu of language
-- names written in a language you cannot read is not a menu you can use -- and
-- carrying how much of it is actually translated, because picking one that is
-- a third done should be a decision rather than a discovery.
--
-- Named in itself, drawn in a font that can draw it. A client only installs the
-- fonts for its own locale, so "한국어" on a German install is three empty boxes;
-- where that is the case the row falls back to the English name of the language,
-- which every client can draw. A language this client could not render at all
-- is not offered, because choosing it would turn the settings window -- the one
-- place you could change it back -- into boxes as well.
function Options.LocaleOptions()
	local out = {
		{ value = "auto", label = L["Automatic"] },
	}
	for i = 1, #ns.LOCALES do
		local entry = ns.LOCALES[i]
		if Compat.CanDrawScript(entry.script) then
			local done, total = ns.LocaleCoverage(entry.code)
			local font = Compat.FontForScript(entry.script)
			-- No font of its own means the client draws this script with the one
			-- it is already using, so the native name is safe.
			local label = entry.native
			if SCRIPT_NEEDS_FONT[entry.script] and not font then
				label = entry.english
			end
			if total > 0 and done < total then
				label = ("%s  (%d%%)"):format(label, math.floor(done / total * 100))
			end
			out[#out + 1] = { value = entry.code, label = label, font = font }
		end
	end
	return out
end

-- The caption under the language row. It says the extra sentence only when there
-- is something to explain: a list that is shorter than the eleven languages the
-- addon ships, on a client with no font for the rest, otherwise reads as a bug.
function Options.LocaleCaption()
	local caption = L["Independent of the game's own language."]
	for i = 1, #ns.LOCALES do
		if not Compat.CanDrawScript(ns.LOCALES[i].script) then
			return caption .. " "
				.. L["Languages this game client has no font for are not listed."]
		end
	end
	return caption
end

function Options.SkinOptions()
	local out = {}
	for i = 1, #ns.Skins.order do
		local skin = ns.Skins.list[ns.Skins.order[i]]
		out[#out + 1] = { value = skin.id, label = skin.name }
	end
	return out
end

-- Only fonts the client can actually load are offered; each one is validated by
-- setting it and reading it back.
function Options.FontOptions()
	-- Automatic is the addon's own typeface; the game's chat font is offered by
	-- name for anyone who prefers the window to match the rest of their UI.
	local out = { { value = false, label = L["Automatic (Manrope)"] },
		{ value = "game", label = L["The game's chat font"] } }
	local candidates = {
		{ "Fonts\\FRIZQT__.TTF", "Friz Quadrata" },
		{ "Fonts\\ARIALN.TTF", "Arial Narrow" },
		{ "Fonts\\MORPHEUS.TTF", "Morpheus" },
		{ "Fonts\\SKURRI.TTF", "Skurri" },
		{ "Fonts\\2002.TTF", "2002" },
		{ "Fonts\\NIM_____.ttf", "Nimrod" },
	}
	for i = 1, #candidates do
		if Compat.ValidateFont(candidates[i][1]) then
			out[#out + 1] = { value = candidates[i][1], label = candidates[i][2] }
		end
	end
	local LSM = _G.LibStub and _G.LibStub("LibSharedMedia-3.0", true)
	if LSM then
		local list = LSM:List("font")
		for i = 1, #list do
			local path = LSM:Fetch("font", list[i], true)
			if path and Compat.ValidateFont(path) then
				out[#out + 1] = { value = path, label = list[i] }
			end
		end
	end
	return out
end

--------------------------------------------------------------------------------
-- Schema
--------------------------------------------------------------------------------

-- The game has its own idea about whispers: "inline" leaves them in the chat
-- frame, "popout" gives each one a chat tab of its own. Both work here -- the
-- addon's suppression runs on every chat frame, popped out or not -- but in
-- popout mode the game opens a window beside this one for the same conversation,
-- which is not a thing to change behind the player's back.
--
-- So the row appears only when there is something to say, and it asks.
local function whisperModeRow()
	local mode = Compat.GetWhisperMode()
	if not mode or mode == "inline" then return nil end
	return {
		type = "button",
		label = L["The game opens its own whisper windows"],
		caption = L["Your game gives every whisper its own chat tab, beside this window."],
		buttonText = L["Keep whispers in the chat frame"],
		onClick = function()
			if Compat.SetWhisperMode("inline") then
				ns.SettingsUI.Rebuild()
			end
		end,
	}
end

-- A list of rows, some of which only exist on some clients. A nil in the middle
-- of a table constructor is a list that ends early, so the optional ones go
-- through here instead of being written inline.
local function rowsOf(...)
	local out = {}
	for i = 1, select("#", ...) do
		local row = select(i, ...)
		if row then out[#out + 1] = row end
	end
	return out
end

local function toggle(path, label, caption, invert)
	return { type = "toggle", path = path, label = label, caption = caption, invert = invert }
end

local function dropdown(path, label, options, caption)
	return { type = "dropdown", path = path, label = label, options = options, caption = caption }
end

local function slider(path, label, minValue, maxValue, step, format, caption)
	return {
		type = "slider", path = path, label = label, caption = caption,
		minValue = minValue, maxValue = maxValue, step = step, format = format,
	}
end

-- A row that only means something while another setting allows it: the toast
-- position with toasts off, the fade strength when combat does not fade. Shown
-- only then, so a page lists what can actually be changed right now. The
-- settings window re-renders after every toggle and choice, which is what makes
-- the row come and go; a search still finds it either way (see SettingsUI).
local function onlyIf(test, row)
	if row then row.when = test end
	return row
end

local function isOn(path)
	return function() return Options.Get(path) and true or false end
end

local function isOff(path)
	return function() return not Options.Get(path) end
end

local function is(path, value)
	return function() return Options.Get(path) == value end
end

local function isNot(path, value)
	return function() return Options.Get(path) ~= value end
end

-- The sound file is only played by a sound set to "Custom file".
local SOUND_EVENTS = { "newMessage", "hiddenMessage", "friendMessage", "mention", "openConv", "closeConv" }
local function anySoundIsCustom()
	for i = 1, #SOUND_EVENTS do
		if Options.Get("sounds." .. SOUND_EVENTS[i]) == "custom" then return true end
	end
	return false
end

local function percent(value) return ("%d%%"):format(math.floor(value * 100 + 0.5)) end
local function plain(value) return tostring(math.floor(value + 0.5)) end
local function seconds(value) return L["%d seconds"]:format(math.floor(value + 0.5)) end

function Options.BuildSchema()
	local soundOptions = ns.Sounds.Options()
	-- The same list, headed by "no sound of their own".
	local friendSoundOptions = { { value = "same", label = L["Same as other whispers"] } }
	for i = 1, #soundOptions do friendSoundOptions[#friendSoundOptions + 1] = soundOptions[i] end
	local toastsOn = isOn("notifications.toasts")

	return {
		{
			id = "general", label = L["General"], icon = "settings",
			cards = {
				{
					title = L["General"],
					rows = {
						toggle("enabled", L["Enable WhatTheWhisper"],
							L["Route whispers into the messenger instead of the default chat frame."]),
						-- A choice between two places rather than a switch named for
						-- what it hides: players looked for "where do my whispers
						-- show up" and did not recognise the answer in "hide".
						dropdown("messages.hideFromChatFrame", L["Show whispers"], {
							{ value = true, label = L["Messenger only"] },
							{ value = false, label = L["Messenger and chat"] },
						}, L["For whispers you receive and whispers you send. Nothing is lost either way."]),
						-- Stored inverted (hide), shown as "show".
						toggle("advanced.minimap.hide", L["Minimap button"],
							L["Show a button on the minimap to toggle the messenger."], true),
						-- Where the button goes, right under whether there is one.
						onlyIf(isOff("advanced.minimap.hide"),
							dropdown("advanced.minimap.free", L["Button position"], {
								{ value = false, label = L["On the minimap"] },
								{ value = true, label = L["Anywhere on screen"] },
							}, L["Drag the button to move it. Off the minimap it can go anywhere."])),
					},
				},
				-- When the messenger comes up by itself: first for whispers that
				-- arrive, then for the ones you write. It used to be called
				-- "Conversations", like a card under Appearance, and the two were
				-- easy to mistake for each other.
				{
					title = L["Opening the messenger"],
					rows = rowsOf(
						toggle("messages.openOnWhisper", L["Open on new whisper"],
							L["Show the messenger automatically when someone whispers you."]),
						onlyIf(isOn("messages.openOnWhisper"),
							dropdown("messages.openAs", L["New whispers open"], {
								{ value = "messenger", label = L["In the messenger"] },
								{ value = "window", label = L["In their own window"] },
							})),
						onlyIf(isOn("messages.openOnWhisper"),
							toggle("messages.openInInstances", L["Also in dungeons, raids and PvP"],
								L["Off: inside an instance a whisper only shows a card and plays its sound."])),
						toggle("messages.autoSwitch", L["Auto-switch to new conversations"],
							L["While the messenger is open, a new whisper takes you to its conversation. Off: it waits in the list."]),
						toggle("messages.openOnCompose", L["Open when you start a whisper"],
							L["Typing /w in the default chat box opens that conversation here."]),
						-- Said for what it does. It was labelled as the tabs setting,
						-- so turning off the one above still left the messenger
						-- popping up once the whisper had gone out.
						toggle("messages.openOnSend", L["Open when you send a whisper"],
							L["A whisper sent from the default chat box, a macro or another addon brings up its conversation here. Off: it is still saved in the thread."]),
						whisperModeRow()
					),
				},
				{
					title = L["Names"],
					rows = rowsOf(
						-- Forever has no realms to show.
						Compat.namesHaveRealms and dropdown("messages.showRealm", L["Realm"], {
							{ value = "never", label = L["Never"] },
							{ value = "cross", label = L["Automatic"] },
							{ value = "always", label = L["Always"] },
						}, L["Automatic: only for players from another realm."]) or nil,
						dropdown("messages.nicknames", L["Nicknames"], {
							{ value = "after", label = L["After the name"] },
							{ value = "before", label = L["Before the name"] },
							{ value = "only", label = L["Instead of the name"] },
						}, L["How the list and the conversation header show a nickname you gave someone. With \"Instead of the name\", pointing at their picture in the header still says who it is."])
					),
				},
				-- What else becomes a thread. Apart from the whisper settings
				-- above: these are chats the game keeps showing either way.
				{
					title = L["Group chats and channels"],
					rows = {
						toggle("chats.groups", L["Group chats"],
							L["Party, raid, instance, guild and officer chat as threads of their own. They stay in the game's chat as well, and only make a sound when someone says your name."]),
						toggle("chats.channels", L["Channels"],
							L["Trade, General, LookingForGroup and your own channels as threads. Counted as unread only when someone says your name."]),
					},
				},
				-- One switch for all of it, then the two that are about what the
				-- other side gets to see.
				{
					title = L["With other WhatTheWhisper users"],
					rows = {
						toggle("comm.enabled", L["Talk to WhatTheWhisper on the other end"],
							L["Reactions, typing and Seen, with people who also run this addon. Never sent to anyone else."]),
						onlyIf(isOn("comm.enabled"),
							toggle("comm.typing", L["Typing indicator"],
								L["Show when they are typing, and let them see when you are."])),
						onlyIf(isOn("comm.enabled"),
							toggle("comm.seen", L["Read receipts"],
								L["Show Seen under your message, and let them see when you have read theirs."])),
					},
				},
			},
		},
		-- A page of its own. Both filters used to sit at the bottom of General,
		-- under five other cards, where the people who wanted them did not look.
		{
			id = "filter", label = L["Spam filter"], icon = "filter",
			cards = {
				{
					title = L["Whispers"],
					rows = {
						toggle("filter.requests", L["Message requests"],
							L["A first whisper from a stranger waits silently under Requests until you accept it or reply. Friends, guildmates and Battle.net friends are never held."]),
						{ type = "input", path = "filter.words",
							label = L["Filter whispers containing"],
							caption = L["Words or phrases, separated by commas. Only strangers are filtered, never friends, guildmates or anyone you have written to. Filtered whispers are kept, silently, at the bottom of the list."] },
						{
							type = "button", label = L["Blocked players"],
							buttonText = L["Unblock everyone"],
							onClick = function() ns.SpamFilter.UnblockAll() end,
						},
					},
				},
				{
					title = L["Channel spam"],
					rows = {
						dropdown("filter.channelSpam", L["Hide channel spam"], {
							{ value = "off", label = L["Off"] },
							{ value = "messenger", label = L["In the messenger"] },
							{ value = "both", label = L["In the messenger and the game's chat"] },
						}, L["Trade, General and other channels only. Whispers, guild, party and raid chat are never touched, and in Mythic+, boss fights and PvP nothing is hidden from the game's chat."]),
						onlyIf(isNot("filter.channelSpam", "off"),
							toggle("filter.rules.ads", L["Sales and boosting"],
								L["Boosts, carries, gold and cheap services."])),
						onlyIf(isNot("filter.channelSpam", "off"),
							toggle("filter.rules.recruit", L["Guild recruitment"],
								L["Guilds and communities looking for members."])),
						onlyIf(isNot("filter.channelSpam", "off"),
							toggle("filter.rules.trade", L["WTS, WTB and LFW"],
								L["Every buy and sell line. Trade chat is mostly these, so this one is off by default."])),
						onlyIf(isNot("filter.channelSpam", "off"),
							toggle("filter.rules.links", L["Link spam"],
								L["Lines made of four or more links, and the joke links that go round."])),
						onlyIf(isNot("filter.channelSpam", "off"),
							{ type = "input", path = "filter.channelWords",
								label = L["Also hide channel lines containing"],
								caption = L["Words or phrases, separated by commas."] }),
					},
				},
			},
		},
		{
			id = "appearance", label = L["Appearance"], icon = "appearance",
			cards = {
				{
					title = L["Language"],
					rows = {
						dropdown("appearance.locale", L["Language"],
							Options.LocaleOptions(),
							Options.LocaleCaption()),
					},
				},
				{
					title = L["Theme"],
					rows = {
						dropdown("appearance.skin", L["Skin"], Options.SkinOptions()),
						slider("appearance.opacity", L["Background opacity"], 0.35, 1, 0.01, percent),
						dropdown("appearance.radius", L["Corner radius"], {
							{ value = 0, label = L["Square"] },
							{ value = 1, label = L["Normal"] },
							{ value = 2, label = L["Round"] },
						}),
						toggle("appearance.shadows", L["Drop shadows"]),
					},
				},
				{
					title = L["Size"],
					rows = {
						slider("appearance.uiScale", L["Interface scale"],
							ns.UI_SCALE_MIN, ns.UI_SCALE_MAX, 0.05, percent,
							L["Makes every window of the addon larger or smaller, text included. To change only one window, drag its corner."]),
					},
				},
				{
					title = L["Typography"],
					rows = {
						dropdown("appearance.font", L["Font"], Options.FontOptions()),
						slider("appearance.fontScale", L["Font size"], -4, 6, 1, function(v)
							return v >= 0 and ("+" .. plain(v)) or plain(v)
						end),
					},
				},
				{
					title = L["Conversation list"],
					rows = {
						dropdown("appearance.density", L["Density"], {
							{ value = "comfortable", label = L["Comfortable"] },
							{ value = "compact", label = L["Compact"] },
						}, L["How tall each row in the list is."]),
						toggle("appearance.classColors", L["Use class colours"]),
						toggle("appearance.avatars", L["Show avatars"]),
						onlyIf(isOn("appearance.avatars"),
							dropdown("appearance.avatarStyle", L["Avatar style"], {
								{ value = "auto", label = L["Automatic"] },
								{ value = "class", label = L["Class icon"] },
								{ value = "initials", label = L["Initials"] },
							})),
					},
				},
			},
		},
		{
			id = "messages", label = L["Messages"], icon = "chat",
			cards = {
				{
					title = L["Chat bubbles"],
					rows = {
						toggle("appearance.bubbles", L["Show chat bubbles"]),
						onlyIf(isOn("appearance.bubbles"),
							slider("appearance.bubbleOpacity", L["Bubble opacity"], 0.15, 1, 0.01, percent)),
						toggle("appearance.grouping", L["Group messages"],
							L["Collapse consecutive messages from the same player."]),
						dropdown("appearance.spacing", L["Message spacing"], {
							{ value = 0, label = L["Compact"] },
							{ value = 1, label = L["Normal"] },
							{ value = 2, label = L["Comfortable"] },
						}),
					},
				},
				{
					title = L["Time and date"],
					rows = {
						toggle("appearance.timestamps", L["Show timestamps"]),
						-- Only does anything while the times are hidden.
						onlyIf(isOff("appearance.timestamps"),
							toggle("appearance.hoverTimestamp", L["Timestamp on hover"],
								L["Pointing at a message still shows when it was sent."])),
						dropdown("appearance.clock24", L["Clock"], {
							{ value = true, label = L["24 hour"] },
							{ value = false, label = L["12 hour"] },
						}),
						toggle("appearance.dateSeparators", L["Show date separators"]),
						dropdown("appearance.dateFormat", L["Date format"], {
							{ value = "auto", label = L["Automatic"] },
							{ value = "dmy", label = "31.12.2026" },
							{ value = "mdy", label = "12/31/2026" },
							{ value = "iso", label = "2026-12-31" },
						}, L["For the date lines in a conversation and older entries in the list."]),
					},
				},
				{
					title = L["Read and delivered"],
					rows = {
						toggle("messages.markReadOnFocus", L["Mark read when focused"],
							L["Opening a conversation marks it as read. Off: it stays unread until you mark it yourself."]),
						toggle("messages.deliveryStatus", L["Show delivery state"],
							L["Show whether the server accepted each message you send."]),
					},
				},
				{
					title = L["Quick replies"],
					rows = {
						{ type = "button", label = L["Quick replies"],
							caption = L["Lines you send often, one click away in the message box."],
							buttonText = L["Edit"],
							onClick = function() ns.Dialogs.QuickReplies() end },
					},
				},
			},
		},
		{
			id = "layout", label = L["Layout"], icon = "grid",
			cards = {
				{
					title = L["Layout"],
					rows = {
						dropdown("layout.mode", L["Mode"], {
							{ value = "sidebar", label = L["Sidebar"] },
							{ value = "tabbed", label = L["Tabbed"] },
							{ value = "hybrid", label = L["Hybrid"] },
						}, L["Sidebar: every conversation in a list. Tabbed: a tab for each open one. Hybrid: both."]),
						onlyIf(isNot("layout.mode", "tabbed"),
							slider("layout.sidebarWidth", L["Sidebar width"],
								ns.SZ.SIDEBAR_RAIL_W, ns.SZ.SIDEBAR_MAX_W, 4, plain)),
						toggle("layout.showProfile", L["Character details"],
							L["Class, level, guild, zone and realm under the header."]),
						toggle("layout.showZone", L["Zone in the list"],
							L["Where friends and guildmates are, beside their name."]),
					},
				},
				{
					title = L["Tabs"],
					rows = {
						-- The sidebar layout draws no tabs, so these three would be
						-- switches that change nothing you can see.
						onlyIf(isNot("layout.mode", "sidebar"),
							toggle("layout.tabAutoOpen", L["Open a tab for every conversation"],
								L["Off: only conversations you open yourself get a tab."])),
						onlyIf(isNot("layout.mode", "sidebar"),
							toggle("layout.tabBlink", L["Blink unread tabs"])),
						onlyIf(isNot("layout.mode", "sidebar"),
							dropdown("layout.tabAutoClose", L["Close tabs after"], {
								{ value = 0, label = L["Never"] },
								{ value = 5, label = L["%d minutes"]:format(5) },
								{ value = 15, label = L["%d minutes"]:format(15) },
								{ value = 60, label = L["%d minutes"]:format(60) },
							}, L["Read tabs nobody has written in for that long. Pinned ones stay."])),
						toggle("layout.closeGameWhisper", L["Also close the game's whisper tab"],
							L["Closing a conversation here also closes the game's own chat tab for that person."]),
					},
				},
				{
					title = L["Windows"],
					rows = {
						dropdown("layout.strata", L["Window layer"], {
							{ value = "HIGH", label = L["Above the game's windows"] },
							{ value = "MEDIUM", label = L["Level with the game's windows"] },
						}, L["When level with them, a bag or the character sheet opened afterwards covers the messenger until you click it."]),
						toggle("layout.locked", L["Lock window position"]),
						toggle("layout.snap", L["Snap windows together"],
							L["Conversation windows dragged close to another window line up with it."]),
						toggle("layout.remember", L["Remember window positions"],
							L["Where the messenger was and how large, kept across logins."]),
						{
							type = "button", label = L["Reset window positions"],
							buttonText = L["Reset window positions"],
							onClick = function()
								ns.MainWindow.Get():ResetGeometry()
								local store = ns.db and ns.db.profile and ns.db.profile.popouts
								if store then wipe(store) end
								ns.Popout.CloseAll()
							end,
						},
					},
				},
			},
		},
		{
			id = "history", label = L["History"], icon = "history",
			cards = {
				{
					title = L["History"],
					rows = {
						dropdown("history.retention", L["Keep history"], {
							{ value = "off", label = L["Disabled"] },
							{ value = "session", label = L["This session"] },
							{ value = "1d", label = L["1 day"] },
							{ value = "7d", label = L["7 days"] },
							{ value = "30d", label = L["30 days"] },
							{ value = "forever", label = L["Unlimited"] },
						}),
						onlyIf(isNot("history.retention", "off"),
							slider("history.maxPerConversation", L["Max messages per conversation"],
								100, 10000, 100, plain, L["Past this, the oldest messages go first."])),
						onlyIf(isNot("history.retention", "off"),
							slider("history.maxConversations", L["Max conversations"], 20, 500, 10, plain,
								L["Past this, the conversations quiet the longest go first. Pinned ones are kept."])),
					},
				},
				{
					title = L["Diagnostics"],
					rows = {
						{ type = "info", label = L["Stored messages: %d in %d conversations"],
							value = function()
								local conversations, messages = ns.History.Stats()
								return L["Stored messages: %d in %d conversations"]
									:format(messages, conversations)
							end },
						{ type = "info", label = L["Estimated size: %s"], value = function()
							local _, _, bytes = ns.History.Stats()
							return L["Estimated size: %s"]:format(ns.Format.Bytes(bytes))
						end },
						{
							type = "button", label = L["Clear all history"],
							buttonText = L["Clear all history"], danger = true,
							onClick = function() ns.UI.ConfirmClearAll() end,
						},
						-- Clearing keeps every conversation as an empty row;
						-- this takes the rows away too.
						{
							type = "button", label = L["Delete all conversations"],
							buttonText = L["Delete all conversations"], danger = true,
							onClick = function() ns.UI.ConfirmDeleteAll() end,
						},
					},
				},
			},
		},
		{
			id = "sounds", label = L["Sounds"], icon = "sounds",
			cards = {
				-- Named for when each one plays. "Sound on new message" beside
				-- "Sound when window is hidden" read as the same thing twice; the
				-- first is in fact the open messenger, the second the closed one.
				{
					title = L["Sounds"],
					rows = {
						dropdown("sounds.hiddenMessage", L["Sound while the messenger is closed"], soundOptions),
						dropdown("sounds.newMessage", L["Sound while the messenger is open"], soundOptions,
							L["For a whisper in a conversation you are not looking at."]),
						dropdown("sounds.friendMessage", L["Sound for friends and guild"],
							friendSoundOptions, L["Friends, guildmates and Battle.net friends."]),
						dropdown("sounds.mention", L["Sound when someone says your name"], soundOptions,
							L["Comes before all the others, in group chats and channels too."]),
						dropdown("sounds.openConv", L["Sound when a conversation window opens"], soundOptions),
						slider("sounds.cooldown", L["Repeat sound cooldown"], 0, 30, 1, seconds,
							L["One sound per conversation in this time, however many messages arrive."]),
						onlyIf(anySoundIsCustom,
							{ type = "input", path = "sounds.customFile", label = L["Custom sound file"],
								caption = L["Played by every sound set to Custom file. For example:"]
									.. " Interface\\AddOns\\YourAddon\\sound.ogg" }),
					},
				},
				{
					title = L["Do not disturb"],
					rows = {
						toggle("sounds.dnd", L["Do not disturb"],
							L["Silence everything until you turn this off."]),
						toggle("sounds.muteCombat", L["Mute in combat"]),
						toggle("sounds.muteDungeon", L["Mute in dungeons"]),
						toggle("sounds.muteRaid", L["Mute in raids"]),
						toggle("sounds.muteArena", L["Mute in arenas"]),
						toggle("sounds.muteBattleground", L["Mute in battlegrounds"]),
					},
				},
			},
		},
		{
			id = "notifications", label = L["Notifications"], icon = "bell",
			cards = {
				{
					title = L["Notifications"],
					rows = {
						toggle("notifications.toasts", L["Show toast notifications"],
							L["A small card for a whisper you cannot see right now."]),
						onlyIf(toastsOn, dropdown("notifications.position", L["Toast position"], {
							{ value = "topright", label = L["Top right"] },
							{ value = "topleft", label = L["Top left"] },
							{ value = "bottomright", label = L["Bottom right"] },
							{ value = "bottomleft", label = L["Bottom left"] },
							{ value = "custom", label = L["Where you put it"] },
						})),
						onlyIf(toastsOn, {
							type = "button", label = L["Move notifications"],
							caption = L["Drag the sample anywhere on the screen. Right-click it when done."],
							buttonText = L["Move"],
							onClick = function() ns.Toast.ToggleMoving() end,
						}),
						onlyIf(toastsOn,
							slider("notifications.scale", L["Notification size"], 0.7, 1.6, 0.1, percent)),
						onlyIf(toastsOn,
							slider("notifications.duration", L["Toast duration"], 2, 15, 1, seconds)),
						onlyIf(toastsOn,
							slider("notifications.maxVisible", L["Maximum toasts"], 1, 6, 1, plain)),
						onlyIf(toastsOn,
							toggle("notifications.summarise", L["Summarise repeated messages"],
								L["A card that stands for several messages says how many, as in (3)."])),
						onlyIf(toastsOn, {
							type = "button", label = L["Show a test notification"],
							buttonText = L["Test"],
							onClick = function() ns.Toast.ShowSample() end,
						}),
					},
				},
				{
					title = L["Elsewhere"],
					rows = {
						toggle("notifications.badge", L["Show unread badge"],
							L["The unread count on the minimap button."]),
						toggle("notifications.flashClient", L["Flash taskbar icon"],
							L["When a whisper arrives while the game is in the background."]),
					},
				},
			},
		},
		{
			id = "animations", label = L["Animations"], icon = "animations",
			cards = {
				{
					title = L["Animations"],
					rows = {
						dropdown("animations.level", L["Animation level"], {
							{ value = "off", label = L["Off"] },
							{ value = "reduced", label = L["Reduced"] },
							{ value = "normal", label = L["Normal"] },
							{ value = "fancy", label = L["Fancy"] },
						}),
						toggle("animations.smoothScroll", L["Smooth scrolling"]),
					},
				},
			},
		},
		{
			id = "combat", label = L["Combat"], icon = "combat",
			cards = {
				{
					title = L["Combat"],
					rows = {
						dropdown("combat.onEnter", L["Entering combat"], {
							{ value = "nothing", label = L["Do nothing"] },
							{ value = "fade", label = L["Fade conversations"] },
							{ value = "minimize", label = L["Minimize conversations"] },
							{ value = "hide", label = L["Hide conversations"] },
						}),
						onlyIf(is("combat.onEnter", "fade"),
							slider("combat.fadeOpacity", L["Combat fade opacity"], 0.1, 1, 0.05, percent)),
						onlyIf(isNot("combat.onEnter", "nothing"),
							dropdown("combat.onLeave", L["Leaving combat"], {
								{ value = "restore", label = L["Restore previous state"] },
								{ value = "stay", label = L["Stay hidden"] },
							})),
					},
				},
			},
		},
		{
			id = "links", label = L["Links"], icon = "globe",
			cards = {
				{
					title = L["Links"],
					rows = {
						toggle("links.detect", L["Detect links"],
							L["Highlight links in messages and make them clickable."]),
						onlyIf(isOn("links.detect"),
							{ type = "color", path = "links.color", label = L["Link colour"],
								defaultRole = "link" }),
					},
				},
				{
					title = L["Emoticons"],
					rows = {
						dropdown("emoticons.style", L["Emoticon style"], {
							{ value = "text", label = L["Text"] },
							{ value = "colored", label = L["Coloured text"] },
							{ value = "images", label = L["Images"] },
						}),
						toggle("emoticons.raidMarkers", L["Convert raid target markers"]),
					},
				},
			},
		},
		{
			id = "advanced", label = L["Advanced"], icon = "advanced",
			cards = {
				{
					title = L["Diagnostics"],
					rows = {
						{ type = "info", label = L["Client"], value = function()
							return ("%s  %s (%d)"):format(
								Compat.flavorName or Compat.flavor,
								Compat.buildVersion or "?", Compat.tocVersion)
						end },
						{ type = "info", label = L["Profile"], value = function()
							return ns.db:GetCurrentProfile()
						end },
						toggle("advanced.debug", L["Debug messages"]),
					},
				},
				{
					title = L["Reset"],
					rows = {
						{
							type = "button", label = L["Reset everything"],
							buttonText = L["Reset everything"], danger = true,
							onClick = function() ns.UI.ConfirmResetSettings() end,
						},
					},
				},
			},
		},
	}
end
