-- WhatTheWhisper -- The message composer.
--
-- Enter sends, Shift+Enter starts a new line, Escape gives focus back to the
-- game. Input longer than a whisper is split into legal chunks and the composer
-- says so before you press Enter rather than after.
--
-- Up and Down in an empty field walk back through what the player has already
-- said in this thread, the way the game's chat box walks its history -- so a
-- message that did not arrive is one key away from being sent again. Tab moves
-- to the next conversation, Shift+Tab to the one before.

local _, ns = ...
local W, Text = ns.Widgets, ns.Text
local L = ns.L

local Composer = {}
ns.Composer = Composer

local PAD = ns.S.MD
-- Bytes of input after which the composer starts saying how much room is left.
local WARN_AT = 200
-- ...and how few remaining bytes make it worth colouring.
local CLOSE_TO_LIMIT = 20

local C = {}

-- Every composer there is (the messenger's, each window's), and the one that
-- had the keyboard last. Weak, so a composer that is thrown away is not kept
-- alive by being listed.
local instances = setmetatable({}, { __mode = "k" })
local lastFocused

function Composer.New(parent, opts)
	opts = opts or {}
	local c = CreateFrame("Frame", nil, parent)
	for k, v in pairs(C) do c[k] = v end
	c:SetHeight(ns.SZ.COMPOSER_MIN_H)
	c.opts = opts

	c.surface = W.Surface(c, { color = "composerBg" })
	-- No rule above the composer. The composer's own surface is a shade darker
	-- than the thread it sits under, which is separation enough -- a line as
	-- well is the belt-and-braces look that makes an interface feel heavy.
	c.quick = ns.Button.Icon(c, {
		icon = "quick", size = ns.SZ.ICON_BTN, radius = ns.R.PILL,
		tooltip = L["Quick replies"],
		onClick = function(self) c:OpenQuickReplies(self) end,
	})
	c.emoji = ns.Button.Icon(c, {
		icon = "emoji", size = ns.SZ.ICON_BTN, radius = ns.R.PILL,
		tooltip = L["Emoji"],
		onClick = function(self) ns.EmojiPicker.Toggle(self, c) end,
	})
	-- The composer sits on the same column as the thread above it: its left
	-- margin is the message list's padding, and its right margin is that plus
	-- the scrollbar gutter, so the send button lines up with the right edge of
	-- the outgoing bubbles instead of hanging past them.
	local LEFT_MARGIN = ns.SZ.LIST_PAD_X
	local RIGHT_MARGIN = ns.SZ.LIST_PAD_X + ns.SZ.SCROLLBAR_HIT

	c.send = ns.Button.Send(c, {
		tooltip = L["Send"],
		onClick = function() c:Submit() end,
	})

	-- Both buttons are shorter than the field beside them and sit centred on it.
	-- The field's height is not a constant -- it is one line of whatever size
	-- the player set the font to, and it grows as a message wraps -- so the
	-- offset is recomputed rather than derived once from COMPOSER_FIELD_H. It
	-- used to be, and the result was a one pixel misalignment at the default
	-- font scale that got worse at every larger one.
	c.margins = { left = LEFT_MARGIN, right = RIGHT_MARGIN }

	c.input = ns.Input.New(c, {
		multiline = true,
		placeholder = L["Type a message..."],
		minHeight = ns.SZ.COMPOSER_FIELD_H,
		maxHeight = ns.SZ.COMPOSER_MAX_H - PAD * 2,
		-- A pill while it holds one line, which is what it holds almost always.
		-- Draw.RoundedRect clamps the radius to half the shorter side, so this
		-- relaxes into a rounded rectangle on its own as the field grows.
		radius = ns.R.PILL,
		-- The one field in the addon that is drawn with a line around it.
		-- Everywhere else a filled shape on a darker panel is unmistakably a
		-- field and an outline is the clearest tell that something was drawn
		-- with a game toolkit -- but the Messages composer is stroked, and it is
		-- the field the eye goes to first.
		border = "borderStrong",
		-- Room kept clear for the send arrow, which is drawn inside the field.
		insetRight = ns.SZ.SEND_BTN,
		onEnter = function() c:Submit() end,
		onFocus = function(focused) if focused then lastFocused = c end end,
		onChange = function(value, typed) c:OnTextChanged(value, typed) end,
		onResize = function() c:Relayout() end,
		onEscape = function()
			if ns.UI then ns.UI.OnComposerEscape() end
		end,
		onArrow = function(key) c:OnArrow(key) end,
		onTab = function(shift)
			if c.opts.onTab then c.opts.onTab(shift) end
		end,
	})
	c.input:SetPoint("LEFT", c.emoji, "RIGHT", ns.S.SM, 0)
	c.input:SetPoint("RIGHT", c, "RIGHT", -RIGHT_MARGIN, 0)
	c.input:SetPoint("BOTTOM", c, "BOTTOM", 0, PAD)
	-- The send arrow is drawn over the field, so it has to be told to sit above
	-- it: siblings built in either order end up on the same frame level, and
	-- which of them wins is not something to leave to creation order.
	c.send:SetFrameLevel((c.input:GetFrameLevel() or 1) + 2)

	-- Above the field, right aligned with it, and the composer grows to make
	-- room for it rather than overlapping whatever is above. It used to be
	-- tucked into the gap over the field, where at the default font scale it
	-- stuck three pixels into the message list -- and further at every larger
	-- font scale, which is exactly when a player needs to read it.
	c.counter = W.Text(c, "MICRO", "textMuted")
	c.counter:SetPoint("BOTTOMRIGHT", c.input, "TOPRIGHT", 0, ns.S.XS)
	c.counter:SetJustifyH("RIGHT")
	c.counter:Hide()

	-- "Replying to", above the field while an answer is being written: an accent
	-- rule, whose words they were, the words themselves on one line, and a way
	-- to stop answering. The composer grows to hold it, like the counter.
	local reply = CreateFrame("Frame", nil, c)
	reply:SetPoint("BOTTOMLEFT", c.input, "TOPLEFT", 0, ns.S.XS)
	reply:SetPoint("RIGHT", c.input, "RIGHT", 0, 0)
	reply.bar = reply:CreateTexture(nil, "ARTWORK")
	reply.bar:SetWidth(2)
	reply.bar:SetPoint("TOPLEFT", reply, "TOPLEFT", ns.S.SM, -2)
	reply.bar:SetPoint("BOTTOMLEFT", reply, "BOTTOMLEFT", ns.S.SM, 2)
	reply.who = W.Text(reply, "MICRO_STRONG", "accent")
	reply.who:ClearAllPoints()
	reply.who:SetPoint("TOPLEFT", reply.bar, "TOPRIGHT", ns.S.SM, 0)
	reply.who:SetWordWrap(false)
	reply.text = W.Text(reply, "SMALL", "textSecondary")
	reply.text:ClearAllPoints()
	reply.text:SetPoint("TOPLEFT", reply.who, "BOTTOMLEFT", 0, -2)
	reply.text:SetWordWrap(false)
	reply.close = ns.Button.Icon(reply, {
		icon = "close", size = ns.SZ.ICON_BTN_SM, glyph = ns.SZ.ICON_GLYPH_XS,
		tooltip = L["Cancel reply"],
		onClick = function() c:SetReply(nil) end,
	})
	reply.close:SetPoint("RIGHT", reply, "RIGHT", -ns.S.XS, 0)
	reply:Hide()
	c.reply = reply

	instances[c] = true
	c:Relayout()
	return c
end

-- Whether this composer is somewhere a person could be typing: on screen, with a
-- conversation in it.
local function usable(composer)
	return composer and composer.conv ~= nil and composer:IsVisible()
end

local lastLink, lastLinkAt

-- A link that was shift-clicked somewhere in the game while no chat box of the
-- game's was open: it goes into the composer the person is typing in, or the
-- last one they typed in if that is still on screen. Returns whether it went in.
function Composer.InsertLink(link)
	if type(link) ~= "string" or link == "" then return false end
	-- One click can reach this twice, through the new function and through the
	-- old name for it, and a link in the box twice is not what anybody meant.
	local now = GetTime and GetTime() or nil
	if now and lastLink == link and lastLinkAt == now then return true end

	local target
	for composer in pairs(instances) do
		if usable(composer) and composer:HasFocus() then target = composer break end
	end
	if not target and usable(lastFocused) then target = lastFocused end
	if not target then return false end

	lastLink, lastLinkAt = link, now
	target:Insert(link)
	return true
end

-- Both buttons sit on the last line of the field, not on the middle of it: once
-- a message wraps, the field grows upward and they stay with the line being
-- typed, which is where the hand already is.
--
-- The emoji button is outside the field on the left and the send arrow is inside
-- it on the right, which is how Messages arranges the two. The arrow being
-- inside is what makes the field read as the thing you are working in rather
-- than as one control in a row of three.
function C:PositionButtons(fieldHeight)
	local line = math.min(fieldHeight, self.input:SingleLineHeight())
	local function lift(size) return PAD + (line - size) / 2 end
	self.quick:ClearAllPoints()
	self.quick:SetPoint("BOTTOMLEFT", self, "BOTTOMLEFT",
		self.margins.left, lift(ns.SZ.ICON_BTN))
	self.emoji:ClearAllPoints()
	self.emoji:SetPoint("BOTTOMLEFT", self.quick, "BOTTOMRIGHT", 0, 0)
	-- The same gap under the arrow as beside it, so it sits in the field's
	-- corner rather than on its edge.
	local inset = math.max(2, (line - ns.SZ.SEND_BTN) / 2)
	self.send:ClearAllPoints()
	self.send:SetPoint("BOTTOMRIGHT", self.input, "BOTTOMRIGHT", -inset, inset)
end

function C:Relayout()
	local inputHeight = self.input:GetHeight() or ns.SZ.COMPOSER_FIELD_H
	self:PositionButtons(inputHeight)
	local counterHeight = 0
	if self.reply:IsShown() then
		-- The counter moves up over the reply bar rather than sharing its line.
		local replyHeight = self:ReplyHeight()
		self.reply:SetHeight(replyHeight)
		counterHeight = replyHeight + ns.S.XS
		self.counter:ClearAllPoints()
		self.counter:SetPoint("BOTTOMRIGHT", self.reply, "TOPRIGHT", 0, ns.S.XS)
		if self.counter:IsShown() then
			counterHeight = counterHeight + (self.counter:GetStringHeight() or 0) + ns.S.XS
		end
	else
		self.counter:ClearAllPoints()
		self.counter:SetPoint("BOTTOMRIGHT", self.input, "TOPRIGHT", 0, ns.S.XS)
		if self.counter:IsShown() then
			counterHeight = (self.counter:GetStringHeight() or 0) + ns.S.XS
		end
	end
	local height = math.min(ns.SZ.COMPOSER_MAX_H,
		math.max(ns.SZ.COMPOSER_MIN_H, inputHeight + PAD * 2 + counterHeight))
	if math.abs(height - (self:GetHeight() or 0)) > 0.5 then
		self:SetHeight(height)
		if self.opts.onResize then ns.Guard("Composer.onResize", self.opts.onResize, height) end
	end
end

-- The placeholder names the thread, and that name changes under it: a nickname
-- given or taken away, the realm setting, the language. It used to be written
-- only when the thread changed, so "Message <old nickname>..." stayed in the
-- field after the nickname was gone.
function C:RefreshPlaceholder()
	local conv = self.conv
	if conv then
		self.input:SetPlaceholder(L["Message %s..."]:format(
			ns.ConversationManager.DisplayName(conv)))
	else
		self.input:SetPlaceholder(L["Type a message..."])
	end
end

-- Two lines, the name and the words, with a little air around them.
function C:ReplyHeight()
	local function h(fs)
		local v = fs:GetStringHeight()
		return (v and v > 0) and v or 12
	end
	return h(self.reply.who) + 2 + h(self.reply.text) + ns.S.XS * 2
end

-- Starts answering `msg`, or stops with nil. The quote is taken now, so it says
-- what the message said when the player chose to answer it.
function C:SetReply(msg)
	local quote = msg and self.conv and ns.ConversationManager.QuoteOf(self.conv, msg) or nil
	self.replyTo = quote
	local reply = self.reply
	if quote then
		reply.who:SetText(quote.n or "")
		local width = (self.input:GetWidth() or 200) - ns.S.SM * 3 - ns.SZ.ICON_BTN_SM - 2
		Text.Ellipsize(reply.text, Text.EscapeMarkup(quote.t), math.max(40, width))
		local c = ns.Theme.Get("accent")
		reply.bar:SetColorTexture(c[1], c[2], c[3], 1)
		reply:Show()
		self:Focus()
	else
		reply:Hide()
	end
	self:Relayout()
end

function C:SetConversation(conv)
	if self.conv == conv then
		self:RefreshPlaceholder()
		return
	end
	self.recall = nil
	-- An answer belongs to the thread it was started in.
	if self.replyTo then self:SetReply(nil) end
	-- Keep the half-typed message with the thread it belongs to.
	if self.conv then
		ns.ConversationManager.SetDraft(self.conv.id, self.input:GetText())
	end
	self.conv = conv
	self:RefreshPlaceholder()
	self.input:SetText(conv and conv.draft or "")
	self:OnTextChanged(self.input:GetText())
	self:SetShown(conv ~= nil)
end

-- `typed` is whether the player did it at the keyboard, as opposed to the field
-- being filled from here.
function C:OnTextChanged(value, typed)
	value = value or ""
	-- Typing over a recalled message makes it the player's own again.
	if self.recall and value ~= self.recall.text then self.recall = nil end
	local trimmed = Text.Trim(value)
	self.send:SetActive(trimmed ~= "" and self.conv ~= nil)
	-- Only for what is typed. A recalled message is the field showing history, and
	-- a draft put back when its thread is opened is not somebody writing: the other
	-- side was told "typing..." whenever the player merely looked at the thread.
	if self.conv and ns.Comm and (typed or trimmed == "") then
		ns.Comm.NoteTyping(self.conv, trimmed ~= "" and not self.recall)
	end
	if self.conv then
		ns.ConversationManager.SetDraft(self.conv.id, value)
	end

	local bytes = #value
	if bytes >= WARN_AT then
		local parts = #Text.SplitForSend(trimmed, ns.MAX_MESSAGE_BYTES)
		if parts > 1 then
			self.counter:SetText(L["Will be sent as %d messages"]:format(parts))
			W.SetTextRole(self.counter, "warning")
		else
			local left = ns.MAX_MESSAGE_BYTES - bytes
			self.counter:SetText(tostring(left))
			-- The countdown only earns colour once it is nearly out; before
			-- that it is information, not a problem.
			W.SetTextRole(self.counter, left <= CLOSE_TO_LIMIT and "warning" or "textMuted")
		end
		self.counter:Show()
	else
		self.counter:Hide()
	end
	-- The composer is a different height with the counter than without it.
	self:Relayout()
end

-- How far back Up reaches.
local RECALL_DEPTH = 50

-- What the player has said in this thread, newest first, each text once.
-- Taken from the thread itself rather than kept on the side, so it is there
-- after a reload and belongs to the right person.
local function sentTexts(conv)
	local out, seen = {}, {}
	local messages = conv and conv.messages
	if not messages then return out end
	for i = #messages, 1, -1 do
		local msg = messages[i]
		if msg[ns.MSG_DIR] == ns.DIR_OUT then
			local text = msg[ns.MSG_TEXT]
			if type(text) == "string" and text ~= "" and not seen[text] then
				seen[text] = true
				out[#out + 1] = text
				if #out >= RECALL_DEPTH then break end
			end
		end
	end
	return out
end

-- Only an empty field, or one still showing what the last press put there,
-- is walked through: with anything the player typed in it, the arrows belong
-- to the caret.
function C:OnArrow(key)
	if key ~= "UP" and key ~= "DOWN" then return end
	local current = self.input:GetText()
	local recall = self.recall
	if current ~= "" and not (recall and current == recall.text) then return end
	if key == "DOWN" and not recall then return end

	local sent = sentTexts(self.conv)
	local index = (recall and recall.index or 0) + (key == "UP" and 1 or -1)
	if index > #sent then return end
	if index < 1 then
		self.recall = nil
		self.input:SetText("")
		self:OnTextChanged("")
		return
	end
	self.recall = { index = index, text = sent[index] }
	self.input:SetText(sent[index])
	self:OnTextChanged(sent[index])
end

function C:Submit()
	if not self.conv then return end
	local value = Text.Trim(self.input:GetText())
	if value == "" then return end
	self.recall = nil
	local sent = ns.ConversationManager.SendMessage(self.conv.id, value,
		self.replyTo and { reply = self.replyTo } or nil)
	if sent then
		if ns.Comm then ns.Comm.NoteTyping(self.conv, false, true) end
		self.input:SetText("")
		self:OnTextChanged("")
		if self.replyTo then self:SetReply(nil) end
	end
	self.input:Focus()
end

function C:Focus()
	self.input:Focus()
end

function C:HasFocus()
	return self.input:HasFocus()
end

function C:Insert(value)
	self.input:Insert(value)
end

-- The player's saved lines as a menu under the button. Choosing one puts it in
-- the box and leaves the sending to the player. The last entry is the way to
-- write their own, which is also the only way to find out that they can.
function C:OpenQuickReplies(anchor)
	local entries = {}
	for _, line in ipairs(ns.QuickReplies.List()) do
		entries[#entries + 1] = {
			text = line,
			onClick = function()
				-- Into an empty box as it is; after something already written,
				-- with a space between, so two sentences are not run together.
				local current = self.input:GetText() or ""
				if current ~= "" and not current:find("%s$") then line = " " .. line end
				self:Insert(line)
			end,
		}
	end
	if #entries > 0 then entries[#entries + 1] = { separator = true } end
	entries[#entries + 1] = {
		text = L["Edit quick replies..."], icon = "edit",
		onClick = function() ns.Dialogs.QuickReplies() end,
	}
	-- Upward: the button sits at the bottom of the window, on top of the composer.
	ns.Menu.Open(entries, {
		anchorTo = anchor or self.quick, point = "BOTTOMLEFT", relPoint = "TOPLEFT", y = ns.S.XS,
	})
end

-- The player changed the language. Everything below was written once, when the
-- frame was built, which is exactly why none of it can notice on its own.
function C:Relocalize()
	W.SetTooltip(self.quick, L["Quick replies"])
	W.SetTooltip(self.emoji, L["Emoji"])
	W.SetTooltip(self.send, L["Send"])
	W.SetTooltip(self.reply.close, L["Cancel reply"])
	self:RefreshPlaceholder()
	self:OnTextChanged(self.input:GetText())
end

function C:ApplyTheme()
	self.surface:ApplyTheme()
	self.quick:ApplyTheme()
	self.emoji:ApplyTheme()
	self.send:ApplyTheme()
	self.input:ApplyTheme()
	W.RefreshText(self.counter)
	W.RefreshText(self.reply.who)
	W.RefreshText(self.reply.text)
	self.reply.close:ApplyTheme()
	local c = ns.Theme.Get("accent")
	self.reply.bar:SetColorTexture(c[1], c[2], c[3], 1)
	self:Relayout()
end
