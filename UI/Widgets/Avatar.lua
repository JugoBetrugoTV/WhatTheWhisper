-- WhatTheWhisper -- Avatars.
--
-- Three sources, in order of how much they actually tell you:
--   1. the live unit portrait, when that player happens to be in range
--   2. the class icon, when the class is known from a GUID, roster or /who
--   3. a class-coloured disc with the first character of the name
-- Anything the client cannot tell us falls through to the next one, so there is
-- never an empty square.
--
-- Group threads are the exception. One can be given a picture from the game's
-- macro icons (UI/IconPicker.lua), and that is shown first. Without one, the
-- Guild and Officer threads wear your guild's crest, its emblem on a disc in
-- the tabard's colour. No crest yet (not in a guild, or the client has not sent
-- the tabard) and they are a disc with an initial like any other group.

local _, ns = ...
local Theme, W, Draw, Compat, Text = ns.Theme, ns.Widgets, ns.Draw, ns.Compat, ns.Text

local Avatar = {}
ns.Avatar = Avatar

local STATUS_RING = 2

function Avatar.New(parent, size)
	local a = CreateFrame("Frame", nil, parent)
	a:SetSize(size, size)
	a.size = size

	-- Background disc, always drawn: it is the fallback and the ring behind a
	-- class icon that does not fill its square.
	a.disc = a:CreateTexture(nil, "BACKGROUND")
	a.disc:SetTexture(Draw.TEX_ROUND, "CLAMP", "CLAMP")
	a.disc:SetAllPoints(a)

	a.image = a:CreateTexture(nil, "ARTWORK")
	a.image:SetPoint("TOPLEFT", a, "TOPLEFT", 0, 0)
	a.image:SetPoint("BOTTOMRIGHT", a, "BOTTOMRIGHT", 0, 0)
	a.image:Hide()

	local masked = Draw.MaskCircle(a, a.image)
	a.masked = masked
	-- The picture sits inside a ring of the person's own colour: their class, or
	-- the colour their name came to. With masks the image is circular and the
	-- ring is the disc behind it; without them the same inset square leaves the
	-- same ring, so the footprint and palette are one thing on every client.
	-- Left off the smallest avatars, where two pixels of it would be most of the
	-- picture.
	function a:LayoutImage()
		local inset = (self.size or size) >= 28 and 2 or 0
		self.image:ClearAllPoints()
		self.image:SetPoint("TOPLEFT", self, "TOPLEFT", inset, -inset)
		self.image:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", -inset, inset)
	end
	a:LayoutImage()

	-- Guild crest. [3] is the emblem, which is all most clients need: the disc
	-- behind it takes the tabard's colour. Clients that only hand out the
	-- guild bank's logo give it as upper and lower halves of background [1, 2]
	-- and emblem [3, 4].
	a.crest = {}
	for i, layer in ipairs({ "BORDER", "BORDER", "ARTWORK", "ARTWORK" }) do
		local t = a:CreateTexture(nil, layer, nil, i)
		t:Hide()
		a.crest[i] = t
	end

	a.initials =W.Text(a, size >= 36 and "BODY" or "MICRO", "onAccent", "OVERLAY")
	a.initials:ClearAllPoints()
	a.initials:SetPoint("CENTER", a, "CENTER", 0, 0)
	a.initials:SetJustifyH("CENTER")

	-- Status dot with a cut-out ring so it reads on any background.
	a.statusRing = a:CreateTexture(nil, "OVERLAY", nil, 1)
	a.statusRing:SetTexture(Draw.TEX_ROUND, "CLAMP", "CLAMP")
	a.statusRing:SetSize(ns.SZ.STATUS_DOT + STATUS_RING * 2, ns.SZ.STATUS_DOT + STATUS_RING * 2)
	a.statusRing:SetPoint("BOTTOMRIGHT", a, "BOTTOMRIGHT", 1, -1)
	a.statusRing:Hide()

	a.status = a:CreateTexture(nil, "OVERLAY", nil, 2)
	a.status:SetTexture(Draw.TEX_ROUND, "CLAMP", "CLAMP")
	a.status:SetSize(ns.SZ.STATUS_DOT, ns.SZ.STATUS_DOT)
	a.status:SetPoint("CENTER", a.statusRing, "CENTER")
	a.status:Hide()

	a.SetConversation = Avatar.SetConversation
	a.SetStatus = Avatar.SetStatus
	a.SetAvatarSize = Avatar.SetAvatarSize
	a.SetSurfaceRole = Avatar.SetSurfaceRole
	a.ApplyTheme = Avatar.ApplyTheme
	return a
end

function Avatar:SetAvatarSize(size)
	self.size = size
	self:SetSize(size, size)
	self:LayoutImage()
	self.initials:SetFontObject(Theme.Font(size >= 36 and "BODY" or "MICRO"))
	self.initials.__wtwToken = size >= 36 and "BODY" or "MICRO"
	-- The crest's emblem is sized, not anchored, so it has to be redrawn.
	if self.conv and self.crest[3]:IsShown() then self:SetConversation(self.conv) end
end

-- When the class is unknown, or class colours are switched off, the disc still
-- has to distinguish one person from another -- so it is derived from the name
-- the way every other messenger does it, then blended towards the skin so a
-- palette of six never looks bolted on.
local FALLBACK = {
	"#5A7CFA", "#3FBF7F", "#E8B84B", "#E5484D", "#9B6BE8", "#2FA8C7", "#E07A3F", "#4FB3A5",
}
local fallbackCache = {}

local function fallbackColor(key)
	local cached = fallbackCache[key]
	if cached then return cached end
	local sum = 0
	for i = 1, #key do sum = sum + key:byte(i) * i end
	local base = ns.Color.FromHex(FALLBACK[(sum % #FALLBACK) + 1])
	local blend = (Theme.m and Theme.m.classColorBlend) or 0
	if blend > 0 then base = ns.Color.Mix(base, Theme.Get("textPrimary"), blend) end
	fallbackCache[key] = base
	return base
end

function Avatar.ResetFallbackCache()
	wipe(fallbackCache)
end

local function discFill(conv)
	local c = Theme.ClassColor(conv.class)
	if c then return c end
	return fallbackColor(conv.id or conv.name or "?")
end

--------------------------------------------------------------------------------
-- Guild crest
--------------------------------------------------------------------------------

local GUILD_THREADS = { ["CH:GUILD"] = true, ["CH:OFFICER"] = true }

-- The share cut from each edge of a chosen icon, the same as the icon picker
-- (UI/IconPicker.lua): game icons carry a dark bevel at their rim.
local ICON_TRIM = 0.08

-- Share of the avatar the emblem takes. The emblem art has its own margin, so
-- this keeps it clear of the disc's edge without looking lost on it.
local EMBLEM_SHARE = 0.72

local function hideCrest(self)
	for _, t in ipairs(self.crest) do t:Hide() end
end

local function resetPiece(t)
	t:SetTexCoord(0, 1, 0, 1)
	t:SetVertexColor(1, 1, 1, 1)
	t:Show()
end

-- Centred and sized rather than pinned at the corners: Blizzard's helper
-- narrows the emblem to its own proportions, which two anchors would undo.
local function placeEmblem(self, t)
	local side = math.floor((self.size or 24) * EMBLEM_SHARE + 0.5)
	t:ClearAllPoints()
	t:SetPoint("CENTER", self, "CENTER", 0, 0)
	t:SetSize(side, side)
	resetPiece(t)
end

-- The guild bank's logo halves: the avatar's inner square, top or bottom.
local function placeHalf(self, t, half)
	local size = self.size or 24
	local inset = math.floor(size * 0.12 + 0.5)
	local mid = size / 2
	t:ClearAllPoints()
	if half == "upper" then
		t:SetPoint("TOPLEFT", self, "TOPLEFT", inset, -inset)
		t:SetPoint("BOTTOMRIGHT", self, "TOPRIGHT", -inset, -mid)
	else
		t:SetPoint("TOPLEFT", self, "TOPLEFT", inset, -mid)
		t:SetPoint("BOTTOMRIGHT", self, "BOTTOMRIGHT", -inset, inset)
	end
	resetPiece(t)
end

local function colorOf(c)
	if type(c) ~= "table" then return nil end
	if c.GetRGB then return { c:GetRGB() } end
	if c.r then return { c.r, c.g, c.b } end
	return nil
end

local function tabardInfo()
	if not (C_GuildInfo and C_GuildInfo.GetGuildTabardInfo) then return nil end
	local ok, info = pcall(C_GuildInfo.GetGuildTabardInfo, "player")
	if ok and type(info) == "table" and info.emblemFileID then return info end
	return nil
end

-- Whether the guild has a crest at all. Without one Blizzard's helper paints a
-- "no logo" placeholder, and the initial says more than that does.
local function hasDesign()
	if tabardInfo() then return true end
	if GetGuildLogoInfo then
		local ok, _, _, _, _, _, _, _, _, _, file = pcall(GetGuildLogoInfo, "player")
		return ok and file ~= nil
	end
	return false
end

-- Draws the player's guild crest; false leaves the avatar to the initial.
local function drawGuildCrest(self)
	hideCrest(self)
	if not (IsInGuild and IsInGuild()) then return false end
	local emblem = self.crest[3]

	-- Best: Blizzard's own helper, the one the Guild & Communities window uses.
	-- The emblem file holds every emblem on one sheet and only the helper knows
	-- the layout. It colours the background texture it is given, so it gets
	-- the disc: the crest stays round like every other avatar. Large first;
	-- the small sheet is meant for tiny icons and blurs at avatar size.
	local helper = SetLargeGuildTabardTextures or SetSmallGuildTabardTextures
	if helper and hasDesign() then
		placeEmblem(self, emblem)
		local ok = pcall(helper, "player", emblem, self.disc, nil)
		if ok and emblem:GetTexture() then return true end
		hideCrest(self)
	end

	-- No helper: the tabard's colours and its emblem, the way Blizzard draws
	-- the emblem when it does not cut it from the sheet.
	local info = tabardInfo()
	if info then
		local bg = colorOf(info.backgroundColor)
		if bg then self.disc:SetVertexColor(bg[1], bg[2], bg[3], 1) end
		placeEmblem(self, emblem)
		emblem:SetTexture(info.emblemFileID)
		local ec = colorOf(info.emblemColor)
		if ec then emblem:SetVertexColor(ec[1], ec[2], ec[3], 1) end
		return true
	end

	-- Older clients: the guild bank's logo, ready coloured, in two halves.
	-- It brings its own background, so the disc steps aside.
	if GetGuildTabardFiles then
		local ok, bgUpper, bgLower, emblemUpper, emblemLower = pcall(GetGuildTabardFiles)
		if ok and emblemUpper and emblemLower then
			local files = { bgUpper, bgLower, emblemUpper, emblemLower }
			for i = 1, 4 do
				if files[i] then
					placeHalf(self, self.crest[i], i % 2 == 1 and "upper" or "lower")
					self.crest[i]:SetTexture(files[i])
				end
			end
			self.disc:SetVertexColor(0, 0, 0, 0)
			return true
		end
	end
	return false
end

function Avatar:SetConversation(conv)
	self.conv = conv
	if not conv then
		self.image:Hide()
		hideCrest(self)
		self.initials:SetText("")
		return
	end

	local ap = ns.Setting("appearance")
	local style = ap.avatarStyle
	local classFile = conv.class

	local fill = discFill(conv)
	self.disc:SetVertexColor(fill[1], fill[2], fill[3], 1)

	hideCrest(self)
	if conv.isGroup then
		-- A picture chosen for the thread wins over everything: it is the one
		-- thing here somebody asked for. Cropped like the picker shows it.
		local icon = ns.ConversationManager.GetIcon(conv.id)
		if icon then
			self.image:SetTexture(icon)
			self.image:SetTexCoord(ICON_TRIM, 1 - ICON_TRIM, ICON_TRIM, 1 - ICON_TRIM)
			self.image:SetVertexColor(1, 1, 1, 1)
			self.image:Show()
			self.initials:SetText("")
			self:SetStatus(nil)
			return
		end
		if GUILD_THREADS[conv.id] and drawGuildCrest(self) then
			self.image:Hide()
			self.initials:SetText("")
			self:SetStatus(nil)
			return
		end
	end

	local usedImage = false

	if style == "auto" and not conv.isBN then
		-- A live portrait only exists while the player is nearby; when they walk
		-- away we fall back rather than freezing a stale face.
		if Compat.ClassFromVisibleUnit(conv.id) then
			for _, unit in ipairs({ "target", "focus", "mouseover" }) do
				if UnitExists(unit) and UnitIsPlayer(unit) then
					local full = Compat.UnitFullName(unit)
					if full == conv.id and Compat.SetPortraitTexture(self.image, unit) then
						self.image:SetTexCoord(0, 1, 0, 1)
						self.image:Show()
						usedImage = true
						break
					end
				end
			end
		end
	end

	if not usedImage and style ~= "initials" and classFile then
		local l, r, t, b = Compat.GetClassIconCoords(classFile)
		if l then
			self.image:SetTexture(Compat.CLASS_ICON_TEXTURE, "CLAMP", "CLAMP")
			self.image:SetTexCoord(l, r, t, b)
			self.image:SetVertexColor(1, 1, 1, 1)
			self.image:Show()
			usedImage = true
		end
	end

	if usedImage then
		self.initials:SetText("")
	else
		self.image:Hide()
		local label = Text.UpperFirst(Text.FirstChar(conv.name or conv.id or "?"))
		self.initials:SetText(label)
		-- Pick the readable foreground for whatever disc colour we ended up with.
		local fg = ns.Color.IsLight(fill) and { 0.08, 0.09, 0.11, 1 } or { 1, 1, 1, 0.95 }
		self.initials:SetTextColor(fg[1], fg[2], fg[3], fg[4])
	end

	-- Battle.net presence comes straight from the client and was being thrown
	-- away, so those threads never had a dot at all.
	local online
	if conv.isBN then
		if conv.bnetAccountID then online = Compat.IsBNOnline(conv.bnetAccountID) end
	else
		online = ns.PlayerInfo.IsOnline(conv.id)
	end
	self:SetStatus(online)
end

-- online: true / false / nil (unknown -> no dot, because a grey dot would be a
-- claim we cannot back up)
function Avatar:SetStatus(online, surfaceRole)
	if online == nil then
		self.status:Hide()
		self.statusRing:Hide()
		return
	end
	local c = Theme.Get(online and "online" or "textMuted")
	self.status:SetVertexColor(c[1], c[2], c[3], 1)
	local ring = Theme.Get(surfaceRole or self.surfaceRole or "bg1")
	self.statusRing:SetVertexColor(ring[1], ring[2], ring[3], 1)
	self.status:Show()
	self.statusRing:Show()
end

function Avatar:SetSurfaceRole(role)
	self.surfaceRole = role
end

function Avatar:ApplyTheme()
	W.RefreshText(self.initials)
	if self.conv then self:SetConversation(self.conv) end
end
