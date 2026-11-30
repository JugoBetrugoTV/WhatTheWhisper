-- WhatTheWhisper -- Widget foundation.
--
-- Every control in the addon is assembled from the pieces here, which is what
-- keeps hover, press, focus and disabled states identical across the whole UI.
-- If a control does not have all five states it is not finished.

local _, ns = ...
local Draw, Theme, Pixel, Anim = ns.Draw, ns.Theme, ns.Pixel, ns.Anim

local W = {}
ns.Widgets = W

local max = math.max

--------------------------------------------------------------------------------
-- Surfaces
--------------------------------------------------------------------------------

local SurfaceMT = {}
SurfaceMT.__index = SurfaceMT

-- opts:
--   color        colour role for the fill
--   border       colour role for the hairline outline (optional)
--   borderWidth  multiplier on the hairline (default 1)
--   radius       base radius, before the skin's radius scale
--   shadow       drop shadow spread in px (optional)
--   insets       {l, r, t, b}
--   layer        draw layer (default BACKGROUND)
function W.Surface(frame, opts)
	opts = opts or {}
	local s = setmetatable({
		frame = frame,
		colorRole = opts.color,
		gradientRole = opts.gradient,
		borderRole = opts.border,
		borderWidth = opts.borderWidth or 1,
		baseRadius = opts.radius or 0,
		insets = opts.insets or { 0, 0, 0, 0 },
		alphaScale = 1,
	}, SurfaceMT)

	s.rect = Draw.NewOutlined(frame, opts.layer or "BACKGROUND", opts.subLevel or 0)
	if opts.shadow and opts.shadow > 0 then
		s.shadowSpread = opts.shadow
		s.shadow = Draw.NewShadow(frame, opts.shadow)
	end

	frame:HookScript("OnSizeChanged", function() s:Layout() end)
	s:ApplyTheme()
	return s
end

function SurfaceMT:SetColorRole(role)
	self.colorRole = role
	self:ApplyTheme()
	return self
end

-- The colour the surface fades to at its bottom edge, or nil for a flat fill. A
-- role that resolves to the same colour as the fill is a flat fill, so a skin
-- without a gradient costs nothing and a skin with one needs no special case.
function SurfaceMT:SetGradientRole(role)
	self.gradientRole = role
	self:ApplyColor()
	return self
end

function SurfaceMT:SetBorderRole(role)
	self.borderRole = role
	self:ApplyTheme()
	return self
end

function SurfaceMT:SetRadius(radius)
	self.baseRadius = radius
	self:ApplyTheme()
	return self
end

function SurfaceMT:SetCorners(...)
	self.rect:SetCorners(...)
	return self
end

-- Overrides the theme colour, e.g. for a hover state or a class-coloured fill.
function SurfaceMT:SetColorOverride(r, g, b, a)
	self.override = r and { r, g, b, a } or nil
	self:ApplyColor()
	return self
end

function SurfaceMT:ApplyColor()
	local c = self.override
	if not c then
		if not self.colorRole then
			self.rect:SetColor(0, 0, 0, 0)
			return
		end
		c = Theme.Get(self.colorRole)
		local to = self.gradientRole and Theme.Get(self.gradientRole)
		if to and (to[1] ~= c[1] or to[2] ~= c[2] or to[3] ~= c[3] or (to[4] or 1) ~= (c[4] or 1))
			and self.rect.SetGradient then
			local scale = self.alphaScale
			self.rect:SetGradient({ c[1], c[2], c[3], (c[4] or 1) * scale },
				{ to[1], to[2], to[3], (to[4] or 1) * scale })
			return
		end
	end
	self.rect:SetColor(c[1], c[2], c[3], (c[4] or 1) * self.alphaScale)
end

function SurfaceMT:ApplyTheme()
	local i = self.insets
	self.rect:SetInsets(i[1], i[2], i[3], i[4])
	self.rect:SetRadius(Theme.Radius(self.baseRadius))
	if self.borderRole then
		local b = Theme.Get(self.borderRole)
		self.rect:SetBorder(Theme.Border(self.frame) * self.borderWidth, b[1], b[2], b[3], b[4])
	else
		self.rect:SetBorder(0)
	end
	self:ApplyColor()
	if self.shadow then
		local sc = Theme.Get("shadow")
		local strength = Theme.m.shadow or 1
		self.shadow:SetColor(sc[1], sc[2], sc[3], (sc[4] or 0.5) * strength)
		self.shadow:SetShown(strength > 0)
	end
	return self
end

function SurfaceMT:Layout()
	self.rect:Layout()
end

-- Call after changing the owning frame's strata or level; the shadow sits in a
-- sibling frame and does not follow on its own.
function SurfaceMT:SyncShadow()
	if not self.shadow then return end
	self.shadow.frame:SetFrameStrata(self.frame:GetFrameStrata())
	self.shadow:SetFrameLevel(max(0, (self.frame:GetFrameLevel() or 1) - 1))
end

function SurfaceMT:SetShown(shown)
	self.rect:SetShown(shown)
	if self.shadow then self.shadow:SetShown(shown and (Theme.m.shadow or 1) > 0) end
	return self
end

function SurfaceMT:SetAlphaScale(scale)
	self.alphaScale = scale or 1
	self:ApplyColor()
	return self
end

--------------------------------------------------------------------------------
-- Hairlines
--------------------------------------------------------------------------------

local LineMT = {}
LineMT.__index = LineMT

function W.Hairline(frame, orientation, opts)
	opts = opts or {}
	local o = setmetatable({
		frame = frame,
		orientation = orientation,
		role = opts.color or "borderSubtle",
		insetStart = opts.insetStart or 0,
		insetEnd = opts.insetEnd or 0,
		offset = opts.offset or 0,
		anchor = opts.anchor,
		width = opts.width or 1,
	}, LineMT)
	o.tex = Draw.Hairline(frame, opts.layer or "BORDER", opts.subLevel)
	frame:HookScript("OnSizeChanged", function() o:Layout() end)
	o:ApplyTheme()
	return o
end

function LineMT:ApplyTheme()
	local c = Theme.Get(self.role)
	self.tex:SetColorTexture(c[1], c[2], c[3], c[4] or 1)
	self:Layout()
	return self
end

function LineMT:SetColorRole(role)
	self.role = role
	return self:ApplyTheme()
end

function LineMT:Layout()
	local t = Pixel.Size(self.frame) * self.width
	local f = self.frame
	self.tex:ClearAllPoints()
	if self.orientation == "horizontal" then
		local anchor = self.anchor or "TOP"
		if anchor == "TOP" then
			self.tex:SetPoint("TOPLEFT", f, "TOPLEFT", self.insetStart, -self.offset)
			self.tex:SetPoint("TOPRIGHT", f, "TOPRIGHT", -self.insetEnd, -self.offset)
		else
			self.tex:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", self.insetStart, self.offset)
			self.tex:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -self.insetEnd, self.offset)
		end
		self.tex:SetHeight(t)
	else
		local anchor = self.anchor or "LEFT"
		if anchor == "LEFT" then
			self.tex:SetPoint("TOPLEFT", f, "TOPLEFT", self.offset, -self.insetStart)
			self.tex:SetPoint("BOTTOMLEFT", f, "BOTTOMLEFT", self.offset, self.insetEnd)
		else
			self.tex:SetPoint("TOPRIGHT", f, "TOPRIGHT", -self.offset, -self.insetStart)
			self.tex:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -self.offset, self.insetEnd)
		end
		self.tex:SetWidth(t)
	end
	return self
end

function LineMT:SetShown(shown)
	self.tex:SetShown(shown and true or false)
	return self
end

--------------------------------------------------------------------------------
-- Icons
--------------------------------------------------------------------------------

function W.Icon(parent, name, size, role, layer)
	local tex = parent:CreateTexture(nil, layer or "ARTWORK")
	tex:SetSize(size, size)
	Draw.SetIcon(tex, name)
	local c = Theme.Get(role or "textSecondary")
	tex:SetVertexColor(c[1], c[2], c[3], c[4] or 1)
	tex.__wtwIcon = name
	tex.__wtwRole = role or "textSecondary"
	return tex
end

-- The mark over an empty state: its glyph in the accent colour on a soft disc
-- of the same colour. A faint grey glyph said "nothing here"; this says what
-- the place is for.
function W.EmptyMark(parent, icon, discSize, glyphSize)
	local mark = CreateFrame("Frame", nil, parent)
	mark:SetSize(discSize, discSize)
	mark.disc = Draw.NewRounded(mark, "ARTWORK", 0)
	mark.disc:SetRadius(ns.R.PILL)
	mark.icon = W.Icon(mark, icon, glyphSize, "accent", "OVERLAY")
	mark.icon:SetPoint("CENTER", mark, "CENTER", 0, 0)
	function mark:ApplyTheme()
		local c = Theme.Get("accent")
		self.disc:SetColor(c[1], c[2], c[3], 0.16)
		W.RefreshIcon(self.icon)
	end
	mark:ApplyTheme()
	return mark
end

function W.SetIconRole(tex, role, alpha)
	tex.__wtwRole = role
	local c = Theme.Get(role)
	tex:SetVertexColor(c[1], c[2], c[3], alpha or c[4] or 1)
end

function W.RefreshIcon(tex)
	if not tex or not tex.__wtwIcon then return end
	Draw.SetIcon(tex, tex.__wtwIcon)
	W.SetIconRole(tex, tex.__wtwRole or "textSecondary")
end

--------------------------------------------------------------------------------
-- Text
--------------------------------------------------------------------------------

function W.Text(parent, token, role, layer)
	local fs = parent:CreateFontString(nil, layer or "OVERLAY")
	fs:SetFontObject(Theme.Font(token))
	local c = Theme.Get(role or "textPrimary")
	fs:SetTextColor(c[1], c[2], c[3], c[4] or 1)
	fs:SetJustifyH("LEFT")
	fs:SetJustifyV("MIDDLE")
	fs.__wtwToken = token
	fs.__wtwRole = role or "textPrimary"
	return fs
end

-- Two font strings of different sizes anchored by their tops do not share a
-- baseline: the smaller one's baseline rides higher by roughly the difference
-- in ascent. A name and its timestamp on the same row have to sit on one line,
-- so the smaller string's top offset is pushed down by that difference.
--
-- 0.78 is the ascent fraction of the fonts the client ships and of the ones
-- players replace them with; it is close enough that the remaining error is
-- under half a pixel at every size on the type scale.
local ASCENT = 0.78

-- Extra downward offset for `fs` so its baseline matches a string set in
-- `referenceToken`. Zero when the two are the same size, so passing it through
-- unconditionally is safe.
function W.BaselineOffset(fs, referenceToken)
	local token = fs and fs.__wtwToken
	if not token or not referenceToken then return 0 end
	local mine = Theme.FontSize(token) or 0
	local theirs = Theme.FontSize(referenceToken) or 0
	if theirs <= mine then return 0 end
	return (theirs - mine) * ASCENT
end

function W.SetTextRole(fs, role, alpha)
	fs.__wtwRole = role
	local c = Theme.Get(role)
	fs:SetTextColor(c[1], c[2], c[3], alpha or c[4] or 1)
end

function W.RefreshText(fs)
	if not fs or not fs.__wtwToken then return end
	fs:SetFontObject(Theme.Font(fs.__wtwToken))
	-- A font object brings its own spacing, so a string that asked for more has
	-- to ask again.
	if fs.__wtwSpacing then fs:SetSpacing(fs.__wtwSpacing) end
	W.SetTextRole(fs, fs.__wtwRole or "textPrimary")
end

-- Space between the lines of a string that wraps, kept across theme changes.
function W.SetLineSpacing(fs, spacing)
	fs.__wtwSpacing = spacing
	fs:SetSpacing(spacing)
	return fs
end

-- Draws one string in a font other than the theme's, and puts the theme's back
-- when asked for nil. Used for the language picker: the only place in the addon
-- where a single line is written in a script the rest of the window is not.
function W.SetTextFont(fs, path)
	if not fs or not fs.__wtwToken then return end
	if path then
		fs:SetFont(path, Theme.FontSize(fs.__wtwToken), "")
	else
		fs:SetFontObject(Theme.Font(fs.__wtwToken))
	end
	fs.__wtwFontOverride = path
end

--------------------------------------------------------------------------------
-- Interaction state machine
--------------------------------------------------------------------------------

-- Attaches rest/hover/pressed/disabled handling to a frame. `onState` receives
-- the resolved state name so the caller decides what it means visually.
function W.MakeInteractive(frame, onState, opts)
	opts = opts or {}
	frame.__wtwState = "rest"
	frame.__wtwEnabled = true

	local function resolve()
		if not frame.__wtwEnabled then return "disabled" end
		if frame.__wtwSelected then return "selected" end
		if frame.__wtwPressed then return "pressed" end
		if frame.__wtwHover then return "hover" end
		return "rest"
	end

	local function update(instant)
		local state = resolve()
		if state == frame.__wtwState and not instant then return end
		frame.__wtwState = state
		onState(state, instant)
	end
	frame.UpdateVisualState = update

	frame:EnableMouse(true)
	frame:HookScript("OnEnter", function()
		frame.__wtwHover = true
		update()
		if frame.__wtwTooltip then ns.Tooltip.Schedule(frame, frame.__wtwTooltip) end
	end)
	frame:HookScript("OnLeave", function()
		frame.__wtwHover = false
		frame.__wtwPressed = false
		update()
		ns.Tooltip.Cancel(frame)
	end)
	frame:HookScript("OnMouseDown", function()
		if not frame.__wtwEnabled then return end
		frame.__wtwPressed = true
		update(true)
	end)
	frame:HookScript("OnMouseUp", function()
		frame.__wtwPressed = false
		update()
	end)
	if opts.hideOnHide ~= false then
		frame:HookScript("OnHide", function()
			frame.__wtwHover = false
			frame.__wtwPressed = false
			update(true)
			ns.Tooltip.Cancel(frame)
		end)
	end

	function frame:SetEnabled(enabled)
		frame.__wtwEnabled = enabled and true or false
		frame:EnableMouse(frame.__wtwEnabled)
		update(true)
	end
	function frame:IsEnabledState()
		return frame.__wtwEnabled
	end
	function frame:SetSelectedState(selected)
		frame.__wtwSelected = selected and true or false
		update()
	end
	function frame:IsSelectedState()
		return frame.__wtwSelected and true or false
	end

	update(true)
	return frame
end

-- How much of a window has to stay reachable. A window remembers where it was;
-- it does not remember what the screen was. A position saved at one resolution,
-- or on another character with a different UI scale, can come back with the
-- title bar past the edge -- and a title bar you cannot reach is a window you
-- cannot move, close, or get out of the way.
local ONSCREEN_MARGIN = 48

-- Corrects a remembered TOPLEFT, in UIParent's bottom-left coordinates, so that
-- this much of the window is on screen. Returns the position unchanged when it
-- already is, which is the normal case.
-- `left` and `top` are in the window's own units, which at an interface scale
-- other than 100 % are not the screen's: a window at 60 % is 1/0.6 as many of its
-- own units across the screen.
function W.ClampToScreen(left, top, width, height, scale)
	scale = (scale and scale > 0) and scale or 1
	local screenW = ((UIParent and UIParent:GetWidth()) or 0) / scale
	local screenH = ((UIParent and UIParent:GetHeight()) or 0) / scale
	if screenW <= 0 or screenH <= 0 then return left, top end
	width, height = width or 0, height or 0

	local margin = math.min(ONSCREEN_MARGIN, math.max(width, 1))
	left = math.max(margin - width, math.min(left, screenW - margin))
	-- The top edge carries the title bar, so it is the edge that must stay
	-- reachable: above the bottom of the screen, and not pushed off the top.
	top = math.max(math.min(ONSCREEN_MARGIN, height), math.min(top, screenH))
	return left, top
end

-- The mark on a window's resize grip, and how much of it shows at rest.
local GRIP_REST_ALPHA = 0.5

-- `above` is what the grip has to be drawn over. The grip is a sibling of the
-- window's content, and the content's own children sit several frame levels
-- higher: the composer's surface covered the mark completely, so the corner
-- could be dragged and nothing said so.
function W.GripMark(grip, above)
	grip:SetFrameLevel((above:GetFrameLevel() or 1) + 20)
	grip.icon = W.Icon(grip, "grip", ns.SZ.ICON_MARK, "textSecondary")
	grip.icon:SetPoint("CENTER")
	grip.icon:SetAlpha(GRIP_REST_ALPHA)
	grip:SetScript("OnEnter", function() grip.icon:SetAlpha(1) end)
	grip:SetScript("OnLeave", function() grip.icon:SetAlpha(GRIP_REST_ALPHA) end)
end

--------------------------------------------------------------------------------
-- Interface scale
--------------------------------------------------------------------------------

-- Every window and panel of the addon is scaled together, by scaling the frames
-- and not by rebuilding them: the layout that was designed and audited is the
-- one that is drawn, only smaller or larger, and nothing has to be told a new
-- size for each of its parts. The notification cards have a size setting of
-- their own and are left out.
local scaled = setmetatable({}, { __mode = "k" })

-- `remembersPosition`: the window saves where it is, and has to save again once
-- the scale has moved its numbers.
function W.BindUIScale(frame, remembersPosition)
	scaled[frame] = remembersPosition and "remembers" or true
	frame:SetScale(Theme.UIScale())
end

-- A frame's anchor offsets are in its own scale, so changing the scale moves a
-- window unless the offsets are changed with it. Only the single anchor to the
-- screen that every window here has is rescaled: the corner or the centre it was
-- placed by stays where it was and the window grows or shrinks from it.
function W.ApplyUIScale()
	local scale = Theme.UIScale()
	for frame, kind in pairs(scaled) do
		local old = frame:GetScale() or 1
		if math.abs(old - scale) > 0.0005 then
			local point, relTo, relPoint, x, y
			if frame:GetNumPoints() == 1 then point, relTo, relPoint, x, y = frame:GetPoint(1) end
			frame:SetScale(scale)
			if point and (relTo == nil or relTo == UIParent) then
				frame:ClearAllPoints()
				frame:SetPoint(point, UIParent, relPoint or point,
					(x or 0) * old / scale, (y or 0) * old / scale)
			end
			if kind == "remembers" then ns.Guard("W.ApplyUIScale", frame.SaveGeometry, frame) end
		end
	end
end

function W.SetTooltip(frame, text, subtext)
	if text then
		frame.__wtwTooltip = { text = text, subtext = subtext }
	else
		frame.__wtwTooltip = nil
	end
end

--------------------------------------------------------------------------------
-- Small helpers
--------------------------------------------------------------------------------

-- Fades a surface between two colour roles instead of snapping, which is what
-- makes hover feel like a desktop app rather than a game menu.
-- The same fade, to a colour rather than to a named role. For the states that
-- are a blend of two roles -- a focused field lifted a little off its own fill --
-- which have no role of their own and should not gain one: a role is a decision
-- a skin gets to make, and "6% lighter than whatever this skin's input is" is
-- not that.
function W.FadeSurfaceToColor(surface, key, r, g, b, a, duration)
	local currentR, currentG, currentB, currentA = surface.rect:GetColor()
	local from = { currentR or 0, currentG or 0, currentB or 0, currentA or 0 }
	if duration <= 0 or not Theme.AnimationsEnabled() then
		Anim.Stop(key)
		surface:SetColorOverride(r, g, b, a)
		return
	end
	Anim.Color(key, duration, from, { r, g, b, a }, function(nr, ng, nb, na)
		surface:SetColorOverride(nr, ng, nb, na)
	end)
end

function W.FadeSurfaceTo(surface, key, role, duration)
	local target = role and Theme.Get(role) or { 0, 0, 0, 0 }
	local currentR, currentG, currentB, currentA = surface.rect:GetColor()
	local from = { currentR or 0, currentG or 0, currentB or 0, currentA or 0 }
	if duration <= 0 or not Theme.AnimationsEnabled() then
		Anim.Stop(key)
		surface:SetColorOverride(target[1], target[2], target[3], target[4] or 1)
		return
	end
	Anim.Color(key, duration, from, target, function(r, g, b, a)
		surface:SetColorOverride(r, g, b, a)
	end)
end

--------------------------------------------------------------------------------
-- Window handles
--------------------------------------------------------------------------------

-- OnDoubleClick is a Button script: a plain Frame never receives it, so a title
-- bar that wants double-click-to-minimise has to time the presses itself.
local DOUBLE_CLICK = 0.30

-- opts: canMove() -> bool, onStartMove(), onStopMove(), onDoubleClick()
function W.MakeWindowHandle(handle, opts)
	local lastDown = 0
	handle:EnableMouse(true)

	handle:SetScript("OnMouseDown", function(_, button)
		if button ~= "LeftButton" then return end
		local now = GetTime()
		if opts.onDoubleClick and (now - lastDown) <= DOUBLE_CLICK then
			lastDown = 0
			if opts.onStopMove then ns.Guard("Window.stopMove", opts.onStopMove) end
			ns.Guard("Window.doubleClick", opts.onDoubleClick)
			return
		end
		lastDown = now
		if opts.canMove and not opts.canMove() then return end
		if opts.onStartMove then ns.Guard("Window.startMove", opts.onStartMove) end
	end)

	local function stop()
		if opts.onStopMove then ns.Guard("Window.stopMove", opts.onStopMove) end
	end
	handle:SetScript("OnMouseUp", stop)
	handle:HookScript("OnHide", stop)
end
