-- WhatTheWhisper -- The main window.
--
-- Title bar, sidebar, optional tab strip and the conversation view, plus the
-- window behaviour people expect from a desktop app: drag, resize from any edge,
-- a draggable splitter, remembered geometry, Escape to close.

local _, ns = ...
local Theme, W, Anim, Pixel, Compat = ns.Theme, ns.Widgets, ns.Anim, ns.Pixel, ns.Compat
local CM = ns.ConversationManager
local L = ns.L

local MainWindow = {}
ns.MainWindow = MainWindow

local max, min = math.max, math.min

local M = {}

local frame

--------------------------------------------------------------------------------
-- Construction
--------------------------------------------------------------------------------

-- Returns the window only if it has already been built. Used by the event
-- handlers so a player who never opens the messenger never pays for its ~250
-- frames; the window catches up with a full refresh the first time it is shown.
function MainWindow.Existing()
	return frame
end

function MainWindow.Get()
	if frame then return frame end

	frame = CreateFrame("Frame", "WhatTheWhisperFrame", UIParent)
	for k, v in pairs(M) do frame[k] = v end

	W.BindUIScale(frame, true)
	frame:SetFrameStrata(ns.UI.WindowStrata())
	frame:SetToplevel(true)
	frame:SetMovable(true)
	frame:SetResizable(true)
	frame:SetClampedToScreen(true)
	frame:EnableMouse(true)
	frame:Hide()
	Compat.SetResizeBounds(frame,
		ns.SZ.WINDOW_MIN_W, ns.SZ.WINDOW_MIN_H, ns.SZ.WINDOW_MAX_W, ns.SZ.WINDOW_MAX_H)

	frame.surface = W.Surface(frame, {
		color = "bg0", border = "borderSubtle", radius = ns.R.LG, shadow = 18,
	})

	------------------------------------------------------------------ titlebar
	local title = CreateFrame("Frame", nil, frame)
	title:SetHeight(ns.SZ.TITLEBAR_H)
	title:SetPoint("TOPLEFT")
	title:SetPoint("TOPRIGHT")
	title:EnableMouse(true)
	-- The title bar is the sidebar's surface carried up to the top of the
	-- window, with no rule under it: title, list and conversation header read
	-- as one piece of chrome around the thread, the way a desktop messenger is
	-- built. It stops a hairline inside the window's own border.
	local edge = Theme.Border(frame)
	title.surface = W.Surface(title, {
		color = "bg1", radius = ns.R.LG, insets = { edge, edge, edge, 0 },
	})
	title.surface:SetCorners(true, true, false, false)
	frame.titlebar = title

	title.mark = W.Icon(title, "logo", ns.SZ.ICON_LOGO, "accent")
	title.mark:SetPoint("LEFT", title, "LEFT", ns.S.MD + 1, 0)

	title.label = W.Text(title, "SMALL_STRONG", "textSecondary")
	title.label:SetPoint("LEFT", title.mark, "RIGHT", ns.S.SM, 0)
	title.label:SetText(L["WhatTheWhisper"])

	title.badge = ns.Controls.Badge(title, { height = 16 })
	title.badge:SetPoint("LEFT", title.label, "RIGHT", ns.S.SM, 0)

	local function titleButton(icon, tooltip, onClick, tooltipSub)
		return ns.Button.Icon(title, {
			icon = icon, size = ns.SZ.ICON_BTN_SM, glyph = ns.SZ.ICON_GLYPH_SM,
			tooltip = tooltip, tooltipSub = tooltipSub, onClick = onClick,
		})
	end

	title.close = titleButton("close", L["Close"], function() ns.UI.Hide() end)
	title.close:SetPoint("RIGHT", title, "RIGHT", -ns.S.SM, 0)

	title.minimize = titleButton("minimize", L["Minimize"], function() ns.UI.Minimize() end)
	title.minimize:SetPoint("RIGHT", title.close, "LEFT", -2, 0)

	title.settings = titleButton("settings", L["Settings"], function() ns.SettingsUI.Toggle() end)
	title.settings:SetPoint("RIGHT", title.minimize, "LEFT", -2, 0)

	-- Named for what it shows rather than for the effect it uses, and only there
	-- when there is more than one window to show. "Overview" on its own, on a
	-- session with a single window, is a button that darkens the screen and puts
	-- that window in the middle of it -- which reads as a bug, not a feature.
	title.expose = titleButton("grid", L["All windows"], function() ns.Expose.Toggle() end,
		L["Show every open conversation window side by side."])
	title.expose:SetPoint("RIGHT", title.settings, "LEFT", -2, 0)
	title.expose:Hide()

	W.MakeWindowHandle(title, {
		canMove = function() return not ns.Setting("layout.locked") end,
		onStartMove = function()
			frame:StartMoving()
			frame.moving = true
		end,
		onStopMove = function()
			if not frame.moving then return end
			frame.moving = false
			frame:StopMovingOrSizing()
			frame:SavePosition()
		end,
		onDoubleClick = function() frame:ToggleCollapsed() end,
	})

	-------------------------------------------------------------------- body
	frame.sidebar = ns.Sidebar.New(frame)
	frame.sidebar:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, 0)
	frame.sidebar:SetPoint("BOTTOM", frame, "BOTTOM", 0, 0)
	frame.sidebar:SetWidth(ns.Setting("layout.sidebarWidth") or ns.SZ.SIDEBAR_W)

	-- Straddles the boundary so half the grab area is over each panel, and sits
	-- above both so the handle wins the cursor there. Neither panel is inset for
	-- it: a dead strip between the list and the thread would be visible.
	frame.splitter = CreateFrame("Frame", nil, frame)
	frame.splitter:SetWidth(ns.SZ.SPLITTER_HIT)
	frame.splitter:SetPoint("TOP", frame.sidebar, "TOPRIGHT", 0, 0)
	frame.splitter:SetPoint("BOTTOM", frame.sidebar, "BOTTOMRIGHT", 0, 0)
	frame.splitter:SetFrameLevel(frame.sidebar:GetFrameLevel() + 10)
	frame.splitter:EnableMouse(true)
	frame.splitter:SetScript("OnEnter", function() frame:SetSplitterHighlight(true) end)
	frame.splitter:SetScript("OnLeave", function() frame:SetSplitterHighlight(false) end)
	frame.splitter:SetScript("OnMouseDown", function(self)
		self.dragging = true
		self:SetScript("OnUpdate", function()
			local x = select(1, GetCursorPosition()) / (frame:GetEffectiveScale() or 1)
			frame:SetSidebarWidth(x - (frame:GetLeft() or 0))
		end)
	end)
	local function endSplit(self)
		if not self.dragging then return end
		self.dragging = false
		self:SetScript("OnUpdate", nil)
		local store = ns.db and ns.db.profile and ns.db.profile.layout
		if store then store.sidebarWidth = frame.sidebar:GetWidth() end
	end
	frame.splitter:SetScript("OnMouseUp", endSplit)
	frame.splitter:SetScript("OnHide", endSplit)

	frame.tabs = ns.Tabs.New(frame)
	frame.tabs:SetPoint("TOPLEFT", frame.sidebar, "TOPRIGHT", 0, 0)
	frame.tabs:SetPoint("TOPRIGHT", frame, "TOPRIGHT", 0, -ns.SZ.TITLEBAR_H)

	frame.view = ns.ConversationView.New(frame)
	-- Tab in the composer: the next conversation, and the keyboard stays in the
	-- composer, which is the same field showing the next thread.
	frame.view.onTab = function(shift)
		local id = frame:NeighbourOf(ns.ConversationManager.SelectedID(), shift and -1 or 1)
		if id then ns.ConversationManager.Select(id) end
	end
	frame.view:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", 0, 0)
	frame.view:SetPoint("LEFT", frame.sidebar, "RIGHT", 0, 0)

	-------------------------------------------------------------- resize grips
	frame.grip = CreateFrame("Frame", nil, frame)
	frame.grip:SetSize(ns.SZ.RESIZE_GRIP, ns.SZ.RESIZE_GRIP)
	frame.grip:SetPoint("BOTTOMRIGHT", frame, "BOTTOMRIGHT", -2, 2)
	frame.grip:EnableMouse(true)
	W.GripMark(frame.grip, frame.view)
	frame.grip:SetScript("OnMouseDown", function()
		if ns.Setting("layout.locked") then return end
		frame:StartSizing("BOTTOMRIGHT")
		frame.sizing = true
	end)
	frame.grip:SetScript("OnMouseUp", function()
		if not frame.sizing then return end
		frame.sizing = false
		frame:StopMovingOrSizing()
		frame:SaveGeometry()
	end)

	frame:HookScript("OnSizeChanged", function()
		frame:Relayout()
	end)
	frame:SetScript("OnMouseDown", function() frame:Raise() end)

	-- Escape closes the window, exactly like every other panel in the game.
	if type(_G.UISpecialFrames) == "table" then
		local found
		for i = 1, #_G.UISpecialFrames do
			if _G.UISpecialFrames[i] == "WhatTheWhisperFrame" then found = true break end
		end
		if not found then table.insert(_G.UISpecialFrames, "WhatTheWhisperFrame") end
	end

	frame:RestoreGeometry()
	frame:Relayout()
	return frame
end

--------------------------------------------------------------------------------
-- Layout
--------------------------------------------------------------------------------

function M:SetSplitterHighlight(on)
	if not self.splitterTex then
		self.splitterTex = self.splitter:CreateTexture(nil, "OVERLAY")
		self.splitterTex:SetPoint("TOP", self.sidebar, "TOPRIGHT", 0, 0)
		self.splitterTex:SetPoint("BOTTOM", self.sidebar, "BOTTOMRIGHT", 0, 0)
		self.splitterTex:SetAlpha(0)
	end
	-- Two physical pixels, recomputed on every call: the UI scale can change
	-- between hovers and a hairline frozen at the old scale looks blurry.
	self.splitterTex:SetWidth(Pixel.Size(self.splitter) * 2)
	local c = Theme.Get("accent")
	self.splitterTex:SetColorTexture(c[1], c[2], c[3], 1)
	Anim.FadeTo(self.splitterTex, on and 0.9 or 0, Theme.Duration("FAST"))
end

function M:SetSidebarWidth(width)
	local maxWidth = min(ns.SZ.SIDEBAR_MAX_W, (self:GetWidth() or 900) - 320)
	width = min(max(width, ns.SZ.SIDEBAR_RAIL_W), max(ns.SZ.SIDEBAR_RAIL_W, maxWidth))
	-- Snap through the compact threshold so the rail feels intentional.
	if width > ns.SZ.SIDEBAR_RAIL_W + 16 and width < ns.SZ.SIDEBAR_COMPACT_AT then
		width = ns.SZ.SIDEBAR_COMPACT_AT
	elseif width <= ns.SZ.SIDEBAR_RAIL_W + 16 then
		width = ns.SZ.SIDEBAR_RAIL_W
	end
	self.sidebar:SetWidth(width)
end

-- The conversation `step` places away from `id` in the list the player can
-- see -- the sidebar as it is filtered right now, or the tabs when there is no
-- sidebar -- wrapping round at either end. nil when that list is empty or holds
-- only this one.
function M:NeighbourOf(id, step)
	local ids = {}
	if self.sidebar:IsShown() then
		for _, conv in ipairs(self.sidebar.filtered) do ids[#ids + 1] = conv.id end
	else
		for _, tabID in ipairs(ns.UI.GetTabOrder()) do ids[#ids + 1] = tabID end
	end
	if #ids == 0 then return nil end
	local at
	for i = 1, #ids do
		if ids[i] == id then at = i break end
	end
	if not at then return ids[step > 0 and 1 or #ids] end
	local target = ids[(at - 1 + step) % #ids + 1]
	if target == id then return nil end
	return target
end

-- The title bar is the whole window while it is minimised, so then it carries all
-- four corners and stays inside the border at the bottom as well.
function M:ApplyTitleShape()
	local title = self.titlebar
	local edge = Theme.Border(self)
	title.surface.insets = { edge, edge, edge, self.collapsed and edge or 0 }
	title.surface:ApplyTheme()
	title.surface:SetCorners(true, true, self.collapsed and true or false,
		self.collapsed and true or false)
end

-- Minimise: the window down to its title bar, with the unread count still in it.
-- This button used to do exactly what the close button beside it does.
function M:ToggleCollapsed(force)
	local collapse = force
	if collapse == nil then collapse = not self.collapsed end
	collapse = collapse and true or false
	if collapse == (self.collapsed or false) then return end
	self.collapsed = collapse
	-- By its top edge: a window still on its centre anchor would shrink towards the
	-- middle of the screen and take the title bar with it.
	local left, top = self:GetLeft(), self:GetTop()
	if left and top then
		self:ClearAllPoints()
		self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
	end
	if collapse then
		self.restoreHeight = self:GetHeight()
		self:SetHeight(ns.SZ.TITLEBAR_H)
		ns.Menu.Close()
		ns.EmojiPicker.Close()
	else
		self:SetHeight(self.restoreHeight or ns.SZ.WINDOW_H)
	end
	self:Relayout()
	-- The thread is on screen again, so what is in it has been seen.
	if not collapse and CM.SelectedID() then CM.Select(CM.SelectedID()) end
end

function M:Relayout()
	self:ApplyTitleShape()
	self.grip:SetShown(not self.collapsed)
	if self.collapsed then
		self.sidebar:Hide()
		self.splitter:Hide()
		self.tabs:Hide()
		self.view:Hide()
		return
	end
	self.view:Show()

	local mode = ns.Setting("layout.mode") or "sidebar"

	local showSidebar = (mode ~= "tabbed")
	local showTabs = (mode ~= "sidebar")

	self.sidebar:SetShown(showSidebar)
	self.splitter:SetShown(showSidebar)
	self.tabs:SetShown(showTabs)

	self.view:ClearAllPoints()
	self.view:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", 0, 0)
	if showSidebar then
		self.view:SetPoint("LEFT", self.sidebar, "RIGHT", 0, 0)
	else
		self.view:SetPoint("LEFT", self, "LEFT", 0, 0)
	end
	if showTabs then
		self.tabs:ClearAllPoints()
		self.tabs:SetPoint("TOPRIGHT", self, "TOPRIGHT", 0, -ns.SZ.TITLEBAR_H)
		if showSidebar then
			self.tabs:SetPoint("TOPLEFT", self.sidebar, "TOPRIGHT", 0, 0)
		else
			self.tabs:SetPoint("TOPLEFT", self, "TOPLEFT", 0, -ns.SZ.TITLEBAR_H)
		end
		self.view:SetPoint("TOP", self.tabs, "BOTTOM", 0, 0)
	else
		self.view:SetPoint("TOP", self, "TOP", 0, -ns.SZ.TITLEBAR_H)
	end

	-- Round whichever surfaces touch the window's own corners.
	self.view:SetOuterCorners(false, false, not showSidebar, true)
	self.sidebar.surface:SetRadius(ns.R.LG)
	self.sidebar.surface:SetCorners(false, false, showSidebar, false)

	-- Give the conversation room before the sidebar gets its ideal width.
	if showSidebar then
		local available = (self:GetWidth() or ns.SZ.WINDOW_W) - 320
		if (self.sidebar:GetWidth() or 0) > available then
			self.sidebar:SetWidth(max(ns.SZ.SIDEBAR_RAIL_W, available))
		end
	end
end

--------------------------------------------------------------------------------
-- Geometry persistence
--------------------------------------------------------------------------------

-- The layout section, or nil once AceDB has stripped it -- which it does at
-- PLAYER_LOGOUT, before this addon's own logout handler has necessarily run.
-- Writing a window position into a table that is being serialised this instant
-- is both impossible and pointless, so the savers stand down rather than throw.
local function layoutStore()
	return ns.db and ns.db.profile and ns.db.profile.layout
end

function M:SavePosition()
	local store = layoutStore()
	if not store or not store.remember then return end
	local left, top = self:GetLeft(), self:GetTop()
	if not left or not top then return end
	self:ClearAllPoints()
	self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
	store.point = { left = left, top = top }
end

function M:SaveGeometry()
	self:SavePosition()
	local store = layoutStore()
	if not store or not store.remember then return end
	store.width = self:GetWidth()
	store.height = self.collapsed and self.restoreHeight or self:GetHeight()
end

function M:RestoreGeometry()
	local layout = ns.Setting("layout")
	self:SetSize(
		min(max(layout.width or ns.SZ.WINDOW_W, ns.SZ.WINDOW_MIN_W), ns.SZ.WINDOW_MAX_W),
		min(max(layout.height or ns.SZ.WINDOW_H, ns.SZ.WINDOW_MIN_H), ns.SZ.WINDOW_MAX_H))
	self:ClearAllPoints()
	local point = layout.point
	if point and point.left and point.top then
		local left, top = W.ClampToScreen(point.left, point.top,
			self:GetWidth(), self:GetHeight(), self:GetScale())
		self:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
	else
		self:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
	end
	self:SetSidebarWidth(layout.sidebarWidth or ns.SZ.SIDEBAR_W)
end

function M:ResetGeometry()
	local store = layoutStore()
	if not store then return end
	self.collapsed = nil
	store.point = nil
	store.width = ns.SZ.WINDOW_W
	store.height = ns.SZ.WINDOW_H
	store.sidebarWidth = ns.SZ.SIDEBAR_W
	self:RestoreGeometry()
	self:Relayout()
end

--------------------------------------------------------------------------------
-- Refresh hooks
--------------------------------------------------------------------------------

function M:RefreshUnreadBadge()
	self.titlebar.badge:SetCount(CM.TotalUnread())
end

-- The overview only exists when there is more than one window to lay out, so
-- the button that opens it only exists then too.
function M:RefreshWindowButtons()
	local windows = 1
	ns.Popout.Each(function() windows = windows + 1 end)
	self.titlebar.expose:SetShown(windows > 1)
end

-- The player changed the language. Everything below was written once, when the
-- frame was built, which is exactly why none of it can notice on its own.
function M:Relocalize()
	local title = self.titlebar
	title.label:SetText(L["WhatTheWhisper"])
	W.SetTooltip(title.close, L["Close"])
	W.SetTooltip(title.minimize, L["Minimize"])
	W.SetTooltip(title.settings, L["Settings"])
	W.SetTooltip(title.expose, L["All windows"],
		L["Show every open conversation window side by side."])
	self.sidebar:Relocalize()
	self.view:Relocalize()
end

function M:ApplyTheme()
	self.surface:ApplyTheme()
	-- Inside the window's border rather than over it.
	self:ApplyTitleShape()
	W.RefreshIcon(self.titlebar.mark)
	W.RefreshText(self.titlebar.label)
	self.titlebar.badge:ApplyTheme()
	self.titlebar.close:ApplyTheme()
	self.titlebar.minimize:ApplyTheme()
	self.titlebar.settings:ApplyTheme()
	self.titlebar.expose:ApplyTheme()
	W.RefreshIcon(self.grip.icon)
	self.sidebar:ApplyTheme()
	self.tabs:ApplyTheme()
	self.view:ApplyTheme()
	self:Relayout()
end
