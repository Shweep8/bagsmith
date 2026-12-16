-- ======== 2.7.0-beta9: the What's New card is wider, and its scrollbar is never outside it ========
-- Shweep, looking at beta8's card in the game, with a screenshot of each look (16 Dec): "scroll fell outside the
-- classics' and moderns' what's new window - this has been prob happening for a good while.. Should we consider a wider
-- window and/or put scroll into the body of the notes and not full height of the window?" Asked how 2.7 should show,
-- he chose the wider card.
-- What his screenshots showed: the notes drawn at full width and taller than their room, with the game's scrollbar
-- where its template puts it, 6 to the right of the scroll area, so outside the window. The card had measured the 2.7
-- notes with one hidden string that changed face as it went, taken them to fit, and then drawn them taller.
--   1. The card is 612 wide (512 before), in both looks.
--   2. The measure is the drawing: every tab, every update, both looks, three screens.
--   3. The bar is only ever shown with its room inside the window.
--   4. A measure that comes out short all the same: the body takes the drawn height, or the notes move over for the bar.
--   5. The measuring strings: never seen, holding nothing, each in its own face.
--   6. The build.

local function readAll(path) local f = assert(io.open(path, "rb")); local s = f:read("*a"); f:close(); return s end
local function boot(skin, o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	-- the game's three faces, told apart here (the stand-in has none of its own), so a string's face can be read
	_G.GameFontNormal, _G.GameFontHighlight, _G.GameFontHighlightSmall = _G.GameFontNormal or { "GameFontNormal" }, _G.GameFontHighlight or { "GameFontHighlight" }, _G.GameFontHighlightSmall or { "GameFontHighlightSmall" }
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin or "modern", view = "icons", grp = "type" } }, whatsNewSeen = o.seen or "2.6.0", quickOffered = true }
	local n = M.loadAddon("BagSmith")
	n.version = "2.7.0-beta9"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	return n, M
end
local WIDTH, PAD, BAR_W, BAR_OUT, BAR_WIDE = 612, 16, 32, 6, 16   -- (the game's template: its bar 6 to the right of the scroll area, 16 wide)
-- The stand-in sizes text by its letters alone (6 a letter, 14 a line, color codes counted), so how tall 2.7 really is
-- in the game is not something this set can say: that is for Shweep's game (the checklist). Where a check needs notes
-- that fit, the card's limit and the screen are raised for it, and put back.
local function roomy(WN, on, keep) if on then local k = WN.MAX_BODY; WN.MAX_BODY = 4000; UIParent:SetHeight(8000); return k end WN.MAX_BODY = keep; UIParent:SetHeight(768) end
-- every page of the card: each release, then each of its updates
local function pages(WN, c, each)
	for i, e in ipairs(c.entries) do
		WN:Select(i); each(e, "the " .. tostring(e.v) .. " tab")
		for j, p in ipairs(e.patches or {}) do WN:SelectPatch(j); each(p, "the " .. tostring(p.v) .. " update") end
	end
end

------------------------------------------------------------------------
-- 1. The card is 612 wide
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local S = skin .. ": "
	local n, M = boot(skin)
	local WN = n.WhatsNew
	WN:ShowLatest(); M.runTimers()
	local c = WN.Card()
	check(c:IsShown() and c.sel == 1 and c.entries[1].v == "2.7.0", S .. "(setup) the card opens on 2.7")
	check(c:GetWidth() == WIDTH, S .. "the card is 612 wide (" .. tostring(c:GetWidth()) .. ")")
	local keep = roomy(WN, true); WN:Select(1)
	check(not c.scrolls and c.body:GetWidth() == WIDTH and c.content:GetWidth() == WIDTH, S .. "2.7's notes take the card's whole width")
	local head, first = c.lines[1], c.lines[2]
	check(head.width == WIDTH - PAD * 2 and first.width == WIDTH - PAD * 2 - 10, S .. "the heading is 580 wide and a bullet's text 570 (" .. tostring(head.width) .. ", " .. tostring(first.width) .. ")")
	check(c.note:IsShown() and c.note.width == WIDTH - PAD * 2 and c.intro.width == WIDTH - PAD * 2 and c.more.width == WIDTH - PAD * 2, S .. "the note, the line under the title and the footer's line are as wide")
	check(c.field:GetWidth() == WIDTH - PAD * 2 - 30 - 28, S .. "the address field keeps its room for the copy and Discord buttons (" .. tostring(c.field:GetWidth()) .. ")")
	check(#c.entries == 5 and c.tabs[5]:IsShown() and c.tabs[5].points[1][4] + c.tabs[5]:GetWidth() <= WIDTH - PAD, S .. "the five tabs sit inside it")
	check(#n.WhatsNew:Items(c.entries[1]) == 6 and c.lines[7]:IsShown() and not (c.lines[8] and c.lines[8]:IsShown()), S .. "the six items are drawn, as in beta8")
	roomy(WN, false, keep)
	check((n.errors or 0) == 0, S .. "no errors")
	WN:Close()
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 2. The measure is the drawing    3. The bar has its room inside the window
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	for _, screen in ipairs({ 768, 600, 420 }) do
		local S = skin .. ", a screen " .. screen .. " tall: "
		local n, M = boot(skin)
		local WN = n.WhatsNew
		UIParent:SetHeight(screen)
		WN:ShowLatest(); M.runTimers()
		local c = WN.Card()
		local bar = c.body.ScrollBar
		local seen, agree, inside, wide, fits, height, scrolled, grew = 0, true, true, true, true, true, 0, false
		local h = c:GetHeight()
		pages(WN, c, function(e, what)
			seen = seen + 1
			-- the measure, taken at full width, is the height drawn at full width
			if not c.scrolls and c.measured ~= c.contentH then agree = false; print("  " .. S .. what .. " measured " .. tostring(c.measured) .. ", drawn " .. tostring(c.contentH)) end
			if c.scrolls then
				scrolled = scrolled + 1
				-- the bar: shown, and its far edge inside the card
				if not (bar:IsShown() and c.body:GetWidth() == WIDTH - BAR_W and c.body:GetWidth() + BAR_OUT + BAR_WIDE <= WIDTH and c.contentH > c.bodyH) then inside = false; print("  " .. S .. what .. " bar " .. tostring(bar:IsShown()) .. " body " .. tostring(c.body:GetWidth())) end
				if c.lines[2].width ~= WIDTH - BAR_W - PAD * 2 - 10 then wide = false end
				if c.measured <= c.bodyH then agree = false end   -- (it scrolls because it measured taller, not because the measure was wrong)
			else
				if bar:IsShown() or c.body:GetWidth() ~= WIDTH or c.contentH > c.bodyH then fits = false; print("  " .. S .. what .. " no scroll, bar " .. tostring(bar:IsShown()) .. " body " .. tostring(c.body:GetWidth()) .. " " .. tostring(c.contentH) .. " in " .. tostring(c.bodyH)) end
				if c.lines[2].width ~= WIDTH - PAD * 2 - 10 then wide = false end
			end
			if c:GetHeight() ~= h then height = false end
			if c.grew then grew = true end
			if c.body:GetVerticalScroll() ~= 0 then fits = false end
		end)
		check(seen >= 5, S .. "(setup) every tab and update was opened (" .. seen .. ")")
		check(agree, S .. "every page is drawn as tall as it measured")
		check(inside, S .. "a page that scrolls has its bar shown with its room inside the card (" .. scrolled .. " of " .. seen .. " scroll)")
		check(fits, S .. "a page that fits shows no bar, is as wide as the card and starts at the top")
		check(wide, S .. "the text is the card's width, or 32 narrower beside the bar")
		check(height and not grew, S .. "the card is the same height on every page, and no body had to grow")
		if screen == 768 then
			check(c.bodyH <= WN.MAX_BODY, S .. "the notes' room is at most the limit the card has had since 1.7 (" .. tostring(c.bodyH) .. ")")
			local keep = roomy(WN, true); WN:Select(1)
			check(not c.scrolls and not bar:IsShown() and c.measured == c.contentH and c.contentH <= c.bodyH and c.body:GetWidth() == WIDTH, S .. "given the room, 2.7, six items and its note, shows whole (" .. tostring(c.contentH) .. " in " .. tostring(c.bodyH) .. ")")
			roomy(WN, false, keep)
		end
		if screen == 420 then check(scrolled >= 1, S .. "on a short screen the longer pages scroll") end
		check((n.errors or 0) == 0, S .. "no errors")
		WN:Close()
		UIParent:SetHeight(768)
		_G.BagSmithDB = nil
	end
end

------------------------------------------------------------------------
-- 4. A measure that comes out short all the same (what his game did to the old string)
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local S = skin .. ": "
	local n, M = boot(skin)
	local WN = n.WhatsNew
	WN:ShowLatest(); M.runTimers()
	local c = WN.Card()
	local bar = c.body.ScrollBar
	local limit = roomy(WN, true); WN:Select(1)
	local true27, hTrue = c.contentH, c:GetHeight()
	check(not c.scrolls and c.measured == true27, S .. "(setup) 2.7 measures as it draws (" .. tostring(true27) .. ")")
	-- every bullet measures as one line, and the note as nothing: a measure far too short, on every tab
	local itemH, noteH = c.meters.item.GetStringHeight, c.meters.note.GetStringHeight
	c.meters.item.GetStringHeight = function() return 14 end
	c.meters.note.GetStringHeight = function() return 0 end
	WN:Select(1)
	check(c.measured < true27 and c.contentH == true27, S .. "(setup) the measure is short now (" .. tostring(c.measured) .. "), the notes as tall as ever")
	check(c.grew and c.grew > 0 and c.bodyH == true27 and not c.scrolls and not bar:IsShown() and c.body:GetWidth() == WIDTH and c.lines[2].width == WIDTH - PAD * 2 - 10,
		S .. "the limit has the room: the body is as tall as the notes drawn, full width, no bar (grew " .. tostring(c.grew) .. ")")
	check(c.note:IsShown() and c.note.points[1][5] and -c.note.points[1][5] + c.note:GetStringHeight() <= c.bodyH, S .. "the note is inside the body, not under the fold")
	check(c:GetHeight() <= hTrue, S .. "the card is no taller than with a true measure (" .. tostring(c:GetHeight()) .. ", " .. tostring(hTrue) .. ")")
	-- and with no room under the limit: once more, narrower, beside the bar
	WN.MAX_BODY = math.floor(true27 / 2)
	WN:Select(1)
	check(c.scrolls and bar:IsShown() and c.grew == nil and c.bodyH <= WN.MAX_BODY, S .. "the limit has no room: the notes scroll (" .. tostring(c.contentH) .. " in " .. tostring(c.bodyH) .. ")")
	check(c.body:GetWidth() == WIDTH - BAR_W and c.content:GetWidth() == WIDTH - BAR_W and c.body:GetWidth() + BAR_OUT + BAR_WIDE <= WIDTH, S .. "the scroll area is 32 narrower, so the bar is inside the card")
	check(c.lines[2].width == WIDTH - BAR_W - PAD * 2 - 10 and c.note.width == WIDTH - BAR_W - PAD * 2, S .. "and the text was drawn again beside it, not left at full width")
	local shownLines = 0
	for _, l in ipairs(c.lines) do if l:IsShown() then shownLines = shownLines + 1 end end
	check(shownLines == 7, S .. "drawn twice, the notes are still one heading and six bullets (" .. shownLines .. ")")
	local wheel = c.body:GetScript("OnMouseWheel")
	wheel(c.body, -100000)
	check(c.body:GetVerticalScroll() == c.contentH - c.bodyH, S .. "the wheel reaches the end of them")
	WN.MAX_BODY = 4000
	c.meters.item.GetStringHeight, c.meters.note.GetStringHeight = itemH, noteH
	WN:Select(1)
	check(not c.scrolls and not bar:IsShown() and c.grew == nil and c.measured == c.contentH and c.body:GetWidth() == WIDTH and c.body:GetVerticalScroll() == 0, S .. "with a true measure again: as it was")
	roomy(WN, false, limit)
	check((n.errors or 0) == 0, S .. "no errors")
	WN:Close()
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 5. The measuring strings
------------------------------------------------------------------------
do
	local n, M = boot("modern")
	local WN = n.WhatsNew
	WN:ShowLatest(); M.runTimers()
	local c = WN.Card()
	local m = c.meters
	check(type(m) == "table" and m.head and m.item and m.note and c.measure == nil, "three measuring strings, heading, bullets and note; the one string that did all three is gone")
	local count = 0
	for _ in pairs(m) do count = count + 1 end
	check(count == 3, "and no more than three (" .. count .. ")")
	pages(WN, c, function() end)
	for _, key in ipairs({ "head", "item", "note" }) do
		local s = m[key]
		check(s.parentFrame == c.content, key .. ": a child of the notes' own frame, as the drawn strings are")
		check((s.alpha or 1) == 0, key .. ": never seen")
		check((s.text or "") == "", key .. ": holds nothing once the card is laid out (no link left to click)")
	end
	check(m.head.fontObject == GameFontNormal and m.item.fontObject == GameFontHighlight, "the heading's wears the heading's face, the bullets' the bullets'")
	check(c.lines[1].fontObject == GameFontNormal and c.lines[2].fontObject == GameFontHighlight, "the same faces the drawn heading and bullets wear")
	check(WN.Italic(m.note) == c.noteItalic, "the note's is set in italics exactly when the drawn note is")
	-- the measure reads the text as drawn: a bullet with a direction to Settings measures with its link
	local e = c.entries[1]
	check(WN.Linkify(e.items[3]) ~= e.items[3], "(setup) 2.7's third bullet has a link when drawn")
	local keep = roomy(WN, true); WN:Select(1)
	check(not c.scrolls and c.measured == c.contentH, "and 2.7 measures as tall as it draws, link and all")
	roomy(WN, false, keep)
	check((n.errors or 0) == 0, "no errors")
	WN:Close()
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 6. The build
------------------------------------------------------------------------
do
	local toc = readAll("BagSmith/BagSmith.toc")
	check(toc:find("\n## Version: 2%.7%.0%-beta9") or toc:find("\n## Version: 2%.7%.0%-beta%d%d") or toc:find("\n## Version: 2%.7%.%d+\n") or toc:find("\n## Version: 2%.7%.[1-9]%d*%-beta%d+\n") or toc:find("## Version: 2%.[8-9]") or toc:find("## Version: [3-9]%."), "the version: 2.7.0-beta9 or later")   -- (by design since 2.7.1-beta1: a later patch's beta counts as later, and a patch's section sits above 2.7.0's in the changelog)
	local log = readAll("BagSmith/CHANGELOG.md")
	local s27 = log:match("## 2%.7%.0\n(.-)\n## ") or ""
	check(s27:find("What's New window is wider", 1, true) ~= nil and s27:find("scrollbar", 1, true) ~= nil, "the changelog says the What's New window is wider and where its scrollbar sits")
	check(not s27:find("\226\128\148", 1, true), "with no em dashes")
	local src = readAll("BagSmith/Frames/WhatsNew.lua")
	check(src:find("local WIDTH, PAD, LOGO = 612, 16, 32", 1, true) ~= nil and src:find("WN.MAX_BODY = 360", 1, true) ~= nil, "the card is 612 wide; its height limit is the one it has had since 1.7")
end
