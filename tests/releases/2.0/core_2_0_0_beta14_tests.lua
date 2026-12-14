-- ======== 2.0.0-beta14 (Shweep, 30 Nov) ========
-- After beta13 gave the bag sorting menus boxes to tick: "I would like boxes in similar places for next build, but
-- where would those be?" Shown every menu BagSmith opens, sorted into on/off choices, pick-one lists and things
-- worded as actions, he chose: "boxes on the five on/off rows, and leave the action-worded ones alone. Round marks
-- on the four pick-one lists." And: "also the What's New doesn't say you can right click bag icons also for Bag
-- Assignment", for which he took the first wording offered ("#1"): "Right-click the Clean Up button, a bag window's
-- icon or a By Bag section to set it."
--
--   1. The five on/off rows have a box to tick: a section's Show at Vendor and Show at Auction House, a section of
--      your own's Show When Empty, and the Gear Sets section's two.
--   2. The four pick-one lists have round marks: the narrow window's Sections menu, the menu of tabs that do not
--      fit, an item's Move to Section, and a rule's comparison.
--   3. Rows worded as actions are as they were.
--   4. What's New, the changelog, the version.
local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
local function boot(skin, profile, o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	if o.stock then o.stock(M) end
	if o.before then o.before(M) end
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = o.seen or "2.0.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	if o.version then n.version = o.version end
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	if o.version then n.version = o.version end
	return n, M
end
local function open(n, M) ToggleAllBags(); M.runTimers(); return n.Window.main end
local function click(b, mouse) b:GetScript("OnClick")(b, mouse or "LeftButton") end
-- the menu as words: a heading in brackets, a ticked row starred
local function menu(n)
	if not n.menuFrame or not n.menuFrame:IsShown() then return "(closed)" end
	local t = {}
	for _, it in ipairs(n.menuFrame.items) do t[#t + 1] = (it.title and ("[" .. it.text .. "]") or it.text) .. (it.checked and "*" or "") end
	return table.concat(t, " | ")
end
local function row(n, text)
	for _, r in ipairs(n.menuFrame.rows) do if r:IsShown() and r.text.text == text then return r end end
end
-- how a drawn row marks itself: "box" (empty), "box*" (ticked), "round" (empty), "round*" (filled), "tick" (a plain
-- tick, shown), "" (no mark)
local RADIO = "Interface\\Buttons\\UI-RadioButton"
local function mark(r)
	if not r then return "(no such row)" end
	if r.boxed and r.box and r.box:IsShown() then return r.check:IsShown() and "box*" or "box" end
	if r.radio then
		local c = r.check.texCoord or {}
		return (r.check:IsShown() and r.check.texture == RADIO) and ((c[1] == 0.25) and "round*" or "round") or "(round, not drawn)"
	end
	if r.box and r.box:IsShown() then return "(a box left over)" end
	return r.check:IsShown() and "tick" or ""
end
-- every drawn row with its mark, for a whole menu at a glance
local function marks(n)
	local t = {}
	for _, r in ipairs(n.menuFrame.rows) do if r:IsShown() then t[#t + 1] = r.text.text .. "=" .. mark(r) end end
	return table.concat(t, " | ")
end

------------------------------------------------------------------------
-- 1. The five on/off rows have a box to tick
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin)
	local V = open(n, M)
	local S = n.Sections
	-- a built-in section: Show at Vendor, Show at Auction House
	S:SectionMenu("TradeGoods", V.frame); M.runTimers()
	check(mark(row(n, "Show at Vendor")) == "box*" and mark(row(n, "Show at Auction House")) == "box*", skin .. ": a section's Show at Vendor and Show at Auction House have boxes, ticked while on: " .. marks(n))
	check(mark(row(n, "Trade Goods")) == "" and mark(row(n, "Pin Section")) == "", skin .. ": its heading and Pin Section, worded as an action, have none")
	-- a click switches it off; the menu closes, as this menu always has, and shows an empty box when opened again
	click(row(n, "Show at Vendor")); M.runTimers()
	check(menu(n) == "(closed)" and S:Shown("TradeGoods", "vendor") == false, skin .. ": a click switches it off (and this menu closes on a click, as before)")
	S:SectionMenu("TradeGoods", V.frame); M.runTimers()
	check(mark(row(n, "Show at Vendor")) == "box" and mark(row(n, "Show at Auction House")) == "box*", skin .. ": opened again: an empty box where off, the other still ticked: " .. marks(n))
	click(row(n, "Show at Vendor")); M.runTimers()
	check(S:Shown("TradeGoods", "vendor") == true, skin .. ": (and on again)")
	-- a section of your own: Show When Empty too
	local mine = S:Create("Keepsakes"); M.runTimers()
	S:SectionMenu(mine, V.frame); M.runTimers()
	check(mark(row(n, "Show at Vendor")) == "box*" and mark(row(n, "Show at Auction House")) == "box*" and row(n, "Show When Empty") ~= nil and row(n, "Show When Empty").boxed and row(n, "Show When Empty").box:IsShown(),
		skin .. ": a section of your own: all three have boxes: " .. marks(n))
	check(mark(row(n, "Edit Section...")) == "" and mark(row(n, "Pin Section")) == "", skin .. ": Edit Section... and Pin Section have none")
	n.menuFrame:Hide()
	-- the art is the same as the sorting menus': the game's where the client has it, the old checkbox otherwise
	S:SectionMenu("TradeGoods", V.frame); M.runTimers()
	local r = row(n, "Show at Vendor")
	check(r.box.texture == "Interface\\Buttons\\UI-CheckBox-Up" and r.box.w == 20 and r.check.w == 20 and r.check.points[1][2] == r.box, skin .. ": the same box as the bag sorting menus (here the old checkbox: this mock has no menu art)")
	n.menuFrame:Hide()
	check((n.errors or 0) == 0, skin .. ": no errors")
end
-- the Gear Sets section's two
do
	local n, M = boot("modern", { gearSetLanes = true })
	local V = open(n, M)
	local S, GS = n.Sections, n.GearSets
	local id
	for _, name in ipairs({ "~gs", "~gs:Tank", "gs:Tank" }) do if GS and GS.IsLane and GS.IsLane(name) then id = name end end
	check(id ~= nil, "(setup) a gear set's section has a name the menu knows: " .. tostring(id))
	if id then
		n.ui.owner = "Someone - Realm"   -- (another character's bags: only the two toggles are offered)
		S:SectionMenu(id, V.frame); M.runTimers()
		n.ui.owner = nil
		check(mark(row(n, "Show Gear Sets at Vendor")):find("^box") ~= nil and mark(row(n, "Show Gear Sets at Auction House")):find("^box") ~= nil, "the Gear Sets section's two have boxes: " .. marks(n))
		check(row(n, "Show Gear Sets at Vendor").check:IsShown() == (S:Shown("~gs", "vendor") and true or false), "(ticked as the setting stands)")
		n.menuFrame:Hide()
	end
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. The four pick-one lists have round marks
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { grp = "type" })
	local V = open(n, M)
	local S = n.Sections
	-- the narrow window's Sections menu
	-- (by design since 2.0.0-beta18, Shweep, of names for All: "Combined")
	click(V.btnGrpMenu); M.runTimers()
	check(marks(n) == "Combined=round | By Section=round* | By Bag=round", skin .. ": the Sections button's menu: round marks, the one in use filled: " .. marks(n))
	click(row(n, "By Bag")); M.runTimers()
	click(V.btnGrpMenu); M.runTimers()
	check(marks(n) == "Combined=round | By Section=round | By Bag=round*" and n.db.grp == "bag", skin .. ": picking another moves the filled mark: " .. marks(n))
	n.menuFrame:Hide()
	n:Set("grp", "type"); M.runTimers()
	-- the menu of tabs that do not fit
	V.tabFolded = { "Gear", "Consumables", "TradeGoods" }
	V:SetSheet("Consumables"); M.runTimers()
	V.tabFolded = { "Gear", "Consumables", "TradeGoods" }
	click(V.tabMore); M.runTimers()
	check(mark(row(n, "Gear")) == "round" and mark(row(n, "Consumables")) == "round*" and mark(row(n, "Trade Goods")) == "round" and mark(row(n, "New Tab...")) == "", skin .. ": the tabs that do not fit: round marks, the tab in use filled; New Tab... has none: " .. marks(n))
	n.menuFrame:Hide()
	V:SetSheet("All"); M.runTimers()
	V.tabFolded = { "Gear", "Consumables" }
	click(V.tabMore); M.runTimers()
	check(mark(row(n, "Gear")) == "round" and mark(row(n, "Consumables")) == "round", skin .. ": with the tab in use not among them, every mark is empty: " .. marks(n))
	n.menuFrame:Hide()
	-- an item's Move to Section
	local rec
	for _, r in ipairs(n.items or {}) do if r.itemID == 2589 then rec = r end end
	check(rec ~= nil, skin .. ": (setup) the linen is in the bags")
	S:ItemMenu(rec, { view = V }); M.runTimers()
	-- (by design since 2.5.0-beta17, a tester on beta15: Move to Section is one row, its sections in a list beside the
	-- menu: opened here as the pointer opens it, its rows read there, without the indent they had under a heading)
	local function openList()
		local mv = row(n, "Move to Section")
		if mv then mv:GetScript("OnEnter")(mv) end
		return n.menuFrame.sub
	end
	local list = openList()
	local function srow(label)
		for _, r in ipairs(list and list.rows or {}) do if r:IsShown() and r.text.text == label then return r end end
	end
	local rounds, filled, filledText, others = 0, 0, nil, {}
	for _, r in ipairs(list and list.rows or {}) do
		if r:IsShown() then
			local label = r.text.text
			if label ~= "" and not label:find("New Section") then
				local m = mark(r)
				if m == "round" or m == "round*" then rounds = rounds + 1 end
				if m == "round*" then filled = filled + 1; filledText = label end
				if m ~= "round" and m ~= "round*" then others[#others + 1] = label .. "=" .. m end
			end
		end
	end
	check(rounds >= 3 and filled == 1 and #others == 0 and filledText == "Trade Goods (default)", skin .. ": Move to Section: a round mark on every section, filled on the one the item is in (" .. tostring(filledText) .. "; " .. table.concat(others, ", ") .. ")")
	check(mark(srow("New Section...")) == "" and mark(row(n, "Move to Section")) == "", skin .. ": New Section... and the Move to Section row have none")
	local fav = row(n, "Favorite")
	check(fav ~= nil and not fav.radio and not fav.boxed and not (fav.box and fav.box:IsShown()), skin .. ": Favorite, worded as an action, has neither")
	-- moved to another section, the filled mark is on that one, and its default section's is empty
	local other
	for _, r in ipairs(list and list.rows or {}) do
		if r:IsShown() and r.fn and mark(r) == "round" and not other then other = r.text.text end
	end
	check(other ~= nil and other ~= "Trade Goods (default)", skin .. ": (setup) another section to move the linen to: " .. tostring(other))
	click(srow(other)); M.runTimers(); M.runTimers()
	rec = nil
	for _, r in ipairs(n.items or {}) do if r.itemID == 2589 then rec = r end end
	S:ItemMenu(rec, { view = V }); M.runTimers()
	list = openList()
	check(mark(srow(other)) == "round*" and mark(srow("Trade Goods (default)")) == "round", skin .. ": moved there: the filled mark is on the section it is in now, not on its default one: " .. tostring(other))
	n.menuFrame:Hide()
	-- a rule's comparison
	local f = S:EditSection(); M.runTimers()
	click(f.add); M.runTimers()
	check(row(n, "Item Level") ~= nil, skin .. ": (setup) + Add a Rule lists Item Level: " .. menu(n))
	click(row(n, "Item Level")); M.runTimers()
	local r1 = f.rows[1]
	check(r1 ~= nil and r1.verb.label.text == "at least", skin .. ": (setup) an Item Level rule, at least")
	click(r1.verb); M.runTimers()
	check(marks(n) == "at least=round* | at most=round | between=round", skin .. ": a rule's comparison: round marks, the one in use filled: " .. marks(n))
	click(row(n, "at most")); M.runTimers()
	click(r1.verb); M.runTimers()
	check(marks(n) == "at least=round | at most=round* | between=round" and r1.verb.label.text == "at most", skin .. ": picking another moves the filled mark: " .. marks(n))
	n.menuFrame:Hide()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 3. Rows worded as actions are as they were; so are the lists that had round marks already
------------------------------------------------------------------------
do
	local n, M = boot("modern")
	local V = open(n, M)
	local S = n.Sections
	local rec
	for _, r in ipairs(n.items or {}) do if r.itemID == 2589 then rec = r end end
	S:ItemMenu(rec, { view = V }); M.runTimers()
	local odd = {}
	for _, name in ipairs({ "Favorite", "Mark as Junk", "Track as Currency" }) do
		local r = row(n, name)
		if not r then odd[#odd + 1] = name .. " missing"
		elseif r.radio or r.boxed or (r.box and r.box:IsShown()) or r.check:IsShown() then odd[#odd + 1] = name .. "=" .. mark(r) end
	end
	check(#odd == 0, "an item's Favorite, Mark as Junk and Track as Currency: no box, no round mark, no tick (" .. table.concat(odd, "; ") .. ")")
	n.menuFrame:Hide()
	S:SectionMenu("TradeGoods", V.frame); M.runTimers()
	check(row(n, "Pin Section") ~= nil and not row(n, "Pin Section").boxed and not row(n, "Pin Section").radio and not row(n, "Pin Section").check:IsShown(), "a section's Pin Section: the same")
	n.menuFrame:Hide()
	-- the bag sorting menus keep their boxes
	n.BagSorting:Menu(1, V.btnClean)
	check(mark(row(n, "Equipment")) == "box" and mark(row(n, "Cleanup")) == "box", "the bag sorting choices keep their boxes")
	n.menuFrame:Hide()
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. What's New, the changelog, the version
------------------------------------------------------------------------
do
	local n, M = boot("modern", nil, { version = "2.0.0-beta14", seen = "1.12.2" })
	local WN = n.WhatsNew
	local e = (function() for _, x in ipairs(WN.ENTRIES) do if x.v == "2.0.0" then return x end end return { items = {} } end)()   -- (by design since 2.1.0-beta1: one more place down, after the 2.1 card on top of What's New)   -- (by design since 2.2.0-beta1: one more place down, after the 2.2 card on top of What's New)   -- (by design since 2.3.0-beta1: the 2.3 card on top; the 2.0 card found by its version, not its place)
	-- (by design since 2.0.0-beta28: ten bullets, Collapsible Tabs the seventh, the bag sorting choices now the eighth)
	-- (by design since 2.0.0-beta31: eleven, with TradeSkillMaster Prices the eleventh)
	-- (by design since 2.0.0-beta32, Shweep: "can we somewhat condense the what's new verbage on tabs especially about sides
	-- and inside and outside": ten bullets; the tabs' two about where they stand are one, Tabs Where You Want Them, the
	-- fifth; Collapsible Tabs the sixth, the bag sorting choices the seventh, the naming the eighth, the helpers' pages
	-- the ninth, TradeSkillMaster Prices the tenth)
	check(e.v == "2.0.0" and #e.items == 10, "the 2.0 card has ten bullets (" .. #e.items .. ")")
	-- (by design since 2.0.0-beta18, Shweep: "when we say things like \"By Section\" at end of a sentence it's hard to know it is
	-- speaking of a function": the bullet names the Sections switch, "a bag's section (Sections: By Bag)")
	check(e.items[7] == "|cfffac775Choose What Goes in Each Bag:|r assign a bag to equipment, consumables and more, or have Cleanup and Sell Junk leave it alone, just like the game's own bags. Right-click the Clean Up button, a bag window's icon or a bag's section (Sections: By Bag) to set it.",
		"the seventh names all three ways to reach it, in the words he chose: " .. tostring(e.items[7]))
	check(not table.concat(e.items, " "):find("\226\128\148", 1, true), "(no em dash on the card)")

	local log = slurp("BagSmith/CHANGELOG.md")
	local a = log:find("## 2.0.0", 1, true)
	local b = log:find("\n## ", a + 5, true)
	local sec = log:sub(a, b)
	local flat = sec:gsub("\n  ", " ")
	check(flat:find("\n- Menus show what kind of choice a row is. A choice you switch on and off, like Show at Vendor, has a box to tick. A list you pick one from, like Move to Section, has round marks.\n", 1, true) ~= nil, "the changelog says it, under Changed")
	local cNew, cChanged, cFixed = sec:find("\nNew:\n", 1, true), sec:find("\nChanged:\n", 1, true), sec:find("\nFixed:\n", 1, true)
	local function count(from, to) return select(2, sec:sub(from, to):gsub("\n%- ", "")) end
	local nNew, nChanged, nFixed = count(cNew, cChanged), count(cChanged, cFixed), count(cFixed, #sec)
	local long = false
	for line in sec:gmatch("[^\n]+") do if #line > 116 then long = true end end
	-- (by design since 2.0.0-beta16: one more under New, No Tabs, and one more under Fixed, Full-Width Pinned in All: 28, thirteen new, three fixed)
	-- (by design since 2.0.0-beta17: one more under New, the restart reminder: fourteen new, 29 entries. The Heads up list
	-- the section opens with since then stands above New and is in none of the three counts)
	-- (by design since 2.0.0-beta18: two more under Changed, the Sections choice All called Combined and the icon buttons for
	-- Merge Stacks and List / Icons, and a fourth Heads up line, the rename: 31 entries, fourteen changed; 35 "- " lines)
	-- (by design since 2.0.0-beta24: one more under Fixed, the pouch's retry, the beta23 re-audit's BS23-03: 32 entries, four fixed; 36 "- " lines)
	-- (by design since 2.0.0-beta28: two more under New, Collapsible Tabs and Hide Tabs in Travel Mode, and two more under Changed, greyed choices saying why and Tabs Remember Their Setup: 36 entries, sixteen new, sixteen changed; 41 "- " lines)
	-- (by design since 2.0.0-beta31: three more under New, TradeSkillMaster prices, price sources from other addons (BagSmith.API 1.3) and what plugins can do on Settings > Plugins: 39 entries, nineteen new; 44 "- " lines)
	-- (by design since 2.0.0-beta35, Shweep: "including your optional suggestions": two more under New, Quick Setup's Helpers step and one window at a time)
	check(nNew == 21 and nChanged == 16 and nFixed == 4 and not long and not sec:find("\226\128\148", 1, true), "twenty-one new, sixteen changed, four fixed: 39 in all; no long line, no dashes (" .. nNew .. ", " .. nChanged .. ", " .. nFixed .. ")")
	local at = sec:find("- Menus show what kind of choice a row is.", 1, true)
	check(at ~= nil and at > cChanged and at < cFixed, "(the new entry is the last under Changed)")

	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("## Version: ([^\r\n]+)")
	local beta = tonumber(ver and ver:match("^2%.0%.0%-beta(%d+)$"))
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	local final = ver and (ver:match("^2%.%d+%.%d+$") or ver:match("^[3-9]%.")) and true or false
	final = final or (ver and ("\n## Version: " .. ver):find("\n## Version: 2%.0%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: 2%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: [3-9]%.")) and true or false
	check((beta and beta >= 14) or final, "the TOC is at 2.0.0-beta14 or later (the exact version is pinned in tests/run.lua)")
	check((n.errors or 0) == 0, "no errors")
end
