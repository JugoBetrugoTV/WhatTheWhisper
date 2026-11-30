-- WhatTheWhisper -- Minimap button.
--
-- Deliberately not LibDBIcon: that library is not in the library folder this
-- addon was pointed at, and a single draggable button is not worth a hard
-- dependency. It shows the unread count, which the LDB version could not.
--
-- The same count also goes to data-broker displays -- Titan Panel, ElvUI's
-- datatexts, Bazooka and the like -- when one is installed. Those carry
-- LibDataBroker themselves, so this addon neither embeds nor needs it: it asks
-- whether it is there, the way it asks for LibSharedMedia.
--
-- The button rides the *outside* of the minimap ring. Sitting on the ring, or
-- inside it, covers the map and fights every other addon's buttons for the same
-- pixels; a full button width clear of the edge is where a tray belongs.

local _, ns = ...
local Theme, W, Anim, Compat = ns.Theme, ns.Widgets, ns.Anim, ns.Compat
local CM = ns.ConversationManager
local L = ns.L

local MinimapButton = {}
ns.Minimap = MinimapButton

local button
-- Forward declared: the compartment entry and the broker feed are defined
-- below, next to the clicks they share with the button, but Update above them
-- has to keep their counts current.
local refreshCompartment, refreshBroker
local SIZE = 30
-- Clearance between the minimap's own edge and the near edge of the button.
local ORBIT_GAP = 3
-- Fallback for the rare client where the minimap has not been sized yet.
local MINIMAP_FALLBACK_W = 140
-- How far the cursor has to travel before a press counts as a drag rather than
-- a click. Without this the first OnUpdate after any press declared a drag, and
-- the click that ended it was swallowed -- so the button could not be clicked
-- at all.
local DRAG_SLOP = 4
-- At most this many names in the jump list and the tooltip. Beyond that the
-- list stops being a glance and starts being the sidebar.
local MAX_LISTED = 8

--------------------------------------------------------------------------------
-- Placement
--------------------------------------------------------------------------------

-- Measured rather than assumed: the minimap is not the same size on every
-- client, and players scale it. Half the map, the gap, half the button -- so the
-- button's near edge clears the ring by exactly ORBIT_GAP whatever the size.
local function orbitRadius()
	local minimap = _G.Minimap
	local width = minimap and minimap:GetWidth() or 0
	if not width or width <= 0 then width = MINIMAP_FALLBACK_W end
	return width / 2 + ORBIT_GAP + SIZE / 2
end

local function positionAt(angle)
	local minimap = _G.Minimap
	if not minimap or not button then return end
	local radians = math.rad(angle)
	local radius = orbitRadius()
	button:ClearAllPoints()
	button:SetPoint("CENTER", minimap, "CENTER",
		math.cos(radians) * radius, math.sin(radians) * radius)
end

-- Off the ring, the button can go anywhere on the screen. It is then a child of
-- UIParent rather than of the minimap, so it stays where it was put whatever a
-- minimap addon does with the map, and its spot is an offset from the screen's
-- centre in UIParent units, kept in the profile.
local function isFree()
	return ns.Setting("advanced.minimap.free") and true or false
end

local function minimapStore()
	local store = ns.db and ns.db.profile and ns.db.profile.advanced
	return store and store.minimap
end

-- Kept on screen whole: a button dragged half off the edge is one that cannot
-- be dragged back.
local function clampFree(x, y)
	local parent = UIParent
	local halfW = (parent:GetWidth() or 0) / 2 - SIZE / 2
	local halfH = (parent:GetHeight() or 0) / 2 - SIZE / 2
	return math.max(-halfW, math.min(halfW, x)), math.max(-halfH, math.min(halfH, y))
end

local function setFreePoint(x, y)
	local store = minimapStore()
	if not store then return end
	local point = store.point
	if type(point) ~= "table" then
		point = {}
		store.point = point
	end
	point[1], point[2] = x, y
end

-- Where the button is on screen right now, as a free offset. Taken when it
-- first comes off the ring, so it starts where it was rather than jumping to
-- the middle of the screen.
local function currentFreePoint()
	local bx, by = button:GetCenter()
	local px, py = UIParent:GetCenter()
	if not bx or not px then return 0, 0 end
	local ratio = (button:GetEffectiveScale() or 1) / (UIParent:GetEffectiveScale() or 1)
	return bx * ratio - px, by * ratio - py
end

local function positionFree(x, y)
	x, y = clampFree(x, y)
	button:ClearAllPoints()
	button:SetPoint("CENTER", UIParent, "CENTER", x, y)
end

--------------------------------------------------------------------------------
-- Who is waiting
--------------------------------------------------------------------------------

-- Threads with something unread, newest first. This is what the badge counts,
-- what the tooltip names and what the jump list offers.
local function unreadConversations()
	local out = {}
	-- Keyed by id, not an array: iterated with pairs, ordered here.
	for _, conv in pairs(CM.All()) do
		if (conv.unread or 0) > 0 then out[#out + 1] = conv end
	end
	-- Newest first, with the name as a tie break: two whispers can land in the
	-- same second, and a comparator that calls both orders equal is one
	-- table.sort is entitled to raise an error over.
	table.sort(out, function(a, b)
		local left, right = a.lastActivity or 0, b.lastActivity or 0
		if left ~= right then return left > right end
		return (a.id or "") < (b.id or "")
	end)
	return out
end

-- The names, or the slash command when there are none. Shared by the minimap
-- button and the compartment entry, which say the same thing in two places.
local function tooltipBody(waiting)
	if #waiting == 0 then return L["/wtw - toggle the messenger"] end
	local lines = {}
	for i = 1, math.min(#waiting, MAX_LISTED) do
		local conv = waiting[i]
		lines[#lines + 1] = ("%s  %d"):format(CM.DisplayName(conv), conv.unread)
	end
	if #waiting > MAX_LISTED then
		lines[#lines + 1] = ("+%d"):format(#waiting - MAX_LISTED)
	end
	lines[#lines + 1] = L["Right-click for the list"]
	return table.concat(lines, "\n")
end

local function refreshTooltip(waiting)
	if not button then return end
	W.SetTooltip(button, L["WhatTheWhisper"], tooltipBody(waiting))
end

--------------------------------------------------------------------------------
-- Clicks
--------------------------------------------------------------------------------

local function openConversation(id)
	ns.UI.Show()
	CM.Select(id)
	ns.UI.EnsureConversationOpen(id, false)
end

-- Left click. Opening straight into the thread that is waiting is the whole
-- point of a badge with a number on it: the player already knows there is
-- something to read, and one click should be enough to read it.
local function onLeftClick()
	if ns.UI.IsShown() then
		ns.UI.Toggle()
		return
	end
	local waiting = unreadConversations()
	if #waiting > 0 then
		openConversation(waiting[1].id)
	else
		ns.UI.Toggle()
	end
end

-- Right click: the names, then the rest. Everything the button can do is here,
-- so nothing depends on the player guessing a modifier. The list opens under
-- whatever was clicked: the button, or a broker display's own frame.
local function onRightClick(anchor)
	local entries = {}
	local waiting = unreadConversations()
	for i = 1, math.min(#waiting, MAX_LISTED) do
		local conv = waiting[i]
		local id = conv.id
		entries[#entries + 1] = {
			text = ("%s  (%d)"):format(CM.DisplayName(conv), conv.unread),
			icon = "chat",
			onClick = function() openConversation(id) end,
		}
	end
	if #entries > 0 then
		entries[#entries + 1] = { separator = true }
		entries[#entries + 1] = { text = L["Mark all as read"], icon = "sent",
			onClick = function()
				local all = unreadConversations()
				for i = 1, #all do CM.MarkRead(all[i].id) end
			end }
		entries[#entries + 1] = { separator = true }
	end
	entries[#entries + 1] = { text = L["Open"], icon = "logo",
		onClick = function() ns.UI.Show() end }
	entries[#entries + 1] = { text = L["Settings"], icon = "settings",
		onClick = function() ns.SettingsUI.Toggle() end }
	-- Only for the button itself: a broker display or the compartment has a place
	-- of its own.
	if not anchor then
		local free = isFree()
		entries[#entries + 1] = {
			text = free and L["Attach to the minimap"] or L["Place anywhere on screen"],
			icon = free and "dock" or "popout",
			onClick = function() ns.Options.Set("advanced.minimap.free", not free) end,
		}
	end
	entries[#entries + 1] = { text = L["Hide minimap button"], icon = "close",
		onClick = function()
			ns.Options.Set("advanced.minimap.hide", true)
		end }
	ns.Menu.Open(entries, { anchorTo = anchor or button, point = "TOPRIGHT",
		relPoint = "BOTTOMRIGHT", y = -ns.S.XS })
end

--------------------------------------------------------------------------------
-- Construction
--------------------------------------------------------------------------------

local function build()
	if button then return button end
	local minimap = _G.Minimap
	if not minimap then return nil end

	button = CreateFrame("Frame", "WhatTheWhisperMinimapButton", minimap)
	button:SetSize(SIZE, SIZE)
	button:EnableMouse(true)
	button:SetMovable(true)
	MinimapButton.Raise()

	button.surface = W.Surface(button, {
		color = "bg0", border = "borderStrong", radius = SIZE / 2, shadow = 6,
	})
	button.icon = W.Icon(button, "logo", ns.SZ.ICON_LOGO, "accent")
	button.icon:SetPoint("CENTER")

	button.badge = ns.Controls.Badge(button, { height = 14 })
	button.badge:SetPoint("CENTER", button, "TOPRIGHT", -2, -2)

	W.MakeInteractive(button, function(state, instant)
		local duration = instant and 0 or Theme.Duration("FAST")
		local role = (state == "pressed" and "selected")
			or (state == "hover" and "hover") or "bg0"
		W.FadeSurfaceTo(button.surface, button, role, duration)
	end)
	W.SetTooltip(button, L["WhatTheWhisper"], L["/wtw - toggle the messenger"])

	button:HookScript("OnMouseUp", function(self, mouseButton)
		if self.dragging or not self:IsMouseOver() then return end
		if mouseButton == "RightButton" then
			onRightClick()
		else
			onLeftClick()
		end
	end)

	-- Drag around the minimap edge, or anywhere when it is off the ring. The
	-- press only becomes a drag once the
	-- cursor has actually moved, so an ordinary click stays an ordinary click.
	-- HookScript: SetScript would take the pressed state MakeInteractive put here.
	button:HookScript("OnMouseDown", function(self, mouseButton)
		if mouseButton ~= "LeftButton" then return end
		self.dragging = false
		local startX, startY = GetCursorPosition()
		self:SetScript("OnUpdate", function()
			local minimapFrame = _G.Minimap
			local scale = minimapFrame:GetEffectiveScale() or 1
			local cx, cy = GetCursorPosition()
			if not self.dragging then
				local dx, dy = cx - (startX or cx), cy - (startY or cy)
				if (dx * dx + dy * dy) < (DRAG_SLOP * DRAG_SLOP) then return end
				self.dragging = true
			end
			if isFree() then
				local uiScale = UIParent:GetEffectiveScale() or 1
				local px, py = UIParent:GetCenter()
				if not px then return end
				local x, y = clampFree(cx / uiScale - px, cy / uiScale - py)
				setFreePoint(x, y)
				positionFree(x, y)
				return
			end
			cx, cy = cx / scale, cy / scale
			local mx, my = minimapFrame:GetCenter()
			if not mx then return end
			local angle = math.deg(math.atan2(cy - my, cx - mx))
			local store = minimapStore()
			if store then store.angle = angle end
			positionAt(angle)
		end)
	end)
	local function endDrag(self)
		self:SetScript("OnUpdate", nil)
		if self.dragging then
			-- Swallow the click that ended a drag.
			Anim.After(0, function() self.dragging = false end)
		end
	end
	button:HookScript("OnMouseUp", endDrag)
	button:HookScript("OnHide", endDrag)

	return button
end

--------------------------------------------------------------------------------
-- State
--------------------------------------------------------------------------------

-- One band above the minimap, and well above anything parented to it.
--
-- Sharing the minimap's own strata put the button in the same pile as the zone
-- text, the clock, the tracking button and every other addon's icon, where a
-- higher frame level anywhere else in that pile hides it. A band of its own is
-- the only placement that does not depend on what else is installed.
local STRATA_ABOVE = {
	BACKGROUND = "LOW", LOW = "MEDIUM", MEDIUM = "HIGH", HIGH = "DIALOG",
	DIALOG = "FULLSCREEN", FULLSCREEN = "FULLSCREEN_DIALOG",
	FULLSCREEN_DIALOG = "TOOLTIP", TOOLTIP = "TOOLTIP",
}
local BUTTON_LEVEL_LIFT = 8

function MinimapButton.Raise()
	local minimap = _G.Minimap
	if not button or not minimap then return end
	-- Off the ring it is a thing of its own on the screen, not part of the
	-- minimap's pile.
	if isFree() then
		button:SetFrameStrata("MEDIUM")
		button:SetFrameLevel(BUTTON_LEVEL_LIFT)
	else
		local base = minimap:GetFrameStrata() or "LOW"
		button:SetFrameStrata(STRATA_ABOVE[base] or "MEDIUM")
		button:SetFrameLevel((minimap:GetFrameLevel() or 1) + BUTTON_LEVEL_LIFT)
	end
	-- The shadow is a sibling frame, not a child, so it does not follow a new
	-- strata or a new parent on its own. Left behind, it kept the strata it was
	-- made with: once a minimap addon raised the map, the button moved up a
	-- band and the shadow did not, and with the parent changing it could end
	-- up drawn over the button as a dark square, or left where the button was.
	-- (Before the surface exists, during construction, there is none yet.)
	local shadow = button.surface and button.surface.shadow
	if shadow then
		local parent = button:GetParent()
		if parent and shadow.frame:GetParent() ~= parent then shadow.frame:SetParent(parent) end
		button.surface:SyncShadow()
	end
end

-- On the ring or wherever it was put, with the parent that goes with each.
function MinimapButton.Place()
	local minimap = _G.Minimap
	if not button or not minimap then return end
	if isFree() then
		local store = minimapStore()
		local point = store and store.point
		if type(point) ~= "table" or type(point[1]) ~= "number" or type(point[2]) ~= "number" then
			setFreePoint(currentFreePoint())
			point = store and store.point
		end
		if button:GetParent() ~= UIParent then button:SetParent(UIParent) end
		MinimapButton.Raise()
		positionFree(point and point[1] or 0, point and point[2] or 0)
	else
		if button:GetParent() ~= minimap then button:SetParent(minimap) end
		MinimapButton.Raise()
		positionAt(ns.Setting("advanced.minimap.angle") or 205)
	end
end

function MinimapButton.Update()
	if not ns.db then return end
	local hide = ns.Setting("advanced.minimap.hide")
	if hide then
		if button then
			Anim.Attention(button.badge, false)
			button:Hide()
		end
		-- Hiding the minimap button is exactly when the compartment entry
		-- becomes the way in, so it keeps counting.
		local count = ns.Setting("notifications.badge") and CM.TotalUnread() or 0
		refreshCompartment(count)
		refreshBroker(count)
		return
	end
	if not build() then return end
	-- Re-asserted on every update: another addon loading later can change the
	-- minimap's own strata out from under us, and the button has to follow.
	MinimapButton.Place()

	local waiting = unreadConversations()
	local count = ns.Setting("notifications.badge") and CM.TotalUnread() or 0
	button.badge:SetCount(count)
	-- Breathing, not flashing. Something is waiting; it is not an emergency.
	Anim.Attention(button.badge, count > 0)
	refreshTooltip(count > 0 and waiting or {})
	refreshCompartment(count)
	refreshBroker(count)

	button:Show()
end

--------------------------------------------------------------------------------
-- The addon compartment
--------------------------------------------------------------------------------

-- Modern clients collect every addon behind one button next to the minimap.
-- Being in there is how a player who hides minimap buttons -- which is most of
-- the reason that list exists -- still has a way in. It does the same two things
-- the minimap button does, because they are the same two things.
local compartment
local function compartmentEntry()
	if compartment then return compartment end
	compartment = {
		text = L["WhatTheWhisper"],
		icon = "Interface\\AddOns\\WhatTheWhisper\\Art\\Logo",
		notCheckable = true,
		func = function(_, inputData)
			if inputData and inputData.buttonName == "RightButton" then
				onRightClick()
			else
				onLeftClick()
			end
		end,
		funcOnEnter = function(self)
			local waiting = unreadConversations()
			refreshTooltip(#waiting > 0 and waiting or {})
			ns.Tooltip.Show(self, { text = L["WhatTheWhisper"],
				subtext = tooltipBody(waiting) })
		end,
		funcOnLeave = function() ns.Tooltip.Hide() end,
	}
	return compartment
end

function MinimapButton.RegisterCompartment()
	Compat.RegisterAddonCompartment(compartmentEntry())
end

-- The unread count, where the player can see it without opening the list.
function refreshCompartment(count)
	if not compartment then return end
	local text = L["WhatTheWhisper"]
	if count > 0 then text = ("%s (%d)"):format(text, count) end
	if compartment.text == text then return end
	compartment.text = text
	Compat.RefreshAddonCompartment()
end

--------------------------------------------------------------------------------
-- Data-broker displays
--------------------------------------------------------------------------------

local LOGO = "Interface\\AddOns\\WhatTheWhisper\\Art\\Logo"
local broker

local function brokerText(count)
	if count > 0 then return L["%d unread"]:format(count) end
	return L["No new messages"]
end

-- Registers the feed if a display has brought LibDataBroker along. Asked at
-- login, when every addon that loads with the game has, and again for any
-- that loads later. Returns whether the feed exists.
function MinimapButton.RegisterBroker()
	if broker then return true end
	local stub = _G.LibStub
	local ldb = stub and stub("LibDataBroker-1.1", true)
	if not ldb or type(ldb.NewDataObject) ~= "function" then return false end
	broker = ldb:NewDataObject("WhatTheWhisper", {
		type = "data source",
		label = L["WhatTheWhisper"],
		text = brokerText(0),
		icon = LOGO,
		OnClick = function(frame, mouseButton)
			if mouseButton == "RightButton" then onRightClick(frame) else onLeftClick() end
		end,
		OnTooltipShow = function(tooltip)
			if not tooltip or not tooltip.AddLine then return end
			tooltip:AddLine(L["WhatTheWhisper"])
			for text in tooltipBody(unreadConversations()):gmatch("[^\n]+") do
				tooltip:AddLine(text, 1, 1, 1)
			end
		end,
	})
	if not broker then return false end
	refreshBroker(ns.Setting("notifications.badge") and CM.TotalUnread() or 0)
	return true
end

-- Written only when it changes: every display redraws on every write.
function refreshBroker(count)
	if not broker then return end
	local text = brokerText(count)
	if broker.text ~= text then broker.text = text end
end

function MinimapButton.ApplyTheme()
	if not button then return end
	button.surface:SetRadius(SIZE / 2)
	button.surface:ApplyTheme()
	W.RefreshIcon(button.icon)
	button.badge:ApplyTheme()
	button.UpdateVisualState(true)
end
