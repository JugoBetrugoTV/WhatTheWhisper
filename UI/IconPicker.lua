-- WhatTheWhisper -- Icon picker for group threads.
--
-- The same pictures the game's macro window offers, from the same lists. There
-- are many thousands of them on Retail, so the grid is virtual: only the rows
-- on screen exist as frames, and scrolling hands each cell a new icon. The list
-- is read when the dialog opens and let go when it closes; nothing of it stays
-- in memory between uses.
--
-- Clicking an icon chooses it. The picture is saved per thread in the profile,
-- never sent anywhere: nobody else sees it.

local _, ns = ...
local Theme, W, Anim = ns.Theme, ns.Widgets, ns.Anim
local L = ns.L

local Picker = {}
ns.IconPicker = Picker

local floor, max, min = math.floor, math.max, math.min

local COLS = 9
local VISIBLE_ROWS = 7
local CELL = 38
local ICON = 30
-- Icons are drawn with a dark bevel at their edge; trimming it keeps the
-- picture clean inside the round avatar and in the grid alike.
local TRIM = 0.08

local dialog
local icons -- the list while the dialog is open, nil otherwise
local currentID, currentIcon

--------------------------------------------------------------------------------
-- The icon list
--------------------------------------------------------------------------------

-- The client's lists hold file ids, or on some clients names under
-- Interface\Icons. Either way this is what a texture takes.
local function textureOf(value)
	local id = tonumber(value)
	if id then return id end
	if type(value) == "string" and value ~= "" then
		if value:find("[/\\]") then return value end
		return "Interface\\Icons\\" .. value
	end
	return nil
end

-- Spell icons first, then items, the way the macro window orders them. The
-- lists overlap, so each picture appears once.
local SOURCES = { "GetLooseMacroIcons", "GetMacroIcons", "GetLooseMacroItemIcons", "GetMacroItemIcons" }

local function readIcons()
	local list, seen, scratch = {}, {}, {}
	for _, name in ipairs(SOURCES) do
		local fn = _G[name]
		if type(fn) == "function" then
			wipe(scratch)
			if pcall(fn, scratch) then
				for i = 1, #scratch do
					local texture = textureOf(scratch[i])
					if texture and not seen[texture] then
						seen[texture] = true
						list[#list + 1] = texture
					end
				end
			end
		end
	end
	return list
end

Picker.TextureOf = textureOf
Picker.TRIM = TRIM

--------------------------------------------------------------------------------
-- Cells
--------------------------------------------------------------------------------

local function createCell(parent)
	local cell = CreateFrame("Frame", nil, parent)
	cell:SetSize(CELL, CELL)
	cell.surface = W.Surface(cell, { radius = ns.R.SM })
	cell.icon = cell:CreateTexture(nil, "ARTWORK")
	cell.icon:SetSize(ICON, ICON)
	cell.icon:SetPoint("CENTER")
	cell.icon:SetTexCoord(TRIM, 1 - TRIM, TRIM, 1 - TRIM)

	W.MakeInteractive(cell, function(state, instant)
		local role = (state == "pressed" and "pressed")
			or (state == "selected" and "selected")
			or (state == "hover" and "hover") or nil
		W.FadeSurfaceTo(cell.surface, cell, role, instant and 0 or Theme.Duration("FAST"))
	end)

	cell:HookScript("OnMouseUp", function(self, button)
		if button ~= "LeftButton" or not self:IsMouseOver() or not self.texture then return end
		Picker.Choose(self.texture)
	end)
	return cell
end

--------------------------------------------------------------------------------
-- Dialog
--------------------------------------------------------------------------------

local GRID_W = COLS * CELL + ns.SZ.SCROLLBAR_HIT
local GRID_H = VISIBLE_ROWS * CELL

local function render()
	local d = dialog
	if not d or not icons then return end
	local offset = d.grid:GetOffset()
	local first = floor(offset / CELL)
	local shift = offset - first * CELL
	for r = 0, VISIBLE_ROWS do
		for c = 0, COLS - 1 do
			local cell = d.cells[r * COLS + c + 1]
			local texture = icons[(first + r) * COLS + c + 1]
			if texture then
				cell:ClearAllPoints()
				cell:SetPoint("TOPLEFT", d.grid.viewport, "TOPLEFT", c * CELL, -(r * CELL - shift))
				if cell.texture ~= texture then
					cell.texture = texture
					cell.icon:SetTexture(texture)
				end
				cell:SetSelectedState(texture == currentIcon)
				cell:Show()
			else
				cell.texture = nil
				cell:Hide()
			end
		end
	end
end

local function build()
	if dialog then return dialog end
	local d = ns.Dialogs.Make("WhatTheWhisperIconDialog",
		GRID_W + ns.S.LG * 2, 200)

	d.hint = W.Text(d, "SMALL", "textSecondary")
	d.hint:SetPoint("TOPLEFT", d.header, "BOTTOMLEFT", ns.S.LG, -ns.S.MD)
	d.hint:SetPoint("RIGHT", d, "RIGHT", -ns.S.LG, 0)
	d.hint:SetJustifyH("LEFT")
	d.hint:SetWordWrap(true)

	d.grid = ns.Scroll.New(d, { barInset = 0 })
	d.grid:SetSize(GRID_W, GRID_H)
	d.grid:SetPoint("TOPLEFT", d.hint, "BOTTOMLEFT", 0, -ns.S.MD)
	d.grid.OnScrollChanged = function() render() end

	-- One row more than fits: the top row slides out while the next one is
	-- already sliding in.
	d.cells = {}
	for i = 1, (VISIBLE_ROWS + 1) * COLS do
		d.cells[i] = createCell(d.grid.viewport)
		d.cells[i]:Hide()
	end

	d.empty = W.Text(d, "SMALL", "textMuted")
	d.empty:SetPoint("CENTER", d.grid, "CENTER", 0, 0)
	d.empty:SetJustifyH("CENTER")

	d.reset = ns.Button.Text(d, {
		text = L["Use the default picture"], variant = "ghost",
		onClick = function() Picker.Choose(nil) end,
	})
	d.reset:SetPoint("BOTTOMLEFT", d, "BOTTOMLEFT", ns.S.LG, ns.S.LG)

	-- Let go of the list: it is large, and nothing needs it until next time.
	d:HookScript("OnHide", function()
		icons = nil
		currentID, currentIcon = nil, nil
		for i = 1, #d.cells do
			d.cells[i].texture = nil
			d.cells[i].icon:SetTexture(nil)
		end
		ns.Tooltip.Hide()
	end)

	function d:ApplyTheme()
		d.surface:ApplyTheme()
		d.header.divider:ApplyTheme()
		W.RefreshText(d.title)
		W.RefreshText(d.hint)
		W.RefreshText(d.empty)
		d.close:ApplyTheme()
		d.reset:ApplyTheme()
		d.grid:ApplyTheme()
		for i = 1, #d.cells do d.cells[i].surface:ApplyTheme() end
		render()
	end

	dialog = d
	ns.Dialogs.iconDialog = d
	return d
end

--------------------------------------------------------------------------------
-- Public
--------------------------------------------------------------------------------

function Picker.Open(conv)
	if not conv or not conv.isGroup then return end
	local d = build()
	currentID = conv.id
	currentIcon = ns.ConversationManager.GetIcon(conv.id)
	icons = readIcons()

	d.title:SetText(L["Choose a picture"])
	d.hint:SetText(L["For %s. Only you see it."]:format(ns.ConversationManager.DisplayName(conv)))
	d.empty:SetText(L["This client has no icons to choose from."])
	d.empty:SetShown(#icons == 0)
	d.reset:SetText(L["Use the default picture"])
	d.reset:SetEnabled(currentIcon ~= nil)

	local hintH = d.hint:GetStringHeight() or 14
	d:SetHeight(ns.SZ.TITLEBAR_H + 4 + ns.S.MD + hintH + ns.S.MD + GRID_H
		+ ns.S.LG + (d.reset:GetHeight() or 32) + ns.S.LG)
	d:Show()

	local rows = math.ceil(#icons / COLS)
	d.grid:SetContentHeight(rows * CELL)
	-- Open on the picture already chosen, in the middle of the grid.
	local start = 0
	if currentIcon then
		for i = 1, #icons do
			if icons[i] == currentIcon then
				start = (floor((i - 1) / COLS) - floor(VISIBLE_ROWS / 2)) * CELL
				break
			end
		end
	end
	-- Clamped here as well: on the frame the dialog opens the viewport may not
	-- have its height yet, and the grid's own limit would then be too generous.
	local limit = max(0, rows * CELL - GRID_H)
	d.grid:SetOffset(max(0, min(start, limit)), false)
	render()
	Anim.PopIn(d, Theme.Duration("SLOW"), 0.98)
end

-- texture nil goes back to the thread's usual picture.
function Picker.Choose(texture)
	local id = currentID
	if dialog then dialog:Hide() end
	if id then ns.ConversationManager.SetIcon(id, texture) end
end
