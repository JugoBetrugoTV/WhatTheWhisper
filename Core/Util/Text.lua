-- WhatTheWhisper -- UTF-8 safe string handling.
--
-- WoW's Lua is 5.1: there is no utf8 library, string.len counts bytes and
-- string.sub cuts bytes. Chat is full of multi-byte text and of escape
-- sequences (|cRRGGBB, |Hitem:...|h[..]|h, |Tpath:16|t) that must never be cut
-- in half, so all message handling goes through these helpers.

local _, ns = ...

local Text = {}
ns.Text = Text

local byte, sub, len, find, gsub = string.byte, string.sub, string.len,
	string.find, string.gsub
local floor = math.floor
local tconcat, twipe = table.concat, wipe

--------------------------------------------------------------------------------
-- UTF-8 primitives
--------------------------------------------------------------------------------

-- Number of bytes in the UTF-8 sequence starting at position i.
function Text.CharBytes(s, i)
	local b = byte(s, i)
	if not b then return 0 end
	if b < 0x80 then return 1
	elseif b < 0xC0 then return 1        -- stray continuation byte: treat as one
	elseif b < 0xE0 then return 2
	elseif b < 0xF0 then return 3
	elseif b < 0xF8 then return 4
	end
	return 1
end

function Text.Len(s)
	if not s then return 0 end
	local i, n, l = 1, 0, len(s)
	while i <= l do
		i = i + Text.CharBytes(s, i)
		n = n + 1
	end
	return n
end

-- Substring by character index (1-based, inclusive).
function Text.Sub(s, first, last)
	if not s then return "" end
	if last and last < first then return "" end
	local l = len(s)
	local i, ci = 1, 1
	local startByte, endByte
	while i <= l do
		if ci == first then startByte = i end
		local step = Text.CharBytes(s, i)
		if last and ci == last then endByte = i + step - 1 break end
		i = i + step
		ci = ci + 1
	end
	if not startByte then return "" end
	return sub(s, startByte, endByte or l)
end

function Text.FirstChar(s)
	if not s or s == "" then return "" end
	return sub(s, 1, Text.CharBytes(s, 1))
end

-- Uppercase that leaves multi-byte characters alone instead of corrupting them.
function Text.UpperFirst(s)
	if not s or s == "" then return s end
	local n = Text.CharBytes(s, 1)
	if n == 1 then
		return string.upper(sub(s, 1, 1)) .. sub(s, 2)
	end
	return s
end

function Text.Trim(s)
	if not s then return "" end
	return (gsub(s, "^%s*(.-)%s*$", "%1"))
end

-- Whether `s` holds a Battle.net name token ("|Kq12|k"). The client hands a
-- friend's real name out only as one of these and resolves it when the string
-- is drawn -- and the number in it means somebody only for the session it was
-- issued in. Kept past that, the same token draws a different friend's name.
function Text.IsNameToken(s)
	return type(s) == "string" and find(s, "|K", 1, true) ~= nil
end

-- Snaps a byte offset down to the start of the character containing it.
function Text.ByteFloor(s, i)
	if not s or i <= 1 then return 1 end
	if i > len(s) then i = len(s) end
	while i > 1 do
		local b = byte(s, i)
		if b < 0x80 or b >= 0xC0 then return i end
		i = i - 1
	end
	return 1
end

-- Snaps a byte offset up to the last byte of the character containing it.
function Text.ByteCeil(s, i)
	if not s then return 0 end
	local l = len(s)
	if i >= l then return l end
	if i < 1 then return 0 end
	local start = Text.ByteFloor(s, i)
	return math.min(l, start + Text.CharBytes(s, start) - 1)
end

-- Byte-range substring that can never cut a character in half.
function Text.SafeByteSub(s, from, to)
	if not s or s == "" then return "" end
	return sub(s, Text.ByteFloor(s, from or 1), Text.ByteCeil(s, to or len(s)))
end

-- Cuts a string to at most `limit` bytes without splitting a character or
-- leaving a half-written escape sequence behind.
--
-- A byte cut is wrong twice over: it can land inside a multi-byte character,
-- which draws a replacement glyph, and it can land inside a |H...|h link or a
-- |cffxxxxxx colour, which leaks raw markup into the display and can colour
-- everything after it. Cutting on the last completed escape-aware boundary
-- avoids both.
--
-- Returns the text and whether anything was removed.
function Text.SafeByteLimit(s, limit)
	if not s or s == "" then return s or "", false end
	if len(s) <= limit then return s, false end

	-- Walk forward accumulating whole pieces. The moment one does not fit, the
	-- cut is fixed: a later piece must not be allowed to jump the gap and stitch
	-- itself onto text that was dropped.
	local safeEnd, depth, stopped = 0, 0, false
	Text.Walk(s,
		function(chunk)
			if stopped then return end
			local finish = safeEnd + len(chunk)
			if finish <= limit then
				safeEnd = finish
				return
			end
			-- A plain run can be cut mid-run, but only on a character boundary.
			-- ByteFloor snaps to the start of the character the limit lands in,
			-- so the last whole character ends one byte earlier.
			local cut = Text.ByteFloor(s, limit + 1) - 1
			if cut > safeEnd then safeEnd = cut end
			stopped = true
		end,
		function(chunk, kind)
			if stopped then return end
			local finish = safeEnd + len(chunk)
			if finish > limit then
				-- An escape is atomic: a half-written link or colour is worse
				-- than a shorter string, so the cut happens before it.
				stopped = true
				return
			end
			safeEnd = finish
			if kind == "color" then depth = depth + 1
			elseif kind == "reset" then depth = depth > 0 and depth - 1 or 0 end
		end)

	local out = sub(s, 1, safeEnd)
	-- Close any colour still open, so the truncation cannot tint what follows.
	local opens = Text.CountColors(out)
	local closes = select(2, gsub(out, "|r", ""))
	for _ = 1, opens - closes do out = out .. "|r" end
	return out, true
end

--------------------------------------------------------------------------------
-- WoW escape sequences
--------------------------------------------------------------------------------

-- The length of the colour escape that starts at byte `i`, or nil when what is
-- there is not a whole one. Two forms: "|cffRRGGBB", ten bytes, and the named one
-- Retail writes its item links with, "|cnIQ4:", which ends at its colon. Taking
-- ten bytes of the second as well swallowed the start of the link behind it.
local function colorLength(s, i)
	if sub(s, i + 2, i + 2) == "n" then
		local _, last = find(s, "^|cn[%w_]+:", i)
		return last and (last - i + 1) or nil
	end
	return 10
end

-- The text without its colour codes, in either form.
function Text.StripColors(s)
	s = gsub(s, "|c%x%x%x%x%x%x%x%x", "")
	s = gsub(s, "|cn[%w_]+:", "")
	return (gsub(s, "|r", ""))
end

-- How many colours are opened in it.
function Text.CountColors(s)
	local _, plain = gsub(s, "|c%x%x%x%x%x%x%x%x", "")
	local _, named = gsub(s, "|cn[%w_]+:", "")
	return plain + named
end

-- Walks a string and hands every run to one of two callbacks:
--   onText(str)                        plain, safe to transform
--   onEscape(str, kind, payload, body) an escape sequence, must stay intact
-- kind is "color", "reset", "link", "texture", "atlas" or "other".
function Text.Walk(s, onText, onEscape)
	if not s or s == "" then return end
	local i, l = 1, len(s)
	local plainStart = 1

	local function flush(upTo)
		if upTo >= plainStart then
			onText(sub(s, plainStart, upTo))
		end
	end

	while i <= l do
		if byte(s, i) == 124 then -- '|'
			local nxt = sub(s, i + 1, i + 1)
			if nxt == "|" then
				flush(i - 1)
				onEscape("||", "escape")
				i = i + 2
				plainStart = i
			elseif nxt == "c" then
				local length = colorLength(s, i)
				if length then
					flush(i - 1)
					onEscape(sub(s, i, i + length - 1), "color")
					i = i + length
					plainStart = i
				else
					i = i + 2
				end
			elseif nxt == "r" then
				flush(i - 1)
				onEscape("|r", "reset")
				i = i + 2
				plainStart = i
			elseif nxt == "H" then
				local _, closeEnd, body = find(s, "^|H(.-)|h", i)
				if closeEnd then
					local _, textEnd, display = find(s, "^(.-)|h", closeEnd + 1)
					if textEnd then
						flush(i - 1)
						onEscape(sub(s, i, textEnd), "link", body, display)
						i = textEnd + 1
						plainStart = i
					else
						i = i + 2
					end
				else
					i = i + 2
				end
			elseif nxt == "T" then
				local _, closeEnd = find(s, "^|T.-|t", i)
				if closeEnd then
					flush(i - 1)
					onEscape(sub(s, i, closeEnd), "texture")
					i = closeEnd + 1
					plainStart = i
				else
					i = i + 2
				end
			elseif nxt == "A" then
				local _, closeEnd = find(s, "^|A.-|a", i)
				if closeEnd then
					flush(i - 1)
					onEscape(sub(s, i, closeEnd), "atlas")
					i = closeEnd + 1
					plainStart = i
				else
					i = i + 2
				end
			elseif nxt == "n" then
				flush(i - 1)
				onEscape("|n", "other")
				i = i + 2
				plainStart = i
			else
				i = i + 2
			end
		else
			i = i + Text.CharBytes(s, i)
		end
	end
	flush(l)
end

-- Applies `transform` to plain-text runs only, leaving links, textures and
-- colour codes byte-identical.
function Text.MapPlain(s, transform)
	if not s or s == "" then return s or "" end
	local out = {}
	Text.Walk(s,
		function(chunk) out[#out + 1] = transform(chunk) end,
		function(chunk) out[#out + 1] = chunk end)
	return tconcat(out)
end

-- Strips every escape sequence. Used for previews, search and plain-text export.
function Text.Strip(s)
	if not s or s == "" then return "" end
	local out = {}
	Text.Walk(s,
		function(chunk) out[#out + 1] = chunk end,
		function(_, kind, _, display)
			if kind == "link" and display then
				out[#out + 1] = Text.StripColors(display)
			elseif kind == "escape" then
				out[#out + 1] = "|"
			end
		end)
	local result = tconcat(out)
	result = gsub(result, "|r", "")
	return result
end

-- Makes arbitrary text safe to place inside a FontString without any of it
-- being interpreted as markup.
function Text.EscapeMarkup(s)
	if not s then return "" end
	return (gsub(s, "|", "||"))
end

--------------------------------------------------------------------------------
-- Splitting for the 255-byte whisper limit
--------------------------------------------------------------------------------

local atoms = {}

-- Splits into pieces that each fit `maxBytes`, never cutting a UTF-8 sequence,
-- an escape sequence or (where avoidable) a word.
function Text.SplitForSend(s, maxBytes)
	maxBytes = maxBytes or ns.MAX_MESSAGE_BYTES
	local result = {}
	if not s or s == "" then return result end
	if len(s) <= maxBytes then
		result[1] = s
		return result
	end

	twipe(atoms)
	-- Build a list of indivisible atoms: escape sequences, words, whitespace.
	--
	-- A link is sent as its colour, the link and the reset, and the server refuses
	-- a link without its colour, so the three are one atom: `open` holds them
	-- until the reset arrives.
	local open
	local function closeOpen()
		if open then
			atoms[#atoms + 1] = open
			open = nil
		end
	end
	Text.Walk(s,
		function(chunk)
			closeOpen()
			-- The space in front belongs to the text too: after a link it is what
			-- keeps the next word off it.
			local lead = string.match(chunk, "^%s+")
			if lead then atoms[#atoms + 1] = lead end
			for piece in string.gmatch(chunk, "%S+%s*") do
				atoms[#atoms + 1] = piece
			end
		end,
		function(chunk, kind)
			if kind == "color" then
				closeOpen()
				open = chunk
			elseif open and (kind == "link" or kind == "reset") then
				open = open .. chunk
				if kind == "reset" then closeOpen() end
			else
				closeOpen()
				atoms[#atoms + 1] = chunk
			end
		end)
	closeOpen()

	local current = ""
	for i = 1, #atoms do
		local atom = atoms[i]
		if len(atom) > maxBytes then
			-- A single atom too long for one message (a pathological word or a
			-- giant link): hard-split it on character boundaries.
			current = Text.Trim(current)
			if current ~= "" then result[#result + 1] = current; current = "" end
			local j, l = 1, len(atom)
			while j <= l do
				local take, bytes = j, 0
				while take <= l do
					local step = Text.CharBytes(atom, take)
					if bytes + step > maxBytes then break end
					bytes = bytes + step
					take = take + step
				end
				result[#result + 1] = sub(atom, j, take - 1)
				j = take
			end
		elseif len(current) + len(atom) > maxBytes then
			local piece = Text.Trim(current)
			if piece ~= "" then result[#result + 1] = piece end
			current = atom
		else
			current = current .. atom
		end
	end
	if Text.Trim(current) ~= "" then result[#result + 1] = Text.Trim(current) end
	return result
end

--------------------------------------------------------------------------------
-- Measuring and eliding
--------------------------------------------------------------------------------

-- Three full stops rather than the single "…" character: the game's default
-- fonts render it, but several of the fonts a player can pick do not, and a
-- shortened name ending in an empty box is worse than one ending in dots.
-- Published so a test can look for it rather than assume which one it is.
local ELLIPSIS = "..."
Text.ELLIPSIS = ELLIPSIS

-- Truncates to `maxChars` *visible* characters.
--
-- Escape sequences cost nothing and are never cut: stopping in the middle of a
-- "|cffRRGGBB" or a hyperlink would leave the rest of the line rendering as raw
-- markup. A colour opened before the cut is closed again.
function Text.TruncateVisible(s, maxChars)
	if not s or s == "" or maxChars <= 0 then return "" end

	-- Each piece records whether it carried visible text, so trailing escapes
	-- that ended up with nothing after them can be dropped rather than left as
	-- an empty "|cffa335ee|r" at the end of the line.
	local pieces, visible, budget, done = {}, {}, maxChars, false

	local function emit(chunk, isVisible)
		pieces[#pieces + 1] = chunk
		visible[#pieces] = isVisible
	end

	Text.Walk(s,
		function(chunk)
			if done then return end
			local taken, i, l = 0, 1, len(chunk)
			while i <= l and budget > 0 do
				local step = Text.CharBytes(chunk, i)
				i = i + step
				taken = taken + step
				budget = budget - 1
			end
			if taken > 0 then emit(sub(chunk, 1, taken), true) end
			if budget <= 0 and i <= l then done = true end
		end,
		function(chunk, kind, _, display)
			if done then return end
			if kind == "link" then
				-- A link is atomic: it fits whole or it is left out entirely.
				local cost = display and Text.Len(display) or 0
				if cost > budget then
					done = true
					return
				end
				budget = budget - cost
				emit(chunk, true)
				return
			end
			emit(chunk, kind == "escape" or kind == "texture" or kind == "atlas")
		end)

	-- Drop trailing pieces that show nothing.
	local last = #pieces
	while last > 0 and not visible[last] do last = last - 1 end

	local colourDepth = 0
	for i = 1, last do
		local piece = pieces[i]
		if piece == "|r" then
			colourDepth = math.max(0, colourDepth - 1)
		elseif sub(piece, 1, 2) == "|c" then
			colourDepth = colourDepth + 1
		end
	end

	local result = tconcat(pieces, "", 1, last)
	for _ = 1, colourDepth do result = result .. "|r" end
	return result
end

-- Shortens `text` until it fits `maxWidth` in the given FontString, appending an
-- ellipsis. Binary search keeps this at ~8 measurements even for long strings.
-- Shortens `text` to fit `maxWidth`, and records on the font string whether it
-- had to. The flag is the honest way to ask "was this cut off": looking for
-- trailing dots cannot tell a shortened name from a placeholder that ends in
-- them on purpose, and "Message Thrall..." is the composer working correctly.
function Text.Ellipsize(fontString, text, maxWidth)
	fontString.__wtwTruncated = false
	if not text or text == "" then
		fontString:SetText("")
		return ""
	end
	fontString:SetText(text)
	if maxWidth <= 0 or fontString:GetStringWidth() <= maxWidth then
		return text
	end
	fontString.__wtwTruncated = true
	local total = Text.Len(text)
	local lo, hi, best = 0, total, ""
	while lo <= hi do
		local mid = floor((lo + hi) / 2)
		local candidate = Text.TruncateVisible(text, mid) .. ELLIPSIS
		fontString:SetText(candidate)
		if fontString:GetStringWidth() <= maxWidth then
			best = candidate
			lo = mid + 1
		else
			hi = mid - 1
		end
	end
	fontString:SetText(best)
	return best
end

--------------------------------------------------------------------------------
-- Misc
--------------------------------------------------------------------------------

local function foldLatin(tail)
	return "\195" .. string.char(byte(tail) + 32)
end

-- Р to Я lower into the next lead byte, which is why this one needs a branch.
local function foldCyrillic(tail)
	local b = byte(tail)
	if b < 160 then return "\208" .. string.char(b + 32) end
	return "\209" .. string.char(b - 32)
end

-- Case-insensitive for the scripts that have case. string.lower only knows ASCII,
-- so "Über" and "über" were two different words. Every step keeps the byte length,
-- so an offset found in the folded text is good in the original too.
function Text.Fold(s)
	if not s then return "" end
	s = string.lower(s)
	if find(s, "[\195\208]") then
		s = gsub(s, "\195([\128-\150\152-\158])", foldLatin)
		s = gsub(s, "\208([\144-\175])", foldCyrillic)
	end
	return s
end

function Text.Contains(haystack, needle)
	if not needle or needle == "" then return true end
	if not haystack then return false end
	return find(Text.Fold(haystack), Text.Fold(needle), 1, true) ~= nil
end

-- Whether the character starting at byte `i` is part of a word: an ASCII letter
-- or digit, or a letter of the Latin, Greek and Cyrillic blocks.
local function wordCharAt(s, i)
	local b = byte(s, i)
	if not b then return false end
	if b < 0x80 then return find(string.char(b), "%w") ~= nil end
	return b >= 0xC3 and b <= 0xD4
end

-- Contains, but as a word of its own: "Ana" is in "hi ana!" and not in "banana".
-- Scripts written without spaces have no such edges to look for, and there it is
-- plain containment.
function Text.ContainsWord(haystack, word)
	if not haystack or not word or word == "" then return false end
	haystack, word = Text.Fold(haystack), Text.Fold(word)
	local anywhere = byte(word, 1) >= 0xE0
	local from = 1
	while true do
		local s, e = find(haystack, word, from, true)
		if not s then return false end
		if anywhere then return true end
		local before = s > 1 and wordCharAt(haystack, Text.ByteFloor(haystack, s - 1))
		if not before and not wordCharAt(haystack, e + 1) then return true end
		from = s + 1
	end
end
