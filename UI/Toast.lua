-- WhatTheWhisper -- Floating notifications.
--
-- One toast per conversation: a second message from the same person updates the
-- toast that is already on screen and restarts its timer instead of stacking, so
-- a chatty friend cannot bury the screen.

local _, ns = ...
local Theme, W, Anim, Pool, Text = ns.Theme, ns.Widgets, ns.Anim, ns.Pool, ns.Text
local CM, Format = ns.ConversationManager, ns.Format

local Toast = {}
ns.Toast = Toast

local active = {}     -- ordered list, newest last
local byConversation = {}
local pool

local CORNERS = {
	-- A short travel, not a swoop. A notification that slides a long way across
	-- the screen is asking to be watched; this one is asking to be noticed.
	topright    = { point = "TOPRIGHT",    x = -ns.S.XL, y = -ns.S.XL, dir = -1, slideX = ns.S.LG },
	topleft     = { point = "TOPLEFT",     x = ns.S.XL,  y = -ns.S.XL, dir = -1, slideX = -ns.S.LG },
	bottomright = { point = "BOTTOMRIGHT", x = -ns.S.XL, y = ns.S.XL,  dir = 1,  slideX = ns.S.LG },
	bottomleft  = { point = "BOTTOMLEFT",  x = ns.S.XL,  y = ns.S.XL,  dir = 1,  slideX = -ns.S.LG },
}

--------------------------------------------------------------------------------
-- Frames
--------------------------------------------------------------------------------

local function createToast()
	local t = CreateFrame("Frame", nil, UIParent)
	t:SetSize(ns.SZ.TOAST_W, ns.SZ.TOAST_H)
	t:SetFrameStrata("DIALOG")
	t:EnableMouse(true)
	t:Hide()

	-- A raised surface with a shadow under it and no outline. A notification is
	-- a card floating above the screen, and the thing that says "floating" is
	-- the shadow -- a border as well makes it a dialog.
	--
	-- The sheet radius rather than the panel one. An iOS banner is the roundest
	-- thing the system draws outside a bubble, and at a panel's radius it read
	-- as a small window instead of as a notification.
	t.surface = W.Surface(t, { color = "bg3", radius = ns.R.XL, shadow = 16 })

	t.avatar = ns.Avatar.New(t, ns.SZ.AVATAR_MD)
	t.avatar:SetPoint("LEFT", t, "LEFT", ns.S.LG, 0)
	t.avatar:SetSurfaceRole("bg3")

	-- Name and message are one block centred on the avatar, the same shape a
	-- sidebar row has. The time hangs off the name's baseline at the far right.
	t.name = W.Text(t, "BODY_STRONG", "textPrimary")
	t.name:SetPoint("BOTTOMLEFT", t.avatar, "RIGHT", ns.S.MD, 1)

	t.time = W.Text(t, "MICRO", "textMuted")
	t.time:SetPoint("RIGHT", t, "RIGHT", -ns.S.LG, 0)
	t.time:SetPoint("BOTTOM", t.name, "BOTTOM", 0, 0)
	t.time:SetJustifyH("RIGHT")

	t.body = W.Text(t, "SUBHEAD", "textSecondary")
	W.SetLineSpacing(t.body, ns.CAPTION_SPACING)
	t.body:SetPoint("TOPLEFT", t.name, "BOTTOMLEFT", 0, -ns.S.XS / 2)

	-- Hairline progress bar showing the remaining time. It rides inside the
	-- bottom corners, so its inset is the corner rather than a fixed margin:
	-- at the sheet radius a bar set S.MD from the edge starts on the curve and
	-- reads as sticking out of the card.
	t.progress = CreateFrame("Frame", nil, t)
	t.progress:SetHeight(ns.SZ.TOAST_PROGRESS_H)
	t.progress:SetPoint("BOTTOMLEFT", t, "BOTTOMLEFT",
		Toast.ProgressInsetX(), ns.SZ.TOAST_PROGRESS_INSET)
	t.progress.surface = W.Surface(t.progress, { color = "accent", radius = 1, layer = "OVERLAY" })

	t:SetScript("OnEnter", function(self)
		self.paused = true
		Anim.Stop(self.progress)
	end)
	t:SetScript("OnLeave", function(self)
		self.paused = false
		Toast.StartTimer(self, 2)
	end)
	t:SetScript("OnMouseUp", function(self, button)
		if button == "RightButton" then
			Toast.Dismiss(self)
			return
		end
		-- A test notification belongs to no conversation, and opening the
		-- messenger on nothing would be a strange answer to a click.
		if self.convID and CM.Get(self.convID) then
			ns.UI.Show()
			CM.Select(self.convID)
		end
		Toast.Dismiss(self)
	end)
	return t
end

local function resetToast(_, t)
	t:Hide()
	t:ClearAllPoints()
	t.convID = nil
	t.paused = nil
	t.count = 0
	t.__wtwTooltip = nil
	Anim.Stop(t.progress)
	Anim.StopAll(t)
end

--------------------------------------------------------------------------------
-- Layout
--------------------------------------------------------------------------------

local function settings()
	return ns.Setting("notifications")
end

-- Size, as a scale on the whole card. The offsets below are in the card's own
-- units, so the margin to the screen edge grows with it, as it should.
local MIN_SCALE, MAX_SCALE = 0.7, 1.6
local function toastScale()
	local scale = tonumber(settings().scale) or 1
	return math.min(MAX_SCALE, math.max(MIN_SCALE, scale))
end

-- Where the first card goes and which way the rest stack. A corner, or the
-- place the player dragged the sample to: remembered as the card's top-left in
-- UIParent units, so a later change of size keeps the corner where it was put.
-- Below the middle of the screen the stack grows upward, so it never runs off
-- the bottom; the slide comes in from the nearer side.
local function placement()
	local s = settings()
	local anchor = s.anchor
	if s.position == "custom" and type(anchor) == "table"
		and tonumber(anchor.x) and tonumber(anchor.y) then
		local scale = toastScale()
		local screenW = UIParent:GetWidth() or 0
		local screenH = UIParent:GetHeight() or 0
		local upper = anchor.y > screenH / 2
		local rightSide = anchor.x + ns.SZ.TOAST_W * scale / 2 > screenW / 2
		return {
			point = "TOPLEFT", relPoint = "BOTTOMLEFT",
			x = anchor.x / scale, y = anchor.y / scale,
			dir = upper and -1 or 1,
			slideX = rightSide and ns.S.LG or -ns.S.LG,
		}
	end
	return CORNERS[s.position] or CORNERS.topright
end
Toast.Placement = placement

function Toast.Relayout()
	local corner = placement()
	local scale = toastScale()
	local y = corner.y
	for i = 1, #active do
		local t = active[i]
		t:SetScale(scale)
		t:ClearAllPoints()
		t:SetPoint(corner.point, UIParent, corner.relPoint or corner.point, corner.x, y)
		y = y + corner.dir * (ns.SZ.TOAST_H + ns.S.SM)
	end
end

--------------------------------------------------------------------------------
-- Timer
--------------------------------------------------------------------------------

-- How far in from each side the bar has to start to clear the bottom corners.
-- The radius is skin-scaled, so this is asked rather than written down.
function Toast.ProgressInsetX()
	return math.max(ns.S.MD, Theme.Radius(ns.R.XL))
end

function Toast.StartTimer(t, duration)
	duration = duration or settings().duration or 5
	t.timerToken = (t.timerToken or 0) + 1
	local token = t.timerToken
	local width = ns.SZ.TOAST_W - Toast.ProgressInsetX() * 2
	t.progress:SetWidth(width)
	local function expire()
		if token ~= t.timerToken or t.paused then return end
		Toast.Dismiss(t)
	end
	-- With animations off the bar cannot tick, so a plain timer does the waiting.
	-- Anim.To is not asked at all then: it finishes on the spot and calls its
	-- onDone at once, which dismissed every card in the frame it appeared.
	if not Theme.AnimationsEnabled() then
		Anim.Stop(t.progress)
		Anim.After(duration, expire)
		return
	end
	Anim.To(t.progress, duration, width, 0, function(v)
		t.progress:SetWidth(math.max(1, v))
	end, { ease = Anim.Ease.linear, onDone = expire })
end

--------------------------------------------------------------------------------
-- Public
--------------------------------------------------------------------------------

function Toast.Show(conv, msg, isMention)
	if not pool then pool = Pool.New(createToast, resetToast, "toast") end
	local existing = byConversation[conv.id]

	local t = existing
	if not t then
		if #active >= (settings().maxVisible or 3) then
			Toast.Dismiss(active[1])
		end
		t = pool:Acquire()
		t.convID = conv.id
		t.count = 0
		active[#active + 1] = t
		byConversation[conv.id] = t
	end

	t.count = (t.count or 0) + 1
	t.avatar:SetConversation(conv)

	local nameColor = Theme.ClassColor(conv.class, "bg3")
	local displayName = CM.DisplayName(conv)
	t.name:SetText(displayName)
	if nameColor then
		t.name:SetTextColor(nameColor[1], nameColor[2], nameColor[3], 1)
	else
		W.SetTextRole(t.name, "textPrimary")
	end
	t.time:SetText(Format.Clock(msg[ns.MSG_TS]))

	local preview = Text.Strip(msg[ns.MSG_TEXT] or ""):gsub("%s+", " ")
	if t.count > 1 and settings().summarise then
		preview = ("(%d) "):format(t.count) .. preview
	end
	-- The text column: what is left after the outer margins, the avatar and the
	-- gap after it. Derived rather than typed, so it follows the avatar when the
	-- avatar changes size.
	local textLeft = ns.S.LG + ns.SZ.AVATAR_MD + ns.S.MD
	local bodyWidth = ns.SZ.TOAST_W - textLeft - ns.S.LG
	t.body:SetWidth(bodyWidth)
	t.body:SetWordWrap(false)
	Text.Ellipsize(t.body, preview, bodyWidth)
	W.SetTextRole(t.body, isMention and "accent" or "textSecondary")

	-- The name shares its line with the time, so it truncates sooner than the
	-- message under it -- by however much room the clock actually needs.
	t.time:SetWidth(0)
	local nameWidth = bodyWidth - (t.time:GetStringWidth() or 0) - ns.S.SM
	t.name:SetWidth(0)
	if (t.name:GetStringWidth() or 0) > nameWidth then
		Text.Ellipsize(t.name, displayName, nameWidth)
	end

	Toast.Relayout()
	if not existing then
		Anim.SlideIn(t, placement().slideX, 0, Theme.Duration("BASE"))
	end
	Toast.StartTimer(t)
	return t
end

function Toast.Dismiss(t)
	if not t or not t.convID then return end
	byConversation[t.convID] = nil
	for i = #active, 1, -1 do
		if active[i] == t then table.remove(active, i) end
	end
	t.timerToken = (t.timerToken or 0) + 1
	Anim.FadeOut(t, Theme.Duration("BASE"), function()
		pool:Release(t)
		Toast.Relayout()
	end)
end

--------------------------------------------------------------------------------
-- Trying it out
--------------------------------------------------------------------------------

-- A whisper from yourself: the one sender every player has, and exactly what a
-- real one will look like -- your class colour, your name, the current time.
local function sampleConversation()
	local classFile = select(2, UnitClass("player"))
	return {
		id = ns.Compat.PlayerFullName() or "WhatTheWhisper",
		class = classFile,
		messages = {},
	}
end

-- One notification, now, whether or not notifications are switched on: the
-- player asked to see one.
function Toast.ShowSample(text)
	local conv = sampleConversation()
	local t = Toast.Show(conv, {
		ns.Compat.GetServerTime(), ns.DIR_IN,
		text or ns.L["Hello! This is a test."], ns.MSG_WHISPER,
	})
	return t
end

-- Moving. A sample card that follows the mouse; where it is let go is where
-- notifications appear from then on. A right click or Escape puts it away.
local mover

local function saveMoverPosition()
	if not mover then return end
	local left, top = mover:GetLeft(), mover:GetTop()
	if not left or not top then return end
	local scale = mover:GetScale() or 1
	local profile = ns.db and ns.db.profile
	if not profile then return end
	profile.notifications.anchor = { x = left * scale, y = top * scale }
	if ns.Setting("notifications.position") == "custom" then
		Toast.Relayout()
	else
		ns.Options.Set("notifications.position", "custom")
	end
end

local function buildMover()
	if mover then return mover end
	mover = createToast()
	-- Named, so Escape puts it away the way it closes every other panel.
	_G.WhatTheWhisperToastMover = mover
	if type(_G.UISpecialFrames) == "table" then
		table.insert(_G.UISpecialFrames, "WhatTheWhisperToastMover")
	end
	mover:SetFrameStrata("FULLSCREEN_DIALOG")
	mover:SetMovable(true)
	mover:SetClampedToScreen(true)
	mover:RegisterForDrag("LeftButton")
	mover:SetScript("OnEnter", nil)
	mover:SetScript("OnLeave", nil)
	mover:SetScript("OnDragStart", function(self) self:StartMoving() end)
	mover:SetScript("OnDragStop", function(self)
		self:StopMovingOrSizing()
		saveMoverPosition()
	end)
	mover:SetScript("OnMouseUp", function(_, button)
		if button == "RightButton" then Toast.StopMoving() end
	end)
	mover.progress:Hide()
	return mover
end

function Toast.IsMoving()
	return mover ~= nil and mover:IsShown()
end

function Toast.StartMoving()
	local m = buildMover()
	local conv = sampleConversation()
	m.avatar:SetConversation(conv)
	m.name:SetText(ns.L["Drag to move"])
	W.SetTextRole(m.name, "textPrimary")
	m.time:SetText(Format.Clock(ns.Compat.GetServerTime()))
	local textLeft = ns.S.LG + ns.SZ.AVATAR_MD + ns.S.MD
	local bodyWidth = ns.SZ.TOAST_W - textLeft - ns.S.LG
	m.body:SetWidth(bodyWidth)
	m.body:SetWordWrap(false)
	Text.Ellipsize(m.body, ns.L["Right-click when done."], bodyWidth)
	W.SetTextRole(m.body, "accent")

	local corner = placement()
	m:SetScale(toastScale())
	m:ClearAllPoints()
	m:SetPoint(corner.point, UIParent, corner.relPoint or corner.point, corner.x, corner.y)
	m:Show()
	Anim.PopIn(m, Theme.Duration("BASE"))
end

function Toast.StopMoving()
	if mover and mover:IsShown() then mover:Hide() end
end

function Toast.ToggleMoving()
	if Toast.IsMoving() then Toast.StopMoving() else Toast.StartMoving() end
end

function Toast.DismissFor(convID)
	local t = byConversation[convID]
	if t then Toast.Dismiss(t) end
end

-- How many toasts are on screen, and how many frames the pool ever made. Both
-- are answers to "did a burst of whispers turn into a burst of frames", which
-- is the question worth being able to ask from outside.
function Toast.ActiveCount()
	return #active
end

-- The toasts currently on screen, newest last. Read by the UI audit, which has
-- to measure a real one rather than a freshly built stand-in: what it is
-- checking is where things land after Relayout has had its say.
function Toast.Active()
	return active
end

function Toast.PoolStats()
	if not pool then return 0, 0, 0 end
	return pool:Stats()
end

function Toast.DismissAll()
	for i = #active, 1, -1 do Toast.Dismiss(active[i]) end
end

function Toast.ApplyTheme()
	if not pool then return end
	local function refresh(t)
		t.surface:ApplyTheme()
		t.progress.surface:ApplyTheme()
		-- The corner it has to clear is a function of the skin.
		t.progress:SetPoint("BOTTOMLEFT", t, "BOTTOMLEFT",
			Toast.ProgressInsetX(), ns.SZ.TOAST_PROGRESS_INSET)
		t.avatar:ApplyTheme()
		W.RefreshText(t.name)
		W.RefreshText(t.time)
		W.RefreshText(t.body)
	end
	for t in pool:EnumerateActive() do refresh(t) end
	for _, t in ipairs(pool.free) do refresh(t) end
	Toast.Relayout()
end
