-- ======== 2.0.0-beta32 (Shweep, 2 Dec: "Option A, build - will want to audit this one too") ========
-- His look at beta31, two points:
--   1. "the indent lines seem not aligned well" (Quick Setup's Your Setup, on its first page in Classic): the guide
--      hung at x 12 (the middle of the step mark), 8 left of "Tabs", from nothing while no mark showed, and each row drew
--      its own piece, broken between Position and Collapsible. Now one line from under "Tabs" (x 23) on through to
--      Collapsible's middle, a tick to each ending 6 before its name (names at 40), a step's mark at its tick's end.
--   2. "Tabs in settings is feeling overwhelming, tons of skeleton graphics and lots of scrolling. I want these choices
--      displayed like this but not to overwhelm" (924 tall in a view of 500, 13 drawings). His pick of the ways put to
--      him, Option A: Tab Type and Tab Position stay on the page; Tab Placement, Collapsible Tabs and Hide Tabs in
--      Travel Mode fold into "Placement and Collapsing", one step in under Tab Type, its line saying how they stand;
--      open, Tab Placement's cards, then the two Off and On choices side by side; in Settings a row none of whose
--      choices can be made is one line with its reason and no drawings (Quick Setup keeps its greyed cards).

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local SHEETS = { { n = "Cloth", f = { text = "cloth" }, i = 132889 } }
-- (by design since 2.0.0-beta39, Shweep: "update Placement and Collapsing to Placement, Collapsing & Hiding")
local FOLD = "Placement, Collapsing & Hiding"
local function boot(skin, profile)
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	local p = { skin = skin or "modern", sheets = SHEETS }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.0.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M
end
local function settle(M, times) for _ = 1, times or 3 do M.runTimers() end end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function row(P, pool, key) for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() and w.key == key then return w end end end
local function top(w) return -(w.points[1][5]) end
local function left(w) return w.points[1][4] end
local function bottom(w) return top(w) + w:GetHeight() end
local function cardsOf(w) local c = 0; for _, x in ipairs(w and w.cards or {}) do if x:IsShown() then c = c + 1 end end; return c end
local function drawings(P) local c = 0; for _, w in ipairs(shown(P, "pick")) do c = c + cardsOf(w) end; return c end
local function picks(P) local t = {}; for _, w in ipairs(shown(P, "pick")) do t[#t + 1] = w.key .. (w.compact and "(line)" or "") end; return table.concat(t, ",") end
local function fold(P) return shown(P, "fold")[1] end
local function click(w) w:GetScript("OnClick")(w) end
local function same(c, r, g, b) return c and math.abs(c[1] - r) < 1e-6 and math.abs(c[2] - g) < 1e-6 and math.abs(c[3] - b) < 1e-6 end

------------------------------------------------------------------------
-- 1. Your Setup: the guide as one line under Tabs
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local S0 = skin .. ": "
	local n, M = boot(skin, { tabStyle = "text", tabPosition = "left", tabBottom = "below" })
	local P, QS = n.SettingsPanel, n.QuickSetup
	P:Show(); settle(M); click(P.frame.quick); settle(M)
	local col = QS.col
	local tabs, pos, coll, fin = col.rows[10], col.rows[11], col.rows[12], col.rows[13]   -- (by design since 2.3.0-beta5: Tabs, Position and Collapsible the tenth to twelfth; Finishing Touches is gone, so the step after them is Combat, the thirteenth, standing alone as it did)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Tabs, Position, Collapsible and Finishing Touches the seventh to tenth, after Auto Size)
	check(QS.SUB_IN == 20 and QS.GUIDE_X == 23 and QS.TICK_W == 11, S0 .. "the measures: one step in 20, the line at 23, ticks 11 long")
	check(tabs.name.points[1][2] == 20 and pos.name.points[1][2] == 40 and coll.name.points[1][2] == 40 and fin.name.points[1][2] == 20, S0 .. "Tabs at 20, Position and Collapsible at 40, Combat after them at 20")
	-- the line: right of the name it hangs from, clear of the names it leads to
	local function at(t, point) for _, p in ipairs(t.points) do if p[1] == point then return p[2], p[3] end end end
	local px, py = at(pos.guide, "TOPLEFT")
	local pbx, pby = at(pos.guide, "BOTTOMLEFT")
	local cx, cy = at(coll.guide, "TOPLEFT")
	local cbx, cby = at(coll.guide, "BOTTOMLEFT")
	check(px == 23 and pbx == 23 and cx == 23 and cbx == 23 and px > tabs.name.points[1][2] and px < pos.name.points[1][2], S0 .. "one line at x 23: in from Tabs' name (20), out from theirs (40)")
	-- rows are 26 apart and 24 tall: Position's piece starts 6 over its top (under Tabs' text, 8 below Tabs' middle) and
	-- runs to its foot; Collapsible's starts 2 over its top (the gap) and stops at its middle: one line, unbroken
	local rowH = QS.ROW_H - 2
	check(pos:GetHeight() == rowH and coll:GetHeight() == rowH and QS.ROW_H == 26, S0 .. "(rows 24 tall, 26 apart)")
	check(py == 6 and pby == 0 and cy == 2 and cby == QS.ROW_H / 2 - 1, S0 .. "Position's piece from 6 over its top to its foot; Collapsible's from 2 over its top to its middle: " .. table.concat({ py, pby, cy, cby }, ","))
	local posTop = -pos.points[1][3]
	local collTop = -coll.points[1][3]
	check(collTop - posTop == QS.ROW_H and (posTop + rowH) == (collTop - cy), S0 .. "Position's foot meets the top of Collapsible's piece: no break")
	local tabsMid = -tabs.points[1][3] + rowH / 2
	check((posTop - py) - tabsMid == 8, S0 .. "the line starts 8 under Tabs' middle, under its name")
	check(pos.guideFirst == true and pos.guideLast == false and coll.guideFirst == false and coll.guideLast == true, S0 .. "Position the first of the run, Collapsible the last")
	-- the ticks end 6 before the names, and a step's mark sits at its tick's end
	check(pos.guideTo.points[1][2] == 23 and pos.guideTo:GetWidth() == 11 and coll.guideTo.points[1][2] == 23 and coll.guideTo:GetWidth() == 11, S0 .. "a tick from the line to 34 on each")
	check(pos.name.points[1][2] - (23 + 11) == 6 and tabs.name.points[1][2] - (tabs.mark.points[1][2] + 5) == 6, S0 .. "6 from a tick's end to its name, as from Tabs' mark to its name")
	check(pos.mark.points[1][2] == 29 and coll.mark.points[1][2] == 29 and tabs.mark.points[1][2] == 9 and fin.mark.points[1][2] == 9, S0 .. "the marks: at the tick's end (29 to 34) under Tabs, at 9 elsewhere")
	check(not tabs.guide and not fin.guide and not col.rows[7].guide, S0 .. "no guide on the steps that stand alone")   -- (by design since 2.3.0-beta5: Item Icons is the seventh)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Item Icons is the sixth)
	-- colored as the column's lines are
	local lr, lg, lb = n.Skins:Color("line")
	check(pos.guide:IsShown() and same(pos.guide.color, lr, lg, lb) and pos.guide.color[4] == 0.9 and same(coll.guideTo.color, lr, lg, lb), S0 .. "in the column's line color, faint")
	check((n.errors or 0) == 0, S0 .. "no errors")
end

------------------------------------------------------------------------
-- 2. Settings > Tabs: Tab Type and Tab Position, then Placement and Collapsing, folded
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local S0 = skin .. ": "
	local n, M = boot(skin, { tabStyle = "icons", tabPosition = "left", tabBottom = "below", tabsCollapsible = true })
	local P = n.SettingsPanel
	P.moreOpen = {}
	P:Show(); settle(M); P:ShowPage("sheets"); settle(M)
	local f = fold(P)
	check(picks(P) == "tabStyle,tabPosition" and f and f.title == FOLD and not f.open, S0 .. "on the page: Tab Type, Tab Position, and Placement and Collapsing folded: " .. picks(P))
	check(drawings(P) == 7, S0 .. "seven drawings (thirteen in beta31): " .. drawings(P))
	check(P.frame.child:GetHeight() <= 540, S0 .. "the page about the window's height (924 in beta31): " .. P.frame.child:GetHeight())
	local tp = row(P, "pick", "tabPosition")
	check(left(f) == left(tp) and f:GetWidth() == tp:GetWidth() and left(tp) > left(row(P, "pick", "tabStyle")), S0 .. "one step in under Tab Type, as Tab Position is")
	check(top(f) == bottom(tp) + 4 and f:GetHeight() == P.FOLD_H, S0 .. "under Tab Position, 4 below it, a line 30 tall")
	local chk = row(P, "check", "sheetViews")
	check(chk and top(chk) == bottom(f) + 8 and left(chk) == left(row(P, "pick", "tabStyle")), S0 .. "Tabs Remember Their Setup under it, at the card's edge again")
	check(f.text.text == FOLD and f.sum.text == "Outside, collapsible" and f.summary == "Outside, collapsible", S0 .. "its name, and how they stand: " .. tostring(f.sum.text))
	local hr, hg, hb = n.Skins:Color("heading")
	local mr, mg, mb = n.Skins:Color("muted")
	check(same(f.text.textColor, hr, hg, hb) and same(f.sum.textColor, mr, mg, mb), S0 .. "the name in the heading color, the line quiet, as a folded card's are")
	check(f.arrow.texture:find("ui%-chev%-right") ~= nil, S0 .. "the arrow points right while folded")
	-- no hairline touches it: the one above Tab Position's foot and the one over Tabs Remember are not drawn
	local touching = 0
	for _, sp in ipairs(shown(P, "sep")) do
		local y = -(sp.points[1][5]) + 1
		if y >= top(f) - 4 and y <= bottom(f) + 8 then touching = touching + 1 end
	end
	check(touching == 0, S0 .. "no hairline over or under it: " .. touching)
	-- the summary, case by case
	local function says(prof)
		for k, v in pairs(prof) do n:Set(k, v) end
		settle(M); return fold(P).sum.text
	end
	check(says({ tabsTravelHide = true }) == "Outside, collapsible, collapsed in Travel", S0 .. "and collapsed in Travel")   -- (by design since 2.0.0-beta40, Shweep: "possibly should say hide/collapse if applicable": with the handle they collapse)
	check(says({ tabsCollapsible = false }) == "Outside, hidden in Travel", S0 .. "the handle off: not said")
	check(says({ tabsTravelHide = false, tabPosition = "bottom" }) == "Below", S0 .. "along the bottom: Below")
	check(says({ tabsCollapsible = true }) == "Below, collapsible", S0 .. "Below, collapsible")
	check(says({ tabBottom = "inside" }) == "Inside", S0 .. "inside: Inside, and collapsible not said (it can't apply)")
	check(says({ tabsTravelHide = true }) == "Inside, hidden in Travel", S0 .. "Inside, hidden in Travel")
	check(says({ tabsHidden = true }) == "Your tabs are off", S0 .. "No Tabs: Your tabs are off")
	check(P.PlacementSummary(n.db) == fold(P).sum.text, S0 .. "(Panel.PlacementSummary is what it says)")
	check((n.errors or 0) == 0, S0 .. "no errors")
end

------------------------------------------------------------------------
-- 3. Open: Tab Placement's cards, then Collapsible Tabs and Hide Tabs in Travel Mode side by side
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local S0 = skin .. ": "
	local n, M = boot(skin, { tabStyle = "icons", tabPosition = "left", tabBottom = "below", tabsCollapsible = true })
	local P = n.SettingsPanel
	P.moreOpen = {}
	P:Show(); settle(M); P:ShowPage("sheets"); settle(M)
	click(fold(P)); settle(M)
	local f = fold(P)
	check(f.open and f.arrow.texture:find("ui%-chev%-down") ~= nil and P.moreOpen["sheets/" .. FOLD] == true, S0 .. "a click opens it, the arrow down")
	check(picks(P) == "tabStyle,tabPosition,tabBottom,tabsCollapsible,tabsTravelHide" and drawings(P) == 13, S0 .. "open, every row: " .. picks(P) .. " (" .. drawings(P) .. ")")
	local box = shown(P, "foldbox")[1]
	check(box and top(box) == bottom(f) - 1 and left(box) == left(f) and box:GetWidth() == f:GetWidth(), S0 .. "its box hangs from the line, as wide as it")
	local tb, co, tr = row(P, "pick", "tabBottom"), row(P, "pick", "tabsCollapsible"), row(P, "pick", "tabsTravelHide")
	check(left(tb) == left(f) + 10 and tb:GetWidth() == f:GetWidth() - 20 and top(tb) == bottom(f) + 4, S0 .. "Tab Placement inside it, set in 10 on each side")
	local half = math.floor((tb:GetWidth() - P.BESIDE_GAP) / 2)
	check(P.BESIDE_GAP == 16 and top(co) == top(tr) and top(co) == bottom(tb) and co:GetWidth() == half and tr:GetWidth() == half and left(co) == left(tb) and left(tr) == left(co) + half + 16,
		S0 .. "Collapsible Tabs and Hide Tabs in Travel Mode side by side under it, each half (" .. half .. ")")
	check(bottom(box) >= math.max(bottom(co), bottom(tr)) and bottom(box) <= math.max(bottom(co), bottom(tr)) + 8, S0 .. "the box ends under the taller of the two")
	check(cardsOf(co) == 2 and cardsOf(tr) == 2 and co.cards[1]:GetWidth() < 132, S0 .. "each with its two cards, smaller to fit")
	local chk = row(P, "check", "sheetViews")
	check(top(chk) == bottom(box) + 8, S0 .. "Tabs Remember Their Setup under the box")
	-- one hairline over the pair, from the pair's left edge, and none over its right half alone (the mock keeps no
	-- texture's width, so where each starts tells them apart)
	local over, fromLeft = 0, 0
	for _, sp in ipairs(shown(P, "sep")) do
		local y = -(sp.points[1][5]) + 1
		if y == top(co) then over = over + 1; if sp.points[1][4] == left(co) + 4 then fromLeft = fromLeft + 1 end end
	end
	check(over == 1 and fromLeft == 1, S0 .. "one hairline over the pair, from its left edge: " .. over .. ", " .. fromLeft)
	-- the cards inside work as before, and the line follows
	n.db.tabsTravelHide = false
	click(tr.cards[2]); settle(M)
	check(n.db.tabsTravelHide == true and fold(P).sum.text == "Outside, collapsible, collapsed in Travel", S0 .. "a card inside sets its choice; the line says so")   -- (by design since 2.0.0-beta40: collapsed with the handle)
	click(row(P, "pick", "tabBottom").cards[2]); settle(M)
	check(n.db.tabBottom == "inside" and fold(P).open, S0 .. "Inside picked: it stays open")
	click(fold(P)); settle(M)
	check(not fold(P).open and picks(P) == "tabStyle,tabPosition" and P.moreOpen["sheets/" .. FOLD] == nil, S0 .. "a second click folds it")
	check((n.errors or 0) == 0, S0 .. "no errors")
end

------------------------------------------------------------------------
-- 4. A row none of whose choices can be made: one line in Settings, greyed cards in Quick Setup
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local S0 = skin .. ": "
	local n, M = boot(skin, { tabStyle = "icons", tabPosition = "left", tabBottom = "inside" })
	local P, QS = n.SettingsPanel, n.QuickSetup
	P.moreOpen = { ["sheets/" .. FOLD] = true }
	P:Show(); settle(M); P:ShowPage("sheets"); settle(M)
	local co = row(P, "pick", "tabsCollapsible")
	local why = P.COLLAPSE_WHY:format("Outside the Window")
	local mr, mg, mb = n.Skins:Color("muted")
	check(co.compact and cardsOf(co) == 0 and co.help:IsShown() and co.help.text:gsub("\n", " ") == why and same(co.text.textColor, mr, mg, mb),
		S0 .. "inside the window: Collapsible Tabs is its name, quiet, and its reason, no cards: " .. tostring(co.help.text))
	check(co:GetHeight() < 90 and cardsOf(row(P, "pick", "tabsTravelHide")) == 2, S0 .. "short, and Hide Tabs in Travel Mode beside it keeps its cards")
	n:Set("tabPosition", "bottom"); settle(M)
	check(row(P, "pick", "tabsCollapsible").help.text:gsub("\n", " ") == P.COLLAPSE_WHY:format("Below the Window"), S0 .. "along the bottom, the reason names Below the Window")
	n:Set("tabBottom", "below"); settle(M)
	co = row(P, "pick", "tabsCollapsible")
	check(not co.compact and cardsOf(co) == 2 and same(co.text.textColor, n.Skins:Color("text")), S0 .. "outside again: its cards, its name in the text color")
	-- No Tabs: every row under Tab Type is one line
	n:Set("tabsHidden", true); settle(M)
	check(picks(P) == "tabStyle,tabPosition(line),tabBottom(line),tabsCollapsible(line),tabsTravelHide(line)" and drawings(P) == 4, S0 .. "No Tabs: Tab Type's cards, the rest one line each: " .. picks(P))
	local lines = true
	for _, key in ipairs({ "tabPosition", "tabBottom", "tabsCollapsible", "tabsTravelHide" }) do
		if row(P, "pick", key).help.text:gsub("\n", " ") ~= P.TABS_OFF_WHY then lines = false end
	end
	check(lines, S0 .. "each saying what its greyed cards said: " .. P.TABS_OFF_WHY)
	check(fold(P).sum.text == "Your tabs are off", S0 .. "the folded card's line too")
	-- Quick Setup keeps the greyed cards
	P:Hide(); settle(M)
	P:Show(); settle(M); click(P.frame.quick); settle(M)
	QS:Go(11); settle(M)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Position is the eighth, after Auto Size)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	local tp = row(P, "pick", "tabPosition")
	check(tp and not tp.compact and cardsOf(tp) == 3 and tp.cards[1].off, S0 .. "Quick Setup's Position step with No Tabs: the greyed cards, as before")
	n:Set("tabsHidden", false); n:Set("tabBottom", "inside"); settle(M)
	QS:Go(12); settle(M)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Collapsible is the ninth)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	co = row(P, "pick", "tabsCollapsible")
	check(co and not co.compact and cardsOf(co) == 2 and co.cards[1].off and co.help.text:gsub("\n", " ") == P.COLLAPSE_WHY:format("Below the Window"), S0 .. "its Collapsible step with the tabs inside: greyed cards and the reason in view, as before")
	check(shown(P, "fold")[1] == nil, S0 .. "and no folded card in Quick Setup")
	check((n.errors or 0) == 0, S0 .. "no errors")
end

------------------------------------------------------------------------
-- 5. Search and links
------------------------------------------------------------------------
do
	local n, M = boot("modern", { tabStyle = "icons", tabPosition = "left", tabBottom = "below", tabsCollapsible = true })
	local P = n.SettingsPanel
	P.moreOpen = {}
	P:Show(); settle(M)
	P:SetQuery("collapsible"); settle(M)
	check(row(P, "pick", "tabsCollapsible") ~= nil and cardsOf(row(P, "pick", "tabsCollapsible")) == 2 and fold(P) == nil, "searching \"collapsible\": Collapsible Tabs with its cards, no folded card in the way")
	P:SetQuery("placement and collapsing"); settle(M)
	local got = {}
	for _, w in ipairs(shown(P, "pick")) do got[#got + 1] = w.key end
	got = table.concat(got, ",")
	check(got:find("tabBottom,tabsCollapsible,tabsTravelHide", 1, true) ~= nil and not got:find("tabPosition", 1, true), "its name finds all three it holds, and not Tab Position: " .. got)
	P:SetQuery("tab placement"); settle(M)
	check(row(P, "pick", "tabBottom") ~= nil, "Tab Placement by its own name")
	P:SetQuery("signpost"); settle(M)
	check(row(P, "pick", "tabsTravelHide") ~= nil, "Hide Tabs in Travel Mode by the signpost")
	P:SetQuery(""); settle(M)
	check(P.moreOpen["sheets/" .. FOLD] == nil, "searching opened nothing")
	-- links: its name, and each of the three it holds, open it and land on it
	for _, name in ipairs({ FOLD, "Tab Placement", "Collapsible Tabs", "Hide Tabs in Travel Mode", "placement and collapsing" }) do
		P.moreOpen = {}
		P:ShowPage("look"); settle(M)
		local ok, y = P:Open("sheets", name); settle(M)
		local f = fold(P)
		check(ok and P.page == "sheets" and f and f.open and y == top(f), "a link to Tabs > " .. name .. " opens the folded card and lands on it (" .. tostring(y) .. ")")
	end
	P.moreOpen = {}
	local ok, y = P:Open("sheets", "Tabs"); settle(M)
	check(ok and y ~= nil and not fold(P).open, "a link to the Tabs card still lands on the card, the fold as it was")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 6. NEW, the changelog, the version
------------------------------------------------------------------------
do
	local n, M = boot("modern", {})
	local P = n.SettingsPanel
	-- (by design since 2.1.0-beta1: each release's NEW list replaces the last; 2.0's listed the folded card, 2.1's does not. That it
	-- wears NEW exactly while listed and new is still checked just below)
	check(P.NEW.release ~= "2.0" and P.NEW.heads["sheets/" .. FOLD] == nil and P.NEW.keys.tabBottom == nil, "the folded card was listed as new on Tabs in 2.0; 2.4's list does not carry it")   -- (by design since 2.2.0-beta1: each release's NEW list replaces the last; it is 2.2's now)   -- (by design since 2.3.0-beta1: each release's NEW list replaces the last; it is 2.4's now)   -- (by design since 2.4.0-beta1: each release's NEW list replaces the last; it is 2.4's now)   -- (by design since 2.5.0-beta18: each release's NEW list replaces the last; it is 2.5's now, Teozard's two settings)   -- (by design since 2.7.1-beta2: the list is a later release's now, 2.7's; written as "no longer this release's" so the next release's list needs no change here)
	P.moreOpen = {}
	P:Show(); settle(M); P:ShowPage("sheets"); settle(M)
	local f = fold(P)
	check(((f.newTag and f.newTag:IsShown()) and true or false) == P:IsNew("heads", "sheets/" .. FOLD), "it wears NEW exactly while that is new to this player")
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = ("\n" .. log):match("\n(## 2%.0%.0\n.-)\n## 1%.12%.4\n") or ""
	local flat = sec:gsub("\n  ", " ")
	check(flat:find("Tab Placement (Settings > Tabs > Placement, Collapsing & Hiding) puts your tabs outside the window or inside it", 1, true)   -- (by design since 2.0.0-beta39: the fold's new name)
		and flat:find("Collapsible Tabs (Settings > Tabs > Placement, Collapsing & Hiding) adds a handle where they meet the window.", 1, true)   -- (by design since 2.0.0-beta39: the fold's new name)
		and not flat:find("Settings > Tabs > Tab Placement", 1, true) and not flat:find("Settings > Tabs > Collapsible Tabs", 1, true),
		"the 2.0.0 changelog says where Tab Placement and Collapsible Tabs are now")
	-- What's New: the tabs' bullets condensed (Shweep, during this build: "can we somewhat condense the what's new verbage
	-- on tabs especially about sides and inside and outside")
	local e = (function() for _, x in ipairs(n.WhatsNew.ENTRIES) do if x.v == "2.0.0" then return x end end return { items = {} } end)()   -- (by design since 2.1.0-beta1: one more place down, after the 2.1 card on top of What's New)   -- (by design since 2.2.0-beta1: one more place down, after the 2.2 card on top of What's New)   -- (by design since 2.3.0-beta1: the 2.3 card on top; the 2.0 card found by its version, not its place)
	local function plainOf(x) return (tostring(x):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
	local items = {}
	for i, it in ipairs(e.items) do items[i] = plainOf(it) end
	check(e.v == "2.0.0" and #e.items == 10, "What's New's 2.0 card: ten bullets (eleven in beta31)")
	check(items[4] == "Icons on Your Tabs: set Tab Type to Icons, or Icons and Names, in Settings > Tabs. Right-click any tab to choose its icon."
		and items[5] == "Tabs Where You Want Them: along the bottom or on either side, outside the window or inside it."
		and items[6] == "Collapsible Tabs: a handle collapses tabs outside the window. Hide Tabs in Travel Mode gives your items more room while you travel.",
		"the tabs' bullets: icons, then where they stand in one, then Collapsible Tabs in fewer words")
	local all = table.concat(items, "\n")
	check(not all:find("Tabs on the Left or Right", 1, true) and not all:find("Tabs Outside or Inside the Window", 1, true) and not all:find("Tab Position moves", 1, true), "the two it replaces are gone")
	local lead, dash = true, false
	for _, it in ipairs(e.items) do
		if not it:find("^|cfffac775[^|]+:|r ") then lead = false end
		if it:find("\226\128\148") or it:find("\226\128\147") then dash = true end
	end
	check(lead and not dash, "each leads with its name in the accent, no dashes")
	local toc = slurp("BagSmith/BagSmith.toc")
	-- (by design since 2.0.0-beta33: the version moves on; the build day is the newest beta's set's to check)
	local beta = tonumber(toc:match("\n## Version: 2%.0%.0%-beta(%d+)\n") or "")
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	check(((beta and beta >= 32) or toc:find("\n## Version: 2%.0%.0\n") or (toc:find("\n## Version: 2%.0%.[1-9]") or toc:find("\n## Version: 2%.[1-9]") or toc:find("\n## Version: [3-9]%."))) and toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "the TOC is 2.0.0-beta32 or later, with its build day")
	check((n.errors or 0) == 0, "no errors")
end
