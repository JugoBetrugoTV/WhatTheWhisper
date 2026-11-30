-- WhatTheWhisper -- Who you are talking to, spelled out.
--
-- The header line can only carry a few words before it starts truncating, and
-- what it carries is whatever happened to be known. This panel is the long form:
-- one labelled row per fact, every row the client can answer, and -- this is the
-- part that matters -- a row for the ones it has *not* answered, so a missing
-- guild reads as "not looked up yet" rather than as a hole in the window.
--
-- Nothing here is invented. A row whose value the client has never given says so
-- in as many words, and offers the one thing that would fill it in.

local _, ns = ...
local W, Compat, Theme = ns.Widgets, ns.Compat, ns.Theme
local PI = ns.PlayerInfo
local L = ns.L

local ProfilePanel = {}
ns.ProfilePanel = ProfilePanel

local P = {}

local PAD_X, PAD_Y = ns.S.LG, ns.S.SM
-- Two columns. Six facts stacked in one column is a tall panel using a quarter
-- of a wide window, and the window is wide.
local COLUMNS = 2
local COLUMN_GAP = ns.S.XL
local LOOKUP_H = 22


--------------------------------------------------------------------------------
-- What we know
--------------------------------------------------------------------------------

local function localizedClass(classFile)
	if not classFile then return nil end
	local names = _G.LOCALIZED_CLASS_NAMES_MALE
	return (names and names[classFile]) or classFile
end

-- Every row the panel can show, in the order it shows them. `value` returns the
-- text or nil; nil means the client has not told us, and the row then renders as
-- unknown rather than disappearing.
local FIELDS = {
	{ key = "class",  label = "Class",
	  value = function(e) return localizedClass(e and e.class) end },
	{ key = "level",  label = "Level",
	  value = function(e)
			if not e or not e.level or e.level <= 0 then return nil end
			return tostring(e.level)
		end },
	{ key = "race",   label = "Race",
	  value = function(e) return e and (e.raceName or e.race) end },
	{ key = "guild",  label = "Guild",
	  value = function(e)
			if not e or not e.guild or e.guild == "" then return nil end
			return "<" .. e.guild .. ">"
		end },
	{ key = "zone",   label = "Zone",
	  value = function(e)
			if not e or not e.zone or e.zone == "" then return nil end
			return e.zone
		end },
	{ key = "realm",  label = "Realm",
	  value = function(_, conv)
			if not conv or conv.isBN then return nil end
			return Compat.RealmOf(conv.id) or Compat.GetRealmName()
		end },
}

-- Forever has no realms a player would recognise, only the name of a ruleset
-- the client keeps internally, so the row that would show it is not there.
if not Compat.namesHaveRealms then
	for i = #FIELDS, 1, -1 do
		if FIELDS[i].key == "realm" then table.remove(FIELDS, i) end
	end
end

-- Battle.net threads are a different person altogether: there is no character
-- behind the name until they are playing one, so the panel says what the client
-- actually knows about the account instead of six empty character rows.
local BN_FIELDS = {
	{ key = "battletag", label = "BattleTag",
	  value = function(_, conv) return conv and conv.battleTag end },
	{ key = "character", label = "Character",
	  value = function(_, conv)
			if not conv or not conv.bnetAccountID then return nil end
			local _, _, _, character = Compat.GetBNAccountInfoByID(conv.bnetAccountID)
			return character
		end },
}

--------------------------------------------------------------------------------
-- Measurement
--------------------------------------------------------------------------------

-- Every measurement in this panel is a measurement of text, so every one of them
-- is a function of the font rather than a number. At a constant 18px row and a
-- constant 62px label column, turning the font size up walked "Class" straight
-- through "Level", and the row of values under them into each other.

local function rowHeight()
	return math.ceil(Theme.FontSize("SMALL")) + ns.S.SM
end

-- As wide as the longest label there is. There are eight of them and they are
-- right here, so guessing a width for a list already in hand would be a strange
-- thing to do -- and the guess has to be wrong in at least one of eleven
-- languages, which is how it was.
local function labelWidth()
	local fs = Theme.Measure("MICRO")
	fs:SetWordWrap(false)
	fs:SetWidth(0)
	local widest = 0
	for _, list in ipairs({ FIELDS, BN_FIELDS }) do
		for i = 1, #list do
			fs:SetText(L[list[i].label] or list[i].label or "")
			widest = math.max(widest, fs:GetStringWidth() or 0)
		end
	end
	return math.ceil(widest)
end

-- Below this a column would squeeze its values into ellipses, so the panel falls
-- back to one. Follows the label column, which follows the font.
local function minColumnWidth()
	return labelWidth() * 3
end

--------------------------------------------------------------------------------
-- Construction
--------------------------------------------------------------------------------

local function createRow(panel)
	local row = CreateFrame("Frame", nil, panel)
	row:SetHeight(rowHeight())
	row.label = W.Text(row, "MICRO", "textMuted")
	row.label:ClearAllPoints()
	row.label:SetPoint("LEFT", row, "LEFT", 0, 0)
	row.label:SetJustifyH("LEFT")
	row.label:SetWordWrap(false)
	-- The label is the quiet half of the pair and the value is the half
	-- somebody opened the panel to read, so they are not the same size.
	row.value = W.Text(row, "SUBHEAD", "textSecondary")
	row.value:ClearAllPoints()
	row.value:SetPoint("RIGHT", row, "RIGHT", 0, 0)
	row.value:SetJustifyH("LEFT")
	row.value:SetWordWrap(false)

	-- Both halves re-anchored to the measured column rather than to a constant,
	-- every time the panel lays out -- which is every time the font changes.
	function row:FitColumns(labelW)
		self:SetHeight(rowHeight())
		self.label:SetWidth(labelW)
		self.value:ClearAllPoints()
		self.value:SetPoint("LEFT", self, "LEFT", labelW + ns.S.SM, 0)
		self.value:SetPoint("RIGHT", self, "RIGHT", 0, 0)
	end
	return row
end

function ProfilePanel.New(parent)
	local panel = CreateFrame("Frame", nil, parent)
	for k, v in pairs(P) do panel[k] = v end
	panel.surface = W.Surface(panel, { color = "bg3" })
	panel.divider = W.Hairline(panel, "horizontal",
		{ anchor = "BOTTOM", color = "borderSubtle" })
	panel.rows = {}
	panel:Hide()

	-- The one action that can fill in a blank row, put where the blank rows are.
	panel.lookup = ns.Button.Text(panel, {
		-- Outlined, not filled. A filled button here rests on bg3, and the panel
		-- it sits on *is* bg3, so it was the same colour as its own background:
		-- a label floating in the corner with no button around it.
		text = L["Look up"], variant = "outline", minWidth = 84, height = LOOKUP_H,
		token = "MICRO", icon = "search", glyph = ns.SZ.ICON_GLYPH_XS,
		onClick = function() panel:Lookup() end,
	})
	panel.lookup:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -PAD_X, PAD_Y)
	panel.lookup:Hide()

	return panel
end

--------------------------------------------------------------------------------
-- Rendering
--------------------------------------------------------------------------------

function P:Row(index)
	local row = self.rows[index]
	if not row then
		row = createRow(self)
		self.rows[index] = row
	end
	return row
end

function P:SetConversation(conv)
	self.conv = conv
	self:Refresh()
end

function P:Refresh()
	local conv = self.conv
	if not conv or not self:IsShown() then return end

	local entry = not conv.isBN and PI.Get(conv.id) or nil
	local fields = conv.isBN and BN_FIELDS or FIELDS

	-- Looking somebody up is the list of their public profile pages, which every
	-- character has -- not a /who, which the client no longer lets an addon send.
	-- So it is offered for everyone but a Battle.net account.
	local canLookUp = not conv.isBN
	self.lookup:SetShown(canLookUp)

	local inner = (self:GetWidth() or 0) - PAD_X * 2
	local labelW = labelWidth()
	local rowH = rowHeight()
	local twoColumns = minColumnWidth() * COLUMNS + COLUMN_GAP

	-- The button beside the facts where the width allows it, so the panel takes the
	-- height of its rows and no more out of the thread. Only under them where
	-- standing beside them would cost the second column, which costs far more.
	local beside = false
	if canLookUp then
		local room = inner - (self.lookup:GetWidth() or 0) - COLUMN_GAP
		beside = room >= twoColumns
		if beside then inner = room end
		self.lookup:ClearAllPoints()
		if beside then
			self.lookup:SetPoint("TOPRIGHT", self, "TOPRIGHT", -PAD_X, -PAD_Y)
		else
			self.lookup:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", -PAD_X, PAD_Y)
		end
	end

	local columns = COLUMNS
	if inner < twoColumns then columns = 1 end
	local columnW = columns > 1
		and ((inner - COLUMN_GAP * (columns - 1)) / columns) or inner
	local perColumn = math.ceil(#fields / columns)

	for i = 1, #fields do
		local field = fields[i]
		local row = self:Row(i)
		-- pcall rather than ns.Guard: Guard reports and returns whether it went
		-- well, and what this needs is the answer. A field accessor that throws
		-- must not blank the other five rows, but it must still be reported.
		local ok, value = pcall(field.value, entry, conv)
		if not ok then
			ns.SoftError("ProfilePanel." .. tostring(field.key), value)
			value = nil
		end
		row:FitColumns(labelW)
		row.label:SetText(L[field.label])
		if value and value ~= "" then
			row.value:SetText(value)
			W.SetTextRole(row.value, "textSecondary")
		else
			-- Said out loud rather than left blank: an empty row looks like a
			-- bug, and "not known" is a fact about the client, not about them.
			row.value:SetText(L["not known"])
			W.SetTextRole(row.value, "textDisabled")
		end

		local column = math.floor((i - 1) / perColumn)
		local indexInColumn = (i - 1) % perColumn
		local x = PAD_X + column * (columnW + COLUMN_GAP)
		row:ClearAllPoints()
		row:SetPoint("TOPLEFT", self, "TOPLEFT", x, -(PAD_Y + indexInColumn * rowH))
		row:SetWidth(columnW)
		row:Show()
	end
	for i = #fields + 1, #self.rows do self.rows[i]:Hide() end
	local y = PAD_Y + perColumn * rowH

	-- Under the rows it gets a row of its own. Tucking it into whatever space the
	-- last column happens to leave means it lands on a value as soon as the column
	-- count or the field list changes.
	local height = y + PAD_Y + ((canLookUp and not beside) and (LOOKUP_H + ns.S.SM) or 0)
	if math.abs(height - (self:GetHeight() or 0)) > 0.5 then
		self:SetHeight(height)
		if self.onResize then ns.Guard("ProfilePanel.onResize", self.onResize) end
	end
end

function P:Lookup()
	local conv = self.conv
	if conv then ns.UI.ShowProfileLinks(conv.id) end
end

-- The player changed the language. Everything below was written once, when the
-- frame was built, which is exactly why none of it can notice on its own.
function P:Relocalize()
	self.lookup:SetText(L["Look up"])
	self:Refresh()
end

function P:ApplyTheme()
	self.surface:ApplyTheme()
	self.divider:ApplyTheme()
	self.lookup:ApplyTheme()
	for i = 1, #self.rows do
		W.RefreshText(self.rows[i].label)
		W.RefreshText(self.rows[i].value)
	end
	self:Refresh()
end

-- A first guess at the panel's height, used before it has ever been laid out.
-- Deliberately the largest of the two font sizes it might be built at, so the
-- window reserves too much rather than too little and the thread never has to
-- jump down by a line the first time the panel opens.
ProfilePanel.HEIGHT_HINT = PAD_Y * 2
	+ (ns.T.SMALL + ns.S.SM) * math.ceil(#FIELDS / COLUMNS)
