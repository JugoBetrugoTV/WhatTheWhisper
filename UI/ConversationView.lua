-- WhatTheWhisper -- Header + messages + composer.
--
-- Used unchanged by the main window and by every popout, which is what keeps a
-- detached conversation looking like the same product rather than a second,
-- cheaper window.

local _, ns = ...
local Theme, W, Text = ns.Theme, ns.Widgets, ns.Text
local L = ns.L

local ConversationView = {}
ns.ConversationView = ConversationView

local V = {}

-- The in-thread search strip: the search pill with the panel's own padding
-- above and below it, rather than a height somebody settled on.
local SEARCHBAR_H = ns.SZ.SEARCH_H + ns.S.SM * 2

function ConversationView.New(parent, opts)
	opts = opts or {}
	local v = CreateFrame("Frame", nil, parent)
	for k, value in pairs(V) do v[k] = value end
	v.opts = opts

	v.surface = W.Surface(v, { color = "bg2", gradient = "bg2To" })

	------------------------------------------------------------------- header
	local header = CreateFrame("Frame", nil, v)
	header:SetHeight(opts.headerHeight or ns.SZ.HEADER_H)
	header:SetPoint("TOPLEFT")
	header:SetPoint("TOPRIGHT")
	-- No rule under the header. It is already a different surface from the
	-- thread below it, and one separation is enough: a shade change *and* a line
	-- is how an interface ends up looking like it was assembled from parts.
	header.surface = W.Surface(header, { color = "headerBg" })
	header.wash = header:CreateTexture(nil, "BACKGROUND", nil, 3)
	header.wash:SetColorTexture(1, 1, 1, 1)
	-- Where the header carries a rounded window corner, the wash fades in across
	-- that corner. A square texture at full strength poked out of the curve.
	header.washLead = header:CreateTexture(nil, "BACKGROUND", nil, 3)
	header.washLead:SetColorTexture(1, 1, 1, 1)
	header.washLead:Hide()
	v.header = header

	-- A detached window is narrower and shorter, so its header takes the smaller
	-- avatar rather than the same one squeezed into less room.
	header.avatar = ns.Avatar.New(header,
		opts.compactHeader and ns.SZ.AVATAR_SM or ns.SZ.AVATAR_MD)
	header.avatar:SetPoint("LEFT", header, "LEFT",
		opts.compactHeader and ns.S.MD or ns.S.LG, 0)
	header.avatar:SetSurfaceRole("headerBg")

	-- The name and the line under it are one block, with a fixed gap, centred
	-- on the avatar. Anchoring one to the avatar's top edge and the other to its
	-- bottom made that gap a function of the avatar's height instead: at the
	-- larger font scales the two lines walked into each other, and with no
	-- status line at all the name sat high in a header it should be centred in.
	-- The same step down for the type: a 20 px title in a 400 px window with seven
	-- buttons beside it left room for about eight letters of a name.
	header.name = W.Text(header, opts.compactHeader and "BODY_STRONG" or "TITLE_STRONG",
		"textPrimary")
	-- The realm, BattleTag or presence under the name. One step below the name
	-- rather than three: at MICRO under a TITLE it read as a footnote to the
	-- header instead of as the second line of it.
	header.status = W.Text(header, opts.compactHeader and "SMALL" or "SUBHEAD", "textMuted")
	v:LayoutHeaderText(false)

	-- Both depend on the width, and neither used to notice it change: a name cut to
	-- fit stayed cut when the window grew, and overran the buttons when it shrank.
	header:HookScript("OnSizeChanged", function()
		v:FitHeaderActions()
		v:RefreshHeader()
	end)

	-- Header actions live in an ordered list and are laid out right to left, so
	-- a popout can append its own without any of the built-ins moving.
	header.actions = {}

	--------------------------------------------------------------- search bar
	local bar = CreateFrame("Frame", nil, v)
	bar:SetHeight(SEARCHBAR_H)
	bar:SetPoint("TOPLEFT", header, "BOTTOMLEFT", 0, 0)
	bar:SetPoint("TOPRIGHT", header, "BOTTOMRIGHT", 0, 0)
	bar.surface = W.Surface(bar, { color = "bg3" })
	bar.divider = W.Hairline(bar, "horizontal", { anchor = "BOTTOM", color = "borderSubtle" })
	bar:Hide()
	v.searchBar = bar

	-- The strip is measured around the standard search pill, so that is the pill
	-- that goes in it. A 26 px one left it floating in 52 px of empty bar.
	bar.box = ns.Controls.SearchBox(bar, {
		placeholder = L["Search messages"],
		onChange = function(value) v:RunSearch(value) end,
		-- The newest match comes up first, so Enter walks back through older ones.
		onEnter = function() v:StepSearch(-1) end,
	})
	bar.box:SetPoint("LEFT", bar, "LEFT", ns.S.MD, 0)

	bar.count = W.Text(bar, "MICRO", "textMuted")
	bar.count:SetJustifyH("RIGHT")
	bar.count:SetWordWrap(false)

	bar.close = ns.Button.Icon(bar, {
		icon = "close", size = ns.SZ.ICON_BTN_SM, glyph = ns.SZ.ICON_GLYPH_SM,
		tooltip = L["Close"],
		onClick = function() v:ToggleSearch(false) end,
	})
	bar.close:SetPoint("RIGHT", bar, "RIGHT", -ns.S.SM, 0)

	bar.next = ns.Button.Icon(bar, {
		icon = "down", size = ns.SZ.ICON_BTN_SM, glyph = ns.SZ.ICON_GLYPH_SM,
		tooltip = L["Next match"],
		onClick = function() v:StepSearch(1) end,
	})
	bar.next:SetPoint("RIGHT", bar.close, "LEFT", -ns.S.XS, 0)

	bar.prev = ns.Button.Icon(bar, {
		icon = "up", size = ns.SZ.ICON_BTN_SM, glyph = ns.SZ.ICON_GLYPH_SM,
		tooltip = L["Previous match"],
		onClick = function() v:StepSearch(-1) end,
	})
	bar.prev:SetPoint("RIGHT", bar.next, "LEFT", 0, 0)

	bar.count:SetPoint("RIGHT", bar.prev, "LEFT", -ns.S.SM, 0)
	bar.count:SetWidth(58)
	bar.box:SetPoint("RIGHT", bar.count, "LEFT", -ns.S.SM, 0)

	------------------------------------------------------------ request bar
	-- A stranger's first whisper, held under Requests. What can be done about
	-- it sits at the top of the thread rather than a trip into a menu away:
	-- answering lets them in as well, so the composer stays where it is.
	local req = CreateFrame("Frame", nil, v)
	req:SetHeight(SEARCHBAR_H)
	req.surface = W.Surface(req, { color = "bg3" })
	req.divider = W.Hairline(req, "horizontal", { anchor = "BOTTOM", color = "borderSubtle" })
	req.label = W.Text(req, "BODY_STRONG", "textPrimary")
	req.label:SetJustifyH("LEFT")
	req.label:SetWordWrap(false)
	req.delete = ns.Button.Text(req, {
		text = L["Delete"], icon = "trash", variant = "danger",
		height = ns.SZ.ICON_BTN, minWidth = 0, padX = ns.S.SM,
		onClick = function() if v.conv then ns.UI.ConfirmDelete(v.conv) end end,
	})
	req.delete:SetPoint("RIGHT", req, "RIGHT", -ns.S.SM, 0)
	req.block = ns.Button.Text(req, {
		text = L["Block..."], height = ns.SZ.ICON_BTN, minWidth = 0, padX = ns.S.SM,
		onClick = function() if v.conv then ns.UI.OpenBlockMenu(v.conv.id) end end,
	})
	req.block:SetPoint("RIGHT", req.delete, "LEFT", -ns.S.XS, 0)
	req.accept = ns.Button.Text(req, {
		text = L["Accept"], variant = "primary",
		height = ns.SZ.ICON_BTN, minWidth = 0, padX = ns.S.MD, radius = ns.SZ.ICON_BTN / 2,
		onClick = function()
			if v.conv then ns.ConversationManager.SetFiltered(v.conv.id, false) end
		end,
	})
	req.accept:SetPoint("RIGHT", req.block, "LEFT", -ns.S.XS, 0)
	req.label:SetPoint("LEFT", req, "LEFT", ns.S.MD, 0)
	req.label:SetPoint("RIGHT", req.accept, "LEFT", -ns.S.SM, 0)
	req.label:SetText(L["Message request"])
	req:HookScript("OnSizeChanged", function() v:FitRequestBar() end)
	req:Hide()
	v.requestBar = req

	----------------------------------------------------------- profile panel
	-- Who this actually is, in long form. The header line has room for a few
	-- words before it truncates; this has room for the facts.
	v.profile = ns.ProfilePanel.New(v)
	v.profile:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", 0, 0)
	v.profile:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT", 0, 0)
	v.profile.onResize = function() v:Relayout() end

	------------------------------------------------------------------ content
	v.composer = ns.Composer.New(v, {
		onResize = function() v:Relayout() end,
		-- Whoever holds this view decides what "the next conversation" is: the
		-- main window has a list of them, a popout has one.
		onTab = function(shift)
			if v.onTab then v.onTab(shift) end
		end,
	})
	v.composer:SetPoint("BOTTOMLEFT")
	v.composer:SetPoint("BOTTOMRIGHT")

	v.list = ns.MessageList.New(v)
	-- The thread's "Reply" fills in this view's own composer.
	v.list.composer = v.composer
	v.list:SetPoint("LEFT")
	v.list:SetPoint("RIGHT")

	-------------------------------------------------------------- empty state
	v.empty = CreateFrame("Frame", nil, v)
	v.empty:SetAllPoints()
	v.emptyMark = W.EmptyMark(v.empty, "chat", ns.SZ.EMPTY_MARK, ns.SZ.EMPTY_ICON)
	v.emptyMark:SetPoint("CENTER", v.empty, "CENTER", 0, ns.S.HUGE + ns.S.SM)
	v.emptyIcon = v.emptyMark.icon
	v.emptyTitle = W.Text(v.empty, "DISPLAY_STRONG", "textPrimary")
	v.emptyTitle:SetPoint("TOP", v.emptyMark, "BOTTOM", 0, -ns.S.XL)
	v.emptyTitle:SetJustifyH("CENTER")
	v.emptyTitle:SetWidth(ns.SZ.EMPTY_TEXT_W)
	v.emptyBody = W.Text(v.empty, "SMALL", "textMuted")
	W.SetLineSpacing(v.emptyBody, ns.CAPTION_SPACING)
	v.emptyBody:SetPoint("TOP", v.emptyTitle, "BOTTOM", 0, -ns.S.SM)
	v.emptyBody:SetJustifyH("CENTER")
	v.emptyBody:SetWidth(ns.SZ.EMPTY_TEXT_W)
	v.emptyTitle:SetText(L["Pick a conversation"])
	v.emptyBody:SetText(L["Your whispers are kept here, one thread per player."])

	v:AddHeaderButton("info", "Character details", function() v:ToggleProfile() end)
	v.header.info = v.header.actions[#v.header.actions].button
	v:AddHeaderButton("search", "Search messages", function() v:ToggleSearch() end)
	v.header.search = v.header.actions[#v.header.actions].button
	if opts.showPopout ~= false then
		v:AddHeaderButton("popout", "Pop out", function()
			if v.conv then ns.UI.TogglePopout(v.conv.id) end
		end)
		v.header.popout = v.header.actions[#v.header.actions].button
	end
	v:AddHeaderButton("more", "More", function(button)
		v:OpenConversationMenu(button)
	end)
	v.header.more = v.header.actions[#v.header.actions].button

	v:Relayout()
	v:SetConversation(nil)
	return v
end

--------------------------------------------------------------------------------
-- Header actions
--------------------------------------------------------------------------------

-- `tooltipKey` is the string key, not the string: the player can change the
-- language while this button exists, and a button that kept only the resolved
-- text would have no way back to the table it came from.
function V:AddHeaderButton(icon, tooltipKey, onClick)
	local compact = self.opts.compactHeader
	local button = ns.Button.Icon(self.header, {
		icon = icon, tooltip = L[tooltipKey],
		size = compact and ns.SZ.ICON_BTN_SM or ns.SZ.ICON_BTN,
		glyph = compact and ns.SZ.ICON_GLYPH_SM or ns.SZ.ICON_GLYPH,
		onClick = function(self2) ns.Guard("HeaderButton", onClick, self2) end,
	})
	self.header.actions[#self.header.actions + 1] =
		{ icon = icon, button = button, tooltipKey = tooltipKey }
	self:FitHeaderActions()
	return button
end

-- The room a name needs before the buttons beside it are worth more than it is.
local HEADER_NAME_MIN = 110

-- The buttons that can go when the header is narrow, first to go first. All three
-- are ways to something a wider window still offers; the menu, docking and closing
-- are how a person gets out of a small window, so those stay.
local HEADER_ACTION_DROP = { "pin", "info", "search" }

-- A popout carries seven buttons, and at its minimum width they left the name no
-- room at all. This hides what it must and lays the rest out right to left.
function V:FitHeaderActions()
	local actions = self.header.actions
	local compact = self.opts.compactHeader
	local size = compact and ns.SZ.ICON_BTN_SM or ns.SZ.ICON_BTN
	local avatar = compact and ns.SZ.AVATAR_SM or ns.SZ.AVATAR_MD
	local left = compact and ns.S.MD or ns.S.LG
	local width = self.header:GetWidth() or 0
	local room = width - (left + avatar + ns.S.MD) - HEADER_NAME_MIN - ns.S.MD

	local shown = #actions
	local hidden = {}
	if width > 0 then
		for i = 1, #HEADER_ACTION_DROP do
			if shown * (size + ns.S.XS) <= room then break end
			for j = 1, #actions do
				if actions[j].icon == HEADER_ACTION_DROP[i] then
					hidden[actions[j].icon] = true
					shown = shown - 1
					break
				end
			end
		end
	end

	local previous
	for i = #actions, 1, -1 do
		local action = actions[i]
		local button = action.button
		button:SetShown(not hidden[action.icon])
		if not hidden[action.icon] then
			button:ClearAllPoints()
			if previous then
				button:SetPoint("RIGHT", previous, "LEFT", -ns.S.XS, 0)
			else
				button:SetPoint("RIGHT", self.header, "RIGHT", -ns.S.MD, 0)
			end
			previous = button
		end
	end
	self.headerActionWidth = shown * (size + ns.S.XS) + ns.S.MD
end

--------------------------------------------------------------------------------
-- Layout
--------------------------------------------------------------------------------

-- The window plate is drawn with a corner radius, but the surfaces sitting on
-- top of it are rectangles and would square those corners off again. Whichever
-- child actually touches a window corner has to carry the rounding.
function V:SetOuterCorners(topLeft, topRight, bottomLeft, bottomRight, base)
	base = base or ns.R.LG
	self.surface:SetRadius(base)
	self.surface:SetCorners(topLeft, topRight, bottomLeft, bottomRight)
	self.header.surface:SetRadius(base)
	self.header.surface:SetCorners(topLeft, topRight, false, false)
	self.composer.surface:SetRadius(base)
	self.composer.surface:SetCorners(false, false, bottomLeft, bottomRight)
	self.outerCorners = { topLeft, topRight, bottomLeft, bottomRight, base }
end

-- While a popout is collapsed to its header, the header is the bottom edge too.
function V:SetHeaderIsBottom(isBottom)
	local o = self.outerCorners
	if not o then return end
	self.header.surface:SetCorners(o[1], o[2], isBottom and o[3], isBottom and o[4])
end

function V:Relayout()
	local top = (self.opts.headerHeight or ns.SZ.HEADER_H)
	if self.requestBar:IsShown() then top = top + SEARCHBAR_H end
	if self.searchBar:IsShown() then top = top + SEARCHBAR_H end
	if self.profile:IsShown() then top = top + (self.profile:GetHeight() or 0) end
	self.list:ClearAllPoints()
	self.list:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -top)
	self.list:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, -top)
	self.list:SetPoint("BOTTOM", self.composer, "TOP", 0, 0)
end

--------------------------------------------------------------------------------
-- Binding
--------------------------------------------------------------------------------

function V:SetConversation(conv)
	local changed = conv ~= self.conv
	self.conv = conv
	self.list:SetConversation(conv)
	self.composer:SetConversation(conv)

	local hasConv = conv ~= nil
	self.header:SetShown(hasConv)
	self.list:SetShown(hasConv and not self.collapsed)
	self.composer:SetShown(hasConv and not self.collapsed)
	self.empty:SetShown(not hasConv)
	self.profile:SetConversation(conv)
	if not hasConv then
		self:ToggleSearch(false)
		self.profile:Hide()
		self:UpdateRequestBar()
		self:Relayout()
		return
	end
	self:UpdateRequestBar()
	-- Results are positions in one thread. Left standing across a change of thread
	-- they jumped to whatever happened to sit at that position in the new one.
	if changed and self.searchBar:IsShown() then
		self:RunSearch(self.searchBar.box:GetText())
	end
	self:ApplyProfileState()
	self:RefreshHeader()
end

-- A view reduced to its header, for a window minimised to its title. Everything
-- under the header goes, the details panel and the search strip too: they hang off
-- the header and would otherwise be left hanging below a window that has shrunk
-- out from behind them.
function V:SetCollapsed(collapsed)
	self.collapsed = collapsed and true or false
	if self.collapsed then self:ToggleSearch(false) end
	local show = self.conv ~= nil and not self.collapsed
	self.list:SetShown(show)
	self.composer:SetShown(show)
	self:UpdateRequestBar()
	self:ApplyProfileState()
	self:SetHeaderIsBottom(self.collapsed)
end

-- Shown for a thread that is a request, and gone the moment it is let in.
-- The narrowest a label is worth showing at; below that it is a few letters
-- and an ellipsis, which says less than nothing.
local REQUEST_LABEL_MIN = 80

-- In a narrow window the words go first, then "Block...", which the thread's
-- menu has too. Accept and Delete always stay: they are what the bar is for.
function V:FitRequestBar()
	local req = self.requestBar
	local width = req:GetWidth() or 0
	if width <= 0 then return end
	local gap = ns.S.XS
	local base = ns.S.MD + ns.S.SM + req.accept:GetWidth() + gap + req.delete:GetWidth()
	local withBlock = base + req.block:GetWidth() + gap
	local showBlock = width >= withBlock
	local used = showBlock and withBlock or base
	req.block:SetShown(showBlock)
	req.accept:ClearAllPoints()
	req.accept:SetPoint("RIGHT", showBlock and req.block or req.delete, "LEFT", -gap, 0)
	req.label:SetShown(width - used - ns.S.SM >= REQUEST_LABEL_MIN)
end

function V:UpdateRequestBar()
	local show = self.conv ~= nil and self.conv.request == true and not self.collapsed
	if show == self.requestBar:IsShown() then return end
	self.requestBar:SetShown(show)
	if show then self:FitRequestBar() end
	self:AnchorProfile()
	self:Relayout()
end

-- The gap between the name and the line under it.
local HEADER_LEADING = 2

-- Two states. With a status line the two labels are one block, centred on the
-- avatar as a block; with none the name is centred on its own.
--
-- Centring the *pair* is the part that is easy to get wrong. The two lines are
-- different heights, so splitting the leading evenly around the avatar's centre
-- leaves the block sitting high by half that difference -- close enough to look
-- like nothing in particular, and exactly the kind of thing that makes a header
-- feel slightly off without anyone being able to say why.
function V:LayoutHeaderText(hasStatus)
	local header = self.header
	header.name:ClearAllPoints()
	header.status:ClearAllPoints()
	if not hasStatus then
		header.name:SetPoint("LEFT", header.avatar, "RIGHT", ns.S.MD, 0)
		header.status:Hide()
		return
	end
	local nameHeight = header.name:GetStringHeight() or 0
	local statusHeight = header.status:GetStringHeight() or 0
	local offset = (HEADER_LEADING + statusHeight - nameHeight) / 2
	-- Whole pixels: a half-pixel baseline is a blurred one.
	offset = math.floor(offset + 0.5)
	header.name:SetPoint("BOTTOMLEFT", header.avatar, "RIGHT", ns.S.MD, offset)
	header.status:SetPoint("TOPLEFT", header.name, "BOTTOMLEFT", 0, -HEADER_LEADING)
	header.status:Show()
end

function V:RefreshHeader()
	local conv = self.conv
	if not conv then return end
	local header = self.header

	header.avatar:SetConversation(conv)

	local nameColor = Theme.ClassColor(conv.class, "headerBg")
	-- Each conversation has a little weather of its own: their colour, strongest
	-- by their name and gone by the middle of the bar.
	do
		local tint = nameColor or Theme.Get("accent")
		local alpha = Theme.m.headerWash or 0.2
		local corners = self.outerCorners
		local lead = (alpha > 0 and corners and corners[1]) and Theme.Radius(corners[5]) or 0
		header.wash:ClearAllPoints()
		header.wash:SetPoint("TOPLEFT", header, "TOPLEFT", lead, 0)
		header.wash:SetPoint("BOTTOMRIGHT", header, "BOTTOMRIGHT", 0, 0)
		header.wash:SetShown(alpha > 0)
		ns.Compat.SetGradient(header.wash, "HORIZONTAL",
			tint[1], tint[2], tint[3], alpha, tint[1], tint[2], tint[3], 0)
		header.washLead:SetShown(lead > 0)
		if lead > 0 then
			header.washLead:ClearAllPoints()
			header.washLead:SetPoint("TOPLEFT", header, "TOPLEFT", 0, 0)
			header.washLead:SetPoint("BOTTOMLEFT", header, "BOTTOMLEFT", 0, 0)
			header.washLead:SetWidth(lead)
			ns.Compat.SetGradient(header.washLead, "HORIZONTAL",
				tint[1], tint[2], tint[3], 0, tint[1], tint[2], tint[3], alpha)
		end
	end
	-- With a nickname the header says both, "Real aka Nick": the nickname is what
	-- you called them, and the real name is who the whisper actually goes to.
	local displayName = ns.ConversationManager.FullDisplayName(conv)
	header.name:SetText(displayName)
	if nameColor then
		header.name:SetTextColor(nameColor[1], nameColor[2], nameColor[3], 1)
	else
		W.SetTextRole(header.name, "textPrimary")
	end

	-- With the details panel open the header would say the same six facts twice,
	-- one line above the other. So it says the thing the panel does not: whether
	-- they are there right now -- and when the client has not said, the next
	-- most useful fact rather than an empty line under the name.
	local status
	if conv.isGroup then
		status = ns.GroupChat.Target(conv.id) == "CHANNEL" and L["Channel"] or L["Group chat"]
	elseif conv.isBN then
		status = L["Battle.net"]
	elseif self.profile:IsShown() then
		local kind, value = ns.PlayerInfo.ShortLine(conv.id, conv.isBN)
		if kind == "online" then
			status = L["Online"]
		elseif kind == "offline" then
			status = L["Offline"]
		else
			status = value
		end
	else
		status = ns.PlayerInfo.StatusLine(conv.id)
	end
	-- Somebody whose copy of the addon has answered: reactions, typing and
	-- Seen work with them, and this says why they do with some and not others.
	if ns.Comm and ns.Comm.IsPeer(conv.id) then
		status = status and (status .. " \194\183 " .. L["Has WhatTheWhisper"]) or L["Has WhatTheWhisper"]
	end
	if conv.muted then
		status = status and (status .. " \194\183 " .. L["Muted"]) or L["Muted"]
	end
	-- While they are writing, that is the news.
	if ns.Comm and ns.Comm.IsTyping(conv) then status = L["typing..."] end
	header.status:SetText(status or "")

	-- The dot is the only thing on screen that says whether they are there, so
	-- it says so in words too rather than relying on the player knowing what
	-- green means.
	local presence = not conv.isBN and ns.PlayerInfo.PresenceLabel(conv.id) or nil
	-- With the real name, always: when the nickname has taken its place in the
	-- header, this is where it is still said who the whisper goes to.
	W.SetTooltip(header.avatar, ns.ConversationManager.FullDisplayName(conv, true),
		presence and L[presence == "online" and "Online" or "Offline"] or nil)

	-- Truncate rather than overlap the action buttons. Measured from the avatar this
	-- header really has, and with a floor rather than a cut-off: below 40 px this
	-- used to give up and leave the whole name printed under the buttons.
	local compact = self.opts.compactHeader
	local available = math.max(40, (header:GetWidth() or 400)
		- ((compact and ns.S.MD or ns.S.LG) + (compact and ns.SZ.AVATAR_SM or ns.SZ.AVATAR_MD) + ns.S.MD)
		- (self.headerActionWidth or (ns.SZ.ICON_BTN * 3 + ns.S.MD)))
	header.name:SetWidth(0)
	if (header.name:GetStringWidth() or 0) > available then
		Text.Ellipsize(header.name, displayName, available)
	end
	-- The status line carries a level, a class, a guild and a zone now, so
	-- it overruns far more often than it used to; clipping it mid word left
	-- a sentence that looked broken rather than shortened.
	header.status:SetWordWrap(false)
	header.status:SetWidth(0)
	if status and status ~= "" and (header.status:GetStringWidth() or 0) > available then
		Text.Ellipsize(header.status, status, available)
	end
	header.status:SetWidth(math.max(20, available))

	-- Last, once both strings are final: the block's position depends on how
	-- tall they actually turned out to be.
	self:LayoutHeaderText(status ~= nil and status ~= "")
end

--------------------------------------------------------------------------------
-- Character details
--------------------------------------------------------------------------------

-- The panel hangs off whatever is above it, and what is above it depends on
-- whether the search bar is open.
function V:AnchorProfile()
	-- Header, then the request bar, then search, then the panel: each hangs off
	-- the last one shown above it.
	local above = self.header
	local req = self.requestBar
	if req:IsShown() then
		req:ClearAllPoints()
		req:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, 0)
		req:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", 0, 0)
		above = req
	end
	local bar = self.searchBar
	bar:ClearAllPoints()
	bar:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, 0)
	bar:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", 0, 0)
	if bar:IsShown() then above = bar end
	self.profile:ClearAllPoints()
	self.profile:SetPoint("TOPLEFT", above, "BOTTOMLEFT", 0, 0)
	self.profile:SetPoint("TOPRIGHT", above, "BOTTOMRIGHT", 0, 0)
end

function V:ToggleProfile(force)
	local show = force
	if show == nil then show = not self.profile:IsShown() end
	local db = ns.db
	local store = db and db.profile and db.profile.layout
	if store then store.showProfile = show and true or false end
	self:ApplyProfileState()
end

-- Reads the setting rather than a local, so the checkbox in the settings window
-- and the header button are the same switch rather than two that disagree.
function V:ApplyProfileState()
	local wanted = ns.Setting("layout.showProfile")
	-- A group has no one character to describe.
	local show = wanted and self.conv ~= nil and not self.conv.isGroup and not self.collapsed
	self.profile:SetShown(show)
	self.header.info:SetSelectedState(wanted and true or false)
	self:AnchorProfile()
	if show then self.profile:Refresh() end
	if self.conv then self:RefreshHeader() end
	self:Relayout()
end

--------------------------------------------------------------------------------
-- Search inside the conversation
--------------------------------------------------------------------------------

function V:ToggleSearch(force)
	local show = force
	if show == nil then show = not self.searchBar:IsShown() end
	if self.collapsed then show = false end
	self.searchBar:SetShown(show)
	self.header.search:SetSelectedState(show)
	self:AnchorProfile()
	self:Relayout()
	if show then
		self.searchBar.box:Focus()
	else
		self.searchBar.box:SetText("")
		self.searchResults = nil
		self.searchIndex = nil
		self.searchBar.count:SetText("")
		self.list:SetFlash(nil)
	end
end

function V:RunSearch(query)
	local conv = self.conv
	self.searchResults = nil
	self.searchIndex = nil
	if not conv or not query or #query < 2 then
		self.searchBar.count:SetText("")
		self.list:SetFlash(nil)
		return
	end
	local results = {}
	local messages = conv.messages
	for i = 1, #messages do
		if ns.Search.Matches(messages[i], query) then
			results[#results + 1] = i
		end
	end
	self.searchResults = results
	if #results == 0 then
		self.searchBar.count:SetText("0")
		W.SetTextRole(self.searchBar.count, "textMuted")
		self.list:SetFlash(nil)
		return
	end
	self.searchIndex = #results   -- newest match first
	self:JumpToCurrentMatch()
end

function V:StepSearch(delta)
	if not self.searchResults or #self.searchResults == 0 then return end
	local count = #self.searchResults
	self.searchIndex = ((self.searchIndex or 1) - 1 + delta) % count + 1
	self:JumpToCurrentMatch()
end

function V:JumpToCurrentMatch()
	local results = self.searchResults
	if not results or not self.searchIndex then return end
	local messageIndex = results[self.searchIndex]
	self.searchBar.count:SetText(("%d/%d"):format(self.searchIndex, #results))
	W.SetTextRole(self.searchBar.count, "textSecondary")
	self.list:ScrollToMessage(messageIndex, true)
end

--------------------------------------------------------------------------------
-- Menu
--------------------------------------------------------------------------------

function V:OpenConversationMenu(anchor)
	if not self.conv then return end
	ns.Menu.Open(ns.UI.BuildConversationMenu(self.conv), {
		anchorTo = anchor, point = "TOPRIGHT", relPoint = "BOTTOMRIGHT", y = -ns.S.XS,
	})
end

--------------------------------------------------------------------------------
-- Events
--------------------------------------------------------------------------------

function V:OnMessageAdded(conv, msg, index)
	if conv ~= self.conv then return end
	self.list:OnMessageAdded(conv, msg, index)
end

function V:OnMessageUpdated(conv, msg)
	if conv ~= self.conv then return end
	self.list:OnMessageUpdated(conv, msg)
end

function V:OnMessageRemoved(conv)
	if conv ~= self.conv then return end
	self.list:OnMessageRemoved(conv)
	-- Results are positions in this thread, and those just moved.
	if self.searchBar:IsShown() then self:RunSearch(self.searchBar.box:GetText()) end
end

function V:OnConversationUpdated(conv)
	if conv ~= self.conv then return end
	self:UpdateRequestBar()
	self:RefreshHeader()
	self.composer:RefreshPlaceholder()
	-- Marked read while it was already open here: the window was brought back
	-- with this thread in it. The "New messages" line goes in now.
	if conv.unreadMarker and self:IsVisible() then self.list:ShowUnreadMarker() end
end

function V:Focus()
	self.composer:Focus()
end

function V:IsComposerFocused()
	return self.composer:HasFocus()
end

-- The player changed the language. Everything below was written once, when the
-- frame was built, which is exactly why none of it can notice on its own.
function V:Relocalize()
	for i = 1, #self.header.actions do
		local action = self.header.actions[i]
		if action.tooltipKey then
			W.SetTooltip(action.button, L[action.tooltipKey])
		end
	end
	self.searchBar.box.input:SetPlaceholder(L["Search messages"])
	W.SetTooltip(self.searchBar.close, L["Close"])
	W.SetTooltip(self.searchBar.next, L["Next match"])
	W.SetTooltip(self.searchBar.prev, L["Previous match"])
	W.SetTooltip(self.list.jump, L["Jump to latest"])
	self.emptyTitle:SetText(L["Pick a conversation"])
	self.emptyBody:SetText(L["Your whispers are kept here, one thread per player."])
	self.requestBar.label:SetText(L["Message request"])
	self.requestBar.accept:SetText(L["Accept"])
	self.requestBar.block:SetText(L["Block..."])
	self.requestBar.delete:SetText(L["Delete"])
	self:FitRequestBar()
	self.profile:Relocalize()
	self.composer:Relocalize()
	self.list:Rebuild(true)
	self:RefreshHeader()
end

function V:ApplyTheme()
	self.surface:ApplyTheme()
	self.header.surface:ApplyTheme()
	self.header.avatar:ApplyTheme()
	W.RefreshText(self.header.name)
	W.RefreshText(self.header.status)
	for i = 1, #self.header.actions do
		self.header.actions[i].button:ApplyTheme()
	end

	self.searchBar.surface:ApplyTheme()
	self.searchBar.divider:ApplyTheme()
	self.searchBar.box:ApplyTheme()
	self.searchBar.close:ApplyTheme()
	self.searchBar.next:ApplyTheme()
	self.searchBar.prev:ApplyTheme()
	W.RefreshText(self.searchBar.count)

	self.requestBar.surface:ApplyTheme()
	self.requestBar.divider:ApplyTheme()
	W.RefreshText(self.requestBar.label)
	self.requestBar.accept:ApplyTheme()
	self.requestBar.block:ApplyTheme()
	self.requestBar.delete:ApplyTheme()
	self:FitRequestBar()

	self.profile:ApplyTheme()
	self.list:ApplyTheme()
	self.composer:ApplyTheme()
	self.emptyMark:ApplyTheme()
	W.RefreshText(self.emptyTitle)
	W.RefreshText(self.emptyBody)
	self:RefreshHeader()
	self:Relayout()
end
