-- WhatTheWhisper -- Resolved theme.
--
-- Skins declare intent; this file turns the active skin plus the user's
-- appearance settings into the concrete colours, fonts, radii and durations the
-- widgets consume. Nothing else reads the skin tables directly.

local _, ns = ...
local Color, Compat, Skins = ns.Color, ns.Compat, ns.Skins

local Theme = {}
ns.Theme = Theme

Theme.c = {}          -- resolved colour roles
Theme.m = {}          -- resolved metrics
Theme.fonts = {}      -- FontObjects by type token

local min, max = math.min, math.max

-- Surfaces are affected by the opacity slider; content colours never are.
local SURFACE_ROLES = {
	bg0 = 1, bg1 = 1, bg2 = 1, bg2To = 1, headerBg = 1, composerBg = 1,
}
-- Raised surfaces stay more opaque than the window so menus stay readable.
local RAISED_ROLES = {
	bg3 = 1, inputBg = 1,
}

-- How far the control groove is lifted from the surface it sits in. Chosen from
-- the palettes rather than by eye: this is the smallest lift that clears the
-- ~1.35:1 perceptibility floor in all six skins, with headroom.
local TRACK_LIFT = 0.16

-- And how far above that groove the thing running in it has to sit. Luminance
-- rather than a mix amount, because the two ends of the palette range need very
-- different mixes to travel the same visible distance.
local THUMB_DELTA = 0.10
local THUMB_STEP = 0.10

-- The quietest text anybody has to read: a preview, a time, a delivery line. It
-- is 11 to 15 px on a dark surface, in a window people read at night, so it has
-- to clear the 4.5:1 that small text asks for. Every skin was written between
-- 3.25 and 4.4 on the surfaces it is actually drawn on.
local MUTED_FLOOR = 4.5
local MUTED_SURFACES = { "bg1", "bg2", "bg2To", "bg3" }
local MUTED_STEP = 0.04
local MUTED_STEPS = 20

local function mutedClearsFloor(color)
	for i = 1, #MUTED_SURFACES do
		local surface = Theme.c[MUTED_SURFACES[i]]
		if surface and Color.ContrastRatio(color, surface) < MUTED_FLOOR then return false end
	end
	return true
end

local RADIUS_SCALE = { [0] = 0, [1] = 1, [2] = 1.6 }
local SPACING_SCALE = { [0] = 0.7, [1] = 1, [2] = 1.4 }

local measureHost

--------------------------------------------------------------------------------
-- Settings access
--------------------------------------------------------------------------------

-- This returned nil rather than the defaults for a profile whose appearance
-- section had been stripped -- the `if db.profile` was true and the section
-- under it was gone, so the fallback below it never ran. That is every logout:
-- see ns.Setting.
local function appearance()
	return ns.Setting("appearance")
end

--------------------------------------------------------------------------------
-- Fonts
--------------------------------------------------------------------------------

local FONT_TOKENS = { "MICRO", "SMALL", "SUBHEAD", "BODY", "TITLE", "DISPLAY" }

-- Every token also comes in a strong weight, asked for as "BODY_STRONG" and so
-- on: names, titles and headings. With the addon's own typeface that is its
-- semibold; with any other font there is only the one weight, and strong text
-- is set in it like everything else.
local STRONG = "_STRONG"

-- A Korean or Chinese client receives its whispers in its own script whatever
-- language the labels are in -- and the labels are English until the player
-- picks another. The addon's typeface has no glyph for any of it, so on those
-- clients "Automatic" is the chat font the client keeps for its own writing.
local function clientWritesOutsideTypeface()
	local script = ns.ScriptOf(ns.CLIENT_LOCALE)
	return script ~= "latin" and script ~= "cyrillic"
end

-- Which faces to draw with. "Automatic" is the addon's own typeface; "game" is
-- the client's chat font, the way this addon looked before it had one.
local function resolveFaces(ap)
	local chosen = ap.font
	local path, strong
	if chosen == "game" or ((not chosen or chosen == "") and clientWritesOutsideTypeface()) then
		path = Compat.GetDefaultFont()
	elseif chosen and chosen ~= "" and Compat.ValidateFont(chosen) then
		path = chosen
	elseif Compat.ValidateFont(ns.FONT_REGULAR) then
		path = ns.FONT_REGULAR
	else
		path = Compat.GetDefaultFont()
	end
	if path == ns.FONT_REGULAR and Compat.ValidateFont(ns.FONT_STRONG) then
		strong = ns.FONT_STRONG
	end
	-- Korean and Chinese are drawn with the font the client keeps for them, not
	-- with the one the player picked: no Latin font has those glyphs, so
	-- honouring the choice would honour it into a window full of empty boxes.
	-- Latin and Cyrillic have no entry here and keep whatever was chosen.
	local scriptFont = Compat.FontForScript(ns.ScriptOf(ns.ActiveLocale()))
	if scriptFont then path, strong = scriptFont, nil end
	return path, strong or path
end

local function buildFonts()
	local ap = appearance()
	local path, strongPath = resolveFaces(ap)
	Theme.fontPath, Theme.strongFontPath = path, strongPath

	local offset = tonumber(ap.fontScale) or 0
	local shadowAlpha = (Theme.m.surfaceAlpha or 1) < 1 and 0.45 or 0
	Theme.fontSizes = Theme.fontSizes or {}

	for i = 1, #FONT_TOKENS do
		local base = FONT_TOKENS[i]
		local size = min(28, max(8, (ns.T[base] or 12) + offset))
		for _, token in ipairs({ base, base .. STRONG }) do
			local fo = Theme.fonts[token]
			if not fo then
				fo = CreateFont("WhatTheWhisperFont" .. token)
				Theme.fonts[token] = fo
			end
			fo:SetFont(token == base and path or strongPath, size, "")
			fo:SetShadowOffset(shadowAlpha > 0 and 1 or 0, shadowAlpha > 0 and -1 or 0)
			fo:SetShadowColor(0, 0, 0, shadowAlpha)
			fo:SetJustifyH("LEFT")
			fo:SetJustifyV("MIDDLE")
			Theme.fontSizes[token] = size
		end
	end
	-- New faces, new reference: see Theme.CheckFontMetrics.
	Theme.fontRefWidth = nil
end

-- The player's interface scale, held to what the addon can lay out.
function Theme.UIScale()
	local value = tonumber(appearance().uiScale) or 1
	return min(ns.UI_SCALE_MAX, max(ns.UI_SCALE_MIN, value))
end

function Theme.Font(token)
	return Theme.fonts[token] or Theme.fonts.BODY
end

-- The file a token is drawn with, for the few places that set a font by path.
function Theme.FontPathOf(token)
	if type(token) == "string" and token:sub(-#STRONG) == STRONG then
		return Theme.strongFontPath or Theme.fontPath
	end
	return Theme.fontPath
end

function Theme.FontSize(token)
	if Theme.fontSizes and Theme.fontSizes[token] then return Theme.fontSizes[token] end
	if type(token) == "string" and token:sub(-#STRONG) == STRONG then
		token = token:sub(1, -#STRONG - 1)
	end
	return ns.T[token] or 12
end

-- A hidden FontString per type token, used for measuring without touching a
-- live widget.
-- `like`, when given, is the frame the text will be drawn in, and the string is
-- measured at that frame's scale. A face is drawn at a whole number of pixels, so
-- text in a window at 70 % is not 70 % of the same text at full size: it comes out
-- a little wider. Measured at the screen's scale and drawn smaller, a bubble's text
-- no longer fit the width it was given, wrapped, and the line that did not fit was
-- cut to "Hel...".
function Theme.Measure(token, like)
	if not measureHost then
		measureHost = CreateFrame("Frame", nil, UIParent)
		measureHost:Hide()
		measureHost:SetSize(1, 1)
		measureHost.strings = {}
	end
	local scale = 1
	if like then
		local screen = UIParent:GetEffectiveScale()
		local own = like:GetEffectiveScale()
		if screen and screen > 0 and own and own > 0 then scale = own / screen end
	end
	if math.abs((measureHost:GetScale() or 1) - scale) > 0.0001 then
		measureHost:SetScale(scale)
	end
	local fs = measureHost.strings[token]
	if not fs then
		fs = measureHost:CreateFontString(nil, "ARTWORK")
		fs:SetJustifyH("LEFT")
		fs:SetJustifyV("TOP")
		measureHost.strings[token] = fs
	end
	fs:SetFontObject(Theme.Font(token))
	fs:SetSpacing(ns.LINE_SPACING)
	-- Stamped so a caller measuring a string in another script can put that
	-- script's font on it; the SetFontObject above clears it again next time.
	fs.__wtwToken = token
	return fs
end

-- Whether text has started measuring differently since it was last asked.
--
-- A face the client has not drawn before can still be loading when the first
-- message is measured, and until it is, widths come back from whatever stands in
-- for it. The client swaps the real face in afterwards without telling anybody, so
-- every bubble measured in that window keeps a size that no longer fits its text:
-- "Hello" drawn as "Hel...", until a reload. The only sign is that the same line
-- of text suddenly measures differently, so that is what is checked -- once a
-- message, when a list is shown, and a few times after login. It is one string,
-- set and measured.
local FONT_REFERENCE = "The quick brown fox jumps 0123456789"

local function fontMetricsChanged()
	local fs = Theme.Measure("BODY")
	fs:SetWordWrap(false)
	fs:SetWidth(0)
	fs:SetText(FONT_REFERENCE)
	local width = fs:GetStringWidth() or 0
	local before = Theme.fontRefWidth
	Theme.fontRefWidth = width
	return before ~= nil and math.abs(width - before) > 0.5
end

function Theme.CheckFontMetrics()
	if not fontMetricsChanged() then return false end
	ns.Debug.Log("ui", "text measures differently now (a face finished loading); measuring again")
	if ns.MessageList then ns.MessageList.InvalidateMetrics() end
	-- Not from inside whoever asked: that is usually a list in the middle of
	-- laying itself out. Every window is fitted again from the new widths.
	ns.Anim.After(0, function() ns.Bus.Fire(ns.EV.THEME_CHANGED) end)
	return true
end

--------------------------------------------------------------------------------
-- Colours
--------------------------------------------------------------------------------

local fallbackSkin

function Theme.Get(role)
	local c = Theme.c[role]
	if c then return c end
	if fallbackSkin and fallbackSkin.colors[role] then return fallbackSkin.colors[role] end
	return { 1, 0, 1, 1 }   -- magenta: an unresolved role must be obvious
end

-- Shorthand used everywhere: local c = Theme.c
function Theme.Unpack(role, alphaOverride)
	local c = Theme.Get(role)
	return c[1], c[2], c[3], alphaOverride or c[4] or 1
end

--------------------------------------------------------------------------------
-- Metrics
--------------------------------------------------------------------------------

function Theme.Radius(base)
	local scale = Theme.m.radiusScale or 1
	local r = (base or ns.R.MD) * scale
	if r < 0.5 then return 0 end
	return r
end

function Theme.BubbleRadius()
	return Theme.Radius(Theme.m.bubbleRadius or ns.R.LG)
end

function Theme.MessageSpacing(base)
	return base * (Theme.m.spacingScale or 1)
end

function Theme.Border(frame)
	return ns.Pixel.Hairline(frame, Theme.m.borderScale or 1)
end

function Theme.RowHeight()
	local ap = appearance()
	if ap.density == "compact" then return ns.SZ.ROW_H_COMPACT end
	return ns.SZ.ROW_H
end

--------------------------------------------------------------------------------
-- Motion
--------------------------------------------------------------------------------

function Theme.MotionScale()
	return ns.MOTION_SCALE[ns.Setting("animations.level")] or 1
end

function Theme.Duration(token)
	return (ns.MOTION[token] or ns.MOTION.BASE) * Theme.MotionScale()
end

function Theme.AnimationsEnabled()
	return Theme.MotionScale() > 0
end

function Theme.IsFancy()
	return ns.Setting("animations.level") == "fancy"
end

--------------------------------------------------------------------------------
-- Refresh
--------------------------------------------------------------------------------

function Theme.Refresh()
	fallbackSkin = Skins.Get("midnight")
	local ap = appearance()
	local skin = Skins.Get(ap.skin)
	Theme.skin = skin
	Theme.skinID = skin.id

	-- metrics
	wipe(Theme.m)
	for k, v in pairs(Skins.DEFAULT_METRICS) do Theme.m[k] = v end
	for k, v in pairs(skin.metrics) do Theme.m[k] = v end
	Theme.m.radiusScale = (Theme.m.radiusScale or 1) * (RADIUS_SCALE[ap.radius] or 1)
	Theme.m.spacingScale = (Theme.m.spacingScale or 1) * (SPACING_SCALE[ap.spacing] or 1)
	if not ap.shadows then Theme.m.shadow = 0 end

	-- colours
	wipe(Theme.c)
	local opacity = min(1, max(0.35, tonumber(ap.opacity) or 1))
	local surfaceAlpha = opacity * (Theme.m.surfaceAlpha or 1)
	local raisedAlpha = (0.55 + 0.45 * opacity) * (Theme.m.surfaceAlpha or 1)

	for i = 1, #Skins.ROLES do
		local role = Skins.ROLES[i]
		local src = skin.colors[role] or fallbackSkin.colors[role]
		if src then
			local c = Color.Copy(src)
			if SURFACE_ROLES[role] then
				c[4] = (c[4] or 1) * surfaceAlpha
			elseif RAISED_ROLES[role] then
				c[4] = (c[4] or 1) * raisedAlpha
			end
			Theme.c[role] = c
		end
	end

	-- A gradient's far end, for a skin that has none: the colour it fades from,
	-- so the gradient is a flat fill and nothing has to ask whether there is one.
	for toRole, fromRole in pairs(Skins.GRADIENT_FROM) do
		if not Theme.c[toRole] and Theme.c[fromRole] then
			Theme.c[toRole] = Color.Copy(Theme.c[fromRole])
		end
	end

	-- A derived role: the groove of a control -- the empty half of a slider, the
	-- off state of a toggle. Both were using "hover", and hover is a whisper of
	-- a tint by design: against the card behind it that came out between 1.1 and
	-- 1.3 to 1, below the point where a boundary is visible at all. So an off
	-- switch had no switch and a slider showed no remaining range.
	--
	-- Derived rather than added to six skin files: the raised surface lifted
	-- towards the text colour lands in the right place in every palette, and a
	-- skin cannot forget to define it.
	local raised = Theme.c.bg3 or fallbackSkin.colors.bg3
	if raised then
		local lifted = Color.Mix(raised, Theme.c.textPrimary or { 1, 1, 1, 1 }, TRACK_LIFT)
		lifted[4] = raised[4] or 1
		Theme.c.trackBg = lifted

		-- And the thing that runs in that groove: the segmented control's thumb,
		-- which is the one part of a control that has to read as sitting *above*
		-- the track rather than as cut into it.
		--
		-- Always lighter than the track, in a light palette as well as a dark
		-- one, because that is what iOS does in both: the selected segment is
		-- systemGray2 on dark and plain white on light, and in each case it is
		-- the lighter of the two. Deriving it the way the groove is derived --
		-- towards the text colour -- would make it lighter on dark and darker on
		-- light, which is a second groove.
		local thumb = lifted
		local floor = Color.Luminance(lifted) + THUMB_DELTA
		for _ = 1, 10 do
			if Color.Luminance(thumb) >= floor then break end
			thumb = Color.Lighten(thumb, THUMB_STEP)
		end
		thumb[4] = raised[4] or 1
		Theme.c.thumbBg = thumb
	end

	-- Derived for the same reason as the groove: a skin cannot get it wrong. The
	-- step is walked towards the primary text colour, only as far as it has to go,
	-- so it stays the quietest of the readable steps in every palette.
	local muted = Theme.c.textMuted
	local primary = Theme.c.textPrimary
	if muted and primary then
		for _ = 1, MUTED_STEPS do
			if mutedClearsFloor(muted) then break end
			muted = Color.Mix(muted, primary, MUTED_STEP)
		end
		Theme.c.textMuted = muted
	end

	-- User link colour override. The default is nil -- meaning "whatever the
	-- skin says" -- so an unset one reads as nothing here and the skin keeps it.
	local lc = ns.Setting("links.color")
	if lc then
		Theme.c.link = { lc[1] or 0, lc[2] or 0, lc[3] or 0, 1 }
	end

	-- bubble opacity slider
	local bubbleAlpha = min(1, max(0.15, tonumber(ap.bubbleOpacity) or 1))
	if Theme.c.bubbleIn then Theme.c.bubbleIn[4] = (Theme.c.bubbleIn[4] or 1) * bubbleAlpha end
	if Theme.c.bubbleOut then Theme.c.bubbleOut[4] = (Theme.c.bubbleOut[4] or 1) * bubbleAlpha end

	buildFonts()
	Color.ResetClassCache()
	if ns.Avatar then ns.Avatar.ResetFallbackCache() end

	ns.Bus.Fire(ns.EV.THEME_CHANGED)
end

-- Class colour, blended towards the skin's palette and then contrast-corrected
-- against the surface it will actually sit on.
function Theme.ClassColor(classFile, surfaceRole)
	local ap = appearance()
	if not ap.classColors or not classFile then return nil end
	local c = Color.Class(classFile)
	if not c then return nil end
	local blend = Theme.m.classColorBlend or 0
	if blend > 0 then
		c = Color.Mix(c, Theme.Get("textPrimary"), blend)
	end
	if surfaceRole then
		return Color.EnsureContrast(c, Theme.Get(surfaceRole), 0.22)
	end
	return c
end

-- Convenience: apply a font token and a colour role to a FontString in one call.
function Theme.Style(fontString, token, role, alpha)
	fontString:SetFontObject(Theme.Font(token))
	local c = Theme.Get(role or "textPrimary")
	fontString:SetTextColor(c[1], c[2], c[3], alpha or c[4] or 1)
end
