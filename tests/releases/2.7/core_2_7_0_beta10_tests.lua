-- ======== 2.7.0-beta10: the note on a What's New card is in italics the first time it shows ========
-- Shweep, on beta9 in the game (16 Dec): "somehow we lost the italicized font for 2.7 what's new, was anythig else
-- lost?" Nothing was lost from the build (beta8's and beta9's zips hold the same 180 files, the italic file the same
-- to the byte; three files differ). The italics were set on the note's own text, and on Forever a text is refused a
-- font file the game hasn't drawn yet (false, its face unchanged) until a drawn text has asked for it (the fact the
-- Font setting was rebuilt on in 1.9.0-beta19). So the note opened in the game's own face and turned italic only once
-- the card had been drawn again a time or two; with the note below the fold that went unseen, and beta9 shows the note
-- at once. The note now wears a font object of its own, which takes the file as it is: its texts ask for the file as
-- they draw.
--   1. His client: italics on the first open, by a font object, and no text given the file.
--   2. The size is the game's small text's.
--   3. Where it can't be: the game's own face, with no error.
--   4. Looked at again once drawn: a note whose height changed lays the card out once more, on the same page.
--   5. The measuring strings, and the build.

local function readAll(path) local f = assert(io.open(path, "rb")); local s = f:read("*a"); f:close(); return s end
local ITALIC = "Interface\\AddOns\\BagSmith\\Media\\Fonts\\Inter-Italic.ttf"
local NAME = "BagSmithWhatsNewNoteFont"
local function key(p) return (tostring(p or "")):lower():gsub("/", "\\") end

-- The client as it is on Forever (the stand-in of tests/releases/1.9/core_1_9_0_beta19_tests.lua, cut to what the card
-- uses). A text: a file drawn already is taken at once; any other is refused (false, the face unchanged) until a shown
-- text with words asks for it, which loads it for the next ask. A font object takes a file as it is and says nothing.
-- The client says whether it has a file. o.unknown: it hasn't the italic file. o.refuse / o.throw: a font object is
-- refused it, by false or by an error. o.size: the game's small text's size. o.noObjects: a client with no font objects.
local function client(M, o)
	local seen = { textAsks = 0, objectSets = 0, made = 0 }
	local LOADED = { ["fonts\\frizqt__.ttf"] = true }
	local function drawn(s)
		if not (s:IsShown() and (s.text or "") ~= "") then return false end
		local f, depth = s.parentFrame, 0
		while f and depth < 30 do
			if f.IsShown and not f:IsShown() then return false end
			f = f.GetParent and f:GetParent() or nil
			depth = depth + 1
		end
		return true
	end
	local mk = M.fs
	M.fs = function()
		local s = mk()
		function s:SetFont(p, size, flags)
			if key(p) == key(ITALIC) then seen.textAsks = seen.textAsks + 1 end
			if not LOADED[key(p)] then
				if drawn(self) then LOADED[key(p)] = true end
				return false
			end
			self.font = { p, size, flags }
			return true
		end
		return s
	end
	local function fontObj(name, path, size)
		local f = { name = name }
		function f:SetFont(p, s2, fl)
			if key(p) == key(ITALIC) then
				seen.objectSets = seen.objectSets + 1
				if o.throw then error("font asset not valid") end
				if o.refuse then return false end
			end
			self.path, self.size, self.flags = p, s2, fl
		end
		function f:GetFont() return self.path, self.size, self.flags end
		function f:SetTextColor(...) self.color = { ... } end
		function f:GetTextColor() return 1, 1, 1, 1 end
		function f:SetShadowColor(...) self.shadow = { ... } end
		function f:GetShadowColor() return 0, 0, 0, 1 end
		function f:SetShadowOffset(...) self.offset = { ... } end
		function f:GetShadowOffset() return 1, -1 end
		if path then f.path, f.size, f.flags = path, size, "" end
		_G[name] = f
		return f
	end
	_G[NAME] = nil
	_G.CreateFont = (not o.noObjects) and function(name) if name == NAME then seen.made = seen.made + 1 end return fontObj(name) end or nil
	local small = fontObj("GameFontHighlightSmall", "Fonts\\FRIZQT__.TTF", o.size or 10)
	_G.C_UIFileAsset = { IsKnownFile = function(p) return not (o.unknown and key(p) == key(ITALIC)) end }
	return seen, small, function()
		_G.CreateFont, _G.C_UIFileAsset, _G.GameFontHighlightSmall, _G[NAME] = nil, nil, nil, nil
		M.fs = mk
	end
end
local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	local seen, small, restore = nil, nil, function() end
	if not o.plain then seen, small, restore = client(M, o) end
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = o.skin or "modern", view = "icons", grp = "type" } }, whatsNewSeen = "2.6.0", quickOffered = true }
	local n = M.loadAddon("BagSmith")
	n.version = "2.7.0-beta10"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	return n, M, seen, small, restore
end
local function fillsOf(WN)
	local count, real = { n = 0 }, WN.Fill
	WN.Fill = function(self, ...) count.n = count.n + 1; return real(self, ...) end
	return count
end

------------------------------------------------------------------------
-- 1. His client: italics on the first open
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local S = skin .. ": "
	local n, M, seen, small, restore = boot({ skin = skin })
	local WN = n.WhatsNew
	check(WN:Pending() and _G[NAME] == nil, S .. "(setup) coming from 2.6.0 the 2.7 card is waiting, and nothing has asked for the italic file")
	n.Window:Show(); M.runTimers()
	local f = BagSmithWhatsNew
	check(f and f:IsShown() and f.entries[f.sel].v == "2.7.0" and f.note:IsShown() and f.note.text == f.entries[f.sel].note, S .. "(setup) the card opens with the bags on 2.7, its note showing")
	local probe = f.content:CreateFontString(nil, "OVERLAY")
	check(probe:SetFont(ITALIC, 10, "") == false and probe.font == nil, S .. "(setup) in this client a text is refused the file: the game has not drawn it")
	seen.textAsks = seen.textAsks - 1
	local font = _G[NAME]
	check(f.noteItalic == true, S .. "the note is in italics the first time the card opens")
	check(font ~= nil and f.note.fontObject == font and WN.NOTE_FONT_OBJECT == NAME, S .. "by a font object of its own")
	local path, size, flags = font:GetFont()
	check(path == ITALIC and WN.NOTE_FONT == ITALIC and size == 10 and flags == "", S .. "holding Inter Italic at the game's small text's size (" .. tostring(size) .. ")")
	check(seen.textAsks == 0 and f.note.font == nil, S .. "no text was given the file itself (" .. seen.textAsks .. ")")
	check(font.offset and font.offset[1] == 1 and font.offset[2] == -1 and font.shadow ~= nil, S .. "with the small text's shadow, as the note always had")
	local sk = n.Skins:Current()
	local c = f.note.textColor
	check(c and c[1] == sk.muted[1] and c[2] == sk.muted[2] and c[3] == sk.muted[3], S .. "in the note's own quiet color")
	check(f.intro.fontObject ~= font and f.more.fontObject ~= font and f.lines[2].fontObject ~= font, S .. "the card's other text is not in italics")
	check(f.meters.note.fontObject == font, S .. "the note is measured in the face it is drawn in")
	-- drawn again and again: the one font object, set once
	for i = 2, #f.entries do WN:Select(i); WN:Select(1) end
	M.runTimers()
	check(seen.made == 1 and seen.objectSets == 1 and _G[NAME] == font and f.note.fontObject == font and f.noteItalic == true, S .. "the card drawn " .. (2 * (#f.entries - 1)) .. " more times: one font object, given the file once (" .. seen.made .. ", " .. seen.objectSets .. ")")
	check(seen.textAsks == 0, S .. "and still no text given the file")
	check((n.errors or 0) == 0, S .. "no errors")
	WN:Close(); restore()
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 2. The size is the game's small text's
------------------------------------------------------------------------
do
	local n, M, seen, small, restore = boot({ size = 12 })
	local WN = n.WhatsNew
	n.Window:Show(); M.runTimers()
	local f, font = BagSmithWhatsNew, _G[NAME]
	check(f.noteItalic == true and select(2, font:GetFont()) == 12, "the game's small text at 12: the note's italics at 12")
	small.size = 9
	WN:Select(1)
	check(select(2, font:GetFont()) == 9 and seen.objectSets == 2 and seen.made == 1 and f.note.fontObject == font, "its size changed: the same font object, sized again, once")
	WN:Select(1)
	check(seen.objectSets == 2, "and not again while it stays")
	check((n.errors or 0) == 0, "no errors")
	WN:Close(); restore()
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 3. Where it can't be: the game's own face
------------------------------------------------------------------------
do
	-- a client with no font objects
	local n, M, seen, small, restore = boot({ noObjects = true })
	n.Window:Show(); M.runTimers()
	local f = BagSmithWhatsNew
	check(f:IsShown() and f.note:IsShown() and f.noteItalic == false and f.note.fontObject == small and _G[NAME] == nil, "a client with no font objects: the note in the game's own small face")
	check(seen.textAsks == 0 and f.note.font == nil and (n.errors or 0) == 0, "no text given the file, no error")
	n.WhatsNew:Close(); restore()
	_G.BagSmithDB = nil
end
do
	-- the client hasn't the file (a game that was running when the update came)
	local n, M, seen, small, restore = boot({ unknown = true })
	n.Window:Show(); M.runTimers()
	local f = BagSmithWhatsNew
	check(f.note:IsShown() and f.noteItalic == false and f.note.fontObject == small and _G[NAME] == nil and seen.made == 0, "the client hasn't the file: the game's own face, and no font object made")
	check(f.meters.note.fontObject == small and f.measured ~= nil, "measured in that face too")
	check(seen.textAsks == 0 and seen.objectSets == 0 and (n.errors or 0) == 0, "nothing asked of the file, no error")
	n.WhatsNew:Close(); restore()
	_G.BagSmithDB = nil
end
for _, how in ipairs({ "refuse", "throw" }) do
	local o = { [how] = true }
	local n, M, seen, small, restore = boot(o)
	local WN = n.WhatsNew
	n.Window:Show(); M.runTimers()
	local f = BagSmithWhatsNew
	local S = (how == "refuse" and "the font object is refused the file" or "the font object's SetFont fails with an error") .. ": "
	check(f.note:IsShown() and f.noteItalic == false and f.note.fontObject == small, S .. "the game's own face")
	check((n.errors or 0) == 0 and seen.textAsks == 0, S .. "no error, and no text given the file instead")
	local asked = seen.objectSets
	WN:Select(1)
	check(seen.objectSets > asked and f.noteItalic == false, S .. "asked again the next time the card is drawn")
	o[how] = nil
	WN:Select(1)
	check(f.noteItalic == true and f.note.fontObject == _G[NAME] and select(1, _G[NAME]:GetFont()) == ITALIC and seen.made == 1, S .. "taken later: italics from then on, by the one font object")
	check((n.errors or 0) == 0, S .. "no errors")
	WN:Close(); restore()
	_G.BagSmithDB = nil
end
do
	-- the plain stand-in (no font objects at all): as a client without them
	local n, M = boot({ plain = true })
	n.Window:Show(); M.runTimers()
	local f = BagSmithWhatsNew
	check(f:IsShown() and f.note:IsShown() and f.noteItalic == false and f.note.font == nil and (n.errors or 0) == 0, "with no font objects anywhere: the game's own face, no error")
	n.WhatsNew:Close()
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 4. Looked at again once drawn
------------------------------------------------------------------------
do
	local n, M, seen, small, restore = boot()
	local WN = n.WhatsNew
	n.Window:Show(); M.runTimers(); M.runTimers()
	local f = BagSmithWhatsNew
	local fills = fillsOf(WN)
	local h0 = f.note:GetStringHeight()
	check(f.noteH == h0 and h0 > 0, "(setup) the card remembers the note's height as it was laid out (" .. tostring(f.noteH) .. ")")
	-- nothing changed: looked at, left alone
	WN:Select(1); fills.n = 0
	M.runTimers(); M.runTimers()
	check(fills.n == 0, "the note as tall once drawn as when laid out: the card is left as it is")
	-- the italic file arrives as the note is drawn, and the note is a line taller for it
	WN:Select(1); fills.n = 0
	local real = f.note.GetStringHeight
	f.note.GetStringHeight = function(self) return real(self) + 14 end
	local hBefore, cBefore = f:GetHeight(), f.contentH
	M.runTimers()
	check(fills.n == 1, "the note a line taller once drawn: the card is laid out once more (" .. fills.n .. ")")
	check(f.sel == 1 and f.sub == nil and f.entries[f.sel].v == "2.7.0" and f.noteH == h0 + 14 and f.contentH == cBefore + 14, "on the same tab, with the note's true height (" .. tostring(f.contentH) .. ", was " .. tostring(cBefore) .. ")")
	M.runTimers(); M.runTimers()
	check(fills.n == 1, "and not again: its height is what the card has now")
	-- a height that never settles: twice at most for each time a page is opened
	local flip = 0
	f.note.GetStringHeight = function(self) flip = flip + 1; return real(self) + flip end
	WN:Select(1); fills.n = 0
	for _ = 1, 6 do M.runTimers() end
	check(fills.n == 2, "a height that never settles: laid out again twice, no more (" .. fills.n .. ")")
	WN:Select(1); fills.n = 0
	for _ = 1, 6 do M.runTimers() end
	check(fills.n == 2, "opening a page starts the count over (" .. fills.n .. ")")
	WN:Close(); WN:ShowLatest(); fills.n = 0
	for _ = 1, 6 do M.runTimers() end
	check(f:IsShown() and fills.n == 2, "and so does opening the card (" .. fills.n .. ")")
	f.note.GetStringHeight = real
	-- closed before the look, or on a page with no note: nothing
	WN:Select(1); fills.n = 0
	f.note.GetStringHeight = function(self) return real(self) + 14 end
	WN:Close(); M.runTimers(); M.runTimers()
	check(fills.n == 0 and not f:IsShown(), "the card closed before the look: nothing is laid out")
	f.note.GetStringHeight = real
	WN:ShowLatest(); M.runTimers(); M.runTimers()
	WN:Select(2); fills.n = 0
	check(f.entries[f.sel].v == "2.6.0" and not f.note:IsShown() and f.noteH == nil, "(setup) 2.6 has no note")
	f.note.GetStringHeight = function(self) return real(self) + 14 end
	M.runTimers(); M.runTimers()
	check(fills.n == 0, "a page with no note: nothing to look at")
	f.note.GetStringHeight = real
	-- an update's page keeps its place when laid out again
	WN:Open({ { v = "9.9.0", heading = "A release", items = { "one" }, patches = { { v = "9.9.1", heading = "An update", items = { "two" }, note = "A note under an update." } } } }, 1)
	WN:SelectPatch(1); M.runTimers(); M.runTimers(); fills.n = 0
	check(f.sub == 1 and f.note:IsShown() and f.note.text == "A note under an update.", "(setup) an update's page with a note")
	WN:SelectPatch(1); fills.n = 0
	f.note.GetStringHeight = function(self) return real(self) + 14 end
	M.runTimers()
	check(fills.n == 1 and f.sel == 1 and f.sub == 1 and f.note.text == "A note under an update.", "laid out again, it is still that update's page")
	flip = 0
	f.note.GetStringHeight = function(self) flip = flip + 1; return real(self) + flip end
	WN:SelectPatch(1); fills.n = 0
	for _ = 1, 6 do M.runTimers() end
	check(fills.n == 2 and f.sub == 1, "(setup) an update's page laid out again twice")
	WN:SelectPatch(1); fills.n = 0
	for _ = 1, 6 do M.runTimers() end
	check(fills.n == 2 and f.sub == 1, "opening an update's page starts the count over too (" .. fills.n .. ")")
	f.note.GetStringHeight = real
	check((n.errors or 0) == 0, "no errors")
	WN:Close(); restore()
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 5. The measuring strings, and the build
------------------------------------------------------------------------
do
	local src = readAll("BagSmith/Frames/WhatsNew.lua")
	check(src:find('key == "note" and "GameFontHighlightSmall" or key == "head" and "GameFontNormal" or "GameFontHighlight"', 1, true) ~= nil, "each measuring string is made in its own face from the start")
	local italic = src:match("function WN%.Italic%(fs%)(.-)\nend") or ""
	check(italic ~= "" and not italic:find("SetFont%(") and not italic:find("%.SetFont") and italic:find("SetFontObject", 1, true), "WN.Italic gives a text a font object, never a file")
	check(#readAll("BagSmith/Media/Fonts/Inter-Italic.ttf") > 20000, "the italic file is in the addon")
	local toc = readAll("BagSmith/BagSmith.toc")
	check(toc:find("\n## Version: 2%.7%.0%-beta%d%d") or toc:find("\n## Version: 2%.7%.%d+\n") or toc:find("\n## Version: 2%.7%.[1-9]%d*%-beta%d+\n") or toc:find("## Version: 2%.[8-9]") or toc:find("## Version: [3-9]%."), "the version: 2.7.0-beta10 or later")   -- (by design since 2.7.1-beta1: a later patch's beta counts as later, and a patch's section sits above 2.7.0's in the changelog)
end
