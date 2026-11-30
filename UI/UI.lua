-- WhatTheWhisper -- UI coordinator.
--
-- Everything that owns cross-component state lives here: which conversations
-- have tabs, which are popped out, what combat did to the windows, and how the
-- model's bus events reach the views.

local _, ns = ...
local Theme, Anim, Compat = ns.Theme, ns.Anim, ns.Compat
local CM = ns.ConversationManager
local L = ns.L

local UI = {}
ns.UI = UI

local tabOrder = {}
local tabSweepScheduled = false

--------------------------------------------------------------------------------
-- Window access
--------------------------------------------------------------------------------

local function main()
	return ns.MainWindow.Get()
end

-- nil until the window has actually been built.
local function existing()
	return ns.MainWindow.Existing()
end

-- The frame strata of the messenger and its pop-outs, from the setting. Only
-- the two that make sense for a window are allowed: anything above HIGH would
-- sit over the game's own dialogs, anything below MEDIUM under the action bars.
local WINDOW_STRATA = { HIGH = true, MEDIUM = true }

function UI.WindowStrata()
	local strata = ns.Setting("layout.strata")
	return WINDOW_STRATA[strata] and strata or "HIGH"
end

-- Moves the open windows to the chosen strata. A window spread out by Exposé
-- is left where it is and goes to the new strata when Exposé puts it back.
function UI.ApplyStrata()
	local strata = UI.WindowStrata()
	local function apply(win)
		if win.__wtwExpose then
			win.__wtwExpose.strata = strata
			return
		end
		if win:GetFrameStrata() == strata then return end
		win:SetFrameStrata(strata)
		-- The shadow is a sibling frame and does not follow on its own.
		if win.surface then win.surface:SyncShadow() end
	end
	local window = existing()
	if window then apply(window) end
	ns.Popout.Each(function(_, win) apply(win) end, true)
end

function UI.Show()
	local window = main()
	window:ToggleCollapsed(false)
	local closing = Anim.CancelClosing(window)
	if window:IsShown() and not closing then
		window:Raise()
		return
	end
	window:Show()
	Anim.PopIn(window, Theme.Duration("WINDOW"))
	window:RefreshUnreadBadge()
	local selected = CM.SelectedID()
	if not selected then
		local ordered = CM.Ordered()
		if ordered[1] then CM.Select(ordered[1].id) end
	else
		-- Selecting what is already selected is how a thread gets marked read. It
		-- came back on screen with the count of what arrived while the window was
		-- shut, and kept it until the player clicked something else and back.
		CM.Select(selected)
	end
	UI.RefreshAll()
end

function UI.Hide()
	local window = existing()
	if not window or not window:IsShown() then return end
	Anim.FadeOut(window, Theme.Duration("FAST"), function() window:Hide() end)
	ns.Menu.Close()
	ns.EmojiPicker.Close()
end

function UI.Toggle()
	local window = existing()
	if window and window:IsShown() and not window.collapsed then UI.Hide() else UI.Show() end
end

-- The main window specifically, not the popouts: this is what the minimap
-- button toggles.
function UI.IsShown()
	local window = existing()
	return window ~= nil and window:IsShown()
end

function UI.Minimize()
	local window = existing()
	if window then window:ToggleCollapsed() end
end

function UI.IsAnyWindowShown()
	local window = existing()
	if window and window:IsShown() then return true end
	local any = false
	ns.Popout.Each(function() any = true end)
	return any
end

-- "Visible" means the message is genuinely on screen: the right conversation is
-- selected in a shown main window, or its popout is open and not minimised.
function UI.IsConversationVisible(id)
	local popout = ns.Popout.Get(id)
	if popout and popout:IsShown() and not popout.minimized then return true end
	local window = existing()
	if window and window:IsShown() and not window.collapsed and CM.SelectedID() == id then
		return true
	end
	return false
end

-- Puts a conversation in front of the player with the keyboard in its composer,
-- ready to answer: in its own window when it has one open, or when new
-- whispers are set to open that way, and in the messenger otherwise.
-- `inMessenger` asks for the messenger whatever the setting says -- the
-- messenger's own menu, where a new window would be a surprise.
--
-- The focus is taken a moment later rather than now. This runs from a key press
-- -- the Reply key, or a binding -- and a composer focused inside that press
-- would receive the key's own character as the first letter of the reply.
function UI.Reply(id, inMessenger)
	if not CM.Get(id) then return end
	local popout = ns.Popout.Get(id)
	local inWindow = not inMessenger and ((popout and popout:IsShown())
		or (ns.Setting("messages.openAs") == "window" and not UI.IsConversationVisible(id)))
	if inWindow then
		popout = ns.Popout.Open(id)
		if not popout then return end
		if popout.minimized then popout:ToggleMinimized(false) end
		popout:Raise()
		Anim.After(0.05, function() if popout:IsShown() then popout.view:Focus() end end)
		return
	end
	UI.Show()
	CM.Select(id)
	UI.EnsureConversationOpen(id, false)
	Anim.After(0.05, function() main().view:Focus() end)
end

function UI.OnComposerEscape()
	-- Escape in the composer gives the game back its keyboard, it does not close
	-- the window; that would be infuriating mid-sentence.
end

--------------------------------------------------------------------------------
-- Tabs
--------------------------------------------------------------------------------

function UI.GetTabOrder()
	return tabOrder
end

local function tabIndex(id)
	for i = 1, #tabOrder do
		if tabOrder[i] == id then return i end
	end
	return nil
end

function UI.EnsureConversationOpen(id, focus)
	if not CM.Get(id) then return end
	if not tabIndex(id) then
		if ns.Setting("layout.tabAutoOpen") or focus then
			tabOrder[#tabOrder + 1] = id
			local limit = ns.Setting("layout.maxTabs") or 8
			-- Retire the least recently active tab rather than growing forever.
			while #tabOrder > limit do
				local victim, victimIndex
				for i = 1, #tabOrder do
					local conv = CM.Get(tabOrder[i])
					if conv and tabOrder[i] ~= CM.SelectedID() and not conv.poppedOut then
						if not victim or conv.lastActivity < victim.lastActivity then
							victim, victimIndex = conv, i
						end
					end
				end
				if not victimIndex then break end
				table.remove(tabOrder, victimIndex)
			end
			local window = existing()
			if window then window.tabs:Refresh() end
		end
	end
	if focus then
		UI.Show()
		CM.Select(id)
	end
end

function UI.MoveTab(id, target)
	local index = tabIndex(id)
	if not index or index == target then return end
	table.remove(tabOrder, index)
	table.insert(tabOrder, math.max(1, math.min(#tabOrder + 1, target)), id)
end

function UI.CloseConversation(id)
	local index = tabIndex(id)
	if index then table.remove(tabOrder, index) end
	if ns.Popout.IsOpen(id) then ns.Popout.Close(id) end
	ns.Sounds.Play("closeConv")
	if ns.Setting("layout.closeGameWhisper") then
		local conv = CM.Get(id)
		if conv then
			Compat.CloseBlizzardWhisper({
				Compat.WireName(id), id, Compat.ShortName(id),
				conv.name, conv.liveName, conv.battleTag,
			})
		end
	end
	if CM.SelectedID() == id then
		-- What closing a tab shows next is the tab beside it, as in a browser:
		-- the one that took its place, or the last one if it was the last. If no
		-- tab is left, nothing -- the empty view. It used to select the most
		-- recent conversation in the whole list, and selecting a conversation
		-- opens its tab, so closing the tabs one by one just opened every old
		-- conversation again behind the one that was shut.
		local nextID
		if index then
			local neighbour = tabOrder[index] or tabOrder[index - 1]
			if neighbour and CM.Get(neighbour) then nextID = neighbour end
		end
		CM.Select(nextID)
	end
	local window = existing()
	if window then window.tabs:Refresh() end
end

function UI.ScheduleTabSweep()
	local minutes = ns.Setting("layout.tabAutoClose") or 0
	if minutes <= 0 or tabSweepScheduled then return end
	tabSweepScheduled = true
	Anim.After(60, function()
		tabSweepScheduled = false
		local limit = (ns.Setting("layout.tabAutoClose") or 0) * 60
		if limit <= 0 then return end
		local now = Compat.GetServerTime()
		for i = #tabOrder, 1, -1 do
			local id = tabOrder[i]
			local conv = CM.Get(id)
			if conv and id ~= CM.SelectedID() and conv.unread == 0
				and not conv.poppedOut and not conv.pinned
				and (now - (conv.lastActivity or 0)) > limit then
				table.remove(tabOrder, i)
			end
		end
		local window = existing()
		if window then window.tabs:Refresh() end
		UI.ScheduleTabSweep()
	end)
end

--------------------------------------------------------------------------------
-- Popouts
--------------------------------------------------------------------------------

function UI.TogglePopout(id)
	if ns.Popout.IsOpen(id) then
		UI.DockConversation(id)
	else
		ns.Popout.Open(id)
		ns.Sounds.Play("openConv")
	end
	local window = existing()
	if window then window:RefreshWindowButtons() end
end

function UI.DockConversation(id)
	ns.Popout.Close(id)
	UI.Show()
	CM.Select(id)
	local window = existing()
	if window then window:RefreshWindowButtons() end
end

--------------------------------------------------------------------------------
-- Context menu
--------------------------------------------------------------------------------

-- How long after the click the friends list is looked at again. The client
-- answers with its own system line and updates the list a moment later.
local ADD_FRIEND_CHECK_SECONDS = 2

function UI.AddFriend(id)
	Compat.AddFriend(id)
	ns.Anim.After(ADD_FRIEND_CHECK_SECONDS, function()
		if Compat.IsFriend(id) then
			ns.PlayerInfo.Verify(id)
			return
		end
		-- Refused, or no such player. Said, rather than leaving a menu entry that
		-- appears to do nothing; /friend typed by hand is always allowed.
		local name = Compat.WireName(id)
		ns.Print(L["Could not add %s as a friend. Type /friend %s in the chat box instead."]
			:format(name, name))
	end)
end

function UI.BuildConversationMenu(conv)
	local entries = {}
	local isBN = conv.isBN

	entries[#entries + 1] = { text = L["Whisper"], icon = "chat", onClick = function()
		UI.Reply(conv.id, true)
	end }

	-- Everything about a person, for a thread that is one.
	local person = not isBN and not conv.isGroup
	if person and Compat.canInvite then
		entries[#entries + 1] = { text = L["Invite to group"], icon = "invite",
			onClick = function() Compat.InviteUnit(conv.id) end }
	end

	-- Recruiting is what a lot of whispers are about. Offered to somebody who may
	-- invite, for somebody not already in the guild.
	if person and Compat.CanGuildInvite() and not Compat.IsGuildMember(conv.id) then
		entries[#entries + 1] = { text = L["Invite to guild"], icon = "guild",
			onClick = function() Compat.GuildInvite(conv.id) end }
	end

	if person then
		-- Both are asked of the client straight from the click, like its own menus.
		if Compat.IsFriend(conv.id) then
			entries[#entries + 1] = { text = L["Remove friend"], icon = "star",
				onClick = function() Compat.RemoveFriend(conv.id) end }
		elseif Compat.CanAddFriend(conv.id) then
			entries[#entries + 1] = { text = L["Add friend"], icon = "star",
				onClick = function() UI.AddFriend(conv.id) end }
		end

		-- Their public profile pages, to copy: what "look somebody up" means
		-- now that the client no longer lets an addon send a /who.
		entries[#entries + 1] = { text = L["Look up"], icon = "search",
			onClick = function() UI.ShowProfileLinks(conv.id) end }
	end

	entries[#entries + 1] = { separator = true }

	-- A name you chose for somebody, for the ones whose own name you cannot read
	-- at a glance. It changes what the window says and nothing else: the whisper
	-- still goes to the character it was always going to.
	local alias = CM.GetAlias(conv.id)
	entries[#entries + 1] = {
		text = alias and L["Change nickname"] or L["Add a nickname"],
		icon = "person",
		onClick = function() UI.PromptAlias(conv.id) end,
	}
	if alias then
		entries[#entries + 1] = { text = L["Remove nickname"], icon = "close",
			onClick = function() CM.SetAlias(conv.id, nil) end }
	end

	local note = CM.GetNote(conv.id)
	entries[#entries + 1] = {
		text = note and L["Edit note"] or L["Add a note"], icon = "copy",
		onClick = function() UI.PromptNote(conv.id) end,
	}
	if note then
		entries[#entries + 1] = { text = L["Remove note"], icon = "close",
			onClick = function() CM.SetNote(conv.id, nil) end }
	end

	-- A picture for a group thread, from the game's macro icons. People have
	-- their own faces already: portrait, class, initial.
	if conv.isGroup then
		local hasIcon = CM.GetIcon(conv.id) ~= nil
		entries[#entries + 1] = {
			text = hasIcon and L["Change picture..."] or L["Choose a picture..."],
			icon = "grid",
			-- A frame later, once the menu has closed behind the click.
			onClick = function() Anim.After(0, function() ns.IconPicker.Open(conv) end) end,
		}
		if hasIcon then
			entries[#entries + 1] = { text = L["Remove picture"], icon = "close",
				onClick = function() CM.SetIcon(conv.id, nil) end }
		end
	end

	entries[#entries + 1] = { text = L["Copy name"], icon = "copy", onClick = function()
		ns.Dialogs.ShowCopy(conv.id, L["Copy name"])
	end }
	entries[#entries + 1] = { text = L["Export conversation"], icon = "export",
		disabled = #conv.messages == 0,
		onClick = function() ns.Dialogs.ShowExport(conv) end }

	entries[#entries + 1] = { separator = true }

	if ns.PlayerInfo.CanWatch(conv) then
		local watched = ns.PlayerInfo.IsWatched(conv.id)
		entries[#entries + 1] = {
			text = watched and L["Stop online alerts"] or L["Tell me when they come online"],
			icon = watched and "bell_off" or "bell",
			onClick = function() ns.PlayerInfo.SetWatched(conv.id, not watched) end,
		}
		local zoneWatched = ns.PlayerInfo.IsZoneWatched(conv.id)
		entries[#entries + 1] = {
			text = zoneWatched and L["Stop zone alerts"] or L["Tell me when they change zone"],
			icon = zoneWatched and "bell_off" or "bell",
			onClick = function() ns.PlayerInfo.SetZoneWatched(conv.id, not zoneWatched) end,
		}
	end
	entries[#entries + 1] = {
		text = conv.muted and L["Unmute conversation"] or L["Mute conversation"],
		icon = conv.muted and "bell" or "mute",
		onClick = function() CM.SetMuted(conv.id, not conv.muted) end,
	}
	-- The spam filter's verdict, and the player's way to overrule it -- or to
	-- give it one it missed. Battle.net senders are all friends.
	if conv.request then
		entries[#entries + 1] = { text = L["Accept request"], icon = "sent",
			onClick = function() CM.SetFiltered(conv.id, false) end }
	elseif conv.filtered then
		entries[#entries + 1] = { text = L["Not spam"], icon = "spam",
			onClick = function() CM.SetFiltered(conv.id, false) end }
	elseif person then
		entries[#entries + 1] = { text = L["Mark as spam"], icon = "spam",
			onClick = function() CM.SetFiltered(conv.id, true) end }
	end
	if person then
		if ns.SpamFilter.IsBlocked(conv.id) then
			entries[#entries + 1] = { text = L["Unblock"], icon = "close",
				onClick = function() ns.SpamFilter.Unblock(conv.id) end }
		else
			entries[#entries + 1] = { text = L["Block..."], icon = "x_circle",
				-- The second menu opens a frame later, once the first has closed
				-- behind the click that chose it.
				onClick = function() Anim.After(0, function() UI.OpenBlockMenu(conv.id) end) end }
		end
	end
	entries[#entries + 1] = {
		text = conv.pinned and L["Unpin conversation"] or L["Pin conversation"],
		icon = conv.pinned and "pin" or "unpin",
		onClick = function() CM.SetPinned(conv.id, not conv.pinned) end,
	}
	entries[#entries + 1] = {
		text = conv.unread > 0 and L["Mark as read"] or L["Mark as unread"],
		icon = "sent",
		onClick = function()
			if conv.unread > 0 then CM.MarkRead(conv.id) else CM.MarkUnread(conv.id) end
		end,
	}
	entries[#entries + 1] = {
		text = ns.Popout.IsOpen(conv.id) and L["Dock"] or L["Pop out"],
		icon = ns.Popout.IsOpen(conv.id) and "dock" or "popout",
		onClick = function() UI.TogglePopout(conv.id) end,
	}

	entries[#entries + 1] = { separator = true }

	entries[#entries + 1] = { text = L["Close conversation"], icon = "close",
		onClick = function() UI.CloseConversation(conv.id) end }
	-- Into the list's choosing mode with this thread already picked, for
	-- deleting several at once. Only where that list is on screen and wide
	-- enough to have the bar it needs: the tabbed layout and the rail have none.
	local window = existing()
	if window and window.sidebar:IsShown() and not window.sidebar.compact then
		entries[#entries + 1] = { text = L["Select several"], icon = "check_circle",
			onClick = function() window.sidebar:StartSelecting(conv.id) end }
	end
	entries[#entries + 1] = {
		text = L["Clear history"], icon = "trash", danger = true,
		disabled = #conv.messages == 0,
		onClick = function() UI.ConfirmClear(conv) end,
	}
	-- Clearing the history keeps the thread, and a thread with no messages is
	-- still a row in the list. Taking the row away is its own act.
	entries[#entries + 1] = {
		text = L["Delete conversation"], icon = "trash", danger = true,
		onClick = function() UI.ConfirmDelete(conv) end,
	}
	-- Report, for a character who has written this session. Offered greyed out
	-- with the reason when their whispers are all from before a reload: the
	-- line a report is filed against is gone by then, and a menu that simply
	-- lacked the entry would look as though reporting were not possible at all.
	if not isBN then
		local reportable = CM.LatestReportable(conv)
		local anyIncoming = false
		for i = #conv.messages, 1, -1 do
			if conv.messages[i][ns.MSG_DIR] == ns.DIR_IN then anyIncoming = true break end
		end
		if reportable then
			entries[#entries + 1] = { text = L["Report"], icon = "report",
				onClick = function() UI.ReportMessage(conv, reportable) end }
		elseif anyIncoming then
			entries[#entries + 1] = { text = L["Report"], icon = "report", disabled = true,
				tooltip = L["Only whispers from this session can be reported."] }
		end
	end
	if not isBN and Compat.canIgnore then
		if Compat.IsIgnored(conv.id) then
			entries[#entries + 1] = { text = L["Unignore"], icon = "block",
				onClick = function() Compat.DelIgnore(conv.id) end }
		else
			entries[#entries + 1] = { text = L["Ignore"], icon = "block", danger = true,
				onClick = function()
					Compat.AddIgnore(conv.id)
					UI.CloseConversation(conv.id)
				end }
		end
	end

	return entries
end

--------------------------------------------------------------------------------
-- Dialog helpers
--------------------------------------------------------------------------------

-- Puts the whisperer's name, as the chat window's own link, into the chat
-- window, where a right click opens the game's player menu with Report on it --
-- filed against this very message. The report itself is Blizzard's from that
-- click on; see Compat.CanReportChatLine for why it cannot be ours.
function UI.ReportMessage(conv, msg)
	if not CM.CanReport(conv, msg) then return false end
	local name = Compat.WireName(conv.id)
	local link = Compat.PlayerChatLink(name, name, CM.ChatLineOf(msg))
	local chat = _G.SELECTED_CHAT_FRAME or _G.DEFAULT_CHAT_FRAME
	if not chat or type(chat.AddMessage) ~= "function" then return false end
	chat:AddMessage(ns.CHAT_PREFIX .. L["Right-click %s, then choose Report in the menu."]:format(link))
	return true
end

function UI.ShowProfileLinks(id)
	local conv = CM.Get(id)
	local links, note = ns.ProfileLinks.For(id)
	ns.Dialogs.ShowLinks(L["Look up"] .. " \194\183 " .. (conv and CM.DisplayName(conv) or id),
		links, note)
end

function UI.ConfirmClear(conv)
	ns.Dialogs.Confirm(
		L["Clear this conversation?"],
		L["This removes %d stored messages. It cannot be undone."]:format(#conv.messages),
		L["Delete"],
		function()
			ns.History.Clear(conv.id)
			UI.RefreshAll()
		end, true)
end

-- Removes the conversation itself: its row, its tab, its window and everything
-- stored for it. A nickname is something the player wrote about a person rather
-- than part of the conversation, so it stays.
function UI.ConfirmDelete(conv, onDone)
	ns.Dialogs.Confirm(
		L["Delete this conversation?"],
		L["This removes the conversation with %s and its %d stored messages. It cannot be undone."]
			:format(CM.DisplayName(conv), #conv.messages),
		L["Delete"],
		function()
			CM.Remove(conv.id)
			if onDone then onDone() end
			UI.RefreshAll()
		end, true)
end

-- The open thread goes last. Removing it makes the next one in the list the
-- open one, and with it first that would have been the next to be removed,
-- and the one after that: a whole chain of threads opened only to be deleted.
local function removeConversations(ids)
	local selected = CM.SelectedID()
	local last
	for i = 1, #ids do
		if ids[i] == selected then last = ids[i] else CM.Remove(ids[i]) end
	end
	if last then CM.Remove(last) end
end

-- Several threads picked in the list. One alone gets the question that names
-- the person.
function UI.ConfirmDeleteMany(ids, onDone)
	if #ids == 1 then
		local conv = CM.Get(ids[1])
		if conv then UI.ConfirmDelete(conv, onDone) end
		return
	end
	local messages = 0
	for i = 1, #ids do
		local conv = CM.Get(ids[i])
		if conv then messages = messages + #conv.messages end
	end
	ns.Dialogs.Confirm(
		L["Delete %d conversations?"]:format(#ids),
		L["This removes %d conversations and their %d stored messages. Nicknames are kept. It cannot be undone."]
			:format(#ids, messages),
		L["Delete"],
		function()
			removeConversations(ids)
			if onDone then onDone() end
			UI.RefreshAll()
		end, true)
end

-- Counted from the threads in memory, not from the saved records: with
-- history kept for the session only there are none of those, and the question
-- said "all 0 conversations" over a full list.
function UI.ConfirmDeleteAll()
	ns.Dialogs.Confirm(
		L["Delete all conversations?"],
		L["This removes all %d conversations and every stored message. Nicknames are kept. It cannot be undone."]
			:format(CM.Count()),
		L["Delete"],
		function()
			local ids = {}
			for id in pairs(CM.All()) do ids[#ids + 1] = id end
			removeConversations(ids)
			ns.History.ClearAll()
			UI.RefreshAll()
		end, true)
end

function UI.ConfirmClearAll()
	local conversations = ns.History.Stats()
	ns.Dialogs.Confirm(
		L["Clear all history?"],
		L["This removes every stored message in %d conversations. It cannot be undone."]
			:format(conversations),
		L["Delete"],
		function()
			ns.History.ClearAll()
			UI.RefreshAll()
		end, true)
end

function UI.ConfirmResetSettings()
	ns.Dialogs.Confirm(
		L["Reset all settings?"],
		L["Every option goes back to its default. Message history is not touched."],
		L["Reset"],
		function()
			-- Nicknames are kept in the profile, but they are something the
			-- player wrote about a person, not an option -- and this dialog has
			-- just promised to leave the conversations alone. A reset used to
			-- take every nickname with it.
			-- The same goes for notes and the icons chosen for group threads.
			local kept = {}
			for _, key in ipairs({ "aliases", "notes", "icons" }) do
				kept[key] = ns.db.profile[key]
			end
			-- Without callbacks, so the whole profile is applied once, from
			-- here, after the nicknames are back -- by the same function the
			-- profile handler uses, so the two cannot drift apart.
			ns.db:ResetProfile(nil, true)
			for key, value in pairs(kept) do
				if type(value) == "table" then ns.db.profile[key] = value end
			end
			ns.Options.ApplyAll()
		end, true)
end

-- Turns the reason the name was refused into something a player can act on.
local NAME_COMPLAINT = {
	name   = "Character names are 2 to 12 letters, with no spaces, numbers or punctuation.",
	length = "Character names are 2 to 12 letters, with no spaces, numbers or punctuation.",
	realm  = "That realm name is not valid.",
	battletag = "A BattleTag looks like Name#1234.",
	twoNames = "A character here has a first and a second name, both letters only.",
}
-- On Forever the space is not the mistake: the one rule that applies to every
-- name there is the two-part shape.
if not Compat.namesHaveRealms then
	NAME_COMPLAINT.name = NAME_COMPLAINT.twoNames
	NAME_COMPLAINT.length = NAME_COMPLAINT.twoNames
end

-- Display only, and the dialog says so: the line under the field is the name the
-- message still goes to.
function UI.PromptAlias(id)
	local conv = CM.Get(id)
	if not conv then return end
	ns.Dialogs.Prompt(
		L["Nickname"],
		CM.RealNameIfAliased(conv) or CM.DisplayName(conv),
		L["Shown instead of their name, here only"],
		L["Save"],
		function(value)
			CM.SetAlias(id, value)
			return true
		end)
end

-- How long. A day for somebody being a nuisance, a week for a seller who will
-- be back, and for good.
function UI.OpenBlockMenu(id)
	local SF = ns.SpamFilter
	local function block(seconds) return function() SF.Block(id, seconds) end end
	ns.Menu.Open({
		{ text = L["Block for a day"], icon = "clock", onClick = block(SF.BLOCK_DAY) },
		{ text = L["Block for a week"], icon = "clock", onClick = block(SF.BLOCK_WEEK) },
		{ text = L["Block for good"], icon = "x_circle", danger = true, onClick = block(nil) },
	})
end

-- Opens with the note already in the field, so editing it is not retyping it.
function UI.PromptNote(id)
	local conv = CM.Get(id)
	if not conv then return end
	ns.Dialogs.Prompt(
		L["Note"],
		CM.DisplayName(conv),
		L["Only you can see this"],
		L["Save"],
		function(value)
			CM.SetNote(id, value)
			return true
		end, nil, CM.GetNote(id))
end

function UI.PromptNewConversation()
	ns.Dialogs.Prompt(L["New conversation"], L["Whisper a player"],
		L["Enter a character name"], L["Open"], function(value)
			local id = Compat.PlayerID(value)
			CM.GetOrCreate(id)
			UI.Show()
			CM.Select(id)
			UI.EnsureConversationOpen(id, true)
			Anim.After(0.05, function() main().view:Focus() end)
		end,
		-- A thread opened on a name the game could never issue is worse than no
		-- thread: every message in it looks sent and none of them arrives.
		function(value)
			local ok, reason = Compat.ValidatePlayerName(value)
			if ok then return nil end
			local key = NAME_COMPLAINT[reason]
			return key and L[key] or nil
		end)
end

--------------------------------------------------------------------------------
-- Toasts
--------------------------------------------------------------------------------

function UI.ShowToast(conv, msg, isMention)
	ns.Toast.Show(conv, msg, isMention)
end

function UI.ShowStatusToast(text)
	ns.Print(text)
end

--------------------------------------------------------------------------------
-- Combat
--------------------------------------------------------------------------------

function UI.CaptureVisibility()
	local window = existing()
	local state = { main = window and window:IsShown() or false, popouts = {} }
	ns.Popout.Each(function(id, win) state.popouts[id] = not win.minimized end)
	return state
end

function UI.RestoreVisibility(state)
	if not state then return end
	if state.main and not (existing() and existing():IsShown()) then UI.Show() end
	for id, wasOpen in pairs(state.popouts) do
		local win = ns.Popout.Get(id)
		if win then
			win:Show()
			if wasOpen and win.minimized then win:ToggleMinimized(false) end
		end
	end
end

function UI.SetCombatFade(opacity)
	local alpha = opacity or 1
	local window = existing()
	if window then window:SetAlpha(alpha) end
	ns.Popout.Each(function(_, win) win:SetAlpha(alpha) end)
end

function UI.MinimizeAll()
	local window = existing()
	if window then window:Hide() end
	ns.Popout.Each(function(_, win) win:ToggleMinimized(true) end)
end

function UI.HideAll()
	local window = existing()
	if window then window:Hide() end
	ns.Popout.Each(function(_, win) win:Hide() end)
end

--------------------------------------------------------------------------------
-- Refresh
--------------------------------------------------------------------------------

function UI.RefreshLayout()
	local window = existing()
	if not window then return end
	window:Relayout()
	window:SetSidebarWidth(ns.Setting("layout.sidebarWidth") or ns.SZ.SIDEBAR_W)
	window.tabs:Refresh()
	-- The details panel is a layout setting like any other, so the checkbox in
	-- the settings window and the header button move the same thing.
	window.view:ApplyProfileState()
	ns.Popout.Each(function(_, win) win.view:ApplyProfileState() end)
	window:RefreshWindowButtons()
	UI.ScheduleTabSweep()
end

function UI.RefreshAll()
	local window = existing()
	if not window then return end
	window:RefreshWindowButtons()
	window.sidebar:Refresh()
	window.tabs:Refresh()
	window.view:SetConversation(CM.Selected())
	window.view.list:Rebuild(true)
	window:RefreshUnreadBadge()
	ns.Popout.Each(function(_, win)
		win.view.list:Rebuild(true)
		win.view:RefreshHeader()
	end)
end

-- Language is the one setting that cannot be refreshed into place: every label
-- was resolved from a string table at the moment its frame was built. This walks
-- the same objects ApplyTheme walks, for the same reason, and everything that
-- rebuilds itself on each render -- menus, toasts, dialogs, tooltips -- is
-- absent from the list because it already reads the new table on its next use.
function UI.Relocalize()
	local window = existing()
	if window then window:Relocalize() end
	ns.Popout.Each(function(_, win) win.view:Relocalize() end)
	ns.SettingsUI.Relocalize()
	ns.Minimap.Update()
end

function UI.ApplyTheme()
	-- First: everything below measures against the size the windows now are.
	ns.Widgets.ApplyUIScale()
	local window = existing()
	if window then window:ApplyTheme() end
	ns.Popout.ApplyTheme()
	ns.Toast.ApplyTheme()
	ns.Tooltip.ApplyTheme()
	ns.Menu.ApplyTheme()
	ns.EmojiPicker.ApplyTheme()
	ns.Dialogs.ApplyTheme()
	ns.SettingsUI.ApplyTheme()
	ns.Expose.ApplyTheme()
	ns.Minimap.ApplyTheme()
end

--------------------------------------------------------------------------------
-- Bus wiring
--------------------------------------------------------------------------------

-- Shows one message in the main window, for a search result. Looked up by the
-- message itself, because its position can have moved since the search ran.
function UI.JumpToMessage(conv, msg)
	local window = existing()
	if not window or window.view.conv ~= conv then return end
	local messages = conv.messages
	for i = #messages, 1, -1 do
		if messages[i] == msg then
			window.view.list:ScrollToMessage(i, true)
			return
		end
	end
end

function UI.Init()
	local Bus, EV = ns.Bus, ns.EV

	Bus.Register(EV.THEME_CHANGED, "UI", function()
		UI.ApplyTheme()
	end)

	Bus.Register(EV.CONVERSATION_ADDED, "UI", function(conv)
		local window = existing()
		if window then window.sidebar:Refresh() end
		-- Not for a group chat: a guild message is not somebody wanting a word.
		if ns.Setting("layout.tabAutoOpen") and not conv.isGroup then
			UI.EnsureConversationOpen(conv.id, false)
		end
	end)

	Bus.Register(EV.CONVERSATION_REMOVED, "UI", function(id)
		local index = nil
		for i = 1, #tabOrder do if tabOrder[i] == id then index = i break end end
		if index then table.remove(tabOrder, index) end
		ns.Popout.Close(id)
		-- A card for a conversation that no longer exists would open nothing.
		ns.Toast.DismissFor(id)
		local window = existing()
		if window then
			window.sidebar:Refresh()
			window.sidebar:RescanMessages()
			window.tabs:Refresh()
		end
	end)

	Bus.Register(EV.CONVERSATION_UPDATED, "UI", function(conv)
		local window = existing()
		if window then
			window.sidebar:Refresh()
			window.tabs:Refresh()
			window.view:OnConversationUpdated(conv)
		end
		ns.Popout.OnConversationUpdated(conv)
	end)

	Bus.Register(EV.CONVERSATION_SELECTED, "UI", function(id)
		local conv = id and CM.Get(id) or nil
		local window = existing()
		if window then
			window.view:SetConversation(conv)
			window.sidebar:Refresh()
			window.sidebar:ScrollToConversation(id)
			window.tabs:Refresh()
		end
		if conv then UI.EnsureConversationOpen(id, false) end
		ns.Toast.DismissFor(id)
	end)

	Bus.Register(EV.MESSAGE_ADDED, "UI", function(conv, msg, index)
		local window = existing()
		if window then
			window.view:OnMessageAdded(conv, msg, index)
			window.sidebar:Refresh()
			window.sidebar:RescanMessages()
			window.tabs:Refresh()
		end
		ns.Popout.OnMessageAdded(conv, msg, index)
	end)

	Bus.Register(EV.MESSAGE_UPDATED, "UI", function(conv, msg)
		local window = existing()
		if window then window.view:OnMessageUpdated(conv, msg) end
		ns.Popout.OnMessageUpdated(conv, msg)
	end)

	Bus.Register(EV.MESSAGE_REMOVED, "UI", function(conv)
		local window = existing()
		if window then
			window.view:OnMessageRemoved(conv)
			window.sidebar:Refresh()
			window.sidebar:RescanMessages()
		end
		ns.Popout.OnMessageRemoved(conv)
	end)

	Bus.Register(EV.UNREAD_CHANGED, "UI", function()
		local window = existing()
		if window then
			window:RefreshUnreadBadge()
			window.sidebar:UpdateMarkAllRead()
		end
		ns.Minimap.Update()
	end)

	-- One line in the chat frame and the friend sound, through the same
	-- do-not-disturb rules as every other sound. Not a toast: nobody wrote
	-- anything, and a card that opens a thread with nothing new in it would be
	-- a card that lies.
	Bus.Register(EV.PLAYER_CAME_ONLINE, "UI", function(id)
		if not ns.PlayerInfo.IsWatched(id) then return end
		local conv = CM.Get(id)
		local name = conv and CM.DisplayName(conv) or Compat.ShortName(id)
		ns.Print(L["%s is now online."]:format(name))
		ns.Sounds.Play("friendMessage")
	end)

	-- A move is news, not a call: a line in the chat and no sound.
	Bus.Register(EV.PLAYER_ZONE_CHANGED, "UI", function(id, zone)
		if not ns.PlayerInfo.IsZoneWatched(id) or type(zone) ~= "string" then return end
		local conv = CM.Get(id)
		local name = conv and CM.DisplayName(conv) or Compat.ShortName(id)
		ns.Print(L["%s is now in %s."]:format(name, zone))
	end)

	-- "typing..." came or went: the row and the header say it.
	Bus.Register(EV.TYPING_STATE, "UI", function(conv)
		local window = existing()
		if window and window:IsShown() then
			window.sidebar:Refresh()
			if CM.Selected() == conv then window.view:RefreshHeader() end
		end
		ns.Popout.Each(function(id, win)
			if id == conv.id then win.view:RefreshHeader() end
		end)
	end)

	Bus.Register(EV.PLAYER_INFO_UPDATED, "UI", function(fullName)
		local window = existing()
		if not window or not window:IsShown() then return end
		window.sidebar:Refresh()
		local selected = CM.Selected()
		if selected and (not fullName or selected.id == fullName) then
			window.view:RefreshHeader()
			-- The details panel is the whole reason a lookup was sent; it has to
			-- show the answer without the player closing and reopening the
			-- thread to make it notice.
			window.view.profile:Refresh()
		end
		ns.Popout.Each(function(id, win)
			if not fullName or id == fullName then
				win.view:RefreshHeader()
				win.view.profile:Refresh()
			end
		end)
	end)

	Bus.Register(EV.HISTORY_CLEARED, "UI", function()
		UI.RefreshAll()
		local window = existing()
		if window then window.sidebar:RescanMessages() end
	end)

	UI.ScheduleTabSweep()

	-- The addon's own face loads on first use; see Theme.CheckFontMetrics.
	ns.Theme.CheckFontMetrics()
	for _, delay in ipairs({ 1, 3, 10 }) do
		ns.Anim.After(delay, ns.Theme.CheckFontMetrics)
	end
end
