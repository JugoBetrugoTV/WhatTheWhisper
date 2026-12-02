-- WhatTheWhisper -- The message canvas.
--
-- This is a fully virtualised list: the layout array holds a height and a Y for
-- every element, and only the elements inside the viewport ever exist as frames.
-- Ten messages and ten thousand messages cost the same number of frames.
--
-- Layout elements, in the order they appear:
--   sep      a centred time marker, speaking for everything under it
--   unread   "New messages", above the first one the player had not seen
--   bubble   one message
--   receipt  the delivery state of the newest message you sent
--
-- Grouping follows DESIGN.md §4.3: same sender, same kind, within GROUP_WINDOW.

local _, ns = ...
local Theme, W, Draw, Anim, Pool = ns.Theme, ns.Widgets, ns.Draw, ns.Anim, ns.Pool
local Text, Format = ns.Text, ns.Format
local L = ns.L

local MessageList = {}
ns.MessageList = MessageList

local MSG_TS, MSG_DIR, MSG_KIND, MSG_STATUS =
	ns.MSG_TS, ns.MSG_DIR, ns.MSG_KIND, ns.MSG_STATUS

local max, min, floor, ceil, abs = math.max, math.min, math.floor, math.ceil, math.abs

local AVATAR = ns.SZ.AVATAR_SM
local AVATAR_GAP = ns.S.SM

-- How far a new message rises into place as it fades in, and how much smaller
-- its bubble starts at the Fancy level. Small: it is the arrival that should be
-- noticed, not the movement.
local ENTER_RISE = 8
local ENTER_SCALE = 0.94

-- How far up the thread, in screens, before the way back down is offered.
local JUMP_AFTER_SCREENS = 1

-- The delivery states worth a line of their own, in the words Messages uses for
-- them. The mark before the word is ours: one check on its way, two when the
-- server has echoed it back, and a clear failure when it has not.
local RECEIPT = {
	[ns.SEND_PENDING] = { icon = "sent", label = "Sending", role = "textMuted", alpha = 0.75 },
	[ns.SEND_OK] = { icon = "delivered", label = "Delivered", role = "textMuted", alpha = 1 },
	[ns.SEND_FAILED] = { icon = "failed", label = "Not delivered", role = "danger", alpha = 1 },
	-- At full strength, unlike Sending: this is the state it stays in, not a moment
	-- on the way to another one.
	[ns.SEND_SENT] = { icon = "sent", label = "Sent", role = "textMuted", alpha = 1 },
	-- Their copy of the addon said they read it.
	seen = { icon = "delivered", label = "Seen", role = "accent", alpha = 1 },
}

-- A reaction chip hangs off the bottom of its bubble, half over it.
local REACT_H = 22
local REACT_OVERLAP = 8
local REACT_EXTRA = REACT_H - REACT_OVERLAP

-- Rendered text and measured geometry, keyed by the message table itself so it
-- is collected with the message.
local metrics = setmetatable({}, { __mode = "k" })
local metricsStamp = 0

function MessageList.InvalidateMetrics()
	metricsStamp = metricsStamp + 1
end

--------------------------------------------------------------------------------
-- Measurement
--------------------------------------------------------------------------------

-- One line set in the micro face, measured rather than assumed. A font's point
-- size is not the height of a line set in it -- it is smaller, by an amount that
-- varies with the face -- and both of the one-line elements in the thread, the
-- time marker and the receipt, are laid out from this number before either of
-- them exists as a frame.
local microLine, microLineStamp = 0, -1
local function microLineHeight()
	if microLineStamp ~= metricsStamp then
		local fs = Theme.Measure("MICRO")
		fs:SetWordWrap(false)
		fs:SetWidth(0)
		fs:SetText("Ag")
		microLine = fs:GetStringHeight() or Theme.FontSize("MICRO")
		microLineStamp = metricsStamp
	end
	return microLine
end

-- A centred time marker is its own line and nothing else: no pill, no rule, no
-- box. A pill around a date is a chip, and a chip is a thing you can press.
local function separatorHeight()
	return ceil(microLineHeight())
end

-- The receipt sets a word beside a mark, so it is as tall as the taller of them.
local function receiptHeight()
	return max(ceil(microLineHeight()), ns.SZ.STATUS_ICON)
end

-- `like` is the frame the bubble is drawn in, so the text is measured at its scale
-- (see Theme.Measure). `probe` is a bubble's own font string, for the one case
-- where the measurement turned out wrong: it is then measured again with the
-- string that is actually on screen, and the answer replaces the cached one.
-- The quote above an answer: a rule, whose words, and the words, inside the
-- bubble on a faint wash of the bubble's own text colour.
local QUOTE_BAR = 2
local QUOTE_PAD = ns.S.SM
local QUOTE_GAP = ns.S.SM
-- Between a group chat's sender line and what follows it.
local SENDER_GAP = 2

local function quoteMetrics(reply, maxContentW, like)
	local fs = Theme.Measure("SMALL", like)
	fs:SetWordWrap(false)
	fs:SetWidth(0)
	local label = (reply.n and reply.n ~= "" and (reply.n .. ": ") or "") .. Text.EscapeMarkup(reply.t)
	fs:SetText(label)
	local natural = fs:GetStringWidth() or 0
	local lineH = fs:GetStringHeight() or Theme.FontSize("SMALL")
	local inner = QUOTE_BAR + QUOTE_PAD * 2
	local width = min(maxContentW, natural + inner)
	return { label = label, width = width, textW = max(16, width - inner),
		height = lineH + ns.S.XS * 2, lineH = lineH }
end

-- The name over the first bubble of a run in a group chat, in their class
-- colour where that is known.
local function senderLine(msg)
	local sender = msg[ns.MSG_SENDER]
	if type(sender) ~= "string" then return nil end
	local color = Theme.ClassColor(ns.PlayerInfo.GetClass(sender), "bubbleIn")
		or Theme.Get("accent")
	return ns.Color.ToEscape(color) .. ns.Compat.ShortName(sender) .. "|r"
end

local function measure(msg, maxContentW, like, probe, withSender)
	local censored = msg[ns.MSG_CENSORED] == true
	-- A hidden message the client will still reveal says how, under the notice:
	-- one click on the bubble shows it. Asked only of hidden ones, which are
	-- rare, and part of the key, because a line ages out of the client's store
	-- and the offer has to go with it.
	local revealable = censored and ns.ConversationManager.CanReveal(msg) or false
	local scale = like and like:GetEffectiveScale() or 1
	local cached = metrics[msg]
	withSender = withSender and true or false
	if not probe and cached and cached.maxW == maxContentW and cached.stamp == metricsStamp
		and cached.censored == censored and cached.revealable == revealable
		and cached.scale == scale and cached.withSender == withSender then
		return cached
	end

	local raw = ns.ConversationManager.MessageText(msg)
	local processed = ns.URLs.Process(raw)
	processed = ns.Emoticons.Process(processed, Theme.FontSize("BODY"))
	if revealable then
		processed = processed .. "\n" .. ns.Color.ToEscape(Theme.Get("link"))
			.. L["Click to show"] .. "|r"
	end
	-- The speaker's name in a group chat is a line of its own, smaller and
	-- strong, above the quote and the words: first who, then what about, then
	-- what they said.
	local name = withSender and senderLine(msg) or nil
	local nameW, senderH = 0, 0
	if name then
		local nfs = Theme.Measure("SMALL_STRONG", like)
		nfs:SetWordWrap(false)
		nfs:SetWidth(0)
		nfs:SetText(name)
		nameW = nfs:GetStringWidth() or 0
		senderH = (nfs:GetStringHeight() or Theme.FontSize("SMALL")) + SENDER_GAP
	end

	local fs = probe or Theme.Measure("BODY", like)
	fs:SetWordWrap(true)
	if fs.SetNonSpaceWrap then fs:SetNonSpaceWrap(true) end
	fs:SetWidth(0)
	-- A bubble's string has its height fixed; unfixed, the height reported is the
	-- text's own.
	if probe then fs:SetHeight(0) end
	fs:SetText(processed)
	local natural = fs:GetStringWidth() or 0

	-- One shape. A bubble is its text and the padding around it, and nothing
	-- else is tucked inside it -- which is the whole of the change from a
	-- WhatsApp thread to a Messages one. The time moved to a marker above the
	-- group, the delivery state to a line under the newest message, and what is
	-- left is the sentence somebody wrote.
	local contentW = min(maxContentW, max(16, natural))
	-- The extra pixel is for the exact-fit case: a font string set to precisely
	-- its own measured width will occasionally wrap its last word.
	fs:SetWidth(contentW + (natural <= contentW and 1 or 0))
	local textH = fs:GetStringHeight() or Theme.FontSize("BODY")

	-- An answer is as wide as the wider of its words and its quote, and taller
	-- by the quote and the gap under it.
	local reply = ns.ConversationManager.ReplyOf(msg)
	local quote = reply and quoteMetrics(reply, maxContentW, like) or nil
	local quoteH = 0
	if quote then
		contentW = max(contentW, quote.width)
		quoteH = quote.height + QUOTE_GAP
	end
	if name then contentW = max(contentW, min(maxContentW, ceil(nameW))) end

	cached = {
		text = processed,
		maxW = maxContentW,
		stamp = metricsStamp,
		-- Part of the key: a message the player has just revealed is a different
		-- length from the placeholder that stood in for it.
		censored = censored,
		revealable = revealable,
		scale = scale,
		withSender = withSender,
		healed = probe ~= nil,
		contentW = contentW,
		textH = textH,
		quote = quote,
		quoteH = quoteH,
		sender = name,
		senderH = senderH,
		bubbleW = contentW + ns.SZ.BUBBLE_PAD_X * 2,
		bubbleH = textH + quoteH + senderH + ns.SZ.BUBBLE_PAD_Y * 2,
	}
	metrics[msg] = cached
	return cached
end

--------------------------------------------------------------------------------
-- Element pools
--------------------------------------------------------------------------------

-- "Today 9:41", centred, in the middle of the thread with air above and below
-- it and nothing drawn around it.
--
-- Not a pill and not a rule with a word in a gap in it. A pill is a chip and a
-- chip is something you can press; a rule is a document divider. This is a line
-- of small grey text that says when the conversation picked up again, which is
-- what it is and all it is.
--
-- Two strings rather than one. Messages sets the day in semibold and the time
-- in regular beside it, and the game ships no semibold face for most of the
-- fonts a player can pick -- so the day carries the brighter of the two quiet
-- greys and the time carries the quieter one. Same read, available typography.
local function createSeparator(list)
	local f = CreateFrame("Frame", nil, list.content)
	f.day = W.Text(f, "MICRO_STRONG", "textSecondary")
	f.day:ClearAllPoints()
	f.day:SetJustifyH("LEFT")
	f.day:SetWordWrap(false)
	f.clock = W.Text(f, "MICRO", "textMuted")
	f.clock:ClearAllPoints()
	f.clock:SetJustifyH("LEFT")
	f.clock:SetWordWrap(false)
	-- A soft chip behind it, wider than the words by a margin on each side. A
	-- texture of the marker's own frame, so it is drawn under its text and not
	-- over it, whatever the frame levels are.
	f.pill = Draw.NewRounded(f, "BACKGROUND", 0)
	f.pill:SetRadius(ns.R.PILL)
	-- Outward on all four sides. The top and bottom were positive, which shrinks,
	-- so the chip came out shorter than the line of text printed on it.
	f.pill:SetInsets(-ns.S.MD, -ns.S.MD, -ns.S.XS, -ns.S.XS)
	return f
end

-- "New messages" across the thread, with a rule either side of the words. The
-- one element in the thread drawn in the accent: it is the place to start
-- reading, and it is gone once the player has answered.
local function createUnreadLine(list)
	local f = CreateFrame("Frame", nil, list.content)
	f.label = W.Text(f, "MICRO_STRONG", "accent")
	f.label:ClearAllPoints()
	f.label:SetPoint("CENTER", f, "CENTER", 0, 0)
	f.label:SetWordWrap(false)
	f.left = Draw.Hairline(f, "ARTWORK")
	f.right = Draw.Hairline(f, "ARTWORK")
	return f
end

-- "Delivered", under the newest message you sent, right aligned to its edge.
local function createReceipt(list)
	local f = CreateFrame("Frame", nil, list.content)
	f.mark = f:CreateTexture(nil, "ARTWORK")
	f.mark:SetSize(ns.SZ.STATUS_ICON, ns.SZ.STATUS_ICON)
	f.mark:SetPoint("LEFT", f, "LEFT", 0, 0)
	f.label = W.Text(f, "MICRO", "textMuted")
	f.label:ClearAllPoints()
	f.label:SetPoint("LEFT", f.mark, "RIGHT", ns.SZ.RECEIPT_ICON_GAP, 0)
	f.label:SetJustifyH("LEFT")
	f.label:SetWordWrap(false)

	-- "Send again", beside "Not delivered". In words, because a mark alone does not
	-- say that it can be clicked; the row is short, so the target reaches past it.
	f.action = CreateFrame("Frame", nil, f)
	f.action.label = W.Text(f.action, "MICRO", "accent")
	f.action.label:ClearAllPoints()
	f.action.label:SetPoint("LEFT", f.action, "LEFT", 0, 0)
	f.action.label:SetWordWrap(false)
	W.MakeInteractive(f.action, function(state)
		W.SetTextRole(f.action.label,
			(state == "hover" or state == "pressed") and "accentHover" or "accent")
	end)
	f.action:SetHitRectInsets(-ns.S.XS, -ns.S.XS, -ns.S.XS, -ns.S.XS)
	f.action:HookScript("OnMouseUp", function(self, button)
		if button ~= "LeftButton" or not self:IsMouseOver() or not f.entry then return end
		local conv = list.conv
		list:ResendMessage(conv and conv.messages[f.entry.index])
	end)
	f.action:Hide()
	return f
end

local function createBubble(list)
	local f = CreateFrame("Frame", nil, list.content)
	f.surface = W.Surface(f, { color = "bubbleIn", radius = ns.R.LG })
	f.text = W.Text(f, "BODY", "bubbleInText")
	f.text:ClearAllPoints()
	f.text:SetPoint("TOPLEFT", f, "TOPLEFT", ns.SZ.BUBBLE_PAD_X, -ns.SZ.BUBBLE_PAD_Y)
	f.text:SetJustifyV("TOP")
	f.text:SetWordWrap(true)
	if f.text.SetNonSpaceWrap then f.text:SetNonSpaceWrap(true) end
	f.text:SetSpacing(ns.LINE_SPACING)

	-- Who said it, in a group chat. Coloured by the escape in its text.
	f.sender = W.Text(f, "SMALL_STRONG", "textPrimary")
	f.sender:ClearAllPoints()
	f.sender:SetPoint("TOPLEFT", f, "TOPLEFT", ns.SZ.BUBBLE_PAD_X, -ns.SZ.BUBBLE_PAD_Y)
	f.sender:SetJustifyH("LEFT")
	f.sender:SetWordWrap(false)
	f.sender:Hide()

	-- The quote above an answer. Drawn on textures of its own frame, under its
	-- words.
	f.quote = CreateFrame("Frame", nil, f)
	f.quote:SetPoint("TOPLEFT", f, "TOPLEFT", ns.SZ.BUBBLE_PAD_X, -ns.SZ.BUBBLE_PAD_Y)
	f.quote.wash = Draw.NewRounded(f.quote, "BORDER", 0)
	f.quote.wash:SetRadius(ns.R.SM)
	f.quote.bar = f.quote:CreateTexture(nil, "ARTWORK")
	f.quote.bar:SetWidth(QUOTE_BAR)
	f.quote.bar:SetPoint("TOPLEFT", f.quote, "TOPLEFT", 0, 0)
	f.quote.bar:SetPoint("BOTTOMLEFT", f.quote, "BOTTOMLEFT", 0, 0)
	f.quote.text = W.Text(f.quote, "SMALL", "textSecondary")
	f.quote.text:ClearAllPoints()
	f.quote.text:SetPoint("LEFT", f.quote.bar, "RIGHT", QUOTE_PAD, 0)
	f.quote.text:SetWordWrap(false)
	f.quote:Hide()

	-- Reactions: a small chip on the bubble's lower edge holding one emoji for
	-- each side that reacted.
	f.react = CreateFrame("Frame", nil, f)
	f.react:SetHeight(REACT_H)
	f.react:SetFrameLevel(f:GetFrameLevel() + 4)
	f.react.surface = W.Surface(f.react, { color = "bg2", border = "bg0", borderWidth = 2,
		radius = ns.R.PILL })
	f.react.label = W.Text(f.react, "SMALL", "textPrimary")
	f.react.label:ClearAllPoints()
	f.react.label:SetPoint("CENTER", f.react, "CENTER", 0, 0)
	f.react.label:SetWordWrap(false)
	f.react:Hide()

	f.avatar = ns.Avatar.New(f, AVATAR)
	f.avatar:SetPoint("TOPRIGHT", f, "TOPLEFT", -AVATAR_GAP, 0)
	f.avatar:Hide()

	-- The time a single message was said, on hover, outside the bubble. With the
	-- markers switched off it is the only way left to find out, and it is what
	-- the drag-left gesture shows in Messages.
	f.stamp = W.Text(f, "MICRO", "textMuted")
	f.stamp:SetJustifyH("RIGHT")
	f.stamp:SetWordWrap(false)
	f.stamp:Hide()

	-- The mark beside a message that did not go. Outside the bubble: nothing is
	-- tucked inside one any more. It is also how to try again, and pointing at it
	-- turns it into the arrow that says so.
	f.retry = ns.Button.Icon(f, {
		icon = "failed", variant = "danger",
		size = ns.SZ.ICON_BTN_SM, glyph = ns.SZ.STATUS_ICON,
		onClick = function() list:ResendMessage(f.msg) end,
	})
	f.retry:HookScript("OnEnter", function(self) self:SetIcon("resend") end)
	f.retry:HookScript("OnLeave", function(self) self:SetIcon("failed") end)
	f.retry:SetPoint("RIGHT", f, "LEFT",
		-(ns.S.SM - (ns.SZ.ICON_BTN_SM - ns.SZ.STATUS_ICON) / 2), 0)
	f.retry:Hide()

	f:EnableMouse(true)
	ns.Compat.SetHyperlinksEnabled(f, true)

	f:SetScript("OnHyperlinkClick", function(_, link, linkText, button)
		list:HandleLink(link, linkText, button)
	end)
	f:SetScript("OnHyperlinkEnter", function(self, link)
		list:HandleLinkEnter(self, link)
	end)
	f:SetScript("OnHyperlinkLeave", function()
		list:HandleLinkLeave()
	end)
	f:SetScript("OnEnter", function(self)
		if self.showStamp then
			self.stamp:Show()
			Anim.FadeIn(self.stamp, Theme.Duration("FAST"))
		end
		-- Why a message did not go. A bubble is not built on MakeInteractive, so it
		-- has to ask for its own tooltip; set and never shown, it said nothing.
		if self.__wtwTooltip then
			self.__wtwHover = true
			ns.Tooltip.Schedule(self, self.__wtwTooltip)
		end
	end)
	f:SetScript("OnLeave", function(self)
		if self.showStamp then Anim.FadeOut(self.stamp, Theme.Duration("FAST")) end
		if self.__wtwTooltip then
			self.__wtwHover = nil
			ns.Tooltip.Cancel(self)
		end
	end)
	f:SetScript("OnMouseUp", function(self, button)
		if button == "RightButton" then
			list:OpenMessageMenu(self)
		elseif button == "LeftButton" and self.msg
			and ns.ConversationManager.CanReveal(self.msg) then
			list:RevealMessage(self.msg)
		end
	end)
	return f
end

local function resetElement(_, f)
	f:Hide()
	f:ClearAllPoints()
	-- A bubble can be recycled while it is still arriving. Left at the alpha the
	-- entrance had reached, the next message drawn in it would be half there.
	if f.__wtwGrow then f.__wtwGrow:Stop() end
	f:SetAlpha(1)
	if f.avatar then f.avatar:Hide() end
	if f.retry then f.retry:Hide() end
	if f.stamp then f.stamp:Hide() end
	if f.mark then f.mark:Hide() end
	if f.action then f.action:Hide() end
	-- Drop every reference: a pooled bubble holding the last pointer to a
	-- message would keep it alive after the thread was cleared.
	f.entry = nil
	f.msg = nil
	f.showStamp = nil
	f.__wtwTooltip = nil
	f.__wtwHover = nil
end

--------------------------------------------------------------------------------
-- Construction
--------------------------------------------------------------------------------

local ML = {}

function MessageList.New(parent)
	local list = ns.Scroll.New(parent, { barInset = ns.S.SM })
	for k, v in pairs(ML) do list[k] = v end

	list.content = list.viewport
	list.layout = {}
	list.totalHeight = 0
	list.pendingNew = 0

	list.sepPool = Pool.New(function() return createSeparator(list) end, resetElement, "list.separator")
	list.bubblePool = Pool.New(function() return createBubble(list) end, resetElement, "list.bubble")
	list.receiptPool = Pool.New(function() return createReceipt(list) end, resetElement, "list.receipt")
	list.unreadPool = Pool.New(function() return createUnreadLine(list) end, resetElement, "list.unread")
	list.pools = { list.sepPool, list.unreadPool, list.bubblePool, list.receiptPool }
	list.visible = {}

	list.OnScrollChanged = function(self)
		self:UpdateVisible()
		if self:IsAtBottom(6) and self.pendingNew > 0 then
			self:ClearPending()
		end
		self:UpdateJump()
	end

	-- Empty state
	list.empty = CreateFrame("Frame", nil, list.viewport)
	list.empty:SetPoint("TOPLEFT")
	list.empty:SetPoint("BOTTOMRIGHT")
	list.empty:Hide()
	list.emptyMark = W.EmptyMark(list.empty, "chat", ns.SZ.EMPTY_MARK_SM, ns.SZ.EMPTY_ICON_SM)
	list.emptyMark:SetPoint("CENTER", list.empty, "CENTER", 0, ns.S.HUGE)
	list.emptyIcon = list.emptyMark.icon
	list.emptyTitle = W.Text(list.empty, "DISPLAY_STRONG", "textPrimary")
	list.emptyTitle:SetPoint("TOP", list.emptyMark, "BOTTOM", 0, -ns.S.LG)
	list.emptyTitle:SetJustifyH("CENTER")
	list.emptyTitle:SetWidth(320)
	list.emptyBody = W.Text(list.empty, "SMALL", "textMuted")
	W.SetLineSpacing(list.emptyBody, ns.CAPTION_SPACING)
	list.emptyBody:SetPoint("TOP", list.emptyTitle, "BOTTOM", 0, -ns.S.SM)
	list.emptyBody:SetJustifyH("CENTER")
	list.emptyBody:SetWidth(320)

	-- "N new messages" pill
	list.pill = ns.Button.Text(list, {
		text = "", variant = "primary", height = 28, radius = ns.R.PILL,
		icon = "down", glyph = ns.SZ.ICON_GLYPH_SM, minWidth = 120,
		onClick = function() list:ScrollToBottom(true) list:ClearPending() end,
	})
	list.pill:SetPoint("BOTTOM", list, "BOTTOM", 0, ns.S.MD)
	-- It is a child of the list and the bubbles are children of the viewport, one
	-- level deeper, so a long message drew over it and took its clicks.
	list.pill:SetFrameLevel((list.viewport:GetFrameLevel() or 1) + 10)
	list.pill:Hide()

	-- The way back down from far up the thread, when nothing new is waiting there
	-- (the pill says so when something is). On the outgoing column's edge, where
	-- the newest messages end.
	list.jump = ns.Button.Icon(list, {
		icon = "down", variant = "subtle", radius = ns.R.PILL,
		size = ns.SZ.ICON_BTN, glyph = ns.SZ.ICON_GLYPH_SM,
		tooltip = L["Jump to latest"],
		onClick = function() list:ScrollToBottom(true) end,
	})
	list.jump:SetPoint("BOTTOMRIGHT", list, "BOTTOMRIGHT",
		-(ns.SZ.LIST_PAD_X + ns.SZ.SCROLLBAR_HIT), ns.S.MD)
	list.jump:SetFrameLevel((list.viewport:GetFrameLevel() or 1) + 10)
	list.jump:Hide()

	list:HookScript("OnSizeChanged", function()
		list:ScheduleRebuild()
	end)
	-- A window opening is when a face is most likely to have been drawn for the
	-- first time, so it is checked again a moment later.
	list:HookScript("OnShow", function()
		Anim.After(0.25, Theme.CheckFontMetrics)
	end)

	list:UpdateEmptyState()
	return list
end

--------------------------------------------------------------------------------
-- Layout construction
--------------------------------------------------------------------------------

function ML:MaxBubbleWidth()
	local width = (self.viewport:GetWidth() or 400)
	local available = width - ns.SZ.LIST_PAD_X * 2 - AVATAR - AVATAR_GAP - ns.SZ.SCROLLBAR_HIT
	local cap = min(available, ns.SZ.BUBBLE_MAX_ABS,
		width * (ns.SZ.BUBBLE_MAX_PCT or 0.66))
	return max(80, cap)
end

local function startsNewGroup(prev, msg)
	if not prev then return true end
	if not ns.Setting("appearance.grouping") then return true end
	if prev[MSG_DIR] ~= msg[MSG_DIR] then return true end
	-- In a group chat, a different person is a different run.
	if prev[ns.MSG_SENDER] ~= msg[ns.MSG_SENDER] then return true end
	if prev[MSG_KIND] ~= msg[MSG_KIND] then return true end
	if (msg[MSG_TS] or 0) - (prev[MSG_TS] or 0) > ns.GROUP_WINDOW then return true end
	return false
end

-- What a time marker above `msg` would be able to say, given the two timestamp
-- settings. Both of them mean exactly what their labels say and neither is a
-- proxy for the other: "show timestamps" puts a clock in the thread, "show date
-- separators" puts a day in it, and a marker is only worth a line when at least
-- one of them has something to contribute.
local function stampParts(prev, msg)
	local ap = ns.Setting("appearance")
	local newDay = not prev or not Format.IsSameDay(prev[MSG_TS] or 0, msg[MSG_TS] or 0)
	-- Long enough since the last message that the conversation reads as having
	-- been picked up again rather than continued.
	local resumed = newDay or
		((msg[MSG_TS] or 0) - (prev[MSG_TS] or 0)) > ns.STAMP_WINDOW
	local wantsDay = newDay and ap.dateSeparators == true
	local wantsClock = resumed and ap.timestamps == true
	return newDay, (wantsDay or wantsClock), wantsDay, wantsClock
end

-- Appends the elements for message `index` to the layout array.
function ML:AppendEntries(index, maxContentW)
	local conv = self.conv
	local messages = conv.messages
	local msg = messages[index]
	if not msg then return end
	local prev = messages[index - 1]
	local layout = self.layout

	-- The receipt always trails the thread, so it is lifted off the end before
	-- anything is appended under it and put back afterwards. Appending a message
	-- underneath it and leaving it where it was would have it describing a
	-- message it is no longer beside.
	self:DropReceipt()

	-- The first message the player had not seen starts a run of its own, under
	-- the line that says so: a group carried across that line would have its
	-- avatar on one side of it and its tail on the other.
	local unreadStart = self.unreadMsg ~= nil and msg == self.unreadMsg
	local newGroup = startsNewGroup(prev, msg) or unreadStart
	local newDay, wantsSep, wantsDay, wantsClock = stampParts(prev, msg)

	local y = self.totalHeight
	if #layout == 0 then
		y = ns.SZ.LIST_PAD_Y
	elseif wantsSep or unreadStart then
		y = y + Theme.MessageSpacing(ns.SZ.MSG_GAP_DATE)
	elseif newGroup then
		y = y + Theme.MessageSpacing(ns.SZ.MSG_GAP_GROUP)
	else
		y = y + ns.SZ.MSG_GAP_TIGHT
	end

	if wantsSep then
		local h = separatorHeight()
		layout[#layout + 1] = {
			kind = "sep", y = y, h = h, ts = msg[MSG_TS],
			withDay = wantsDay, withClock = wantsClock,
		}
		y = y + h + Theme.MessageSpacing(ns.S.MD)
	end

	if unreadStart then
		local h = separatorHeight()
		local line = { kind = "unread", y = y, h = h }
		layout[#layout + 1] = line
		self.unreadEntry = line
		y = y + h + Theme.MessageSpacing(ns.S.MD)
	end

	-- A bubble learns it was the last of its group from the one after it, so the
	-- previous entry is corrected here rather than guessed at. Until the next
	-- message arrives, the newest bubble is the end of its group -- which is
	-- true, and stops being true at the moment the correction is made.
	local previousBubble = self.lastBubbleEntry
	if previousBubble then
		previousBubble.groupEnd = newGroup or wantsSep or newDay or unreadStart
	end

	-- Somebody else's first message in a run, in a group chat, carries their name.
	local withSender = conv.isGroup and msg[MSG_DIR] == ns.DIR_IN and newGroup
		and type(msg[ns.MSG_SENDER]) == "string" or false
	local m = measure(msg, maxContentW, self.viewport, nil, withSender)
	local react = ns.ConversationManager.ReactionsOf(msg) ~= nil
	local entry = {
		kind = "bubble", y = y, h = m.bubbleH, index = index,
		dir = msg[MSG_DIR], groupStart = newGroup, groupEnd = true, react = react,
		withSender = withSender,
	}
	layout[#layout + 1] = entry
	self.lastBubbleEntry = entry
	-- Room under the bubble for the half of its reaction chip that hangs below.
	self.totalHeight = y + m.bubbleH + (react and REACT_EXTRA or 0)

	self:AppendReceipt()
end

--------------------------------------------------------------------------------
-- The receipt
--------------------------------------------------------------------------------

-- Messages names the delivery state once, under the newest message you sent,
-- rather than marking every bubble. That reads better, and it is also the more
-- honest of the two: anything further back was either answered -- which is proof
-- it arrived -- or is still the last thing anybody said, in which case it is the
-- one this line is about.
--
-- A message that actually failed keeps its own mark for as long as it is in the
-- thread; see RenderBubble. This line is about the newest one only.
function ML:DropReceipt()
	local layout = self.layout
	if layout[#layout] and layout[#layout].kind == "receipt" then
		layout[#layout] = nil
		self.totalHeight = self.heightBeforeReceipt or self.totalHeight
	end
	self.receiptEntry = nil
end

function ML:AppendReceipt()
	self.heightBeforeReceipt = self.totalHeight
	self.receiptEntry = nil
	if not ns.Setting("messages.deliveryStatus") then return end

	local entry = self.lastBubbleEntry
	if not entry or entry.dir ~= ns.DIR_OUT then return end
	local conv = self.conv
	local msg = conv and conv.messages[entry.index]
	local status = msg and msg[MSG_STATUS]
	if not status or not RECEIPT[status] then return end
	-- Delivered, and read since.
	if (status == ns.SEND_OK or status == ns.SEND_SENT) and conv.seenAt
		and conv.seenAt >= (msg[MSG_TS] or 0) then
		status = "seen"
	end

	local y = self.totalHeight + ns.SZ.RECEIPT_GAP
	local h = receiptHeight()
	local receipt = {
		kind = "receipt", y = y, h = h, index = entry.index,
		dir = ns.DIR_OUT, status = status,
	}
	self.layout[#self.layout + 1] = receipt
	self.receiptEntry = receipt
	self.totalHeight = y + h
end

function ML:Rebuild(keepPosition)
	local previousOffset = self:GetOffset()
	local wasAtBottom = self:IsAtBottom(6)

	wipe(self.layout)
	self.totalHeight = 0
	self.lastBubbleEntry = nil
	self.receiptEntry = nil
	self.unreadEntry = nil
	self.heightBeforeReceipt = nil
	self.rangeFirst, self.rangeLast = nil, nil

	local conv = self.conv
	if conv then
		local maxContentW = self:MaxBubbleWidth() - ns.SZ.BUBBLE_PAD_X * 2
		self.maxContentW = maxContentW
		local messages = conv.messages
		for i = 1, #messages do
			self:AppendEntries(i, maxContentW)
		end
	end

	self:SetContentHeight(self.totalHeight + ns.SZ.LIST_PAD_Y, false)
	self:UpdateEmptyState()

	if wasAtBottom or not keepPosition then
		self:ScrollToBottom(false)
	else
		self:SetOffset(previousOffset, false)
	end
	self:UpdateVisible()
end

function ML:ScheduleRebuild()
	if self.rebuildScheduled then return end
	self.rebuildScheduled = true
	Anim.After(0.02, function()
		self.rebuildScheduled = false
		if not self:IsVisible() then return end
		local width = self.viewport:GetWidth() or 0
		if abs(width - (self.lastWidth or 0)) < 0.5 and not self.forceRebuild then
			self:UpdateVisible()
			return
		end
		self.lastWidth = width
		self.forceRebuild = false
		self:Rebuild(true)
	end)
end

--------------------------------------------------------------------------------
-- Rendering
--------------------------------------------------------------------------------

-- Scroll offset with the short-conversation push-down folded in.
function ML:ContentShift()
	return self:GetOffset() - (self.pushDown or 0)
end

-- Anchoring is identical for all three element kinds, which is what lets a
-- scroll that does not change the visible range skip re-rendering entirely and
-- just move what is already there. The receipt carries the outgoing direction
-- so that it lands on the same right edge as the bubble it speaks for.
function ML:PositionElement(f, entry)
	-- `lift` is a message still rising into place; see PlayEntrance.
	local top = entry.y + (entry.lift or 0) - self:ContentShift()
	local pad = ns.SZ.LIST_PAD_X
	f:ClearAllPoints()
	if entry.kind == "sep" or entry.kind == "unread" then
		f:SetPoint("TOP", self.content, "TOP", -ns.SZ.SCROLLBAR_HIT / 2, -top)
	elseif entry.dir == ns.DIR_OUT then
		f:SetPoint("TOPRIGHT", self.content, "TOPRIGHT", -(pad + ns.SZ.SCROLLBAR_HIT), -top)
	else
		f:SetPoint("TOPLEFT", self.content, "TOPLEFT", pad + AVATAR + AVATAR_GAP, -top)
	end
end

function ML:RepositionVisible()
	local pools = self.pools
	for i = 1, #pools do
		for f in pools[i]:EnumerateActive() do
			if f.entry then self:PositionElement(f, f.entry) end
		end
	end
end

-- A message arriving: it fades in as it rises the last few pixels into place,
-- and at the Fancy level its bubble also grows out of the corner it is anchored
-- to. Reduced keeps the fade and drops the movement, as it does everywhere.
--
-- Driven per entry rather than per frame: the frame a message is drawn in can
-- be handed to another one mid-flight, and a frame that is no longer this
-- message's is left alone from then on.
function ML:PlayEntrance(f, entry)
	if not Theme.AnimationsEnabled() then return end
	local level = ns.Setting("animations.level")
	local rise = level ~= "reduced" and ENTER_RISE or 0
	local duration = Theme.Duration("SLOW")
	f:SetAlpha(0)
	entry.lift = rise
	self:PositionElement(f, entry)
	Anim.To(entry, duration, 0, 1, function(v)
		if f.entry ~= entry then
			entry.lift = nil
			return
		end
		entry.lift = rise > 0 and rise * (1 - v) or nil
		if v >= 1 then entry.lift = nil end
		f:SetAlpha(v)
		self:PositionElement(f, entry)
	end, { ease = Anim.Ease.outCubic })
	if Theme.IsFancy() then
		Anim.Grow(f, ENTER_SCALE,
			entry.dir == ns.DIR_OUT and "BOTTOMRIGHT" or "BOTTOMLEFT", duration)
	end
end

local function bubbleColors(dir)
	if dir == ns.DIR_OUT then
		return "bubbleOut", "bubbleOutText"
	end
	return "bubbleIn", "bubbleInText"
end

-- The day and the time are read at render time, not stored on the entry: a
-- thread left open across midnight would otherwise still be saying "Today"
-- about yesterday.
function ML:RenderSeparator(entry)
	local f = self.sepPool:Acquire()
	f.entry = entry
	local day = entry.withDay and Format.DayLabel(entry.ts) or ""
	local clock = entry.withClock and Format.Clock(entry.ts) or ""

	f.day:SetFontObject(Theme.Font("MICRO_STRONG"))
	f.clock:SetFontObject(Theme.Font("MICRO"))
	f.day:SetText(day)
	f.clock:SetText(clock)
	local dayW = day ~= "" and (f.day:GetStringWidth() or 0) or 0
	local clockW = clock ~= "" and (f.clock:GetStringWidth() or 0) or 0
	local gap = (dayW > 0 and clockW > 0) and ns.SZ.SEP_WORD_GAP or 0

	f.day:ClearAllPoints()
	f.clock:ClearAllPoints()
	f.day:SetPoint("LEFT", f, "LEFT", 0, 0)
	if dayW > 0 then
		f.clock:SetPoint("LEFT", f.day, "RIGHT", gap, 0)
	else
		f.clock:SetPoint("LEFT", f, "LEFT", 0, 0)
	end
	f.day:SetShown(dayW > 0)
	f.clock:SetShown(clockW > 0)

	f:SetSize(max(16, dayW + gap + clockW), entry.h)
	local chip = Theme.Get("bg3")
	f.pill:SetColor(chip[1], chip[2], chip[3], 0.9 * (chip[4] or 1))
	f.pill:SetShown(dayW + clockW > 0)
	self:PositionElement(f, entry)
	f:Show()
	return f
end

function ML:RenderUnread(entry)
	local f = self.unreadPool:Acquire()
	f.entry = entry
	f.label:SetFontObject(Theme.Font("MICRO_STRONG"))
	f.label:SetText(L["New messages"])
	W.SetTextRole(f.label, "accent")

	-- The width of the thread, so the rules run from one side of it to the other.
	local width = max(80, (self.viewport:GetWidth() or 400)
		- ns.SZ.LIST_PAD_X * 2 - ns.SZ.SCROLLBAR_HIT)
	f:SetSize(width, entry.h)
	local px = ns.Pixel.Hairline(f)
	local c = Theme.Get("accent")
	f.left:ClearAllPoints()
	f.left:SetPoint("LEFT", f, "LEFT", 0, 0)
	f.left:SetPoint("RIGHT", f.label, "LEFT", -ns.S.SM, 0)
	f.left:SetHeight(px)
	f.right:ClearAllPoints()
	f.right:SetPoint("LEFT", f.label, "RIGHT", ns.S.SM, 0)
	f.right:SetPoint("RIGHT", f, "RIGHT", 0, 0)
	f.right:SetHeight(px)
	-- Quieter than the words: the rules only carry the line across.
	f.left:SetColorTexture(c[1], c[2], c[3], 0.45)
	f.right:SetColorTexture(c[1], c[2], c[3], 0.45)

	self:PositionElement(f, entry)
	f:Show()
	return f
end

function ML:RenderReceipt(entry)
	local spec = RECEIPT[entry.status]
	if not spec then return nil end
	local f = self.receiptPool:Acquire()
	f.entry = entry

	Draw.SetIcon(f.mark, spec.icon)
	f.mark:SetSize(ns.SZ.STATUS_ICON, ns.SZ.STATUS_ICON)
	local c = Theme.Get(spec.role)
	f.mark:SetVertexColor(c[1], c[2], c[3], spec.alpha)
	f.mark:Show()

	f.label:SetFontObject(Theme.Font("MICRO"))
	f.label:SetText(L[spec.label])
	W.SetTextRole(f.label, spec.role)
	f.label:SetAlpha(spec.alpha)

	local width = ns.SZ.STATUS_ICON + ns.SZ.RECEIPT_ICON_GAP
		+ (f.label:GetStringWidth() or 40)
	if entry.status == ns.SEND_FAILED then
		local action = f.action
		action.label:SetFontObject(Theme.Font("MICRO"))
		action.label:SetText(L["Send again"])
		local actionWidth = action.label:GetStringWidth() or 40
		action:SetSize(actionWidth, entry.h)
		action:ClearAllPoints()
		action:SetPoint("LEFT", f.label, "RIGHT", ns.S.SM, 0)
		action:Show()
		width = width + ns.S.SM + actionWidth
	end
	f:SetSize(width, entry.h)
	self:PositionElement(f, entry)
	f:Show()
	return f
end

-- `f` is given to draw a message again in the frame it already has -- its
-- delivery state changed -- so that a bubble still arriving keeps arriving
-- instead of being swapped for a fresh one at full strength.
function ML:RenderBubble(entry, f)
	local conv = self.conv
	local msg = conv.messages[entry.index]
	if not msg then
		if f then self.bubblePool:Release(f) end
		return nil
	end
	f = f or self.bubblePool:Acquire()
	f.entry = entry
	f.msg = msg

	local m = measure(msg, self.maxContentW, self.viewport, nil, entry.withSender)
	local fillRole, textRole = bubbleColors(entry.dir)
	local ap = ns.Setting("appearance")

	f:SetSize(m.bubbleW, m.bubbleH)
	-- Both dimensions, not just the width. An unsized font string reports
	-- whatever the engine last gave it, which makes every measurement taken
	-- against it a measurement of the previous message.
	f.text:SetWidth(m.contentW + 1)
	f.text:SetHeight(m.textH)
	f.text:SetText(m.text)
	f.text:SetFontObject(Theme.Font("BODY"))
	f.text:SetSpacing(ns.LINE_SPACING)
	f.text:ClearAllPoints()
	f.text:SetPoint("TOPLEFT", f, "TOPLEFT", ns.SZ.BUBBLE_PAD_X,
		-(ns.SZ.BUBBLE_PAD_Y + (m.senderH or 0) + (m.quoteH or 0)))
	f.quote:ClearAllPoints()
	f.quote:SetPoint("TOPLEFT", f, "TOPLEFT", ns.SZ.BUBBLE_PAD_X,
		-(ns.SZ.BUBBLE_PAD_Y + (m.senderH or 0)))
	if m.sender then
		f.sender:SetFontObject(Theme.Font("SMALL_STRONG"))
		f.sender:SetWidth(m.contentW + 1)
		f.sender:SetText(m.sender)
		f.sender:Show()
	else
		f.sender:Hide()
	end

	-- The last word on whether the text fits is the string on screen. A font that
	-- finished loading after the measurement, or anything else that makes the two
	-- disagree, shows up here as a cut-off line -- so the message is measured again
	-- with this string, and the thread laid out again around the new size. Once:
	-- a second disagreement would only repeat the first.
	if not m.healed and f.text.IsTruncated and f.text:IsTruncated() then
		m = measure(msg, self.maxContentW, self.viewport, f.text, entry.withSender)
		f:SetSize(m.bubbleW, m.bubbleH)
		f.text:SetWidth(m.contentW + 1)
		f.text:SetHeight(m.textH)
		f.text:SetText(m.text)
		self.forceRebuild = true
		self:ScheduleRebuild()
	end

	if ap.bubbles then
		f.surface:SetColorRole(fillRole)
		-- Yours fade from the accent's top to its bottom; theirs are flat.
		f.surface:SetGradientRole(entry.dir == ns.DIR_OUT and "bubbleOutTo" or nil)
		if self.flashIndex == entry.index then
			-- Search jump highlight: blend the bubble towards the accent so the
			-- match is obvious without moving anything.
			local blended = ns.Color.Mix(Theme.Get(fillRole), Theme.Get("accent"), 0.45)
			f.surface:SetColorOverride(blended[1], blended[2], blended[3], blended[4])
		else
			f.surface:SetColorOverride(nil)
		end
		f.surface:SetRadius(Theme.BubbleRadius())
		-- Grouping, the way every messenger draws it: the corners facing the
		-- group's spine are square in the middle of a run and round at its ends,
		-- so a stack of three bubbles reads as one block with a rounded top and
		-- a rounded bottom. The outer edge stays fully round throughout.
		--
		-- No tail. A drawn tail on every bubble is a cartoon speech balloon, and
		-- the corner tightening already says which side the message came from.
		local spineTop = not entry.groupStart
		local spineBottom = not entry.groupEnd
		if entry.dir == ns.DIR_OUT then
			f.surface:SetCorners(true, not spineTop, true, not spineBottom)
		else
			f.surface:SetCorners(not spineTop, true, not spineBottom, true)
		end
		f.surface:SetShown(true)
	else
		f.surface:SetShown(false)
	end
	W.SetTextRole(f.text, ap.bubbles and textRole or "textPrimary")

	local reactions = ns.ConversationManager.ReactionsOf(msg)
	if reactions then
		local size = REACT_H - 8
		local text = (reactions.t and Draw.EmojiMarkup(reactions.t, size) or "")
			.. (reactions.m and Draw.EmojiMarkup(reactions.m, size) or "")
		f.react.label:SetText(text)
		f.react:SetWidth(max(REACT_H, (f.react.label:GetStringWidth() or size) + ns.S.SM * 2))
		f.react:ClearAllPoints()
		if entry.dir == ns.DIR_OUT then
			f.react:SetPoint("TOPLEFT", f, "BOTTOMLEFT", ns.S.SM, REACT_OVERLAP)
		else
			f.react:SetPoint("TOPRIGHT", f, "BOTTOMRIGHT", -ns.S.SM, REACT_OVERLAP)
		end
		f.react.surface:ApplyTheme()
		f.react:Show()
	else
		f.react:Hide()
	end

	local quote = m.quote
	if quote then
		local role = ap.bubbles and textRole or "textPrimary"
		local tc = Theme.Get(role)
		f.quote:SetSize(quote.width, quote.height)
		f.quote.wash:SetColor(tc[1], tc[2], tc[3], 0.10)
		f.quote.wash:Layout()
		local bar = entry.dir == ns.DIR_OUT and ap.bubbles and tc or Theme.Get("accent")
		f.quote.bar:SetColorTexture(bar[1], bar[2], bar[3], 0.9)
		f.quote.text:SetFontObject(Theme.Font("SMALL"))
		W.SetTextRole(f.quote.text, role, 0.85)
		Text.Ellipsize(f.quote.text, quote.label, quote.textW)
		f.quote:Show()
	else
		f.quote:Hide()
	end

	self:PositionElement(f, entry)

	-- Avatar only on the first bubble of an incoming group.
	if entry.groupStart and entry.dir == ns.DIR_IN and ap.avatars then
		f.avatar:SetAvatarSize(AVATAR)
		f.avatar:SetSurfaceRole("bg2")
		-- In a group, the person who said it rather than the group.
		local sender = conv.isGroup and msg[ns.MSG_SENDER]
		if type(sender) == "string" then
			f.avatarPerson = f.avatarPerson or {}
			local p = f.avatarPerson
			p.id, p.name, p.class = sender, ns.Compat.ShortName(sender), ns.PlayerInfo.GetClass(sender)
			f.avatar:SetConversation(p)
		else
			f.avatar:SetConversation(conv)
		end
		f.avatar:Show()
	else
		f.avatar:Hide()
	end

	-- A message that did not go keeps a mark of its own for as long as it is in
	-- the thread, outside the bubble on the inner side. The receipt under the
	-- newest message only ever speaks for that one, so without this a failure
	-- four messages back would be silent.
	local status = msg[MSG_STATUS]
	local failed = entry.dir == ns.DIR_OUT and status == ns.SEND_FAILED
		and ns.Setting("messages.deliveryStatus") == true
	if failed then
		f.retry:SetIcon("failed")
		f.retry:Show()
		-- The server answers the same way for somebody offline as for a name that
		-- does not exist, so the tooltip cannot claim to know which of the two it is.
		local who = ns.ConversationManager.DisplayName(conv)
		local reason = conv.notFound
			and L["%s is offline, or no character has that name."]:format(who)
			or L["%s is not online"]:format(who)
		W.SetTooltip(f, L["Not delivered"], reason)
		W.SetTooltip(f.retry, L["Send again"], reason)
	else
		f.retry:Hide()
		W.SetTooltip(f, nil)
	end

	-- With the markers switched off, nothing in the thread says when anything
	-- was said, so the hover time is the only way left to find out. It hangs
	-- outside the bubble on the outer side -- and clear of the failure mark,
	-- which is already parked there.
	f.showStamp = ap.hoverTimestamp == true and ap.timestamps ~= true
	if f.showStamp then
		f.stamp:SetFontObject(Theme.Font("MICRO"))
		f.stamp:SetText(Format.Clock(msg[MSG_TS]))
		W.SetTextRole(f.stamp, "textMuted")
		f.stamp:ClearAllPoints()
		if entry.dir == ns.DIR_OUT then
			local clearance = failed and (ns.SZ.STATUS_ICON + ns.S.XS) or 0
			f.stamp:SetPoint("RIGHT", f, "LEFT", -(ns.S.SM + clearance), 0)
		else
			f.stamp:SetPoint("LEFT", f, "RIGHT", ns.S.SM, 0)
		end
		f.stamp:SetAlpha(0)
		f.stamp:Hide()
	else
		f.stamp:Hide()
	end

	f:Show()
	if entry.enter then
		entry.enter = nil
		self:PlayEntrance(f, entry)
	end
	return f
end

-- Binary search for the first element whose bottom is below the viewport top.
local function firstVisible(layout, top)
	local lo, hi, result = 1, #layout, #layout + 1
	while lo <= hi do
		local mid = floor((lo + hi) / 2)
		local entry = layout[mid]
		if entry.y + entry.h >= top then
			result = mid
			hi = mid - 1
		else
			lo = mid + 1
		end
	end
	return result
end

function ML:UpdateVisible()
	local layout = self.layout
	local pools = self.pools
	if not self.conv or #layout == 0 then
		for i = 1, #pools do pools[i]:ReleaseAll() end
		self.pushDown = 0
		self.rangeFirst, self.rangeLast = nil, nil
		return
	end

	local offset = self:GetOffset()
	local viewHeight = self:GetViewHeight()
	local previousPush = self.pushDown

	-- A conversation shorter than the canvas is pushed down so it rests on the
	-- composer. Text starting at the top of an empty canvas is the single most
	-- obvious "this is a list widget, not a chat" tell.
	self.pushDown = max(0, viewHeight - (self.totalHeight + ns.SZ.LIST_PAD_Y))
	if previousPush ~= self.pushDown then self.rangeFirst = nil end
	local top, bottom = offset - self.pushDown, offset + viewHeight - self.pushDown

	local first = firstVisible(layout, top)
	local last = first - 1
	while last + 1 <= #layout and layout[last + 1].y <= bottom do
		last = last + 1
	end

	-- Scrolling within the same set of elements only needs new anchors; the
	-- text, colours and measurements are already correct.
	-- `rangeStale` says an element in the range was replaced by another (the
	-- receipt, when a delivery state changes), so the same range still needs the
	-- walk below -- but not a repaint of everything else in it.
	local stale = self.rangeStale
	self.rangeStale = nil
	if first == self.rangeFirst and last == self.rangeLast and not stale then
		self:RepositionVisible()
		return
	end
	-- A range cleared by a caller is a request to paint everything again (a theme,
	-- a corner that changed, a search match lighting up). A range that merely
	-- moved, which is what scrolling does, keeps every element still in it and
	-- draws only the ones that came into view: cheaper, and a message that is
	-- still arriving is not cut off by the scroll that brings it into view.
	local repaint = self.rangeFirst == nil
	self.rangeFirst, self.rangeLast = first, last

	local keep
	if repaint then
		for i = 1, #pools do pools[i]:ReleaseAll() end
	else
		local wanted = Pool.GetTable()
		for i = first, last do wanted[layout[i]] = true end
		keep = Pool.GetTable()
		local drop = Pool.GetTable()
		for p = 1, #pools do
			for f in pools[p]:EnumerateActive() do
				if f.entry and wanted[f.entry] and not keep[f.entry] then
					keep[f.entry] = f
				else
					drop[#drop + 1] = f
				end
			end
			-- Released after the walk: a pool's active set is the table being walked.
			for i = #drop, 1, -1 do
				pools[p]:Release(drop[i])
				drop[i] = nil
			end
		end
		Pool.ReleaseTable(wanted)
		Pool.ReleaseTable(drop)
	end

	for i = first, last do
		local entry = layout[i]
		local existing = keep and keep[entry]
		if existing then
			self:PositionElement(existing, entry)
		elseif entry.kind == "sep" then
			self:RenderSeparator(entry)
		elseif entry.kind == "unread" then
			self:RenderUnread(entry)
		elseif entry.kind == "receipt" then
			self:RenderReceipt(entry)
		else
			self:RenderBubble(entry)
		end
	end
	if keep then Pool.ReleaseTable(keep) end
end

--------------------------------------------------------------------------------
-- Conversation binding
--------------------------------------------------------------------------------

function ML:SetConversation(conv)
	if self.conv == conv then
		self:UpdateEmptyState()
		return
	end
	self.conv = conv
	self.pendingNew = 0
	self.pill:Hide()
	-- An index into the thread that was showing.
	self.flashIndex = nil
	self.flashToken = (self.flashToken or 0) + 1
	self.lastWidth = self.viewport:GetWidth()
	self.unreadMsg = ns.ConversationManager.TakeUnreadMarker(conv)
	self:Rebuild(false)
	self:ScrollToBottom(false)
	self:ScrollToUnread()
	self:UpdateJump()
end

-- Opened on a thread with more unread than fits on screen, it starts at the line
-- rather than at the bottom: the first of them is where reading starts. A little
-- of what came before stays in view above it, for context.
function ML:ScrollToUnread()
	local line = self.unreadEntry
	if not line then return end
	local top = line.y - ns.S.XL
	if top < self:GetOffset() then self:SetOffset(top, false) end
end

-- The thread was marked read while it was already open here: the window came
-- back with it selected. The line goes in where the unread run began.
function ML:ShowUnreadMarker()
	local conv = self.conv
	if not conv or not conv.unreadMarker then return end
	self.unreadMsg = ns.ConversationManager.TakeUnreadMarker(conv)
	if not self.unreadMsg then return end
	self:Rebuild(true)
	self:ScrollToUnread()
end

function ML:UpdateEmptyState()
	local conv = self.conv
	local hasMessages = conv and #conv.messages > 0
	self.empty:SetShown(not hasMessages)
	if hasMessages then return end
	if not conv then
		self.emptyTitle:SetText(L["Pick a conversation"])
		self.emptyBody:SetText(L["Your whispers are kept here, one thread per player."])
	elseif ns.Setting("history.retention") == "off" then
		self.emptyTitle:SetText(L["History is off"])
		self.emptyBody:SetText(L["Enable it in Settings > History to keep messages."])
	else
		self.emptyTitle:SetText(L["Start the conversation"])
		self.emptyBody:SetText(L["Say hi to %s."]:format(
			ns.ConversationManager.DisplayName(conv)))
	end
end

-- Incremental append: one message costs one layout entry, not a full rebuild.
function ML:OnMessageAdded(conv, msg, index)
	if conv ~= self.conv then return end
	Theme.CheckFontMetrics()
	local outgoing = msg ~= nil and msg[MSG_DIR] == ns.DIR_OUT
	-- What the player just said is where they are looking, wherever in the thread
	-- they had scrolled to: it is not a new message for them to be told about.
	local follow = self:IsAtBottom(8) or outgoing
	-- A layout entry is a position in the thread. A long thread is cut back from
	-- the front now and then as a message arrives, and then every position moved.
	local last = self.lastBubbleEntry
	local moved = (last and last.index or 0) ~= index - 1
	if (outgoing and self.unreadMsg) or moved then
		-- They answered, so everything above the answer has been read. The rebuild
		-- that takes the line out already has this message in it.
		if outgoing then self.unreadMsg = nil end
		self:Rebuild(true)
	else
		self:AppendEntries(index, self.maxContentW or (self:MaxBubbleWidth() - ns.SZ.BUBBLE_PAD_X * 2))
		self:SetContentHeight(self.totalHeight + ns.SZ.LIST_PAD_Y, false)
	end
	-- It arrives rather than appears -- when it lands where the player is looking.
	-- One that came in while they were reading further up is simply there when
	-- they get down to it.
	local entry = self.lastBubbleEntry
	if follow and entry and entry.index == index then entry.enter = true end
	self:UpdateEmptyState()

	-- The bubble before this one may have just stopped being the end of its
	-- group, which changes two of its corners. It is very likely on screen.
	self.rangeFirst, self.rangeLast = nil, nil

	if follow then
		self:ScrollToBottom(Theme.AnimationsEnabled())
		self:ClearPending()
	else
		self.pendingNew = self.pendingNew + 1
		self:UpdatePill()
	end
	self.rangeFirst, self.rangeLast = nil, nil
	self:UpdateVisible()
	self:UpdateJump()
end

function ML:OnMessageUpdated(conv, msg)
	if conv ~= self.conv then return end

	-- A reaction arriving or going changes the room under its bubble, and
	-- everything below moves: that is a new layout, not a repaint.
	local messages = conv.messages
	local react = ns.ConversationManager.ReactionsOf(msg) ~= nil
	for i = #self.layout, 1, -1 do
		local e = self.layout[i]
		if e.kind == "bubble" and messages[e.index] == msg then
			if (e.react or false) ~= react then
				self:Rebuild(true)
				return
			end
			break
		end
	end

	-- A delivery state changing on the newest message is a change to the line
	-- under it as well as to the bubble, and the line can appear or disappear --
	-- so the tail of the layout is rebuilt rather than patched.
	local messages = conv.messages
	if messages[#messages] == msg and msg[MSG_DIR] == ns.DIR_OUT then
		local had = self.receiptEntry ~= nil
		self:DropReceipt()
		self:AppendReceipt()
		if had or self.receiptEntry then
			self:SetContentHeight(self.totalHeight + ns.SZ.LIST_PAD_Y, false)
			-- Only the receipt is a different element now. Repainting the whole
			-- range here cut off the entrance of the message it is about, which
			-- is usually still arriving when the server's echo comes back.
			self.rangeStale = true
			self:UpdateVisible()
		end
	end

	-- The bubble too: a failure puts a mark beside it.
	for f in self.bubblePool:EnumerateActive() do
		if f.msg == msg then
			self:RenderBubbleInPlace(f)
			return
		end
	end
end

-- Every position after the message moved, and a layout entry is a position.
function ML:OnMessageRemoved(conv)
	if conv ~= self.conv then return end
	self.flashIndex = nil
	self:Rebuild(true)
end

-- It lands at the end of the thread, so that is where the player is taken. From
-- further up, it would otherwise count as a new message they have yet to see.
function ML:ResendMessage(msg)
	if ns.ConversationManager.ResendMessage(self.conv, msg) then
		self:ScrollToBottom(Theme.AnimationsEnabled())
		self:ClearPending()
	end
end

-- Drawn again in the frame it already has, so the range on screen is still the
-- range on screen and a bubble that is arriving goes on arriving.
function ML:RenderBubbleInPlace(f)
	local entry = f.entry
	if not entry then return end
	self:RenderBubble(entry, f)
end

--------------------------------------------------------------------------------
-- New message pill
--------------------------------------------------------------------------------

function ML:UpdatePill()
	if self.pendingNew <= 0 then
		self.pill:Hide()
		return
	end
	local label = self.pendingNew == 1 and L["1 new message"]
		or L["%d new messages"]:format(self.pendingNew)
	self.pill:SetText(label)
	if not self.pill:IsShown() then
		Anim.SlideIn(self.pill, 0, -8, Theme.Duration("SLOW"))
	end
end

function ML:ClearPending()
	if self.pendingNew == 0 then return end
	self.pendingNew = 0
	Anim.FadeOut(self.pill, Theme.Duration("FAST"))
	self:UpdateJump()
end

-- The round button that takes the player back down. Only once they are a screen
-- or more up -- a few lines up is reading, not being lost -- and never beside
-- the pill, which is the same way down with a reason attached.
function ML:UpdateJump()
	local jump = self.jump
	if not jump then return end
	local view = self:GetViewHeight()
	local far = self.conv ~= nil and view > 0
		and (self:MaxOffset() - self:GetOffset()) > view * JUMP_AFTER_SCREENS
	local want = far and self.pendingNew == 0
	if want == (jump.wanted == true) then return end
	jump.wanted = want
	if want then
		Anim.CancelClosing(jump)
		Anim.FadeIn(jump, Theme.Duration("FAST"))
	else
		Anim.FadeOut(jump, Theme.Duration("FAST"))
	end
end

--------------------------------------------------------------------------------
-- Jumping to a message (used by in-conversation search)
--------------------------------------------------------------------------------

function ML:FindEntryForMessage(index)
	local layout = self.layout
	for i = 1, #layout do
		local entry = layout[i]
		if entry.kind == "bubble" and entry.index == index then return entry end
	end
	return nil
end

-- The range is reset because UpdateVisible takes the reposition-only path when the
-- same elements are on screen, and that path repaints nothing. A match already in
-- view never lit up, and one that did light up stayed lit until the next scroll.
function ML:SetFlash(index)
	self.flashIndex = index
	self.rangeFirst, self.rangeLast = nil, nil
	self:UpdateVisible()
end

function ML:ScrollToMessage(index, flash)
	local entry = self:FindEntryForMessage(index)
	if not entry then return false end
	local target = entry.y - (self:GetViewHeight() - entry.h) / 2
	self:SetOffset(target, Theme.AnimationsEnabled())
	if flash then
		self:SetFlash(index)
		self.flashToken = (self.flashToken or 0) + 1
		local token = self.flashToken
		Anim.After(1.4, function()
			if token ~= self.flashToken then return end
			self:SetFlash(nil)
		end)
	end
	return true
end

--------------------------------------------------------------------------------
-- Links and message menu
--------------------------------------------------------------------------------

function ML:HandleLink(link, linkText, button)
	if ns.URLs.IsOurLink(link) then
		local url = ns.URLs.URLFromLink(link)
		if button == "RightButton" then
			ns.Menu.Open({
				{ text = L["Copy URL"], icon = "copy",
					onClick = function() ns.Dialogs.ShowCopy(url, L["Copy URL"]) end },
			})
		else
			ns.Dialogs.ShowCopy(url, L["Copy URL"], L["Press Ctrl+C to copy, then Esc to close."])
		end
		return
	end
	-- Real game links keep Blizzard's behaviour, which is the correct one here --
	-- for the kinds an addon may hand on. The others (a community invitation is
	-- the one people meet) work from the game's chat window and only there, and
	-- the player is told so rather than shown an error for a click that did nothing.
	local shown, why = ns.Compat.ShowGameLink(link, linkText, button)
	if not shown and why == "refused" and button ~= "RightButton" then
		ns.Print(L["That kind of link only opens from the game's own chat window."])
	end
end

function ML:HandleLinkEnter(owner, link)
	if ns.URLs.IsOurLink(link) then
		ns.Tooltip.Show(owner, {
			text = ns.URLs.URLFromLink(link),
			subtext = L["Press Ctrl+C to copy, then Esc to close."],
		})
		return
	end
	local tooltip = _G.GameTooltip
	if tooltip then
		tooltip:SetOwner(owner, "ANCHOR_CURSOR")
		if ns.Compat.SetTooltipHyperlink(tooltip, link) then
			tooltip:Show()
		else
			tooltip:Hide()
		end
	end
end

function ML:HandleLinkLeave()
	ns.Tooltip.Hide()
	if _G.GameTooltip then _G.GameTooltip:Hide() end
end

-- The player asked to see a message the game's filter hid. The same click on
-- every client: each of them ships UncensorChatLine and GetChatLineText.
function ML:RevealMessage(msg)
	if ns.ConversationManager.RevealMessage(self.conv, msg) then
		ns.MessageList.InvalidateMetrics()
		ns.UI.RefreshAll()
		return true
	end
	return false
end

function ML:OpenMessageMenu(bubble)
	local msg = bubble.msg
	local conv = self.conv
	if not msg or not conv then return end
	local links = ns.URLs.Extract(ns.ConversationManager.MessageText(msg))
	local entries = {}
	if ns.ConversationManager.CanResend(msg) then
		entries[#entries + 1] = { text = L["Send again"], icon = "resend",
			onClick = function() self:ResendMessage(msg) end }
		entries[#entries + 1] = { separator = true }
	end
	-- Offered only while there is still a line to ask the client about: not after
	-- a reload, and not once the line has aged out of the client's own store.
	if ns.ConversationManager.CanReveal(msg) then
		entries[#entries + 1] = { text = L["Show hidden message"], icon = "reveal",
			onClick = function() self:RevealMessage(msg) end }
		entries[#entries + 1] = { separator = true }
	end
	if ns.ConversationManager.CanReport(conv, msg) then
		entries[#entries + 1] = { text = L["Report"], icon = "report",
			onClick = function() ns.UI.ReportMessage(conv, msg) end }
		entries[#entries + 1] = { separator = true }
	end
	-- Somebody in a group chat: a whisper to them, or a block, straight from
	-- what they said.
	local sender = conv.isGroup and msg[MSG_DIR] == ns.DIR_IN and msg[ns.MSG_SENDER]
	if type(sender) == "string" then
		local short = ns.Compat.ShortName(sender)
		entries[#entries + 1] = { text = L["Whisper %s"]:format(short), icon = "chat",
			onClick = function()
				ns.ConversationManager.GetOrCreate(sender)
				ns.UI.Reply(sender, true)
			end }
		if not ns.SpamFilter.IsBlocked(sender) then
			entries[#entries + 1] = { text = L["Block %s..."]:format(short), icon = "x_circle",
				onClick = function()
					Anim.After(0, function() ns.UI.OpenBlockMenu(sender) end)
				end }
		end
		entries[#entries + 1] = { separator = true }
	end
	-- A reaction, kept here and shown on their side when they run the addon.
	-- Not in a group chat: there is nobody on the other side to show it to.
	if not msg[ns.MSG_CENSORED] and not conv.isGroup then
		entries[#entries + 1] = { text = L["React"], icon = "smiley",
			onClick = function() Anim.After(0, function() self:OpenReactionMenu(msg) end) end }
	end
	-- Answer this one, with it quoted above. Not for a message the game is
	-- hiding: the quote would repeat what was hidden.
	local composer = self.composer
	if composer and ns.ConversationManager.QuoteOf(conv, msg) then
		entries[#entries + 1] = { text = L["Reply"], icon = "arrow_left",
			onClick = function() composer:SetReply(msg) end }
	end
	local more = {
		{ text = L["Copy message"], icon = "copy", onClick = function()
			ns.Dialogs.ShowCopy(ns.Export.PlainMessage(msg), L["Copy message"])
		end },
		{ text = L["Copy conversation"], icon = "export", onClick = function()
			ns.Dialogs.ShowExport(conv)
		end },
	}
	for i = 1, #more do entries[#entries + 1] = more[i] end
	-- Something the player said, to have one click away next time. Their own
	-- words only, and not one the game's filter hid.
	if msg[MSG_DIR] == ns.DIR_OUT and not msg[ns.MSG_CENSORED] then
		entries[#entries + 1] = { text = L["Save as quick reply"], icon = "quick",
			onClick = function() self:SaveAsQuickReply(msg) end }
	end
	if links then
		entries[#entries + 1] = { separator = true }
		for i = 1, min(#links, 4) do
			local url = links[i]
			entries[#entries + 1] = {
				text = Text.Sub(url, 1, 34) .. (Text.Len(url) > 34 and "..." or ""),
				icon = "link",
				onClick = function() ns.Dialogs.ShowCopy(url, L["Copy URL"]) end,
			}
		end
	end
	-- Last and apart, in red: the one entry here that cannot be taken back.
	entries[#entries + 1] = { separator = true }
	entries[#entries + 1] = { text = L["Delete message"], icon = "trash", danger = true,
		onClick = function() self:DeleteMessage(msg) end }
	ns.Menu.Open(entries)
end

local REACTION_LABELS = {
	ok = "Okay", heart = "Love", joy = "Haha", surprised = "Wow", sad = "Sad", fire = "Fire",
}

function ML:OpenReactionMenu(msg)
	local conv = self.conv
	if not conv or not msg then return end
	local CMgr = ns.ConversationManager
	local current = CMgr.ReactionsOf(msg)
	local mine = current and current.m
	local entries = {}
	for _, name in ipairs(ns.Comm.REACTIONS) do
		entries[#entries + 1] = {
			text = (Draw.EmojiMarkup(name, 16) or "") .. "  " .. L[REACTION_LABELS[name]],
			-- Choosing the one already there takes it back.
			onClick = function()
				local value = (mine ~= name) and name or nil
				CMgr.SetReaction(conv, msg, "m", value)
				ns.Comm.SendReaction(conv, msg, value)
			end,
		}
	end
	if mine then
		entries[#entries + 1] = { separator = true }
		entries[#entries + 1] = { text = L["Remove reaction"], icon = "close", onClick = function()
			CMgr.SetReaction(conv, msg, "m", nil)
			ns.Comm.SendReaction(conv, msg, nil)
		end }
	end
	ns.Menu.Open(entries)
end

function ML:SaveAsQuickReply(msg)
	local ok, why = ns.QuickReplies.Add(msg and msg[ns.MSG_TEXT])
	if ok then
		ns.Print(L["Saved as a quick reply."])
	elseif why == "exists" then
		ns.Print(L["That is already one of your quick replies."])
	elseif why == "full" then
		ns.Print(L["Your quick replies are full. Remove one first."])
	end
end

-- From this side only, which the question says: the other person keeps what
-- they were sent, and an addon has no way to reach their chat.
function ML:DeleteMessage(msg)
	local conv = self.conv
	if not conv or not msg then return end
	ns.Dialogs.Confirm(L["Delete message"],
		L["The message is removed from your history. It is not removed for %s."]
			:format(ns.ConversationManager.DisplayName(conv)),
		L["Delete"], function()
			ns.ConversationManager.DeleteMessage(conv, msg)
		end, true)
end

--------------------------------------------------------------------------------
-- Theme
--------------------------------------------------------------------------------

function ML:ApplyTheme()
	self.thumbSurface:ApplyTheme()
	self.emptyMark:ApplyTheme()
	W.RefreshText(self.emptyTitle)
	W.RefreshText(self.emptyBody)
	self.pill:ApplyTheme()
	self.jump:ApplyTheme()

	local function refresh(pool, fn)
		for element in pool:EnumerateActive() do fn(element) end
		for _, element in ipairs(pool.free) do fn(element) end
	end
	refresh(self.sepPool, function(f)
		W.RefreshText(f.day)
		W.RefreshText(f.clock)
	end)
	refresh(self.bubblePool, function(f)
		f.surface:ApplyTheme()
		W.RefreshText(f.text)
		W.RefreshText(f.sender)
		W.RefreshText(f.stamp)
		f.avatar:ApplyTheme()
		f.retry:ApplyTheme()
	end)
	refresh(self.receiptPool, function(f)
		W.RefreshText(f.label)
		W.RefreshText(f.action.label)
	end)
	-- The rules take their colour when the line is drawn, which the rebuild
	-- below does; only the words keep a role to refresh.
	refresh(self.unreadPool, function(f) W.RefreshText(f.label) end)

	MessageList.InvalidateMetrics()
	self.forceRebuild = true
	self:ScheduleRebuild()
end
