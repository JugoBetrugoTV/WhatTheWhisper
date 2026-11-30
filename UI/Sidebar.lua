-- WhatTheWhisper -- The conversation list.
--
-- Rows are pooled and virtualised on a fixed row height, so the list stays at a
-- dozen frames whether you have three threads or two hundred.
--
-- Narrow the sidebar past SIDEBAR_COMPACT_AT and it collapses to an avatar rail
-- instead of squashing the text, which is the difference between "responsive"
-- and "resizable".

local _, ns = ...
local Theme, W, Pool, Text, Anim = ns.Theme, ns.Widgets, ns.Pool, ns.Text, ns.Anim
local CM, Format = ns.ConversationManager, ns.Format
local L = ns.L

local Sidebar = {}
ns.Sidebar = Sidebar

local max, min, floor = math.max, math.min, math.floor

-- Room for the longest thing a timestamp column ever holds -- "Yesterday" in the
-- longest translation -- so the name's truncation point does not move as the
-- clock does.
local STAMP_W = 68

-- The row's margins. The avatar's left inset is the module's one horizontal
-- reference: the text column starts after it, the separator starts with it, and
-- the timestamp column ends symmetrically opposite.
local ROW_PAD_X = ns.S.LG
-- Between the avatar and the text. Slightly wider than the outer margin because
-- the avatar is a solid shape and reads as heavier than the panel edge.
local AVATAR_GAP = ns.S.MD

-- Long enough that typing a word scans once, not once per letter. Names filter
-- straight away; only the message scan waits.
local SCAN_DELAY = 0.15

-- The height of a heading between parts of the list.
local SECTION_H = ns.SZ.SECTION_H

-- The ring on an avatar that says a row is picked, while choosing several.
local PICK_SIZE = 20

-- Below this, a zone beside the name would be a couple of letters and an
-- ellipsis, which says nothing.
local ZONE_MIN_W = 48

local S = {}

--------------------------------------------------------------------------------
-- Rows
--------------------------------------------------------------------------------

local function createRow(sidebar)
	local row = CreateFrame("Frame", nil, sidebar.list.viewport)

	-- A resting row is full bleed with a hairline under it; a selected one is an
	-- inset rounded rectangle. That is not an inconsistency, it is how the
	-- sidebar of Messages on an iPad works, and it is worth copying exactly: the
	-- selection reads as a thing lifted out of the list rather than as the list
	-- changing colour under one of its rows.
	row.surface = W.Surface(row, {
		radius = ns.R.MD,
		insets = { ns.S.SM, ns.S.SM, ns.S.XS / 2, ns.S.XS / 2 },
		layer = "BACKGROUND",
	})

	-- A hairline between rows, starting where the text starts rather than at the
	-- panel edge: a full-width rule reads as a table, an indented one reads as a
	-- list. It belongs to the row above it, so the last row has none.
	row.separator = W.Hairline(row, "horizontal", {
		anchor = "BOTTOM", color = "borderSubtle",
		insetStart = ROW_PAD_X + ns.SZ.AVATAR_LG + AVATAR_GAP,
	})

	row.avatar = ns.Avatar.New(row, ns.SZ.AVATAR_LG)
	row.avatar:SetSurfaceRole("bg1")

	row.name = W.Text(row, "BODY_STRONG", "textPrimary")
	-- Subheadline, not footnote: an iOS list row sets its second line one step
	-- under the title, not two. At 13 under a 17 the preview read as a caption
	-- attached to the name rather than as the message it is.
	row.preview = W.Text(row, "SUBHEAD", "textMuted")
	row.time = W.Text(row, "SMALL", "textMuted")
	row.time:SetJustifyH("RIGHT")
	row.time:SetWordWrap(false)
	-- Where they are, after the name on its line and in its baseline. It only
	-- takes what room the name leaves: who comes before where.
	row.zone = W.Text(row, "SMALL", "textMuted")
	row.zone:SetWordWrap(false)
	row.zone:Hide()

	-- These two are the only marks on a row that mean something rather than
	-- decorate it, and at textMuted on a busy list they were easy to miss.
	row.pin = W.Icon(row, "pin", ns.SZ.ICON_MARK, "textSecondary")
	row.mute = W.Icon(row, "mute", ns.SZ.ICON_MARK, "textSecondary")

	row.badge = ns.Controls.Badge(row)

	-- While choosing several threads, the mark that says whether this one is
	-- among them: an empty ring, or the accent with a tick. It sits on the
	-- avatar's corner, where the eye already is, so nothing in the row moves to
	-- make room for it.
	row.pick = CreateFrame("Frame", nil, row)
	row.pick:SetSize(PICK_SIZE, PICK_SIZE)
	row.pick:SetPoint("CENTER", row.avatar, "BOTTOMRIGHT", -ns.S.XS, ns.S.XS)
	row.pick:SetFrameLevel(row.avatar:GetFrameLevel() + 4)
	row.pick.surface = W.Surface(row.pick, {
		color = "bg1", border = "textMuted", borderWidth = 2,
		radius = ns.R.PILL, layer = "ARTWORK",
	})
	row.pick.check = W.Icon(row.pick, "check", ns.SZ.ICON_GLYPH_XS, "onAccent", "OVERLAY")
	row.pick.check:SetPoint("CENTER")
	row.pick:Hide()

	-- One place decides whether the hairline under this row is drawn, because
	-- two places deciding it is how it ended up never drawn at all: the layout
	-- pass and the interaction callback each had their own expression, and the
	-- layout one ran last and was wrong.
	--
	-- It is drawn between two resting rows and nowhere else -- not under the row
	-- you are on or pointing at, where it would cut across the wash, and not
	-- under the last row, where it would be a line with nothing after it.
	function row:WantsSeparator()
		if self.compactRow or self.lastInList then return false end
		local state = self.__wtwState or "rest"
		return state == "rest" or state == "disabled"
	end

	W.MakeInteractive(row, function(state, instant)
		local duration = instant and 0 or Theme.Duration("FAST")
		local role
		if state == "selected" then role = "selected"
		elseif state == "pressed" then role = "selected"
		elseif state == "hover" then role = "hover" end
		W.FadeSurfaceTo(row.surface, row, role, duration)
		row.separator:SetShown(row:WantsSeparator())
	end)


	row:HookScript("OnMouseUp", function(self, button)
		if not self:IsMouseOver() or not self.conv then return end
		if button == "RightButton" then
			ns.Menu.Open(ns.UI.BuildConversationMenu(self.conv))
		elseif sidebar.selecting or (button == "LeftButton" and IsControlKeyDown()) then
			-- Choosing, a click picks rather than opens. Ctrl-click is the way in
			-- from a list that is not choosing yet, the way it is in a file list.
			if button == "LeftButton" then sidebar:PickRow(self, IsShiftKeyDown()) end
		elseif button == "MiddleButton" then
			ns.UI.CloseConversation(self.conv.id)
		elseif self.hit then
			sidebar:OpenHit(self.hit)
		else
			sidebar:ClearActiveHit()
			CM.Select(self.conv.id)
		end
	end)

	return row
end

local function resetRow(_, row)
	row:Hide()
	row:ClearAllPoints()
	row.conv = nil
	row.hit = nil
	row.rowIndex = nil
	row.lastInList = nil
	row.compactRow = nil
	row.separator:SetShown(false)
	row:SetSelectedState(false)
	row.badge:Hide()
	row.pick:Hide()
	row.zone:Hide()
end

-- The pick mark for one row: hidden unless choosing, then a ring or a tick.
local function paintPick(row, selecting, picked)
	row.pick:SetShown(selecting)
	if not selecting then return end
	row.pick.surface:SetColorRole(picked and "accent" or "bg1")
	row.pick.surface:SetBorderRole(picked and "bg1" or "textMuted")
	row.pick.check:SetShown(picked and true or false)
end

--------------------------------------------------------------------------------
-- Construction
--------------------------------------------------------------------------------

function Sidebar.New(parent)
	local sb = CreateFrame("Frame", nil, parent)
	for k, v in pairs(S) do sb[k] = v end

	sb.surface = W.Surface(sb, { color = "bg1" })
	sb.divider = W.Hairline(sb, "vertical", { anchor = "RIGHT", color = "borderSubtle" })

	------------------------------------------------------------------- header
	local header = CreateFrame("Frame", nil, sb)
	header:SetHeight(ns.SZ.SIDEBAR_HEADER_H)
	header:SetPoint("TOPLEFT")
	header:SetPoint("TOPRIGHT")
	sb.header = header

	-- The one creative action in the sidebar. As a ghost glyph beside the search
	-- field it read as decoration; filled, it reads as the button it is -- the
	-- same weight the send button carries in the composer, for the same reason.
	header.newChat = ns.Button.Icon(header, {
		icon = "newchat", tooltip = L["New conversation"],
		variant = "primary", radius = ns.SZ.ICON_BTN / 2,
		onClick = function(self) ns.UI.PromptNewConversation(self) end,
	})
	header.newChat:SetPoint("RIGHT", header, "RIGHT", -ns.S.MD, 0)

	-- There only while something is unread, so it is never a button that does
	-- nothing. The minimap menu had the same action, a long way from the list it
	-- is about.
	header.markRead = ns.Button.Icon(header, {
		icon = "delivered", tooltip = L["Mark all as read"],
		onClick = function() sb:MarkAllRead() end,
	})
	header.markRead:SetPoint("RIGHT", header.newChat, "LEFT", -ns.S.XS, 0)
	header.markRead:Hide()

	header.search = ns.Controls.SearchBox(header, {
		placeholder = L["Search conversations"],
		onChange = function(value) sb:SetFilter(value) end,
	})

	-- While choosing several threads, this takes the place of the two buttons
	-- above: neither starting a conversation nor marking everything read is what
	-- somebody picking rows is about to do. The search field stays, because
	-- "search for a name, then pick everything it found" is half of what the
	-- mode is for.
	header.done = ns.Button.Text(header, {
		text = L["Done"], variant = "primary", height = ns.SZ.ICON_BTN, minWidth = 0,
		padX = ns.S.MD, radius = ns.SZ.ICON_BTN / 2,
		onClick = function() sb:StopSelecting() end,
	})
	header.done:SetPoint("RIGHT", header, "RIGHT", -ns.S.MD, 0)
	header.done:Hide()

	------------------------------------------------------------- select bar
	-- What can be done to the threads picked, along the bottom edge the way a
	-- mail app's edit mode puts it, out of the way of the rows being picked.
	local bar = CreateFrame("Frame", nil, sb)
	bar:SetHeight(ns.SZ.SELECT_BAR_H)
	bar:SetPoint("BOTTOMLEFT")
	bar:SetPoint("BOTTOMRIGHT")
	bar.rule = W.Hairline(bar, "horizontal", { anchor = "TOP", color = "borderSubtle" })
	bar.all = ns.Button.Text(bar, {
		text = L["Select all"], height = ns.SZ.ICON_BTN, minWidth = 0, padX = ns.S.SM,
		onClick = function() sb:PickAll() end,
	})
	bar.all:SetPoint("LEFT", bar, "LEFT", ns.S.SM, 0)
	bar.delete = ns.Button.Text(bar, {
		text = L["Delete"], icon = "trash", variant = "danger",
		height = ns.SZ.ICON_BTN, minWidth = 0, padX = ns.S.SM,
		onClick = function() sb:DeletePicked() end,
	})
	bar.delete:SetPoint("RIGHT", bar, "RIGHT", -ns.S.SM, 0)
	bar:Hide()
	sb.selectBar = bar

	--------------------------------------------------------------------- list
	sb.list = ns.Scroll.New(sb, { barInset = ns.S.XS })
	sb.list:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, 0)
	sb.list:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", 0, 0)
	sb.list:SetPoint("BOTTOM", sb, "BOTTOM", 0, 0)
	sb.list.OnScrollChanged = function() sb:UpdateVisible() end

	sb.rowPool = Pool.New(function() return createRow(sb) end, resetRow, "sidebar.row")
	sb.filtered = {}
	sb.filter = ""
	sb.hits = {}
	sb.seenUnread = {}

	-- Choosing several threads: whether the list is doing it, which ids are
	-- picked, how many, and the last one clicked, for shift-click ranges. The
	-- anchor is an id rather than a row number because the list reorders under
	-- it whenever a whisper comes in.
	sb.selecting = false
	sb.picked = {}
	sb.pickedCount = 0
	sb.pickAnchor = nil

	-- The headings between parts of the list (see BuildHeadings), and the frames
	-- they are drawn in. There are never more than three, so the frames are kept
	-- rather than pooled.
	sb.headings = {}
	sb.headingAt = {}
	sb.headingFrames = {}

	--------------------------------------------------------------------- empty
	sb.empty = CreateFrame("Frame", nil, sb.list.viewport)
	sb.empty:SetAllPoints()
	sb.emptyMark = W.EmptyMark(sb.empty, "chat", ns.SZ.EMPTY_MARK_SM, ns.SZ.EMPTY_ICON_SM)
	sb.emptyMark:SetPoint("CENTER", sb.empty, "CENTER", 0, ns.S.HUGE)
	sb.emptyIcon = sb.emptyMark.icon
	sb.emptyTitle = W.Text(sb.empty, "BODY_STRONG", "textPrimary")
	sb.emptyTitle:SetPoint("TOP", sb.emptyMark, "BOTTOM", 0, -ns.S.MD)
	sb.emptyTitle:SetJustifyH("CENTER")
	sb.emptyBody = W.Text(sb.empty, "SMALL", "textMuted")
	W.SetLineSpacing(sb.emptyBody, ns.CAPTION_SPACING)
	sb.emptyBody:SetPoint("TOP", sb.emptyTitle, "BOTTOM", 0, -ns.S.XS)
	sb.emptyBody:SetJustifyH("CENTER")

	-- The list goes away in the tabbed layout and when the window closes. Picks
	-- left standing there would come back later as a mode nobody remembers
	-- starting.
	sb:HookScript("OnHide", function() sb:StopSelecting() end)

	sb:HookScript("OnSizeChanged", function()
		sb:UpdateCompactMode()
		-- Names and previews are fitted to the width, so a resize has to fit them
		-- again; the same rows on screen is no reason to keep the old text.
		sb.rangeFirst, sb.rangeLast = nil, nil
		sb:UpdateVisible()
	end)

	sb:UpdateMarkAllRead()
	sb:Refresh()
	return sb
end

--------------------------------------------------------------------------------
-- Data
--------------------------------------------------------------------------------

function S:SetFilter(value)
	self.filter = value or ""
	self.activeHit, self.activeHitConv = nil, nil
	self:ScanMessages(false)
	self:Refresh()
	self.list:ScrollToTop(false)
end

-- A quiet scan is the same search run again because a thread changed under it.
-- It swaps the results in when it has them all, so the list does not empty and
-- refill while somebody is reading it.
function S:ScanMessages(quiet)
	self.scanToken = (self.scanToken or 0) + 1
	local token = self.scanToken
	local query = Text.Trim(self.filter)
	if #query < ns.Search.MIN_QUERY then
		ns.Search.Cancel()
		self.searching = false
		self.hits, self.hitsTruncated, self.hitsQuery = {}, nil, nil
		return
	end
	if not quiet then self.searching = true end
	Anim.After(SCAN_DELAY, function()
		if token ~= self.scanToken then return end
		ns.Search.Messages(query, nil, function(results, done)
			if token ~= self.scanToken then return end
			if done then self.searching = false end
			if quiet and not done then return end
			self.hits, self.hitsTruncated, self.hitsQuery = results, results.truncated, query
			self:LayoutRows()
		end)
	end)
end

function S:RescanMessages()
	if self.filter ~= "" then self:ScanMessages(true) end
end

function S:Refresh()
	ns.Search.FilterConversations(self.filter, self.filtered)
	if self.selecting then self:PrunePicked() end
	self:LayoutRows()
end

function S:LayoutRows()
	self.rangeFirst, self.rangeLast = nil, nil
	local rowHeight = Theme.RowHeight()
	self.rowHeight = rowHeight
	self:BuildHeadings()
	self.list:SetContentHeight((#self.filtered + #self.hits) * rowHeight
		+ #self.headings * SECTION_H, false)
	self:UpdateEmptyState()
	self:UpdateHeadings()
	self:UpdateVisible()
end

--------------------------------------------------------------------------------
-- Headings
--------------------------------------------------------------------------------

local function addHeading(headings, at, labelKey, count)
	headings[#headings + 1] = { at = at, labelKey = labelKey, count = count }
end

-- Where the list is cut into parts, and what each part is called. A heading is
-- only worth its line with a part on either side of it: one heading over the
-- whole list says nothing the list does not already say.
--
-- Without a search: the pinned threads, then the rest, then the ones the spam
-- filter caught -- the order CM.Ordered already sorts them in. With one: the
-- threads found by name, then the messages found by what they say. The rail is
-- too narrow for words and has none.
function S:BuildHeadings()
	local headings, headingAt = self.headings, self.headingAt
	wipe(headings)
	wipe(headingAt)
	if self.compact then return end
	local names, hits = #self.filtered, #self.hits

	if self.filter ~= "" then
		if hits > 0 then
			if names > 0 then addHeading(headings, 1, "Conversations", tostring(names)) end
			addHeading(headings, names + 1, "Messages",
				self.hitsTruncated and (hits .. "+") or tostring(hits))
		end
	else
		-- The quiet end of the list is two parts: requests from strangers,
		-- then what the word list caught.
		local firstLoose, firstGroup, firstRequest, firstFiltered
		for i = 1, names do
			local conv = self.filtered[i]
			if not conv.pinned then
				firstLoose = firstLoose or i
				if conv.filtered then
					if conv.request then
						firstRequest = firstRequest or i
					else
						firstFiltered = i
						break
					end
				elseif conv.isGroup then
					firstGroup = firstGroup or i
				end
			end
		end
		local firstQuiet = firstRequest or firstFiltered
		local firstAfter = firstGroup or firstQuiet
		if firstLoose and firstLoose > 1 then
			addHeading(headings, 1, "Pinned")
			-- With nothing between the pinned threads and the next part, that
			-- part's heading is the one that says where the pinned part ends.
			if firstLoose ~= firstAfter then
				addHeading(headings, firstLoose, "Conversations")
			end
		elseif firstLoose == 1 and firstAfter and firstAfter > 1 then
			-- People first and group chats after: both parts are named.
			if firstGroup then addHeading(headings, 1, "Conversations") end
		end
		if firstGroup and (firstGroup > 1 or firstQuiet) then
			addHeading(headings, firstGroup, "Group chats")
		end
		-- Requests are labelled even at the top of the list when spam follows
		-- them: two quiet parts with one heading would read as one.
		if firstRequest and (firstRequest > 1 or firstFiltered) then
			addHeading(headings, firstRequest, "Requests")
		end
		if firstFiltered and firstFiltered > 1 then
			addHeading(headings, firstFiltered, "Filtered")
		end
	end

	for i = 1, #headings do headingAt[headings[i].at] = true end
end

local function createHeading(sb)
	local f = CreateFrame("Frame", nil, sb.list.viewport)
	f:SetHeight(SECTION_H)
	-- On the bottom of the band, close to the rows it names, the way a grouped
	-- list sets its section titles.
	f.label = W.Text(f, "SMALL", "textSecondary")
	f.label:ClearAllPoints()
	f.label:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", ROW_PAD_X, ns.S.SM)
	f.label:SetWordWrap(false)
	f.count = W.Text(f, "SMALL", "textMuted")
	f.count:ClearAllPoints()
	f.count:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -ROW_PAD_X, ns.S.SM)
	f.count:SetWordWrap(false)
	return f
end

-- The words on each heading, and a frame for each. Where they go is
-- PositionHeadings', on every scroll.
function S:UpdateHeadings()
	local frames = self.headingFrames
	for i = 1, #self.headings do
		local heading = self.headings[i]
		local f = frames[i]
		if not f then
			f = createHeading(self)
			frames[i] = f
		end
		f.label:SetText(L[heading.labelKey])
		f.count:SetText(heading.count or "")
		f:Show()
	end
	for i = #self.headings + 1, #frames do frames[i]:Hide() end
end

-- How many headings sit above row `index`, the one right above it included.
function S:HeadingsAbove(index)
	local n = 0
	local headings = self.headings
	for i = 1, #headings do
		if headings[i].at <= index then n = n + 1 end
	end
	return n
end

-- The distance from the top of the list to the top of row `index`. Still
-- arithmetic rather than a walk down the list: rows are one height, and there
-- are never more than three headings to count.
function S:RowTop(index)
	local rowHeight = self.rowHeight or Theme.RowHeight()
	return (index - 1) * rowHeight + self:HeadingsAbove(index) * SECTION_H
end

function S:PositionHeadings()
	local offset = self.list:GetOffset()
	local rowHeight = self.rowHeight or Theme.RowHeight()
	for i = 1, #self.headings do
		local f = self.headingFrames[i]
		local y = -((self.headings[i].at - 1) * rowHeight + (i - 1) * SECTION_H - offset)
		f:ClearAllPoints()
		f:SetPoint("TOPLEFT", self.list.viewport, "TOPLEFT", 0, y)
		f:SetPoint("TOPRIGHT", self.list.viewport, "TOPRIGHT", 0, y)
	end
end

--------------------------------------------------------------------------------
-- Mark all as read
--------------------------------------------------------------------------------

-- The search field gives up the button's width while it is there. Choosing
-- several threads, the header holds "Done" in place of both buttons.
function S:UpdateMarkAllRead()
	local header = self.header
	local selecting = self.selecting
	local show = not self.compact and not selecting and CM.TotalUnread() > 0
	header.markRead:SetShown(show)
	header.newChat:SetShown(not selecting)
	header.done:SetShown(selecting)
	local right = selecting and header.done or show and header.markRead or header.newChat
	header.search:ClearAllPoints()
	header.search:SetPoint("LEFT", header, "LEFT", ns.S.MD, 0)
	header.search:SetPoint("RIGHT", right, "LEFT", show and -ns.S.XS or -ns.S.SM, 0)
end

-- Every thread, not only the ones a search left on screen: the button sits
-- beside the search field, not among the results. The ids are gathered first,
-- because each one marked read reorders nothing but does fire events that
-- refresh the list being walked.
function S:MarkAllRead()
	local all = CM.Ordered()
	local ids = {}
	for i = 1, #all do
		if all[i].unread > 0 then ids[#ids + 1] = all[i].id end
	end
	for i = 1, #ids do CM.MarkRead(ids[i]) end
end

--------------------------------------------------------------------------------
-- Choosing several
--------------------------------------------------------------------------------

-- Every row drawn again, for a change that shows on rows already on screen.
function S:Redraw()
	self.rangeFirst, self.rangeLast = nil, nil
	self:UpdateVisible()
end

-- Starts choosing, with `id` already picked when one is given. The rail has no
-- room for the bar along the bottom, so it does not start there. Returns
-- whether the list is choosing afterwards.
function S:StartSelecting(id)
	if self.compact or not self:IsShown() then return false end
	if not self.selecting then
		self.selecting = true
		wipe(self.picked)
		self.pickedCount = 0
		self.pickAnchor = nil
		self.selectBar:Show()
		self.list:SetPoint("BOTTOM", self.selectBar, "TOP", 0, 0)
		local bar = self.selectBar
		Anim.To(bar, Theme.Duration("FAST"), 0, 1, function(v) bar:SetAlpha(v) end)
	end
	if id and CM.Get(id) then
		self:SetPicked(id, true)
		self.pickAnchor = id
	end
	self:UpdateMarkAllRead()
	self:UpdateSelectBar()
	self:Redraw()
	return true
end

function S:StopSelecting()
	if not self.selecting then return end
	self.selecting = false
	wipe(self.picked)
	self.pickedCount = 0
	self.pickAnchor = nil
	Anim.Stop(self.selectBar)
	self.selectBar:SetAlpha(1)
	self.selectBar:Hide()
	self.list:SetPoint("BOTTOM", self, "BOTTOM", 0, 0)
	self:UpdateMarkAllRead()
	self:Redraw()
end

function S:SetPicked(id, on)
	on = on and true or nil
	if self.picked[id] == on then return end
	self.picked[id] = on
	self.pickedCount = self.pickedCount + (on and 1 or -1)
end

-- A thread deleted some other way while it was picked would otherwise be
-- counted on the Delete button and passed to a removal of nothing.
function S:PrunePicked()
	for id in pairs(self.picked) do
		if not CM.Get(id) then self:SetPicked(id, false) end
	end
	self:UpdateSelectBar()
end

local function indexOf(list, id)
	for i = 1, #list do
		if list[i].id == id then return i end
	end
end

-- A click on a row while choosing, or a ctrl-click that starts it. With shift,
-- everything from the last row clicked to this one is picked, the way a file
-- list does it. A found message stands for its thread.
function S:PickRow(row, range)
	local id = row.conv and row.conv.id
	if not id then return end
	if not self.selecting then
		self:StartSelecting(id)
		return
	end
	local from = range and not row.hit and self.pickAnchor
		and indexOf(self.filtered, self.pickAnchor)
	local to = not row.hit and row.rowIndex
	if from and to then
		for i = min(from, to), max(from, to) do
			self:SetPicked(self.filtered[i].id, true)
		end
	else
		self:SetPicked(id, not self.picked[id])
	end
	self.pickAnchor = id
	self:UpdateSelectBar()
	self:Redraw()
end

-- Whether every thread on the list is picked. With a search, "the list" is
-- what the search found by name; the found messages are not threads of their
-- own.
function S:AllPicked()
	local list = self.filtered
	if #list == 0 then return false end
	for i = 1, #list do
		if not self.picked[list[i].id] then return false end
	end
	return true
end

-- "Select all", or "Select none" when that is already the case.
function S:PickAll()
	local on = not self:AllPicked()
	for i = 1, #self.filtered do self:SetPicked(self.filtered[i].id, on) end
	self:UpdateSelectBar()
	self:Redraw()
end

function S:UpdateSelectBar()
	if not self.selecting then return end
	local bar = self.selectBar
	bar.all:SetText(self:AllPicked() and L["Select none"] or L["Select all"])
	bar.all:SetEnabled(#self.filtered > 0)
	local n = self.pickedCount
	bar.delete:SetText(n > 0 and L["Delete (%d)"]:format(n) or L["Delete"])
	bar.delete:SetEnabled(n > 0)
end

-- Asks first, and stops choosing only once they have gone: cancelling the
-- question leaves the picks where they were.
function S:DeletePicked()
	local ids = {}
	for id in pairs(self.picked) do
		if CM.Get(id) then ids[#ids + 1] = id end
	end
	if #ids == 0 then return end
	ns.UI.ConfirmDeleteMany(ids, function() self:StopSelecting() end)
end

function S:UpdateEmptyState()
	local isEmpty = #self.filtered == 0 and #self.hits == 0
	-- "No matches" is a verdict, and it is not in yet while the scan is running.
	self.empty:SetShown(isEmpty and not self.searching)
	if not isEmpty then return end
	if self.filter ~= "" then
		self.emptyTitle:SetText(L["No matches"])
		self.emptyBody:SetText(L["Try a different name or word."])
	else
		self.emptyTitle:SetText(L["No conversations yet"])
		self.emptyBody:SetText(L["Whisper someone to start a conversation."])
	end
	local width = max(120, (self:GetWidth() or 260) - ns.S.HUGE)
	self.emptyTitle:SetWidth(width)
	self.emptyBody:SetWidth(width)
end

--------------------------------------------------------------------------------
-- Compact rail
--------------------------------------------------------------------------------

function S:UpdateCompactMode()
	local compact = (self:GetWidth() or ns.SZ.SIDEBAR_W) < ns.SZ.SIDEBAR_COMPACT_AT
	if compact == self.compact then return end
	self.compact = compact
	if compact then self:StopSelecting() end
	self.header.search:SetShown(not compact)
	-- The rail has no search field, so a search left running would be a filtered
	-- list with no way to see why or to clear it.
	if compact and self.filter ~= "" then
		self.header.search:SetText("")
		self:SetFilter("")
	end
	if compact then
		self.header.newChat:ClearAllPoints()
		self.header.newChat:SetPoint("CENTER", self.header, "CENTER", 0, 0)
	else
		self.header.newChat:ClearAllPoints()
		self.header.newChat:SetPoint("RIGHT", self.header, "RIGHT", -ns.S.MD, 0)
	end
	self:UpdateMarkAllRead()
	self:Refresh()
end

--------------------------------------------------------------------------------
-- Rendering
--------------------------------------------------------------------------------

-- Where the text column starts, which is the one number the whole row hangs off.
local function textLeftFor(avatarSize)
	return ROW_PAD_X + avatarSize + AVATAR_GAP
end

-- Measured before this render's text goes on, so a brand new row has nothing in
-- it yet. An empty string reports a height of zero rather than nil, which put the
-- text block in the wrong place the first time a row was drawn.
local function lineHeight(fs)
	local h = fs:GetStringHeight()
	if h and h > 0 then return h end
	return Theme.FontSize(fs.__wtwToken)
end

local function layoutRow(row, compact)
	local avatarSize = compact and ns.SZ.AVATAR_MD or ns.SZ.AVATAR_LG
	row.compactRow = compact

	row.avatar:SetAvatarSize(avatarSize)
	row.avatar:ClearAllPoints()
	if compact then
		row.avatar:SetPoint("CENTER", row, "CENTER", 0, 0)
	else
		row.avatar:SetPoint("LEFT", row, "LEFT", ROW_PAD_X, 0)
	end

	row.name:SetShown(not compact)
	row.preview:SetShown(not compact)
	row.time:SetShown(not compact)
	row.separator:SetShown(row:WantsSeparator())

	if compact then
		row.badge:ClearAllPoints()
		row.badge:SetPoint("TOPRIGHT", row.avatar, "TOPRIGHT", ns.S.XS + 2, ns.S.XS)
		row.pin:Hide()
		row.mute:Hide()
		return
	end

	-- The two text lines are a block, centred on the avatar rather than pinned
	-- to the row's top and bottom edges. Pinning them made the gap between name
	-- and preview a function of the row height: at the larger font scales the
	-- two lines drifted apart until the row read as two unrelated things.
	--
	local block = lineHeight(row.name) + ns.S.XS + lineHeight(row.preview)
	local top = ((row:GetHeight() or ns.SZ.ROW_H) - block) / 2
	row.textTop = top

	local textLeft = textLeftFor(avatarSize)
	row.name:ClearAllPoints()
	row.name:SetPoint("TOPLEFT", row, "TOPLEFT", textLeft, -top)

	-- The timestamp is a smaller face than the name; offsetting it by the ascent
	-- difference puts the two on one baseline instead of one top edge.
	row.time:ClearAllPoints()
	row.time:SetPoint("TOPRIGHT", row, "TOPRIGHT", -ROW_PAD_X,
		-(top + W.BaselineOffset(row.time, row.name.__wtwToken)))
	row.time:SetWidth(STAMP_W)

	row.preview:ClearAllPoints()
	row.preview:SetPoint("TOPLEFT", row.name, "BOTTOMLEFT", 0, -ns.S.XS)

	-- The badge sits on the preview's line, not on the row's bottom edge, so it
	-- reads as belonging to the message it counts.
	row.badge:ClearAllPoints()
	row.badge:SetPoint("RIGHT", row, "RIGHT", -ROW_PAD_X, 0)
	row.badge:SetPoint("TOP", row.preview, "TOP", 0, ns.S.XS / 2)
end

function S:PositionRow(row, index)
	local y = -(self:RowTop(index) - self.list:GetOffset())
	row:ClearAllPoints()
	row:SetPoint("TOPLEFT", self.list.viewport, "TOPLEFT", 0, y)
	row:SetPoint("TOPRIGHT", self.list.viewport, "TOPRIGHT", 0, y)
end

-- The row at a distance from the top of the list. In a heading, that is the
-- first row after it.
function S:RowAt(y)
	local rowHeight = self.rowHeight or Theme.RowHeight()
	local headings = self.headings
	local passed = 0
	for i = 1, #headings do
		local top = (headings[i].at - 1) * rowHeight + (i - 1) * SECTION_H
		if y < top then break end
		if y < top + SECTION_H then return headings[i].at end
		passed = i
	end
	return floor((y - passed * SECTION_H) / rowHeight) + 1
end

-- The last row of a part has no hairline under it: the heading below is the
-- division, and a rule right on top of one is two.
function S:EndsPart(index)
	return self.headingAt[index + 1] == true
end

-- A muted thread has to look muted even when class colours are on, so the class
-- colour is pulled towards the muted text colour. A filtered one is quieter still.
local function paintName(row, conv)
	local nameColor = Theme.ClassColor(conv.class, "bg1")
	if nameColor then
		if conv.muted or conv.filtered then
			nameColor = ns.Color.Mix(nameColor, Theme.Get("textMuted"), 0.55)
		end
		row.name:SetTextColor(nameColor[1], nameColor[2], nameColor[3], 1)
	else
		W.SetTextRole(row.name, (conv.muted or conv.filtered) and "textSecondary"
			or "textPrimary")
	end
end

-- The stamp is set first so the name gives way to the width it really takes
-- ("14:05"), not to the widest it could be: reserving all of STAMP_W cut names
-- short with room to spare beside a short time.
local function fitStamp(row, ts)
	row.time:SetText(Format.ListStamp(ts))
	local stampWidth = min(STAMP_W, math.ceil(row.time:GetStringWidth() or STAMP_W) + 1)
	-- The label is as wide as its text, so its box is where it is drawn.
	row.time:SetWidth(stampWidth)
	return stampWidth
end

-- The words the search found, set apart from the rest of the line. Done after the
-- line is fitted, so the colour codes cannot be cut in half and do not count
-- towards its width.
local function highlight(text, query, from)
	if not query or query:find("|", 1, true) then return text end
	local s, e = Text.Fold(text):find(Text.Fold(query), from, true)
	if not s then return text end
	return text:sub(1, s - 1) .. ns.Color.ToEscape(Theme.Get("textPrimary"))
		.. text:sub(s, e) .. "|r" .. text:sub(e + 1)
end

-- One message a search found: who it is with, when it was said, and the words
-- around the match in place of the thread's latest line. It says nothing about
-- the thread as a whole, so the unread count and the pin and mute marks stay off.
function S:RenderHit(hit, index)
	local row = self.rowPool:Acquire()
	local conv = hit.conv
	local compact = self.compact

	row.conv = conv
	row.hit = hit
	row.rowIndex = index
	row.lastInList = index >= #self.filtered + #self.hits or self:EndsPart(index)
	row:SetHeight(self.rowHeight or Theme.RowHeight())
	self:PositionRow(row, index)

	layoutRow(row, compact)
	row.avatar:SetConversation(conv)
	row:SetSelectedState(not self.selecting
		and self.activeHit == hit.msg and CM.SelectedID() == conv.id)
	paintPick(row, self.selecting, self.picked[conv.id])
	row.badge:Hide()
	row.pin:Hide()
	row.mute:Hide()

	if not compact then
		paintName(row, conv)
		W.SetTextRole(row.time, "textMuted")
		local stampWidth = fitStamp(row, hit.msg[ns.MSG_TS])

		local textLeft = textLeftFor(ns.SZ.AVATAR_LG)
		local rowWidth = row:GetWidth()
		local width = (rowWidth and rowWidth > 0) and rowWidth or self:GetWidth() or ns.SZ.SIDEBAR_W
		Text.Ellipsize(row.name, CM.DisplayName(conv),
			max(30, width - textLeft - ROW_PAD_X - stampWidth - ns.S.SM))

		local prefix = hit.msg[ns.MSG_DIR] == ns.DIR_OUT and (L["You"] .. ": ") or ""
		W.SetTextRole(row.preview, "textMuted")
		local fitted = Text.Ellipsize(row.preview, prefix .. Text.EscapeMarkup(hit.snippet),
			max(30, width - textLeft - ROW_PAD_X))
		row.preview:SetText(highlight(fitted, self.hitsQuery, #prefix + 1))
	end

	row:Show()
	return row
end

-- Opens the thread at that message. The list stays where it is: the player is
-- working down these results, and selecting would scroll them away to the thread's
-- own row.
function S:OpenHit(hit)
	self.activeHit, self.activeHitConv = hit.msg, hit.conv.id
	CM.Select(hit.conv.id)
	self.rangeFirst, self.rangeLast = nil, nil
	self:UpdateVisible()
	ns.UI.JumpToMessage(hit.conv, hit.msg)
end

function S:ClearActiveHit()
	if not self.activeHit then return end
	self.activeHit, self.activeHitConv = nil, nil
	self.rangeFirst, self.rangeLast = nil, nil
	self:UpdateVisible()
end

function S:RenderRow(conv, index)
	local row = self.rowPool:Acquire()
	local compact = self.compact
	local rowHeight = self.rowHeight or Theme.RowHeight()

	row.conv = conv
	row.rowIndex = index
	row.lastInList = index >= #self.filtered or self:EndsPart(index)
	row:SetHeight(rowHeight)
	self:PositionRow(row, index)

	layoutRow(row, compact)

	row.avatar:SetConversation(conv)
	-- With a found message open, that result is the row saying where you are.
	-- Choosing, the lifted rows are the picked ones and nothing else: two kinds
	-- of highlight in one list would leave the open thread looking picked.
	if self.selecting then
		row:SetSelectedState(self.picked[conv.id] == true)
	else
		row:SetSelectedState(CM.SelectedID() == conv.id and self.activeHitConv ~= conv.id)
	end
	paintPick(row, self.selecting, self.picked[conv.id])

	-- First, because the preview is fitted beside it. The pulse is decided by the
	-- thread's own count: rows are dealt out afresh on every refresh, so what this
	-- badge showed last time says nothing about this conversation.
	local seen = self.seenUnread[conv.id] or 0
	row.badge:SetCount(conv.unread, conv.muted, conv.unread > seen)
	self.seenUnread[conv.id] = conv.unread

	if not compact then
		local unread = conv.unread > 0
		paintName(row, conv)

		-- Reserve room for whichever indicators this row actually shows. Each is
		-- its own glyph plus the gap before it, computed rather than guessed:
		-- the two numbers used to be 15 and 16 for no reason anyone could name.
		local indicatorWidth = 0
		row.pin:SetShown(conv.pinned)
		row.mute:SetShown(conv.muted)
		local MARK = ns.SZ.ICON_MARK + ns.S.XS
		if conv.pinned then indicatorWidth = indicatorWidth + MARK end
		if conv.muted then indicatorWidth = indicatorWidth + MARK end

		local stampWidth = fitStamp(row, conv.lastActivity)

		local textLeft = textLeftFor(ns.SZ.AVATAR_LG)
		local rowWidth = row:GetWidth()
		local width = (rowWidth and rowWidth > 0) and rowWidth or self:GetWidth() or ns.SZ.SIDEBAR_W
		local available = max(30, width
			- textLeft - ROW_PAD_X - stampWidth - ns.S.SM - indicatorWidth)
		Text.Ellipsize(row.name, CM.FullDisplayName(conv), available)

		local anchor = row.name
		if conv.pinned then
			row.pin:ClearAllPoints()
			row.pin:SetPoint("LEFT", anchor, "RIGHT", ns.S.XS, 0)
			anchor = row.pin
		end
		if conv.muted then
			row.mute:ClearAllPoints()
			row.mute:SetPoint("LEFT", anchor, "RIGHT", ns.S.XS, -1)
		end

		-- The zone gets what is left of the line once the name has what it
		-- needs, and is left off below a width where it would be two letters
		-- and an ellipsis.
		local zone = ns.Setting("layout.showZone") and ns.PlayerInfo.Zone(conv)
		local nameWidth = math.ceil(row.name:GetStringWidth() or 0)
		local room = available - nameWidth - ns.S.SM
		if zone and room >= ZONE_MIN_W then
			row.zone:ClearAllPoints()
			row.zone:SetPoint("TOPLEFT", row, "TOPLEFT",
				textLeft + nameWidth + indicatorWidth + ns.S.SM,
				-((row.textTop or 0) + W.BaselineOffset(row.zone, row.name.__wtwToken)))
			Text.Ellipsize(row.zone, zone, room)
			row.zone:Show()
		else
			row.zone:Hide()
		end

		-- Unread is carried by three quiet changes rather than one loud one: the
		-- time takes the accent, the preview steps up a level, and the badge
		-- appears. Any one of them alone would be missable in a long list; all
		-- three at once, and the row still does not shout.
		W.SetTextRole(row.time, unread and "accent" or "textMuted")

		local preview, direction = CM.Preview(conv)
		if preview then
			if direction == ns.DIR_OUT then
				preview = L["You"] .. ": " .. preview
			end
		else
			preview = ""
		end
		-- Why it is down here, said where the eye already is.
		local typing = ns.Comm and ns.Comm.IsTyping(conv)
		if typing then
			preview = L["typing..."]
		elseif ns.SpamFilter.IsBlocked(conv.id) then
			preview = L["Blocked"] .. " \194\183 " .. preview
		elseif conv.request then
			preview = L["Request"] .. " \194\183 " .. preview
		elseif conv.filtered then
			preview = L["Filtered"] .. " \194\183 " .. preview
		end
		W.SetTextRole(row.preview, typing and "accent" or unread and "textSecondary" or "textMuted")
		local badgeWidth = unread and (row.badge:GetWidth() or ns.SZ.BADGE_H) + ns.S.SM or 0
		local previewWidth = max(30, width - textLeft - ROW_PAD_X - badgeWidth)
		Text.Ellipsize(row.preview, preview, previewWidth)
	end

	row:Show()
	return row
end

function S:UpdateVisible()
	local names = #self.filtered
	local count = names + #self.hits
	if count == 0 then
		self.rowPool:ReleaseAll()
		self.rangeFirst, self.rangeLast = nil, nil
		return
	end

	self:PositionHeadings()
	local offset = self.list:GetOffset()
	local viewHeight = self.list:GetViewHeight()
	local first = max(1, self:RowAt(offset))
	local last = min(count, self:RowAt(offset + viewHeight))

	-- Scrolling inside the same set of rows only needs new anchors. Re-rendering
	-- would redo two ellipsised strings per row on every animation frame.
	if first == self.rangeFirst and last == self.rangeLast then
		for row in self.rowPool:EnumerateActive() do
			if row.rowIndex then self:PositionRow(row, row.rowIndex) end
		end
		return
	end
	self.rangeFirst, self.rangeLast = first, last

	self.rowPool:ReleaseAll()
	for i = first, last do
		if i <= names then
			self:RenderRow(self.filtered[i], i)
		else
			self:RenderHit(self.hits[i - names], i)
		end
	end
end

function S:ScrollToConversation(id)
	if id and id == self.activeHitConv then return end
	for i = 1, #self.filtered do
		if self.filtered[i].id == id then
			local rowHeight = self.rowHeight or Theme.RowHeight()
			-- With its heading, when it is the first of its part: scrolled to the
			-- row alone, the heading that says what it is stayed out of view.
			local rowTop = self:RowTop(i)
			local top = rowTop - (self.headingAt[i] and SECTION_H or 0)
			local offset = self.list:GetOffset()
			local view = self.list:GetViewHeight()
			if top < offset then
				self.list:SetOffset(top, true)
			elseif rowTop + rowHeight > offset + view then
				self.list:SetOffset(rowTop + rowHeight - view, true)
			end
			return
		end
	end
end

-- The player changed the language. Everything below was written once, when the
-- frame was built, which is exactly why none of it can notice on its own.
function S:Relocalize()
	W.SetTooltip(self.header.newChat, L["New conversation"])
	W.SetTooltip(self.header.markRead, L["Mark all as read"])
	self.header.search.input:SetPlaceholder(L["Search conversations"])
	self.header.done:SetText(L["Done"])
	self:Refresh()
	self:UpdateMarkAllRead()
end

--------------------------------------------------------------------------------
-- Theme
--------------------------------------------------------------------------------

function S:ApplyTheme()
	self.surface:ApplyTheme()
	self.divider:ApplyTheme()
	self.header.search:ApplyTheme()
	self.header.newChat:ApplyTheme()
	self.header.markRead:ApplyTheme()
	self.header.done:ApplyTheme()
	self.selectBar.rule:ApplyTheme()
	self.selectBar.all:ApplyTheme()
	self.selectBar.delete:ApplyTheme()
	self.list:ApplyTheme()
	self.emptyMark:ApplyTheme()
	W.RefreshText(self.emptyTitle)
	W.RefreshText(self.emptyBody)
	for _, f in ipairs(self.headingFrames) do
		W.RefreshText(f.label)
		W.RefreshText(f.count)
	end

	local function refresh(row)
		row.surface:ApplyTheme()
		row.separator:ApplyTheme()
		row.avatar:ApplyTheme()
		W.RefreshText(row.name)
		W.RefreshText(row.preview)
		W.RefreshText(row.time)
		W.RefreshText(row.zone)
		W.RefreshIcon(row.pin)
		W.RefreshIcon(row.mute)
		row.pick.surface:ApplyTheme()
		W.RefreshIcon(row.pick.check)
		row.badge:ApplyTheme()
	end
	for row in self.rowPool:EnumerateActive() do refresh(row) end
	for _, row in ipairs(self.rowPool.free) do refresh(row) end

	self.compact = nil
	self:UpdateCompactMode()
	self:Refresh()
end
