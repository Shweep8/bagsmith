-- ======== 2.3.0-beta1 (Shweep, 5 Dec: "build first beta") ========
-- This set: the parts of the first 2.3 beta built beside the wording pass and AH on section headers (their own sets):
-- 1. the Filters window's name box starts empty from the Filter button (his: "it seems to keep ur last entered value
--    under \"Keep these filters\"");
-- 2. the Disenchant Helper's "All done." card sits in the middle of its area, never over the row of buttons (his: "for
--    2.3 - we also need to fix this overlap");
-- 3. Dim Junk Look: Sepia (as ever), Grayscale, Black and White, as picture cards under Dim Junk (a player's ask; his:
--    "be neat if these were skeletons somehow"); (by design since 2.3.0-beta2: Dim Junk as four cards, Off and the three
--    looks, each one item in its look: tests/releases/2.3/core_2_3_0_beta2_dimjunk_tests.lua)
-- 4. empty pinned sections: Show Empty Pinned Sections, each section's own choice in its editor, and each switch's help
--    naming the other (his: "we need to make sure pinned sections is understood ... and an explainer that that setting
--    exits");
-- 5. the note after the search box, in room the box keeps, with an x that clears the search and every filter, in the
--    bags and the bank, both skins; on the title row in Travel Mode (his: the Classic bank's count "get's cut off";
--    "why not end of search bar"; "can't find a easy way to clear a filter").
local KINDS = {
	{ class = 4, subclass = 2, equip = "INVTYPE_FEET", q = 2 }, { class = 0, subclass = 5 }, { class = 7, subclass = 5 },
	{ class = 12, subclass = 0, q = 1 }, { class = 0, subclass = 1 }, { class = 15, subclass = 0, q = 0 },
}
local function boot(profile, nItems, layout)
	package.loaded.mock = nil
	local M = require("mock")
	if layout then local G = dofile("tests/layout.lua"); G.mode = "deferred"; G.install(M) end
	for i = 1, nItems or 12 do
		local k = KINDS[(i % #KINDS) + 1]
		M.put(0, i, { id = 1000 + i, name = (k.q == 0 and "Broken Fang " or "Thing ") .. i, q = k.q or 1, count = 1, class = k.class, subclass = k.subclass, equip = k.equip, price = 5 })
	end
	local p = {}
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.3.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M
end
local function frames(M, k) for _ = 1, k or 4 do M.tick(); M.runTimers() end end
-- typing into a search box (the mock's SetText fires no script)
local function type_(box, text) box:SetText(text); local f = box:GetScript("OnTextChanged"); if f then f(box, true) end end

------------------------------------------------------------------------
-- 1. The Filters window's name box
------------------------------------------------------------------------
do
	local n, M = boot({ skin = "modern" })
	ToggleAllBags(); frames(M)
	local V = n.Window.main
	V.st.filters = n.EmptyFilters(); V.search:SetText("Thing"); frames(M)
	n.Popups:OpenFilters(V, "new"); frames(M)
	local F = n.Popups.filter
	F.sheetBox:SetText("Things"); n.Popups:CommitSheet(); frames(M)
	check(not F:IsShown(), "(set up: a tab saved, Things)")
	n.Popups:OpenFilters(V, "edit", "Things"); frames(M)
	check(F.sheetBox:GetText() == "Things", "editing a tab: its name in the box")
	F:Hide(); n.Popups:ToggleFilters(V); frames(M)
	check(F:IsShown() and F.sheetBox:GetText() == "", "then the Filter button: the box starts empty (it kept the tab's name)")
	F.sheetBox:SetText("Half typed"); F:Hide(); n.Popups:ToggleFilters(V); frames(M)
	check(F.sheetBox:GetText() == "", "a name typed and never saved: gone the next time")
	F.sheetBox:SetText("My Section"); n.Popups:SaveAsSection(F); frames(M)
	local E = _G.BagSmithSectionEditor
	check(E and E:IsShown() and E.edit:GetText() == "My Section" and F.sheetBox:GetText() == "", "Save as Section...: the name goes to the editor, and the box is emptied")
	if E then E:Hide() end
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. The Disenchant Helper's "All done." card
------------------------------------------------------------------------
do
	local n, M = boot({ skin = "classic", deEnabled = true }, 12, true)   -- (the layout model: the card's area follows the window)
	local DE = n.Disenchant
	local f = DE:Frame()
	f:Show()
	local function card(height, haulLines)
		f:SetSize(DE.W, height); frames(M, 2)
		local names = {}
		for i = 1, haulLines do names[i] = ("Material %d x2"):format(i) end
		local pieces = { count = "Just now: 4 items disenchanted", haul = table.concat(names, "\n"), value = "Worth about 82s 9c at current AH prices",
			session = "This session: 6 items disenchanted, worth about 92s 61c." }
		f.empty.head:SetText("All done."); f.empty.count:SetText(pieces.count); f.empty.haul:SetText(pieces.haul)
		f.empty.value:SetText(pieces.value); f.empty.session:SetText(pieces.session); f.empty.line:SetText(""); f.empty.held:SetText("2 held back")
		DE:PlaceEmptyCard(f, pieces, pieces.session, 2, false)
		return f.empty.placed, pieces
	end
	local p = card(440, 4)
	check(p.icon and p.top > 0 and p.top + p.height <= p.room, ("the player's card (4 materials, the session, 2 held back) at the usual size: in the middle, with the icon (%d + %d of %d)"):format(p.top, p.height, p.room))
	check(math.abs(p.top - (p.room - p.height - p.top)) <= 1, "as much room above it as below")
	p = card(360, 4)
	check(not p.icon and p.top + p.height <= p.room, ("shorter: the icon goes so it still fits (%d of %d)"):format(p.height, p.room))
	-- (the mock's text height ignores line breaks, so it can't show the room this saves: only that it happens)
	local _, pieces = card(320, 40)
	p = f.empty.placed
	check(not p.icon and (f.empty.haul:GetText() or ""):find(", ", 1, true) and not (f.empty.haul:GetText() or ""):find("\n", 1, true),
		"at the window's smallest, a card too tall even without the icon: its materials go on a line together")
	-- a short card is in the middle too, with its icon
	f:SetSize(DE.W, 440); frames(M, 2)
	f.empty.head:SetText("Nothing to disenchant."); f.empty.count:SetText(""); f.empty.haul:SetText(""); f.empty.value:SetText("")
	f.empty.line:SetText("Nothing in your bags is ready to disenchant right now.")
	DE:PlaceEmptyCard(f, nil, nil, 0, false)
	p = f.empty.placed
	check(p.icon and math.abs(p.top - (p.room - p.height - p.top)) <= 1, "a short card (nothing to disenchant): in the middle, with the icon")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. Dim Junk Look
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot({ skin = skin, dimJunk = true })
	ToggleAllBags(); frames(M)
	local J = n.Junk
	check(n.db.dimJunkLook == "sepia" and J:DimLook() == J.LOOKS.sepia, skin .. ": Sepia to start (junk looks as it always has)")
	local function junkButton()
		for _, b in ipairs(n.Buttons.all) do if b.secure and b.rec and not b.rec.empty and J:IsJunk(b.rec) and b:IsVisible() then return b end end
	end
	for _, look in ipairs({ "sepia", "gray", "bw" }) do
		n:Set("dimJunkLook", look); frames(M)
		local b, L = junkButton(), J.LOOKS[look]
		local r, g, bl
		if b then r, g, bl = b.icon:GetVertexColor() end
		check(b and b.dimmedJunk and b.icon.desaturated and math.abs((r or 0) - L.tint[1]) < 0.01 and math.abs((bl or 0) - L.tint[3]) < 0.01 and math.abs(b.icon:GetAlpha() - L.alpha) < 0.01,
			skin .. ": " .. look .. ": the junk icon greyed, tinted and faded as the look says")
	end
	check(J.LOOKS.bw.alpha == 1 and J.LOOKS.bw.tint[1] == 1 and J.LOOKS.gray.tint[1] == J.LOOKS.gray.tint[3], skin .. ": Black and White is greyed only; Grayscale has no tint of color")
	n:Set("dimJunk", false); frames(M)
	local b = junkButton()
	check(b and not b.dimmedJunk and b.icon:GetAlpha() == 1, skin .. ": Dim Junk off: junk in full color whatever the look")
	-- Settings: the row, its pictures, each the look's own   -- (by design since 2.3.0-beta2: Dim Junk as four cards)
	local P = n.SettingsPanel
	local row = P.ROWS.dimJunk
	local opts = row.options
	check(P.ROWS.dimJunkLook == nil and row.kind == "Pick" and row.label == "Dim Junk" and #opts == 4 and opts[1][2] == "Off" and opts[2][2] == "Sepia" and opts[3][2] == "Grayscale" and opts[4][2] == "Black and White", skin .. ": Dim Junk: Off, Sepia, Grayscale, Black and White")   -- (by design since 2.3.0-beta2: Dim Junk as four cards)
	check(not opts[2].off and P.DimJunkChoice(n.db) == "off" and row.help(n.db) == "Junk looks like the rest of your items.", skin .. ": with Dim Junk off, Off is the choice and no look is greyed")   -- (by design since 2.3.0-beta2: Dim Junk as four cards)
	n:Set("dimJunk", true)
	check(P.DimJunkChoice(n.db) == "bw" and row.help(n.db) == "Junk loses its color but keeps its brightness.", skin .. ": and once it's on, the look it dims with")   -- (by design since 2.3.0-beta2: Dim Junk as four cards)
	local pics = P.PICTURES.__dimJunk
	local function item(spec) for _, r in ipairs(spec) do if r[5] == "item" then return r end end end
	check(pics and P.PICTURES.dimJunkLook == nil and item(pics.sepia()).tint ~= item(pics.gray()).tint and item(pics.gray()).tint ~= item(pics.bw()).tint, skin .. ": its three looks' pictures differ")   -- (by design since 2.3.0-beta2: Dim Junk as four cards)
	-- each picture's junk item is greyed, tinted and faded in its own look
	for _, look in ipairs({ "sepia", "gray", "bw" }) do
		local r = item(pics[look]())
		check(r and r.desat and r.tint == J.LOOKS[look].tint and r.alpha == J.LOOKS[look].alpha, skin .. ": " .. look .. "'s picture: its junk item greyed, tinted and faded in " .. look)   -- (by design since 2.3.0-beta2: Dim Junk as four cards)
	end
	check(P.NEW.release ~= "2.3" and P.NEW.keys.__dimJunk == nil and P.NEW.keys.dimJunkLook == nil and P.NEW.keys.showEmptyPinned == nil, skin .. ": Dim Junk and Show Empty Pinned Sections were NEW in 2.3; 2.4's list does not carry them")   -- (by design since 2.4.0-beta1: each release's NEW list replaces the last; 2.4's no longer carries 2.3's)    -- (by design since 2.3.0-beta2: Dim Junk as four cards)   -- (by design since 2.5.0-beta18: each release's NEW list replaces the last; it is 2.5's now, Teozard's two settings)   -- (by design since 2.7.1-beta2: the list is a later release's now, 2.7's; written as "no longer this release's" so the next release's list needs no change here)
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 4. Empty pinned sections
------------------------------------------------------------------------
do
	local n, M = boot({ skin = "modern", grp = "type" })
	ToggleAllBags(); frames(M)
	local V, S = n.Window.main, n.Sections
	local function lane(id)
		for _, h in pairs(n.Buttons.lanes[V.child] or {}) do if h:IsShown() and h.laneId == id then return h end end
	end
	local id = S:Create("Herbs"); frames(M)
	check(lane(id) ~= nil, "(an empty custom section shows, as before: Show Empty Custom Sections is on)")
	S:SetPinned(id, true); frames(M)
	check(lane(id) ~= nil and n.db.showEmptyPinned == true, "pinned and empty: still shows (Show Empty Pinned Sections starts on, as it always was)")
	n:Set("showEmptyPinned", false); frames(M)
	check(lane(id) == nil, "Show Empty Pinned Sections off: the empty pinned section hides")
	n:Set("showEmptyPinned", true); n:Set("showEmptySections", false); frames(M)
	check(lane(id) ~= nil, "Show Empty Custom Sections off doesn't hide a pinned one: it has its own switch")
	S:SetShowEmpty(id, false); frames(M)
	check(lane(id) == nil, "the section's own choice counts for pinned ones too")
	S:SetShowEmpty(id, true); S:SetPinned(id, false); frames(M)
	check(lane(id) == nil, "unpinned with Show Empty Custom Sections off: hidden, as before")
	n:Set("showEmptySections", true); frames(M)
	-- the editor: its own choice
	S:EditSection(id); frames(M)
	local E, ed = _G.BagSmithSectionEditor, n.SectionEditor
	check(E.emptyLabel.text == "When it's empty" and E.emptyShow.label.text == "show it" and E.emptyHide.label.text == "hide it" and E.emptyShow.active, "the editor: When it's empty, show it (chosen) or hide it")
	E.emptyHide:GetScript("OnClick")(E.emptyHide); frames(M)
	check(E.emptyHide.active and not E.emptyShow.active, "hide it chosen")
	E.save:GetScript("OnClick")(E.save); frames(M)
	check(S:Custom(id).showEmpty == false and lane(id) == nil, "saved: the section's own choice is off, and it hides while empty")
	S:SetShowEmpty(id, true); S:SetPinned(id, true); n:Set("showEmptyPinned", false); frames(M)
	S:EditSection(id); frames(M)
	check(E.emptyNote:IsShown() and E.emptyNote.text == "Show Empty Pinned Sections is off in Settings, so it stays hidden while it's empty.", "pinned, its switch off: the editor says so")
	E:Hide()
	-- Settings: each switch's help names the other
	local P = n.SettingsPanel
	P:Show(); P:Open("sections"); P:OpenMore("sections/Pinned Sections", true); P:Refresh(); frames(M)
	local found
	for _, w in pairs(P.pools.check or {}) do if w:IsShown() and w.key == "showEmptyPinned" then found = w end end
	check(found and found.text.text == "Show Empty Pinned Sections" and found.help.text:find("Show Empty Custom Sections, in Settings > Custom Sections", 1, true), "Pinned Sections: Show Empty Pinned Sections, naming the other switch")
	P:Open("custom"); P:Refresh(); frames(M)
	found = nil
	for _, w in pairs(P.pools.check or {}) do if w:IsShown() and w.key == "showEmptySections" then found = w end end
	check(found and found.help.text:find("Pinned sections have their own switch, in Settings > Sections > Pinned Sections.", 1, true), "Custom Sections: Show Empty Custom Sections says the pinned ones have their own")
	P:Hide()
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. The note after the search box, and its x
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot({ skin = skin }, 12, true)
	ToggleAllBags(); frames(M, 8)
	local V = n.Window.main
	local w0, r0 = V.search:GetWidth(), V.search:GetRight()
	check(w0 and w0 > 100 and not V.countNote:IsShown() and not V.btnShowAll:IsShown(), skin .. ": bags, nothing narrowing: no note, no x, the box " .. tostring(w0))
	type_(V.search, "Thing"); frames(M, 8)
	check(V.countNote:IsShown() and V.countNote:GetText():find("^%d+ of %d+ shown$") and V.btnShowAll:IsShown(), skin .. ": searching: \"" .. tostring(V.countNote:GetText()) .. "\" after the box, and the x")
	-- (by design since 2.3.0-beta2: full width at rest, one change when narrowing starts, none while it narrows further)
	local w1 = V.search:GetWidth()
	check(w1 < w0 - 50, skin .. ": the box was full width at rest, and shortened once the search began (" .. w0 .. " to " .. w1 .. ")")
	type_(V.search, "Thing 1"); frames(M, 8)
	check(math.abs(V.search:GetWidth() - w1) < 0.5, skin .. ": and kept that length while the search narrowed further")
	check(not V.subText:IsShown(), skin .. ": and the title row shows no note")
	local nl, xr, fl = V.countNote:GetLeft(), V.btnShowAll:GetRight(), V.btnFilter:GetLeft()
	check(nl and xr and fl and nl >= V.search:GetRight() and xr <= fl, skin .. ": the note and x sit between the box and Filter")
	check(V.btnShowAll.tip == "Clear Search and Filters" and V.btnShowAll.tipSub == "Shows everything in this tab again.", skin .. ": the x says what it does")
	V.st.filters.q = V.st.filters.q or {}
	V.btnShowAll:GetScript("OnClick")(V.btnShowAll); frames(M, 8)
	check(V.search:GetText() == "" and n.FilterCount(V.st.filters) == 0 and not V.countNote:IsShown() and not V.btnShowAll:IsShown(), skin .. ": the x: search and filters cleared, everything shown")
	check(math.abs(V.search:GetWidth() - w0) < 0.5, skin .. ": and the box is full width again")   -- (2.3.0-beta2)
	-- (2.3.0-beta2) a note that always shows here (another character's bags, the bank away from it) keeps its room at rest
	local state0 = V.noteState
	V.noteState = "read only"
	check(V:NoteRoom() > 0, skin .. ": with a standing note (read only), the room is kept even with nothing narrowing")
	V.noteState = state0
	check(V:NoteRoom() == 0, skin .. ": without one, none")
	-- Travel Mode: the note on the title row, as before
	n:Set("travelMode", true); frames(M, 8)
	type_(V.search, "Thing"); frames(M, 8)
	check(V:TravelOn() and not V.countNote:IsShown() and (V.subText:GetText() or ""):find("shown", 1, true), skin .. ": Travel Mode: the note stays on the title row")
	type_(V.search, ""); n:Set("travelMode", false); frames(M, 8)
	-- the bank
	M.fire("BANKFRAME_OPENED"); frames(M, 8)
	local B = n.Window.bank
	if B and B.search then
		local bw = B.search:GetWidth()
		type_(B.search, "Thing"); frames(M, 8)
		check(B.countNote:IsShown() or (B.noteText or "") == "", skin .. ": bank: the note after its box when it has one")
		check(B.search:GetWidth() < bw and not B.subText:IsShown(), skin .. ": bank: the box makes room for the note, nothing on the title row (Classic's was cut off by the title strip)")   -- (by design since 2.3.0-beta2: full width at rest)
		local edge = (B.btnCleanBank and B.btnCleanBank:IsShown()) and B.btnCleanBank or B.btnFilter
		check(B.btnShowAll:IsShown() and B.btnShowAll:GetRight() <= edge:GetLeft(), skin .. ": bank: the x before the broom (or Filter)")
		type_(B.search, "")
	end
	M.fire("BANKFRAME_CLOSED"); frames(M, 4)
	check((n.errors or 0) == 0, skin .. ": no errors")
end
