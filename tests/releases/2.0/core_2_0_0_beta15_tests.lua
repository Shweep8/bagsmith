-- ======== 2.0.0-beta15 (Shweep, 30 Nov) ========
-- His look at beta14's menus in the game, with a screenshot of an item's menu: beside the up arrow at the head of
-- its long Move to Section list stood an empty box. "what's this checkbox box here for at top?"
-- It was for nothing. A menu's rows are the same rows used again for the next menu, and a scroll arrow's row was
-- drawn without clearing a box the row had last worn (a section's Show at Vendor sits on the same row of its menu
-- as the up arrow does of an item's). beta13 brought the boxes and did not think of the arrows' rows.
-- And, with a screenshot of the Sections menu, By Bag in use: "these radio buttons when selected don't have a circle
-- around them like the empty". The game's filled mark is the dot alone, made to sit on its ring; BagSmith drew the
-- dot in the ring's place, in every pick-one list since 1.8. The ring is drawn under the dot now.
--
-- While it was being built, with a screenshot of Settings > Style: "Wait, also move Tabs just under More / and not
-- point at it, but name shows in a tooltip on mouseover" (the line under Tab Type), and then: "and let's, for new
-- players, have icon tabs on left be the default".
--
--   1. His screenshot: a section's menu, then an item's menu with a long list.
--   2. Any row that is a scroll arrow has no box, round mark or tick, whatever it last was.
--   3. The filled round mark has its ring.
--   4. The changelog and the version.
--   5. Settings > Style: Tabs is the first card under More; the line under Tab Type.
--   6. Icon tabs on the left for someone new, and for nobody else.
local function boot(skin)
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin or "modern" } }, whatsNewSeen = "2.0.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	return n, M
end
local function open(n, M) ToggleAllBags(); M.runTimers(); return n.Window.main end
local function linen(n) for _, r in ipairs(n.items or {}) do if r.itemID == 2589 then return r end end end
-- the rows drawn, top to bottom, each as its words or "(arrow)" (f: a frame other than the menu, its list)
local function drawn(n, f)
	local t = {}
	for _, r in ipairs((f or n.menuFrame).rows) do if r:IsShown() then t[#t + 1] = r end end
	return t
end
-- (by design since 2.5.0-beta17, a tester on beta15: an item's Move to Section is one row, its sections in a list beside
-- the menu, in a frame of its own drawn by the same lines. The menu's own rows are still used again from menu to menu,
-- so a long pick-one list in the menu itself, shaped as the item's menu was, is made here; and the item's list is
-- checked in its frame)
local function longPick(n, owner)
	local items = { { text = "Linen Cloth", title = true, big = true }, { text = "Move to Section:", title = true } }
	for i = 1, 24 do items[#items + 1] = { text = "   Section " .. i, radio = true, checked = i == 1, group = true, onClick = function() end } end
	items[#items + 1] = { text = "Favorite", onClick = function() end }
	return n.ShowMenu(items, owner)
end
local function itemList(n, V, S)
	S:ItemMenu(linen(n), { view = V })
	for _, r in ipairs(n.menuFrame.rows) do
		if r:IsShown() and r.text.text == "Move to Section" then r:GetScript("OnEnter")(r) end
	end
	return n.menuFrame.sub
end
-- what is wrong with the scroll arrows' rows, as words ("" when nothing is)
local function arrowFaults(n, f)
	local arrows, faults = 0, {}
	for i, r in ipairs(drawn(n, f)) do
		if r.arrow:IsShown() then
			arrows = arrows + 1
			if r.box and r.box:IsShown() then faults[#faults + 1] = "row " .. i .. " has a box" end
			if r.ring and r.ring:IsShown() then faults[#faults + 1] = "row " .. i .. " has a ring" end
			if r.ringed then faults[#faults + 1] = "row " .. i .. " is marked as ringed" end
			if r.boxed then faults[#faults + 1] = "row " .. i .. " is marked as boxed" end
			if r.radio then faults[#faults + 1] = "row " .. i .. " is marked as a pick-one row" end
			if r.check:IsShown() then faults[#faults + 1] = "row " .. i .. " has a tick" end
			if r.icon:IsShown() then faults[#faults + 1] = "row " .. i .. " has an icon" end
			if (r.text.text or "") ~= "" then faults[#faults + 1] = "row " .. i .. " has words" end
		end
	end
	return arrows, table.concat(faults, "; ")
end

------------------------------------------------------------------------
-- 1. His screenshot: a section's menu, then an item's menu with a long list
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin)
	local V = open(n, M)
	local S = n.Sections
	for i = 1, 20 do S:Create(("Section %02d"):format(i)) end
	M.runTimers()
	-- a section's menu first: Show at Vendor and Show at Auction House wear boxes on its third and fourth rows
	S:SectionMenu("TradeGoods", V.frame); M.runTimers()
	local rows = drawn(n)
	check(rows[3].text.text == "Show at Vendor" and rows[3].boxed and rows[3].box:IsShown(), skin .. ": (setup) a section's menu: Show at Vendor wears a box on the third row")
	n.menuFrame:Hide()
	-- then a menu with a long pick-one list (as an item's was): it scrolls between two arrows
	longPick(n, V.frame); M.runTimers()
	rows = drawn(n)
	check(rows[2].text.text == "Move to Section:" and rows[3].arrow:IsShown(), skin .. ": (setup) a long pick-one list: the up arrow is on that same third row")
	local arrows, faults = arrowFaults(n)
	check(arrows == 2 and faults == "", skin .. ": neither arrow's row has a box left over from the menu before (" .. faults .. ")")
	n.menuFrame:Hide()
	-- an item's menu: its sections in a list beside it, between two arrows of its own; no row of either has a box
	local list = itemList(n, V, S); M.runTimers()
	arrows, faults = arrowFaults(n, list)
	check(list and list:IsShown() and arrows == 2 and faults == "", skin .. ": an item's Move to Section list: its arrows' rows are bare (" .. faults .. ")")
	local boxes = 0
	for _, r in ipairs(drawn(n)) do if (r.box and r.box:IsShown()) or r.boxed then boxes = boxes + 1 end end
	for _, r in ipairs(drawn(n, list)) do if (r.box and r.box:IsShown()) or r.boxed then boxes = boxes + 1 end end
	check(boxes == 0, skin .. ": no row of an item's menu or its list has a box (" .. boxes .. ")")
	n.menuFrame:Hide()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 2. A scroll arrow's row has no box, round mark or tick, whatever the row last was
------------------------------------------------------------------------
do
	local n, M = boot("modern")
	local V = open(n, M)
	local S = n.Sections
	for i = 1, 20 do S:Create(("Section %02d"):format(i)) end
	M.runTimers()
	local broom = V.btnClean
	-- after a bag's sorting menu, whose rows from the third down are all boxes
	n.BagSorting:Menu(1, broom); M.runTimers()
	check(drawn(n)[3].boxed and drawn(n)[11].boxed, "(setup) a bag's sorting menu: boxes from the third row to the eleventh")
	n.menuFrame:Hide()
	longPick(n, broom); M.runTimers()
	local arrows, faults = arrowFaults(n)
	check(arrows == 2 and faults == "", "after a bag's sorting menu: the arrows' rows are bare (" .. faults .. ")")
	-- scrolled: the arrows stay bare and the list's rows keep their round marks
	local m = n.menuFrame
	m:GetScript("OnMouseWheel")(m, -1); M.runTimers()
	arrows, faults = arrowFaults(n)
	local rounds = 0
	for _, r in ipairs(drawn(n)) do if r.radio and r.check:IsShown() then rounds = rounds + 1 end end
	check(arrows == 2 and faults == "" and rounds >= 10, "scrolled: the same (" .. faults .. "; " .. rounds .. " round marks)")
	n.menuFrame:Hide()
	-- after a menu of round marks and plain ticks on every row
	local items = {}
	for i = 1, 16 do items[i] = { text = "Row " .. i, radio = (i % 2 == 0) or nil, checked = true, box = (i % 3 == 0) or nil, onClick = function() end } end
	n.ShowMenu(items, broom); M.runTimers()
	n.menuFrame:Hide()
	longPick(n, broom); M.runTimers()
	arrows, faults = arrowFaults(n)
	check(arrows == 2 and faults == "", "after a menu with a mark of some kind on every row: the arrows' rows are bare (" .. faults .. ")")
	-- after the Sections button's menu with By Bag in use: its filled mark, ring and dot, is on the third row
	n:Set("grp", "bag"); M.runTimers()
	V.btnGrpMenu:GetScript("OnClick")(V.btnGrpMenu); M.runTimers()
	check(drawn(n)[3].text.text == "By Bag" and drawn(n)[3].ring ~= nil and drawn(n)[3].ring:IsShown(), "(setup) the Sections menu, By Bag in use: a ring under the dot on the third row")
	n.menuFrame:Hide()
	longPick(n, broom); M.runTimers()
	arrows, faults = arrowFaults(n)
	check(arrows == 2 and faults == "", "after it: the up arrow's row has no ring left over (" .. faults .. ")")
	-- and the item's list, scrolled: its arrows bare, its sections round
	n.menuFrame:Hide()
	local list = itemList(n, V, S); M.runTimers()
	list:GetScript("OnMouseWheel")(list, -1); M.runTimers()
	arrows, faults = arrowFaults(n, list)
	local rounds = 0
	for _, r in ipairs(drawn(n, list)) do if r.radio and r.check:IsShown() then rounds = rounds + 1 end end
	check(list:IsShown() and arrows == 2 and faults == "" and rounds >= 10, "an item's list, scrolled: the same (" .. faults .. "; " .. rounds .. " round marks)")
	-- and a whole menu that scrolls (too tall for the screen) has bare arrows too
	n.menuFrame:Hide()
	local long = {}
	for i = 1, 80 do long[i] = { text = "Choice " .. i, box = true, checked = i % 2 == 0, onClick = function() end } end
	n.ShowMenu(long, broom); M.runTimers()
	arrows, faults = arrowFaults(n)
	check(arrows >= 1 and faults == "", "a menu too tall for the screen, every row a box: its own arrows' rows are bare (" .. arrows .. " arrows; " .. faults .. ")")
	m:GetScript("OnMouseWheel")(m, -1); M.runTimers()
	arrows, faults = arrowFaults(n)
	check(arrows >= 1 and faults == "", "and when it is scrolled (" .. faults .. ")")
	n.menuFrame:Hide()
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. The filled round mark has its ring
------------------------------------------------------------------------
local RADIO = "Interface\\Buttons\\UI-RadioButton"
local function row(n, text) for _, r in ipairs(n.menuFrame.rows) do if r:IsShown() and r.text.text == text then return r end end end
-- a pick-one row's mark, as words: "ring" (empty), "ring+dot" (filled, as the game draws it), "dot alone" (filled
-- with no ring: what beta14 drew), or what else it is
local function round(r)
	if not (r and r.radio) then return "(not a pick-one row)" end
	local c = r.check.texCoord or {}
	local ring = r.ring and r.ring:IsShown() and r.ring.texture == RADIO and (r.ring.texCoord or {})[1] == 0 and (r.ring.texCoord or {})[2] == 0.25
	if not (r.check:IsShown() and r.check.texture == RADIO) then return "(no mark)" end
	if c[1] == 0.25 and c[2] == 0.5 then return ring and "ring+dot" or "dot alone" end
	if c[1] == 0 and c[2] == 0.25 then return (r.ring and r.ring:IsShown()) and "(two rings)" or "ring" end
	return "(something else)"
end
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin)
	local V = open(n, M)
	local S = n.Sections
	n:Set("grp", "bag"); M.runTimers()
	-- his screenshot: the Sections button's menu, By Bag in use
	-- (by design since 2.0.0-beta18, Shweep, of names for All: "Combined": the menu's first row is Combined, here and below)
	V.btnGrpMenu:GetScript("OnClick")(V.btnGrpMenu); M.runTimers()
	check(round(row(n, "Combined")) == "ring" and round(row(n, "By Section")) == "ring" and round(row(n, "By Bag")) == "ring+dot",
		skin .. ": the Sections menu, By Bag in use: its dot sits on a ring, like the empty ones' (" .. round(row(n, "Combined")) .. ", " .. round(row(n, "By Section")) .. ", " .. round(row(n, "By Bag")) .. ")")
	-- the ring is where the dot is and the same size, and under it
	local r = row(n, "By Bag")
	local rp, cp = r.ring.points[1], r.check.points[1]
	check(r.ring.w == 14 and r.ring.h == 14 and r.check.w == 14 and rp[1] == "LEFT" and cp[1] == "LEFT" and rp[#rp - 1] == 6 and cp[#cp - 1] == 6, skin .. ": the ring is where the dot is, and the same size")
	check(r.ringed == true and not row(n, "Combined").ringed and not (row(n, "Combined").ring and row(n, "Combined").ring:IsShown()), skin .. ": an empty mark has the one ring it always had")
	-- another picked: the ring goes with the dot
	row(n, "Combined"):GetScript("OnClick")(row(n, "Combined")); M.runTimers()
	V.btnGrpMenu:GetScript("OnClick")(V.btnGrpMenu); M.runTimers()
	check(round(row(n, "Combined")) == "ring+dot" and round(row(n, "By Section")) == "ring" and round(row(n, "By Bag")) == "ring", skin .. ": another picked: the ring goes with the dot, and the row that had it has one ring again (" .. round(row(n, "By Bag")) .. ")")
	n.menuFrame:Hide()
	-- the same rows used for a menu with no pick-one rows: no ring left over
	S:SectionMenu("TradeGoods", V.frame); M.runTimers()
	local left = 0
	for _, rr in ipairs(n.menuFrame.rows) do if rr:IsShown() and ((rr.ring and rr.ring:IsShown()) or rr.ringed) then left = left + 1 end end
	check(left == 0, skin .. ": a section's menu drawn on the same rows has no ring left over (" .. left .. ")")
	n.menuFrame:Hide()
	-- every pick-one list is drawn by the same lines: Move to Section's filled mark, and a list made here
	-- (by design since 2.5.0-beta17: in the list beside the menu)
	local list = itemList(n, V, S); M.runTimers()
	local function lrow(text) for _, rr in ipairs(list.rows) do if rr:IsShown() and rr.text.text == text then return rr end end end
	check(round(lrow("Trade Goods (default)")) == "ring+dot" and round(lrow("Consumables")) == "ring", skin .. ": Move to Section: the section the item is in has its ring too (" .. round(lrow("Trade Goods (default)")) .. ")")
	n.menuFrame:Hide()
	n.ShowMenu({ { text = "One", radio = true, checked = true, onClick = function() end }, { text = "Two", radio = true, onClick = function() end },
		{ text = "Box", box = true, checked = true, onClick = function() end }, { text = "Tick", checked = true, onClick = function() end } }, V.btnClean)
	check(round(row(n, "One")) == "ring+dot" and round(row(n, "Two")) == "ring" and not (row(n, "Box").ring and row(n, "Box").ring:IsShown()) and not (row(n, "Tick").ring and row(n, "Tick").ring:IsShown()),
		skin .. ": any pick-one list; a box and a plain tick have no ring")
	-- a row that is a box and ticked is not ringed, and a pick-one row asked for a box is still round
	n.ShowMenu({ { text = "Both", radio = true, box = true, checked = true, onClick = function() end } }, V.btnClean)
	check(round(row(n, "Both")) == "ring+dot" and not row(n, "Both").boxed, skin .. ": (a row asked to be both is a pick-one row, ring and dot)")
	n.menuFrame:Hide()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 4. The changelog and the version
------------------------------------------------------------------------
do
	local function slurp(p) local f = assert(io.open(p, "r")); local t = f:read("*a"); f:close(); return t end
	local log = slurp("BagSmith/CHANGELOG.md")
	local a = log:find("## 2.0.0", 1, true)
	local b = log:find("\n## ", a + 5, true)
	local sec = log:sub(a, b)
	local entries = select(2, sec:gsub("\n%- ", ""))
	-- (by design since 2.0.0-beta16: one more under New, No Tabs, and one more under Fixed, Full-Width Pinned in All: 28, thirteen new, three fixed)
	-- (by design since 2.0.0-beta17: one more under New, the restart reminder: 29 entries, fourteen new. The section also
	-- opens with a Heads up list of three lines, Shweep: "the idea is a good idea to add to our 2.0 notes", which a count
	-- of every "- " line takes in: 32 lines)
	-- (by design since 2.0.0-beta18: two more under Changed, the Sections choice All called Combined and the icon buttons for
	-- Merge Stacks and List / Icons, and a fourth Heads up line, the rename: 31 entries, fourteen changed; 35 "- " lines)
	-- (by design since 2.0.0-beta24: one more under Fixed, the pouch's retry, the beta23 re-audit's BS23-03: 32 entries, four fixed; 36 "- " lines)
	-- (by design since 2.0.0-beta26: a fifth Heads up line, the new look of tabs with names; 37 "- " lines)
	-- (by design since 2.0.0-beta28: two more under New, Collapsible Tabs and Hide Tabs in Travel Mode, and two more under Changed, greyed choices saying why and Tabs Remember Their Setup: 36 entries, sixteen new, sixteen changed; 41 "- " lines)
	-- (by design since 2.0.0-beta31: three more under New, TradeSkillMaster prices, price sources from other addons (BagSmith.API 1.3) and what plugins can do on Settings > Plugins: 39 entries, nineteen new; 44 "- " lines)
	-- (by design since 2.0.0-beta35, Shweep: "including your optional suggestions": two more under New, Quick Setup's Helpers step and one window at a time)
	check(entries == 46, "the 2.0.0 changelog has the 26 entries it had then, beta16's two, beta17's one, beta18's two, beta24's one, beta28's four, beta31's three and its five Heads up lines: the two small mends of beta15 added none (" .. entries .. ")")
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("## Version: ([^\r\n]+)")
	local beta = tonumber(ver and ver:match("^2%.0%.0%-beta(%d+)$"))
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	local final = ver and (ver:match("^2%.%d+%.%d+$") or ver:match("^[3-9]%.")) and true or false
	final = final or (ver and ("\n## Version: " .. ver):find("\n## Version: 2%.0%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: 2%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: [3-9]%.")) and true or false
	check((beta and beta >= 15) or final, "the TOC is at 2.0.0-beta15 or later (the exact version is pinned in tests/run.lua)")
end

------------------------------------------------------------------------
-- 5. Settings > Style: Tabs is the first card under More; the line under Tab Type
------------------------------------------------------------------------
-- a start of one's own: saved is the saved profile (nil for no saved data at all), new says the scenario is about
-- someone new (the mock then leaves the addon's defaults as they are)
local function start(saved, new, skin)
	package.loaded.mock = nil
	local M = require("mock")
	M.greetNew = new or nil
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	if saved == nil then _G.BagSmithDB = nil
	else
		saved.skin = saved.skin or skin or "modern"
		_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = saved }, whatsNewSeen = "1.12.2" }
	end
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	return n, M
end
local function shownIn(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function rowOf(P, key) for _, pool in ipairs({ "pick", "seg", "check" }) do for _, w in ipairs(shownIn(P, pool)) do if w.key == key then return w end end end end
-- (by design since 2.0.0-beta26: said for Tab Type's four choices; it was "With icons, a tab's name shows in a tooltip on
-- mouseover. Right-click any tab to choose its icon.")
local HELP = "Right-click any tab to choose its icon. With Icons alone, its name shows in a tooltip on mouseover."
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = start({}, nil, skin)
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	-- (by design since 2.0.0-beta18, Shweep: "moving the new settings for Tabs ... to the primary setting page for Tabs and put
	-- it at top of that page as the primary settings": his beta15 ask, "move Tabs just under More", is now the Tabs page
	-- leading with them. What was checked of Style's Tabs card is checked of the Tabs page: first there, and a link to
	-- the card by either name it had still lands on its rows.)
	P:ShowPage("look"); M.runTimers()
	local titles = {}
	for _, w in ipairs(shownIn(P, "more")) do titles[#titles + 1] = w.title end
	check(table.concat(titles, " | ") == "Scale, Text Size & Font", skin .. ": Style's folded cards: no Tabs card left: " .. table.concat(titles, " | "))
	P:ShowPage("sheets"); M.runTimers()
	local function top(w) local p = w.points and w.points[1]; return p and -p[#p] end
	local first = rowOf(P, "tabStyle")
	-- (by design since 2.0.0-beta32, his Option A: Tab Placement is in the folded Placement and Collapsing, which stands
	-- where it stood, before Tabs Remember Their Setup)
	local fd
	for _, w in ipairs(P.pools.fold or {}) do if w:IsShown() then fd = w end end
	check(first and top(first) < top(rowOf(P, "tabPosition")) and fd and top(fd) < top(rowOf(P, "sheetViews")), skin .. ": on the Tabs page the tab rows come first, Tab Type at the top")
	-- a link that names Style's card, by either name it had, lands on the Tabs page
	local ok = P:Open("look", "Sheet Tabs"); M.runTimers()
	check(ok and P.page == "sheets" and rowOf(P, "tabStyle") ~= nil, skin .. ": a link to the card still lands on its rows (by the name it had, too)")
	-- the line under Tab Type, in his words
	local r = rowOf(P, "tabStyle")
	check(r ~= nil and (r.help.text or ""):gsub("\n", " ") == HELP, skin .. ": the line under Tab Type: " .. tostring(r and r.help.text))
	-- (by design since 2.0.0-beta16: the row's line is worked out, since it says something else while the tabs are
	-- hidden; with tabs shown it is the same words)
	check(n.SettingsPanel.ROWS.tabStyle.help(n.db) == HELP and not HELP:find("point at", 1, true), skin .. ": (written once, for Settings and Quick Setup alike; it no longer says point at)")
	-- Quick Setup's Tabs step shows the same row, so the same line
	P.frame.quick:GetScript("OnClick")(P.frame.quick); M.runTimers()
	n.QuickSetup:Go(10); M.runTimers()   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Tabs is the seventh, after Auto Size)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	local q = rowOf(P, "tabStyle")
	check(q ~= nil and (q.help.text or ""):gsub("\n", " ") == HELP, skin .. ": Quick Setup's Tabs step says the same: " .. tostring(q and q.help.text))
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 6. Icon tabs on the left for someone new, and for nobody else
------------------------------------------------------------------------
do
	-- someone new: no saved data at all
	local n, M = start(nil, true)
	check(n.db.tabStyle == "icons" and n.db.tabPosition == "left", "a first install: icon tabs, on the left (" .. tostring(n.db.tabStyle) .. ", " .. tostring(n.db.tabPosition) .. ")")
	check(n.DEFAULTS.tabStyle == "icons" and n.DEFAULTS.tabPosition == "left", "(they are the defaults)")
	-- (Quick Setup greets someone new and opens their bags beside it: they are open already)
	local V = n.Window.main
	if not V:IsShown() then ToggleAllBags(); M.runTimers() end
	check(V:IsShown() and n.TabIcons:On() and V.tabsSide == "left" and V:TabsPast("left") > 0 and V:TabsPast("right") == 0, "the bags open with their tabs as icons down the left edge")
	local P, QS = n.SettingsPanel, n.QuickSetup
	-- Quick Setup, which greets someone new, shows what they have: Icons and Left already chosen
	if not (P.frame and P.frame:IsShown()) then P:Show(); M.runTimers() end
	if not P.wizard then P.frame.quick:GetScript("OnClick")(P.frame.quick); M.runTimers() end
	QS:Go(10); M.runTimers()   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Tabs is the seventh, after Auto Size)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	local r = rowOf(P, "tabStyle")
	local chosen
	for _, c in ipairs(r and r.cards or {}) do if c:IsShown() and c.active then chosen = c.label.text end end
	check(chosen == "Icons", "Quick Setup's Tabs step shows Icons chosen: " .. tostring(chosen))
	QS:Go(11); M.runTimers()   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Position is the eighth)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	r = rowOf(P, "tabPosition"); chosen = nil
	for _, c in ipairs(r and r.cards or {}) do if c:IsShown() and c.active then chosen = c.label.text end end
	check(chosen == "Left", "and its Tab Position step shows Left: " .. tostring(chosen))
	-- they can still choose names, and it is kept
	-- (by design since 2.0.0-beta26, Shweep: "maybe we do allow for side tabs with names": names stand on a side too, so they stay on the left; until beta26 they went along the bottom)
	QS:Go(10); M.runTimers()   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Tabs is the seventh)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	r = rowOf(P, "tabStyle")
	r.cards[1]:GetScript("OnClick")(r.cards[1]); M.runTimers(); M.runTimers()
	check(n.db.tabStyle == "text" and n.db.tabPosition == "left" and V.tabsSide == "left" and V:TabsPast("left") > 0, "Names chosen there: they stay on the left (" .. tostring(n.db.tabPosition) .. ", " .. tostring(V.tabsSide) .. ")")
	M.fire("PLAYER_LOGOUT")
	local saved = _G.BagSmithDB
	check(saved.profiles.Default.tabStyle == "text" and saved.profiles.Default.tabPosition == "left", "(and saved so)")
	check((n.errors or 0) == 0, "no errors")

	-- someone updating from 1.12: a saved profile that says nothing of tabs keeps names along the bottom
	n, M = start({ skin = "classic", view = "icons" }, true)
	check(n.db.tabStyle == "text" and n.db.tabPosition == "bottom", "an update from 1.12 (a saved profile with no word about tabs): names along the bottom, as they were (" .. tostring(n.db.tabStyle) .. ", " .. tostring(n.db.tabPosition) .. ")")
	if not n.Window.main:IsShown() then ToggleAllBags(); M.runTimers() end
	check(n.Window.main:IsShown() and not n.TabIcons:On() and n.Window.main.tabsSide == nil and n.Window.main:TabsPast("left") == 0, "the bags open as they always did")
	M.fire("PLAYER_LOGOUT")
	check(_G.BagSmithDB.profiles.Default.tabStyle == "text" and _G.BagSmithDB.profiles.Default.tabPosition == "bottom", "and the profile is saved saying so, so nothing changes at a later login either")
	check((n.errors or 0) == 0, "no errors")

	-- a profile saved by a 2.0 beta says both, and is read as it is
	for _, want in ipairs({ { "icons", "right" }, { "icons", "bottom" }, { "icons", "left" }, { "text", "bottom" } }) do
		n, M = start({ tabStyle = want[1], tabPosition = want[2] }, true)
		check(n.db.tabStyle == want[1] and n.db.tabPosition == want[2], "saved as " .. want[1] .. ", " .. want[2] .. ": kept")
	end
	-- one that says what its tabs show but not where (beta2's, before there was a where): along the bottom, as then
	n, M = start({ tabStyle = "icons" }, true)
	check(n.db.tabStyle == "icons" and n.db.tabPosition == "bottom", "saved with icons and no word of where: along the bottom, as it was")
	-- and one that says where but not what: names (as a profile saved before 2.0 had), where it says
	-- (by design since 2.0.0-beta26, Shweep: "maybe we do allow for side tabs with names": names stand on a side too, so the side is kept; it was moved along the bottom)
	n, M = start({ tabPosition = "left" }, true)
	check(n.db.tabStyle == "text" and n.db.tabPosition == "left", "(saved with a side and no word of icons: names, on that side)")

	-- saved data that is no profile at all (a damaged file) does not stop the load: it is replaced by the defaults
	package.loaded.mock = nil
	do
		local M2 = require("mock")
		M2.greetNew = true
		_G.BagSmithCharDB = { version = 1, firstSeen = {} }
		_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = 5, Other = "x" } }
		local n2 = M2.loadAddon("BagSmith")
		M2.fire("ADDON_LOADED", "BagSmith"); M2.fire("PLAYER_ENTERING_WORLD", true, false); M2.runTimers(); M2.runTimers()
		check(type(n2.db) == "table" and n2.db.tabStyle == "icons" and n2.db.tabPosition == "left" and (n2.errors or 0) == 0, "a saved profile that is no profile at all: the load goes on, with the defaults")
	end
	-- a code from an old profile, imported: what that profile had
	n, M = start(nil, true)
	local name = n.Profiles:Import("From 1.12", { skin = "classic" })
	local imp = name and _G.BagSmithDB.profiles[name]
	check(imp ~= nil and imp.tabStyle == "text" and imp.tabPosition == "bottom", "an imported code that says nothing of tabs: names along the bottom, as its profile had")
	name = n.Profiles:Import("From a beta", { tabStyle = "icons", tabPosition = "right" })
	imp = name and _G.BagSmithDB.profiles[name]
	check(imp ~= nil and imp.tabStyle == "icons" and imp.tabPosition == "right", "one that says: as it says")
	-- a profile reset starts from the defaults, like someone new
	n:Set("tabStyle", "text"); M.runTimers()
	n.Profiles:Reset(); M.runTimers()
	check(n.db.tabStyle == "icons" and n.db.tabPosition == "left", "a profile reset: the defaults again, icons on the left")
	-- a new profile copies the one in use, as it always has
	n:Set("tabStyle", "text"); M.runTimers()
	n.Profiles:Use("Second"); M.runTimers()
	-- (by design since 2.0.0-beta26, Shweep: "maybe we do allow for side tabs with names": names stand on a side too, so names set after the reset stay on the left; they went along the bottom)
	check(n.db.tabStyle == "text" and n.db.tabPosition == "left", "a new profile copies the one in use: names on the left here")
	check((n.errors or 0) == 0, "no errors")

	-- (the mock) a scenario that is not about someone new and starts with no saved data keeps the tabs the older
	-- sets were written for; one that is about someone new is left alone
	n, M = start(nil, nil)
	check(n.db.tabStyle == "text" and n.db.tabPosition == "bottom" and n.DEFAULTS.tabStyle == "text", "(the mock: an older scenario's plain start keeps names along the bottom)")
	-- the changelog says who gets what
	local f = assert(io.open("BagSmith/CHANGELOG.md", "r")); local log = f:read("*a"); f:close()
	local flat = log:gsub("\n  ", " ")
	-- (by design since 2.0.0-beta18: the entry says "in Settings > Tabs"; it said "in Settings > Style > Tabs")
	-- (by design since 2.0.0-beta26: the entry also says Icons and Names shows both)
	check(flat:find("\n- Icons on your tabs: in Settings > Tabs, set Tab Type to Icons and each tab shows an icon in place of its name, with its name in a tooltip on mouseover. Icons and Names shows both. A new install starts with icon tabs on the left. If you are updating, your tabs stay as they were until you choose otherwise.\n", 1, true) ~= nil,
		"the changelog says who starts with what")
	check(not log:sub(1, 6000):find("Tabs show names until you choose otherwise", 1, true), "(and no longer that tabs show names until you choose otherwise)")
end
