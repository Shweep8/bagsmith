-- ======== 2.0.0-beta12 (Shweep, 30 Nov) ========
-- "One more thing we need to fit into 2.0": a player's ask, "i want some thing to help keep what items i want in each
-- bag". The game already has it (each bag's "Assign to Bag" and "Ignore this bag"), and what is set on the game's own
-- bags carries over, but BagSmith had no way to change it. What he settled:
--   * the game's own choices, in its own words, for the backpack and the bags (his dumps of the client: the flags,
--     and that the calls to set them exist; his screenshots of the game's menu);
--   * reached by "right click of broom or a right or left click of the bag icon on the indiv bag window. not the bar.
--     and also yes the bag section header menus - add it there too";
--   * BagSmith's own junk selling honours "Ignore this bag: Sell Junk" ("Yes");
--   * the bag's own icon in an individual bag window's title in the Modern skin ("yes to bag icons for modern");
--   * "make sure What's New is updated to include this".
-- And, on his look at beta11 in the game: "talking about the Frame weight here was a bad choice, it's really
-- confusing. go back to what it was before": Rarity Frames has no line under it again.
--
--   1. What the game is asked and told: which bags, which choices.
--   2. The Sorting list on the Clean Up button's right-click.
--   3. A bag's choices: the ticks, several at once, Back.
--   4. A By Bag section's heading.
--   5. An individual bag window's icon, in both skins.
--   6. Junk selling leaves alone a bag that ignores Sell Junk.
--   7. The bag bar says what a bag is set to.
--   8. A client without these calls.
--   9. Rarity Frames; What's New; the changelog; the version.

local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
-- o.stock(M): what is in the bags; o.before(M): anything else to arrange before the addon loads
local function boot(skin, profile, o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	-- (by design since 2.0.0-beta13) This set is about which bags have which choices, where they are reached and what
	-- is asked of the game; it was written against a game that answers at once, and keeps that game. The game in
	-- fact answers a moment late (Shweep, in game, 30 Nov), which is the beta13 set's whole subject.
	M.bagFlagsAtOnce = true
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
	return n, M, n.BagSorting
end
local function open(n, M) ToggleAllBags(); M.runTimers(); return n.Window.main end
local F = { sort = 1, equipment = 2, consumables = 4, profession = 8, junk = 16, quest = 32, sellJunk = 64, reagents = 128 }
-- the menu as words: a heading in brackets, a ticked row starred
local function menu(n)
	if not n.menuFrame or not n.menuFrame:IsShown() then return "(closed)" end
	local t = {}
	for _, it in ipairs(n.menuFrame.items) do t[#t + 1] = (it.title and ("[" .. it.text .. "]") or it.text) .. (it.checked and "*" or "") end
	return table.concat(t, " | ")
end
-- a click on the menu's row that says this (the row itself, as a player clicks it)
local function pick(n, M, text)
	for _, r in ipairs(n.menuFrame.rows) do
		if r:IsShown() and r.text.text == text and r.fn then r:GetScript("OnClick")(r); M.runTimers(); return true end
	end
	return false
end
local function flags(M, bag) local t = {}; for f in pairs(M.bagFlags[bag] or {}) do t[#t + 1] = f end; table.sort(t); return table.concat(t, ",") end
local function same(c, r, g, b) return c and math.abs(c[1] - r) < 1e-9 and math.abs(c[2] - g) < 1e-9 and math.abs(c[3] - b) < 1e-9 end
local function plain(s) return (tostring(s):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local BAG1 = "[Bag 1: Linen Bag] | [Assign to Bag:] | Equipment | Consumables | Profession Goods | Junk | Quest Items | Reagents | [Ignore this bag] | Cleanup | Sell Junk"

------------------------------------------------------------------------
-- 1. What the game is asked and told
------------------------------------------------------------------------
do
	local n, M, BS = boot("modern")
	open(n, M)
	check(BS ~= nil and BS:Available() == true, "the client has the calls: the choices are available")
	-- the mock's bags: the backpack, three bags (slot 4 empty), a bag in the reagent bag slot
	check(table.concat(BS:Bags(), ",") == "0,1,2,3,5", "the bags with choices: the backpack, each bag slot that holds a bag, the reagent bag slot: " .. table.concat(BS:Bags(), ","))
	check(BS:Covers(0) and BS:Covers(1) and BS:Covers(5) and not BS:Covers(4) and not BS:Covers(6) and not BS:Covers(-1) and not BS:Covers(nil) and not BS:Covers("1"), "an empty slot, the bank and its bags, and what is no bag at all have none")
	check(BS:CanAssign(1) and BS:CanAssign(2) and BS:CanAssign(3) and not BS:CanAssign(0) and not BS:CanAssign(5) and not BS:CanAssign(4), "kinds of item can be assigned to a bag in slots 1 to 4: not the backpack, not the reagent bag slot")
	-- a profession bag, a quiver and the like take only their own kind: no kinds to assign, as in the game
	local was = n.bagInfo[2].family
	n.bagInfo[2].family = 8
	check(not BS:CanAssign(2) and BS:Covers(2), "a profession bag has no kinds to assign, and still has Ignore this bag")
	n.bagInfo[2].family = was
	-- a bank bag has none, however many slots it has; nor has the reagent bag slot kinds, whatever family the game
	-- gives its bag
	local bank6, fam5 = n.bagInfo[6], n.bagInfo[5].family
	n.bagInfo[6] = { size = 12, free = 12, family = 0, name = "Bank Bag" }
	n.bagInfo[5].family = 0
	check(not BS:Covers(6) and not BS:CanAssign(6) and BS:Set(6, "cleanup", true) == false and M.bagFlags[6] == nil, "a bank bag with room in it still has no choices")
	check(BS:Covers(5) and not BS:CanAssign(5) and BS:Set(5, "junk", true) == false and (M.bagFlags[5] == nil or M.bagFlags[5][16] == nil), "the reagent bag slot takes no kind even where the game calls its bag an ordinary one")
	n.bagInfo[6], n.bagInfo[5].family = bank6, fam5
	-- what the game may hold for a bag that takes no kinds is not read as its kinds
	M.bagFlags[0] = { [2] = true }
	M.bagFlags[2] = { [2] = true, [16] = true }
	n.bagInfo[2].family = 8
	check(not BS:Has(0, "equipment") and #(BS:Kinds(0)) == 0 and #BS:TipLines(0) == 0, "a kind the game somehow holds for the backpack is not read: the backpack takes none")
	check(#(BS:Kinds(2)) == 0 and #BS:TipLines(2) == 0 and BS:Atlas(2) == nil, "nor are a profession bag's listed, though the game holds some for its slot")
	n.bagInfo[2].family = was
	M.bagFlags[0], M.bagFlags[2] = nil, nil
	-- the six kinds, in the game's order, each its own flag
	local keys, flagsOf = {}, {}
	for i, k in ipairs(BS.KINDS) do keys[i] = k.key; flagsOf[i] = Enum.BagSlotFlags[k.flag] end
	check(table.concat(keys, ",") == "equipment,consumables,profession,junk,quest,reagents" and table.concat(flagsOf, ",") == "2,4,8,16,32,128", "six kinds in the game's order: " .. table.concat(keys, ","))
	-- setting and reading each, through the game
	for _, k in ipairs(BS.KINDS) do
		local before = BS:Has(1, k.key)
		local ok = BS:Set(1, k.key, true)
		check(not before and ok and BS:Has(1, k.key) and M.bagFlags[1][F[k.key]] == true, k.key .. ": set for bag 1, and the game has it")
	end
	check(flags(M, 1) == "2,4,8,16,32,128", "all six at once on one bag, as the game allows: " .. flags(M, 1))
	check(BS:Set(1, "junk", false) and not BS:Has(1, "junk") and flags(M, 1) == "2,4,8,32,128", "one taken off leaves the others")
	-- Ignore this bag: Cleanup and Sell Junk, a bag's by its flags and the backpack's by its own two calls
	check(BS:Set(1, "cleanup", true) and M.bagFlags[1][1] == true and BS:Set(1, "sellJunk", true) and M.bagFlags[1][64] == true and BS:Has(1, "cleanup") and BS:Has(1, "sellJunk"), "a bag: Cleanup is the game's DisableAutoSort, Sell Junk its ExcludeJunkSell")
	check(BS:Set(0, "cleanup", true) and M.backpackFlags.cleanup == true and BS:Has(0, "cleanup") and M.bagFlags[0] == nil, "the backpack: Cleanup through the backpack's own call")
	check(BS:Set(0, "sellJunk", true) and M.backpackFlags.sellJunk == true and BS:Has(0, "sellJunk") and BS:Set(0, "sellJunk", false) and M.backpackFlags.sellJunk == nil, "and Sell Junk likewise, on and off")
	-- what cannot be: a kind for the backpack or the reagent bag slot, anything for a bag without choices
	check(BS:Set(0, "equipment", true) == false and M.bagFlags[0] == nil and not BS:Has(0, "equipment"), "the backpack takes no kind")
	check(BS:Set(5, "equipment", true) == false and flags(M, 5) == "" and BS:Set(5, "cleanup", true) and M.bagFlags[5][1] == true, "the reagent bag slot takes no kind, and takes Ignore this bag")
	check(BS:Set(4, "cleanup", true) == false and BS:Set(6, "sellJunk", true) == false and M.bagFlags[4] == nil and M.bagFlags[6] == nil, "an empty slot and a bank bag take nothing")
	check(BS:Set(1, "nothing", true) == false, "(a choice that is not one is refused)")
	-- what a bag is set to, as words
	local labels = BS:Kinds(1)
	check(table.concat(labels, ", ") == "Equipment, Consumables, Profession Goods, Quest Items, Reagents" and table.concat(BS:Ignores(1), ", ") == "Cleanup, Sell Junk", "what bag 1 is set to, in the game's words")
	check(table.concat(BS:TipLines(1), " // ") == "Assigned To: Equipment, Consumables, Profession Goods, Quest Items, Reagents // Ignore this bag: Cleanup, Sell Junk" and #BS:TipLines(2) == 0, "as lines for a tooltip; a bag with nothing set has none")
	-- the game's own words where the client has them
	check(BS.Words().title == "Sorting" and BS.Words().assign == "Assign to Bag:" and BS.Words().ignore == "Ignore this bag" and BS.Words().cleanup == "Cleanup" and BS.Words().sellJunk == "Sell Junk" and BS.Words().assignedTo == "Assigned To: %s",
		"its words as Forever's menu has them, where the client gives none to read")
	_G.BAG_FILTER_TITLE_SORTING, _G.BAG_FILTER_ASSIGN_TO, _G.BAG_FILTER_IGNORE, _G.BAG_FILTER_CLEANUP, _G.SELL_ALL_JUNK_ITEMS_EXCLUDE_FLAG, _G.BAG_FILTER_EQUIPMENT, _G.BAG_FILTER_ASSIGNED_TO =
		"Tri", "Assigner au sac :", "Ignorer ce sac", "Rangement", "Vendre la camelote", "Equipement", "Assigne a : %s"
	local W = BS.Words()
	check(W.title == "Tri" and W.assign == "Assigner au sac :" and W.ignore == "Ignorer ce sac" and W.cleanup == "Rangement" and W.sellJunk == "Vendre la camelote" and BS.KindLabel(BS.KINDS[1]) == "Equipement" and BS.KindLabel(BS.KINDS[2]) == "Consumables",
		"the client's own words are used where it has them (another language's, here), ours for any it lacks")
	check(BS:TipLines(1)[1]:find("^Assigne a : Equipement, Consumables") ~= nil, "in the tooltip lines too")
	_G.BAG_FILTER_TITLE_SORTING, _G.BAG_FILTER_ASSIGN_TO, _G.BAG_FILTER_IGNORE, _G.BAG_FILTER_CLEANUP, _G.SELL_ALL_JUNK_ITEMS_EXCLUDE_FLAG, _G.BAG_FILTER_EQUIPMENT, _G.BAG_FILTER_ASSIGNED_TO = nil, nil, nil, nil, nil, nil, nil
	-- a bag by its place and its name; the backpack and the reagent bag slot by their names
	check(BS:BagLabel(0) == "Backpack" and BS:BagLabel(1) == "Bag 1: Linen Bag" and BS:BagLabel(2) == "Bag 2: Linen Bag" and BS:BagLabel(3) == "Bag 3: Small Brown Pouch", "two bags of one name are told apart by their place: " .. BS:BagLabel(1) .. ", " .. BS:BagLabel(2))
	-- nothing of it is saved by BagSmith
	local saved = false
	for k in pairs(BagSmithDB) do if tostring(k):lower():find("sorting") or tostring(k):lower():find("bagflag") then saved = true end end
	for k in pairs(BagSmithCharDB) do if tostring(k):lower():find("sorting") or tostring(k):lower():find("bagflag") then saved = true end end
	for k in pairs(n.db) do if tostring(k):lower():find("sorting") or tostring(k):lower():find("bagflag") then saved = true end end
	check(not saved, "BagSmith saves none of it: the game keeps a character's choices")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. The Sorting list, on the Clean Up button's right-click
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, BS = boot(skin)
	local V = open(n, M)
	local broom = V.btnClean
	local sorts = 0
	local realSort = C_Container.SortBags
	C_Container.SortBags = function() sorts = sorts + 1 end
	check(broom.tip == "Clean Up Bags" and broom.tipSub() == "Right-click to choose what goes in each bag", skin .. ": the broom says what a right-click does")
	broom:GetScript("OnClick")(broom, "RightButton"); M.runTimers()
	check(sorts == 0 and menu(n) == "[Sorting] | Backpack | Bag 1: Linen Bag | Bag 2: Linen Bag | Bag 3: Small Brown Pouch | Reagent bag slot", skin .. ": a right-click opens Sorting, a row for each bag, and cleans nothing up: " .. menu(n))
	check(n.menuFrame.owner == broom, skin .. ": (the menu belongs to the broom: it goes when the bags close)")
	n.menuFrame:Hide()
	-- a left click cleans up, as ever
	broom:GetScript("OnClick")(broom, "LeftButton"); M.runTimers()
	check(sorts == 1 and menu(n) == "(closed)", skin .. ": a left click cleans up, as ever")
	C_Container.SortBags = realSort
	-- what each bag is set to shows beside its name
	M.bagFlags[1] = { [F.equipment] = true, [F.junk] = true }
	M.bagFlags[3] = { [F.sort] = true }
	M.backpackFlags.sellJunk = true
	broom:GetScript("OnClick")(broom, "RightButton"); M.runTimers()
	check(menu(n) == "[Sorting] | Backpack  (Ignore this bag: Sell Junk) | Bag 1: Linen Bag  (Equipment, Junk) | Bag 2: Linen Bag | Bag 3: Small Brown Pouch  (Ignore this bag: Cleanup) | Reagent bag slot",
		skin .. ": beside each bag, what the game has for it: " .. menu(n))
	n.menuFrame:Hide()
	-- while another character's bags are shown there is nothing to set
	n.ui.owner = "Someone - Realm"
	check(broom.tipSub() == nil and BS:ListMenu(broom) == false and not BS:Covers(1), skin .. ": another character's bags shown: no Sorting, and the broom does not offer it")
	broom:GetScript("OnClick")(broom, "RightButton"); M.runTimers()
	check(menu(n) == "(closed)", skin .. ": (a right-click opens nothing then)")
	n.ui.owner = nil
	n.ui.global = true
	check(broom.tipSub() == nil and BS:ListMenu(broom) == false and not BS:Covers(1) and not BS:Covers(0) and BS:Menu(1, broom) == false and BS:Set(1, "cleanup", true) == false, skin .. ": nor in Global Inventory, where no bag has choices")
	n.ui.global = nil
	-- only the Bags window has a broom: the bank's window has none, so nothing of this is at the bank
	M.fire("BANKFRAME_OPENED"); M.runTimers(); M.runTimers()
	local B = n.Window.bank
	check(B ~= nil and B:IsShown() and B.btnClean == nil, skin .. ": the bank's window has no broom, so no Sorting")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 3. A bag's choices
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, BS = boot(skin)
	local V = open(n, M)
	local broom = V.btnClean
	broom:GetScript("OnClick")(broom, "RightButton"); M.runTimers()
	-- (the pointer moves on while the menu is used: the menu must not follow it)
	local at = n.menuFrame.points[1]
	local x0, y0 = at[4], at[5]
	local realCursor = GetCursorPosition
	_G.GetCursorPosition = function() return 640, 480 end
	local function still() local p = n.menuFrame.points[1]; return #n.menuFrame.points == 1 and p[4] == x0 and p[5] == y0 and n.menuFrame.owner == broom end
	check(pick(n, M, "Bag 1: Linen Bag") and menu(n) == BAG1 .. " | Back", skin .. ": a bag's row opens its choices, the game's, with a way back: " .. menu(n))
	check(still(), skin .. ": they open where the list was, not at the pointer, and are still the broom's (they go when the bags close)")
	n.ShowMenu(n.menuFrame.items, nil, true)
	check(n.menuFrame.owner == broom, skin .. ": (drawn again in place with no owner named, as when a long menu is scrolled, it keeps the one it has)")
	-- headings are not to be clicked; the rows are
	local titles = 0
	for _, it in ipairs(n.menuFrame.items) do if it.title then titles = titles + 1 end end
	check(titles == 3 and not pick(n, M, "Assign to Bag:") and not pick(n, M, "Ignore this bag"), skin .. ": its name, Assign to Bag: and Ignore this bag are headings")
	-- a tick is the game's at once, and the menu stays, where it was, showing it
	check(pick(n, M, "Equipment") and M.bagFlags[1][F.equipment] == true and menu(n):find("Equipment%* | Consumables | ") ~= nil and n.menuFrame:IsShown(), skin .. ": Equipment ticked: the game has it, and the menu stays open showing it")
	check(pick(n, M, "Junk") and pick(n, M, "Reagents") and flags(M, 1) == "2,16,128" and menu(n):find("Equipment%* | Consumables | Profession Goods | Junk%* | Quest Items | Reagents%*") ~= nil, skin .. ": several kinds, one after another: " .. menu(n))
	check(still(), skin .. ": (the menu has not moved for the ticks)")
	check(pick(n, M, "Junk") and flags(M, 1) == "2,128" and menu(n):find("| Junk | ") ~= nil, skin .. ": a ticked one clicked again is unticked")
	check(pick(n, M, "Cleanup") and M.bagFlags[1][F.sort] == true and pick(n, M, "Sell Junk") and M.bagFlags[1][F.sellJunk] == true and menu(n):find("Cleanup%* | Sell Junk%* | Back$") ~= nil, skin .. ": Ignore this bag: Cleanup and Sell Junk")
	-- Back: the list again, with what was just set
	check(pick(n, M, "Back") and menu(n):find("^%[Sorting%] | Backpack | Bag 1: Linen Bag  %(Equipment, Reagents, Ignore this bag: Cleanup, Ignore this bag: Sell Junk%) | Bag 2") ~= nil, skin .. ": Back is the list again, saying what was set: " .. menu(n))
	check(still(), skin .. ": (nor for Back)")
	-- the backpack: Ignore this bag only
	check(pick(n, M, "Backpack") and menu(n) == "[Backpack] | [Ignore this bag] | Cleanup | Sell Junk | Back", skin .. ": the backpack has Ignore this bag only: " .. menu(n))
	check(pick(n, M, "Sell Junk") and M.backpackFlags.sellJunk == true and menu(n):find("Sell Junk%* | Back$") ~= nil, skin .. ": and it sets the backpack's own")
	pick(n, M, "Back")
	-- the reagent bag slot: Ignore this bag only
	check(pick(n, M, "Reagent bag slot") and menu(n) == "[Reagent bag slot] | [Ignore this bag] | Cleanup | Sell Junk | Back", skin .. ": so has the reagent bag slot: " .. menu(n))
	n.menuFrame:Hide()
	-- opened afresh, a menu comes to the pointer
	broom:GetScript("OnClick")(broom, "RightButton"); M.runTimers()
	check(n.menuFrame.points[1][4] ~= x0 and n.menuFrame.points[1][5] ~= y0, skin .. ": (opened afresh, the list comes to where the pointer now is)")
	n.menuFrame:Hide()
	_G.GetCursorPosition = realCursor
	-- a profession bag: no kinds
	n.bagInfo[2].family = 8
	check(BS:Menu(2, broom) and menu(n) == "[Bag 2: Linen Bag] | [Ignore this bag] | Cleanup | Sell Junk", skin .. ": a profession bag: Ignore this bag only, and opened by itself it has no Back: " .. menu(n))
	n.bagInfo[2].family = 0
	n.menuFrame:Hide()
	-- a bag with no choices opens nothing
	check(BS:Menu(4, broom) == false and BS:Menu(6, broom) == false and BS:Menu(nil, broom) == false and menu(n) == "(closed)", skin .. ": an empty slot or a bank bag opens nothing")
	-- (by design since 2.0.0-beta13: the game answers a moment late, so a click shows what was asked at once and the
	-- game's own word when it answers or a short wait ends. beta12 read the game straight back here, which is what
	-- left its menu a step behind in the game. A choice the game does not take shows as asked for the length of the
	-- wait and then as the game has it; and Set answers whether the game was asked, no longer whether it agreed.)
	local realSet = C_Container.SetBagSlotFlag
	C_Container.SetBagSlotFlag = function() end
	BS:Menu(3, broom)
	check(pick(n, M, "Consumables") and menu(n):find("Consumables%*") ~= nil and flags(M, 3) == "", skin .. ": a choice the game does not take shows as asked while its answer is waited for")
	M.elapse(); M.runTimers()
	check(menu(n):find("Consumables%*") == nil and menu(n) ~= "(closed)" and flags(M, 3) == "" and not BS:Has(3, "consumables"), skin .. ": a choice the game does not take is not shown as taken once the wait ends")
	C_Container.SetBagSlotFlag = realSet
	n.menuFrame:Hide()
	-- after a tick the menu is still its window's: it stays while that is on screen, and goes when the bags close
	BS:Menu(2, broom)
	pick(n, M, "Junk")
	n.menuFrame:GetScript("OnUpdate")(n.menuFrame, 0.1)
	check(n.menuFrame:IsShown() and n.menuFrame.owner == broom and M.bagFlags[2][F.junk] == true, skin .. ": after a tick the menu stays while the bags are open")
	n.Window:Hide(); if n.OnMainHidden then n:OnMainHidden() end; M.runTimers()
	n.menuFrame:GetScript("OnUpdate")(n.menuFrame, 0.1)
	check(menu(n) == "(closed)", skin .. ": and goes when the bags close")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 4. A By Bag section's heading
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, BS = boot(skin, { grp = "bag" }, { stock = function(MM)
		MM.put(1, 1, { id = 7073, name = "Broken Fang", q = 0, count = 3, class = 15, subclass = 0, price = 6 })
	end })
	local V = open(n, M)
	local S = n.Sections
	-- the heading of bag 1's section, as drawn
	local head
	for _, h in ipairs(V.headers or {}) do if h:IsShown() and h.laneId == "bag:1" then head = h end end
	if not head then for _, pool in pairs(V) do if type(pool) == "table" and pool ~= V then for _, h in ipairs(pool) do if type(h) == "table" and h.laneId == "bag:1" and h.IsShown and h:IsShown() then head = h end end end end end
	check(head ~= nil, skin .. ": (setup) By Bag: bag 1 has a section with a heading")
	if head then
		head:GetScript("OnClick")(head, "RightButton"); M.runTimers()
		check(menu(n) == BAG1 and n.menuFrame.owner == head, skin .. ": a right-click on a By Bag section's heading opens that bag's choices: " .. menu(n))
		check(pick(n, M, "Consumables") and M.bagFlags[1][F.consumables] == true and menu(n):find("Consumables%*") ~= nil and n.menuFrame.owner == head, skin .. ": and they set the game's, the menu staying open and still the heading's")
		n.menuFrame:Hide()
		-- a left click still folds the section
		local open0 = V.st and V.st.collapsed and V.st.collapsed["bag:1"]
		head:GetScript("OnClick")(head, "LeftButton"); M.runTimers()
		check(menu(n) == "(closed)", skin .. ": a left click on it opens no menu (it folds the section, as ever)")
		head:GetScript("OnClick")(head, "LeftButton"); M.runTimers()
	end
	-- by the section's name: the backpack's, a bag's, and what is no bag with choices
	check(S:SectionMenu("bag:0", V.frame) == true and menu(n) == "[Backpack] | [Ignore this bag] | Cleanup | Sell Junk", skin .. ": the backpack's section: Ignore this bag: " .. menu(n))
	n.menuFrame:Hide()
	check(not S:SectionMenu("bag:4", V.frame) and not S:SectionMenu("bag:6", V.frame) and not S:SectionMenu("bag:-1", V.frame) and not S:SectionMenu("bag:x", V.frame) and menu(n) == "(closed)", skin .. ": an empty slot's or a bank bag's section has no menu, as before")
	-- another character's bags: none
	n.ui.owner = "Someone - Realm"
	check(not S:SectionMenu("bag:1", V.frame) and menu(n) == "(closed)", skin .. ": another character's bags: no menu")
	n.ui.owner = nil
	-- a section that is not a bag keeps the menu it had
	n:Set("grp", "type"); M.runTimers()
	S:SectionMenu("TradeGoods", V.frame); M.runTimers()
	check(menu(n):find("^%[Trade Goods%] | Pin Section | Show at Vendor") ~= nil and not menu(n):find("Assign to Bag", 1, true), skin .. ": a section that is no bag keeps its own menu: " .. menu(n))
	n.menuFrame:Hide()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 5. An individual bag window's icon
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, BS = boot(skin)
	_G.GetInventoryItemTexture = function(_, inv) return 9000 + inv end   -- (each bag has a picture: slot 19 + its number)
	local V = open(n, M)
	n.ui.bagWindows, n.ui.reagentWindow, n.ui.closedBags = true, true, {}
	n:ApplyLayout(); M.runTimers(); n:RefreshViews(true); M.runTimers()
	local bv = rawget(n.Window.bagViews, 1)
	check(bv ~= nil and bv:IsShown() and bv.kind == "bag", skin .. ": (setup) bag 1's own window is open")
	-- its bag's own icon in the title (Modern shows the title; Classic has the same icon in its portrait)
	check(bv.bagIconShown == true and bv.mark.texture == 9020 and bv.SORT_ICON == 16, skin .. ": the window's title icon is its bag's own, not BagSmith's mark (" .. tostring(bv.mark.texture) .. ")")
	check(same(bv.mark.color, 1, 1, 1), skin .. ": in the icon's own colors")
	bv:ApplySkin()
	check(same(bv.mark.color, 1, 1, 1), skin .. ": (and it keeps them when the window alone is given its skin again)")
	-- something to click over it
	local b = bv.sortBtn
	check(b ~= nil and b:IsShown() and b.bag == 1, skin .. ": the icon can be clicked")
	if skin == "classic" then
		check(b.overPortrait == true and b.points[1][1] == "TOPLEFT" and b.points[1][2] == bv.frame and b.points[1][4] == -5 and b.points[1][5] == 7 and b:GetWidth() == 58 and b:GetHeight() == 58, "classic: over the portrait, where the bag's icon is")
	else
		check(b.overPortrait == false and b.points[1][2] == bv.mark and b.points[2][2] == bv.mark and b.points[1][4] == -3 and b.points[2][4] == 3, "modern: over the icon in the title, a little larger than it")
	end
	-- a left click and a right click both open that bag's choices
	b:GetScript("OnClick")(b, "LeftButton"); M.runTimers()
	check(menu(n) == BAG1 and n.menuFrame.owner == b, skin .. ": a left click opens that bag's choices: " .. menu(n))
	check(pick(n, M, "Quest Items") and M.bagFlags[1][F.quest] == true and menu(n):find("Quest Items%*") ~= nil and n.menuFrame.owner == b, skin .. ": which set the game's, the menu still the icon's")
	n.menuFrame:Hide()
	b:GetScript("OnClick")(b, "RightButton"); M.runTimers()
	check(menu(n):find("^%[Bag 1: Linen Bag%] | %[Assign to Bag:%]") ~= nil and menu(n):find("Quest Items%*") ~= nil, skin .. ": a right click does the same")
	n.menuFrame:Hide()
	-- its tooltip: the bag, what it is set to, what a click does
	local tipLines = {}
	local realText, realLine = n.TipText, n.TipLine
	n.TipText = function(tip, text) tipLines[#tipLines + 1] = text end
	n.TipLine = function(tip, text) tipLines[#tipLines + 1] = text end
	b:GetScript("OnEnter")(b)
	n.TipText, n.TipLine = realText, realLine
	check(table.concat(tipLines, " // ") == "Bag 1: Linen Bag // Assigned To: Quest Items // Click to choose what goes in this bag", skin .. ": pointed at: " .. table.concat(tipLines, " // "))
	-- the reagent bag slot's window: its icon too, with only Ignore this bag behind it
	local rv = rawget(n.Window.bagViews, 5)
	if rv and rv:IsShown() and rv.sortBtn then
		rv.sortBtn:GetScript("OnClick")(rv.sortBtn, "LeftButton"); M.runTimers()
		check(menu(n) == "[Reagent bag slot] | [Ignore this bag] | Cleanup | Sell Junk", skin .. ": the reagent bag slot's window: Ignore this bag: " .. menu(n))
		tipLines = {}
		n.TipText = function(tip, text) tipLines[#tipLines + 1] = text end
		n.TipLine = function(tip, text) tipLines[#tipLines + 1] = text end
		rv.sortBtn:GetScript("OnEnter")(rv.sortBtn)
		n.TipText, n.TipLine = realText, realLine
		check(tipLines[#tipLines] == "Click for this bag's sorting choices", skin .. ": and its tooltip does not promise kinds: " .. tostring(tipLines[#tipLines]))
		n.menuFrame:Hide()
	else
		check(false, skin .. ": (setup) the reagent bag slot's window is open with an icon to click")
	end
	-- the main window keeps BagSmith's mark and has nothing of this
	check(V.sortBtn == nil and V.bagIconShown == nil and V.mark.texture == "Interface\\AddOns\\BagSmith\\Media\\mark.tga", skin .. ": the main window keeps BagSmith's mark")
	-- a skin change keeps the icon and moves what is clicked with it
	local other = skin == "modern" and "classic" or "modern"
	n:Set("skin", other); M.runTimers(); n:RefreshViews(true); M.runTimers()
	check(bv.bagIconShown and bv.mark.texture == 9020 and same(bv.mark.color, 1, 1, 1) and bv.sortBtn:IsShown() and bv.sortBtn.overPortrait == (other == "classic"), skin .. " to " .. other .. ": the icon stays the bag's, and what is clicked sits over it there")
	n:Set("skin", skin); M.runTimers(); n:RefreshViews(true); M.runTimers()
	-- a bag with no picture to show keeps the mark, and can still be clicked
	_G.GetInventoryItemTexture = function() return nil end
	n:RefreshViews(true); M.runTimers()
	check(bv.bagIconShown == false and bv.mark.texture == "Interface\\AddOns\\BagSmith\\Media\\mark.tga" and bv.sortBtn:IsShown(), skin .. ": a bag whose picture cannot be read: the mark again, still to be clicked")
	local hr, hg, hb = unpack(n.Skins:Current().heading)
	check(same(bv.mark.color, hr, hg, hb), skin .. ": (the mark in the heading color, as it was)")
	-- another character's bags: nothing to click, and BagSmith's mark (the picture that can be read is your own bag's)
	_G.GetInventoryItemTexture = function(_, inv) return 9000 + inv end
	n:RefreshViews(true); M.runTimers()
	check(bv.bagIconShown == true and bv.mark.texture == 9020, skin .. ": (the bag's picture can be read again)")
	n.ui.owner = "Someone - Realm"
	bv:UpdateSortIcon()
	check(not bv.sortBtn:IsShown() and bv.bagIconShown == false and bv.mark.texture == "Interface\\AddOns\\BagSmith\\Media\\mark.tga", skin .. ": another character's bags shown: BagSmith's mark, nothing to click")
	n.ui.owner = nil
	bv:UpdateSortIcon()
	-- a bank bag's window keeps BagSmith's mark and has nothing to click, though its picture can be read too
	M.sizes[6] = 8; M.bagNames[6] = "Linen Bag"
	M.fire("BANKFRAME_OPENED"); M.runTimers(); M.runTimers()
	local bw = n.Window.bank
	bw.btnBags:GetScript("OnClick")(bw.btnBags); M.runTimers(); M.runTimers()
	local b6 = rawget(n.Window.bankBagViews, 6)
	check(b6 ~= nil and b6:IsShown() and b6.kind == "bag" and n:BagIcon(6) ~= nil, skin .. ": (setup) a bank bag's own window is open, and its bag has a picture")
	if b6 then
		b6:UpdateSortIcon()
		check(b6.bagIconShown == false and b6.mark.texture == "Interface\\AddOns\\BagSmith\\Media\\mark.tga" and not (b6.sortBtn and b6.sortBtn:IsShown()), skin .. ": a bank bag's window keeps BagSmith's mark and has nothing to click")
	end
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 6. Junk selling leaves alone a bag that ignores Sell Junk
------------------------------------------------------------------------
do
	local function stock(MM)
		MM.put(0, 2, { id = 4001, name = "Grey Stone", q = 0, count = 1, class = 15, subclass = 0, price = 10 })
		MM.put(1, 1, { id = 4002, name = "Broken Fang", q = 0, count = 3, class = 15, subclass = 0, price = 6 })
		MM.put(1, 2, { id = 4003, name = "Fine Silk", q = 1, count = 1, class = 7, subclass = 5, price = 50 })
		MM.put(2, 1, { id = 4004, name = "Chipped Claw", q = 0, count = 2, class = 15, subclass = 0, price = 4 })
	end
	local n, M, BS = boot("modern", { autoSellJunk = true }, { stock = stock })
	open(n, M)
	_G.MerchantFrame = _G.MerchantFrame or CreateFrame("Frame", "MerchantFrame", UIParent)
	MerchantFrame:Show()
	local function said(pat) for i = #M.log, 1, -1 do if plain(M.log[i]):find(pat) then return plain(M.log[i]) end end end
	local function names(list) local t = {}; for _, r in ipairs(list) do t[#t + 1] = r.name end; table.sort(t); return table.concat(t, ",") end
	n.cdb.junkMarks[4003] = true   -- (Fine Silk is marked as junk by the player)
	n:Scan(); M.runTimers()
	local ready, waiting, skipped, kept = n.Junk:Sellables("all")
	check(names(ready) == "Broken Fang,Chipped Claw,Fine Silk,Grey Stone" and kept.total == 0, "(setup) with nothing set, all four are for sale: " .. names(ready))
	-- bag 1 told to ignore Sell Junk
	M.bagFlags[1] = { [F.sellJunk] = true }
	ready, waiting, skipped, kept = n.Junk:Sellables("all")
	check(names(ready) == "Chipped Claw,Grey Stone" and kept.total == 2 and #kept.by.bagKeeps == 2, "bag 1 ignores Sell Junk: its grey item and its marked one stay out of the sale: " .. names(ready))
	check(n.Why:Phrase(kept) == "2 items in bags that ignore Sell Junk" and n.Why.LABEL.bagKeeps == "In a bag that ignores Sell Junk", "and the reason has its words: " .. n.Why:Phrase(kept))
	local one = n.Why:New(); n.Why:Add(one, "bagKeeps", "X")
	check(n.Why:Phrase(one) == "1 item in a bag that ignores Sell Junk", "(for one item too)")
	-- Sell Marked alone: the marked one in that bag stays too
	local readyM, _, _, keptM = n.Junk:Sellables("marked")
	check(#readyM == 0 and keptM.total == 1 and keptM.by.bagKeeps[1] == "Fine Silk", "Sell Marked leaves the marked item in that bag as well")
	check(#n.Junk:JunkInBags() == 2 and #n.Junk:MarkedInBags() == 0, "what the vendor buttons count follows")
	-- the sale itself: what is sold, what is said
	local sold = {}
	C_Container.UseContainerItem = function(bag, slot) sold[#sold + 1] = bag .. ":" .. slot; M.bags[bag][slot] = nil end
	local count = n.Junk:Sell("all", "button")
	table.sort(sold)
	check(count == 2 and table.concat(sold, ",") == "0:2,2:1", "the sale sells the backpack's and bag 2's junk, and nothing of bag 1's: " .. table.concat(sold, ","))
	check(said("Kept 2 items out of the sale: 2 items in bags that ignore Sell Junk%.") ~= nil, "and says what it kept and why: " .. tostring(said("Kept")))
	check(M.bags[1][1] ~= nil and M.bags[1][2] ~= nil, "bag 1's items are still there")
	-- the backpack, through its own call
	n, M, BS = boot("modern", { autoSellJunk = true }, { stock = stock })
	open(n, M)
	MerchantFrame:Show()
	n:Scan(); M.runTimers()
	M.backpackFlags.sellJunk = true
	ready, waiting, skipped, kept = n.Junk:Sellables("all")
	check(names(ready) == "Broken Fang,Chipped Claw" and kept.total == 1 and kept.by.bagKeeps[1] == "Grey Stone", "the backpack told to ignore Sell Junk keeps its own: " .. names(ready))
	-- Ignore this bag: Cleanup is the game's affair alone: it keeps nothing out of a sale
	M.backpackFlags.sellJunk = nil
	M.backpackFlags.cleanup = true
	M.bagFlags[1] = { [F.sort] = true, [F.junk] = true }
	ready, waiting, skipped, kept = n.Junk:Sellables("all")
	check(names(ready) == "Broken Fang,Chipped Claw,Grey Stone" and kept.total == 0, "a bag that ignores Cleanup, or is assigned to Junk, sells its junk as ever")
	-- the game is asked once for each bag, not once for each item
	local asked, most = {}, 0
	local realGet = C_Container.GetBagSlotFlag
	C_Container.GetBagSlotFlag = function(bag, flag) if flag == 64 then asked[bag] = (asked[bag] or 0) + 1 end return realGet(bag, flag) end
	n.Junk:Sellables("all")
	C_Container.GetBagSlotFlag = realGet
	for _, c in pairs(asked) do most = math.max(most, c) end
	check(asked[1] == 1 and asked[2] == 1 and most == 1, "the game is asked about a bag once in a sale, however many items it holds (bag 1, with two items: " .. tostring(asked[1]) .. ")")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 7. The bag bar says what a bag is set to
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local known = { ["bags-icon-equipment"] = true, ["bags-icon-junk"] = true, ["bags-icon-multiple"] = true }
	local n, M, BS = boot(skin, { bagBar = true })
	local realAtlas = C_Texture.GetAtlasInfo
	C_Texture.GetAtlasInfo = function(name) if known[name] then return { width = 16, height = 16 } end return realAtlas(name) end
	local V = open(n, M)
	local function slot(bag) for _, b in ipairs(V.bagBar and V.bagBar.slots or {}) do if b:IsShown() and b.bag == bag then return b end end end
	check(slot(1) ~= nil and slot(0) ~= nil, skin .. ": (setup) the bag bar is showing")
	local function tip(b)
		local t = {}
		local realText, realLine = n.TipText, n.TipLine
		n.TipText = function(_, text) t[#t + 1] = text end
		n.TipLine = function(_, text) t[#t + 1] = text end
		local realSet = GameTooltip.SetInventoryItem
		GameTooltip.SetInventoryItem = function() t[#t + 1] = "(the bag)" end
		b:GetScript("OnEnter")(b)
		GameTooltip.SetInventoryItem = realSet
		n.TipText, n.TipLine = realText, realLine
		return table.concat(t, " // ")
	end
	check(not tip(slot(1)):find("Assigned To", 1, true) and not tip(slot(1)):find("Ignore this bag", 1, true) and slot(1).sortAtlas == nil, skin .. ": a bag with nothing set says nothing of it: " .. tip(slot(1)))
	-- the game is told elsewhere (the game's own bags, another addon), and says so
	M.bagFlags[1] = { [F.equipment] = true }
	M.fire("BAG_SLOT_FLAGS_UPDATED", 1); M.runTimers()
	check(slot(1).sortAtlas == "bags-icon-equipment" and slot(1).sortMark and slot(1).sortMark:IsShown(), skin .. ": assigned to Equipment: the game's small picture for it in the slot's corner")
	check(tip(slot(1)):find(" // Assigned To: Equipment // Click to open or close its own window$") ~= nil, skin .. ": and its tooltip says so, before what a click does: " .. tip(slot(1)))
	-- a click on a bag in the bar is what it was: its window, no menu (he asked for it not to be on the bar)
	slot(1):GetScript("OnClick")(slot(1), "RightButton"); M.runTimers()
	check(menu(n) == "(closed)", skin .. ": a right-click on a bag in the bar opens no Sorting menu (\"not the bar\")")
	slot(1):GetScript("OnClick")(slot(1), "RightButton"); M.runTimers()
	-- more than one kind: the game's picture for several
	n.BagSorting:Set(1, "junk", true); M.runTimers()
	check(slot(1).sortAtlas == "bags-icon-multiple" and tip(slot(1)):find("Assigned To: Equipment, Junk", 1, true) ~= nil, skin .. ": two kinds: the picture for several, both named")
	n.BagSorting:Set(1, "equipment", false); M.runTimers()
	check(slot(1).sortAtlas == "bags-icon-junk", skin .. ": one again: its own")
	-- a kind this client has no picture for: none, and the tooltip still says
	n.BagSorting:Set(1, "junk", false); n.BagSorting:Set(1, "quest", true); M.runTimers()
	check(slot(1).sortAtlas == nil and not slot(1).sortMark:IsShown() and tip(slot(1)):find("Assigned To: Quest Items", 1, true) ~= nil, skin .. ": a kind with no picture on this client shows none; the tooltip still says")
	-- Ignore this bag shows in the tooltip, for the backpack too
	n.BagSorting:Set(0, "cleanup", true); n.BagSorting:Set(0, "sellJunk", true); M.runTimers()
	check(tip(slot(0)):find("Ignore this bag: Cleanup, Sell Junk", 1, true) ~= nil and slot(0).sortAtlas == nil, skin .. ": the backpack: Ignore this bag: Cleanup, Sell Junk: " .. tip(slot(0)))
	C_Texture.GetAtlasInfo = realAtlas
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 8. A client without these calls
------------------------------------------------------------------------
do
	local n, M, BS = boot("modern", { grp = "bag", bagBar = true, autoSellJunk = true }, {
		stock = function(MM) MM.put(1, 1, { id = 4002, name = "Broken Fang", q = 0, count = 3, class = 15, subclass = 0, price = 6 }) end,
		before = function() C_Container.GetBagSlotFlag, C_Container.SetBagSlotFlag = nil, nil; Enum.BagSlotFlags = nil end })
	local V = open(n, M)
	check(BS:Available() == false and #BS:Bags() == 0 and not BS:Covers(1) and not BS:CanAssign(1) and not BS:Has(1, "equipment") and BS:Set(1, "equipment", true) == false, "a client without the calls: nothing is available, nothing is set")
	check(V.btnClean.tipSub() == nil, "the broom does not offer Sorting")
	V.btnClean:GetScript("OnClick")(V.btnClean, "RightButton"); M.runTimers()
	check(menu(n) == "(closed)" and BS:ListMenu(V.btnClean) == false and BS:Menu(1, V.btnClean) == false, "a right-click on it opens nothing")
	check(not n.Sections:SectionMenu("bag:1", V.frame) and menu(n) == "(closed)", "a By Bag section has no menu, as before")
	_G.MerchantFrame = _G.MerchantFrame or CreateFrame("Frame", "MerchantFrame", UIParent)
	MerchantFrame:Show()
	n:Scan(); M.runTimers()
	local ready, _, _, kept = n.Junk:Sellables("all")
	check(#ready == 1 and ready[1].name == "Broken Fang" and kept.total == 0 and BS:KeepsJunk(1) == false, "junk sells as it always did")
	check(#BS:TipLines(1) == 0 and BS:Atlas(1) == nil, "and nothing is said of a bag")
	n.ui.bagWindows, n.ui.closedBags = true, {}
	n:ApplyLayout(); M.runTimers(); n:RefreshViews(true); M.runTimers()
	local bv = rawget(n.Window.bagViews, 1)
	check(bv and bv:IsShown() and not (bv.sortBtn and bv.sortBtn:IsShown()), "a bag window has nothing to click")
	check((n.errors or 0) == 0, "no errors")
	-- the backpack's own calls missing while the rest is there: the bags' choices work, the backpack's stay off
	local n2, M2, BS2 = boot("modern", nil, { before = function()
		C_Container.GetBackpackAutosortDisabled, C_Container.SetBackpackAutosortDisabled, C_Container.GetBackpackSellJunkDisabled, C_Container.SetBackpackSellJunkDisabled = nil, nil, nil, nil end })
	open(n2, M2)
	check(BS2:Available() and BS2:Set(1, "equipment", true) and BS2:Set(0, "cleanup", true) == false and not BS2:Has(0, "cleanup") and not BS2:Has(0, "sellJunk") and BS2:KeepsJunk(0) == false, "without the backpack's own calls, the bags' choices work and the backpack's stay off")
	check((n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 9. Rarity Frames; What's New; the changelog; the version
------------------------------------------------------------------------
do
	local n, M = boot("modern", nil, { version = "2.0.0-beta12", seen = "1.12.2" })
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	P.moreOpen = setmetatable({}, { __index = function() return true end })
	P:ShowPage("icons"); M.runTimers()
	local frames, weight
	for _, w in ipairs(P.pools.pick or {}) do if w:IsShown() and w.key == "border" then frames = w end; if w:IsShown() and w.key == "borderWeight" then weight = w end end
	check(frames and frames.text.text == "Rarity Frames" and not frames.help:IsShown() and P.ROWS.border.help == nil, "Rarity Frames has no line under it, as before beta11")
	check(weight and weight.help.text == "Bold makes frames brighter in the Classic skin and thicker in the Modern skin.", "Icon Frame Weight keeps its own")
	-- searching for Icon Frame Weight's names finds it alone again
	for _, q in ipairs({ "icon frame weight", "border weight" }) do
		P:SetQuery(q); M.runTimers()
		local found = {}
		for _, w in ipairs(P.pools.pick or {}) do if w:IsShown() then found[#found + 1] = w.key end end
		table.sort(found)
		check(table.concat(found, ",") == "borderWeight", "searching Settings for \"" .. q .. "\" finds Icon Frame Weight alone: " .. table.concat(found, ","))
	end
	P:SetQuery(""); M.runTimers()
	P:Hide(); M.runTimers()
	-- What's New: a ninth bullet, before the naming and the helpers' pages
	local e = (function() for _, x in ipairs(n.WhatsNew.ENTRIES) do if x.v == "2.0.0" then return x end end return { items = {} } end)()   -- (by design since 2.1.0-beta1: one more place down, after the 2.1 card on top of What's New)   -- (by design since 2.2.0-beta1: one more place down, after the 2.2 card on top of What's New)   -- (by design since 2.3.0-beta1: the 2.3 card on top; the 2.0 card found by its version, not its place)
	-- (by design since 2.0.0-beta28: ten bullets, Collapsible Tabs the seventh, so the bag sorting choices are the
	-- eighth, the naming the ninth and the helpers' pages the tenth; and the tabs' sixth is "Tabs Outside or Inside the
	-- Window"; they were nine, the seventh, eighth and ninth)
	-- (by design since 2.0.0-beta31: eleven, with TradeSkillMaster Prices the eleventh)
	-- (by design since 2.0.0-beta32, Shweep: "can we somewhat condense the what's new verbage on tabs especially about sides
	-- and inside and outside": ten bullets; the tabs' two about where they stand are one, Tabs Where You Want Them, the
	-- fifth; Collapsible Tabs the sixth, the bag sorting choices the seventh, the naming the eighth, the helpers' pages
	-- the ninth, TradeSkillMaster Prices the tenth)
	check(e.v == "2.0.0" and #e.items == 10, "the 2.0 card has ten bullets")
	-- (by design since 2.0.0-beta14, Shweep: "the What's New doesn't say you can right click bag icons also for Bag
	-- Assignment": its last sentence names all three ways, the first of the two wordings offered to him)
	-- (by design since 2.0.0-beta18, Shweep: "when we say things like \"By Section\" at end of a sentence it's hard to know it is
	-- speaking of a function": the bullet names the Sections switch, "a bag's section (Sections: By Bag)")
	check(plain(e.items[7]) == "Choose What Goes in Each Bag: assign a bag to equipment, consumables and more, or have Cleanup and Sell Junk leave it alone, just like the game's own bags. Right-click the Clean Up button, a bag window's icon or a bag's section (Sections: By Bag) to set it.",
		"the seventh is the bag sorting choices: " .. plain(e.items[7]))
	check(e.items[7]:find("^|cfffac775Choose What Goes in Each Bag:|r ") ~= nil and plain(e.items[5]):find("^Tabs Where You Want Them:") ~= nil and plain(e.items[6]):find("^Collapsible Tabs:") ~= nil and plain(e.items[8]):find("^New Uniform Naming:") ~= nil and plain(e.items[9]):find("^Loot Helper and Disenchant Helper Have Their Own Pages:") ~= nil,
		"it leads with its name in the accent, between the tabs' bullets and the naming")
	check(plain(e.items[1]) == "A New Look for Settings: enjoy a redesigned and improved settings experience." and plain(e.items[9]) == "Loot Helper and Disenchant Helper Have Their Own Pages: find them under Helpers in Settings.", "his own bullets are as he wrote them")
	-- the changelog
	local log = slurp("BagSmith/CHANGELOG.md")
	-- (by design since 1.12.4 was merged back into the 2.0 line, 2 Dec: its section follows 2.0.0's; this read to 1.12.3's)
	local top = log:match("## 2%.0%.0\n(.-)\n## 1%.12%.4\n") or ""   -- (by design since 1.12.3 was published, 30 Nov: its section follows 2.0.0's; this read up to 1.12.2's heading, and before that 1.12.1's)   -- (by design since 2.1.0-beta1: 2.1.0's section is above it now)
	local flat = top:gsub("\n  ", " ")
	-- (by design since 2.0.0-beta18: the changelog's entry names the switch too, "a bag's section when Sections is set to By Bag")
	-- (by design since 2.0.0-beta23, the beta22 audit's BS20-02: the entry says what happens to a bag whose setting can't be
	-- read; it ended at "and says so.")
	-- (by design since 2.0.0-beta24, Shweep's options B and C on the beta23 re-audit: and a bag just told to ignore Sell Junk,
	-- in BagSmith or the game's own bag menu, keeps its junk while the game finishes the change)
	check(flat:find("\n- Choose what goes in each bag: the game's own sorting choices for a bag are in BagSmith. Assign a bag to Equipment, Consumables, Profession Goods, Junk, Quest Items or Reagents, or have Cleanup and Sell Junk ignore it. Right-click the Clean Up button, right-click a bag's section when Sections is set to By Bag, or click the bag's icon on its own window. BagSmith's junk selling leaves a bag alone when Sell Junk is told to ignore it, and says so. If it can't read a bag's setting, it leaves that bag's junk alone too. A bag you've just told to ignore Sell Junk, here or in the game's own bag menu, keeps its junk while the game finishes the change.\n", 1, true),
		"New: choose what goes in each bag")
	local newPart = flat:match("\nNew:\n(.-)\n\nChanged:") or ""
	local nNew, nAll = 0, 0
	for _ in ("\n" .. newPart):gmatch("\n%- ") do nNew = nNew + 1 end
	for _ in ("\n" .. top):gmatch("\n%- ") do nAll = nAll + 1 end
	local long, dash = false, false
	for line in (top .. "\n"):gmatch("(.-)\n") do
		if #line > 120 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	-- (by design since 2.0.0-beta14: one more under Changed, menus showing what kind of choice a row is: 26, twelve changed)
	-- (by design since 2.0.0-beta16: one more under New, No Tabs, and one more under Fixed, Full-Width Pinned in All: 28, thirteen new, three fixed)
	-- (by design since 2.0.0-beta17: one more under New, the restart reminder: 29 entries, fourteen new. The section also
	-- opens with a Heads up list of three lines, Shweep: "the idea is a good idea to add to our 2.0 notes", which a count
	-- of every "- " line takes in: 32 lines)
	-- (by design since 2.0.0-beta18: two more under Changed, the Sections choice All called Combined and the icon buttons for
	-- Merge Stacks and List / Icons, and a fourth Heads up line, the rename: 31 entries, fourteen changed; 35 "- " lines)
	-- (by design since 2.0.0-beta24: one more under Fixed, the pouch's retry, the beta23 re-audit's BS23-03: 32 entries, four fixed; 36 "- " lines)
	-- (by design since 2.0.0-beta26: a fifth Heads up line, the new look of tabs with names, Shweep: "the new tabs we have for icons, I want to use that with names"; 37 "- " lines)
	-- (by design since 2.0.0-beta28: two more under New, Collapsible Tabs and Hide Tabs in Travel Mode, and two more under Changed, greyed choices saying why and Tabs Remember Their Setup: 36 entries, sixteen new, sixteen changed; 41 "- " lines)
	-- (by design since 2.0.0-beta31: three more under New, TradeSkillMaster prices, price sources from other addons (BagSmith.API 1.3) and what plugins can do on Settings > Plugins: 39 entries, nineteen new; 44 "- " lines)
	-- (by design since 2.0.0-beta35, Shweep: "including your optional suggestions": two more under New, Quick Setup's Helpers step and one window at a time)
	check(nNew == 21 and nAll == 46 and not long and not dash, "twenty-one new, 39 entries in all under five Heads up lines; no long line, no dashes (" .. nNew .. ", " .. nAll .. ")")
	-- the version and the load order
	local toc = slurp("BagSmith/BagSmith.toc")
	local beta = tonumber(toc:match("## Version: 2%.0%.0%-beta(%d+)\n"))
	local final = toc:find("## Version: 2%.0%.%d+\n") ~= nil or toc:find("## Version: [3-9]%.") ~= nil or toc:find("## Version: 2%.[1-9]") ~= nil
	check((beta and beta >= 12) or final, "the TOC is at 2.0.0-beta12 or later (the exact version is pinned in tests/run.lua)")
	check(toc:find("\nCore\\Why.lua\r?\nCore\\BagSorting.lua\r?\nCore\\Junk.lua\r?\n") ~= nil, "the new file loads after the reasons it names and before the junk selling that asks it")
	for _, file in ipairs({ "BagSmith/Core/BagSorting.lua", "BagSmith/Frames/WhatsNew.lua" }) do
		local s = slurp(file)
		check(not s:find("\226\128\148") and not s:find("\226\128\147"), "no em or en dash in " .. file)
	end
	check((n.errors or 0) == 0, "no errors")
end
