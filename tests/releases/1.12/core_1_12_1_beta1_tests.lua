-- (by design since 2.5.0-beta3, Shweep: "Rarity everywhere": BagSmith's own word for an item's quality is Rarity: the sort button, the Filters window's heading and its note, a rule's name)
-- (by design since 2.0.0-beta1) Settings was redesigned in 2.0: on Style and Windows the settings beyond the essentials
-- sit in folded More cards. This set is about those settings, not the fold, so wherever it loads the addon it reads
-- Settings with every More card open (SettingsPanel.moreOpen). The fold itself, closed by default, is tested in
-- tests/releases/2.0/core_2_0_0_beta1_tests.lua.
-- ======== 1.12.1-beta1 (Shweep, 28 Nov: "build") ========
-- The patch he asked for at 1.12.0's approval ("add these new findings into a patch for post"): the beta7 re-audit's
-- advisory and what was found beside it, in the wider reading he chose ("yes the second is the best one right?").
--   The bags and Global Inventory are one window with one header sort, and a sort chosen on one side followed to the
--   other whether or not that side had the column: the bags by Pawn gave Global Inventory "Sort: Pawn" and a list in
--   name order; by Favorite, Age, Junk or Currency, a sort with no heading for it; Global Inventory by Who gave the
--   bags "Sort: Who".
-- Now a header sort counts only in a window that has its column (ticked and able to show, or one of Global
-- Inventory's own); otherwise the window uses its configured sort and says so. The choice is kept for where it
-- belongs. A column a narrow window sets aside keeps its sort, and so does Icons view.
-- The auditor's probe (audit-global-sort-advisory.lua: 5 pass, 2 fail on 1.12.0) passes here unmodified.
-- The fixtures are the beta1 set's.

local ARROW = "|TInterface\\AddOns\\Pawn\\Textures\\UpgradeArrow:0|t"
local function arrowed(pct) return pct and (ARROW .. " " .. pct) or ARROW end
local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
local function idOf(link) return tonumber(tostring(link):match("item:(%d+)")) end

-- answers[id]: true (an upgrade), false or nil (not one), "wait" (Pawn can't say yet: nil)
local function fakePawn()
	local P = { answers = {}, pct = {}, asks = 0, amountCalls = 0, rescans = 0 }
	_G.PawnShouldItemLinkHaveUpgradeArrow = function(link)
		P.asks = P.asks + 1
		local a = P.answers[idOf(link)]
		if a == "wait" then return nil end
		return a and true or false
	end
	_G.PawnGetItemData = function(link) return { Link = link, ID = idOf(link) } end
	_G.PawnIsItemAnUpgrade = function(item, doNotRescan)
		P.amountCalls = P.amountCalls + 1
		if doNotRescan ~= true then P.rescans = P.rescans + 1 end
		if P.fail then error("Pawn is busy") end
		return P.pct[item.ID]
	end
	_G.PawnBigUpgradeThreshold = 100
	_G.PawnCommon = { ShowBagUpgradeAdvisor = true }
	-- 9802: an upgrade for two scales, 15.4% and 31%; 9804: nothing in the slot (Pawn's huge number); 9805: a higher
	-- item level only (no list at all); 9806: under half a percent
	P.answers[9802], P.answers[9804], P.answers[9805], P.answers[9806] = true, true, true, true
	P.pct[9802] = { { ScaleName = "a", LocalizedScaleName = "A", PercentUpgrade = 0.154 }, { ScaleName = "b", LocalizedScaleName = "B", PercentUpgrade = 0.31 } }
	P.pct[9804] = { { ScaleName = "a", PercentUpgrade = 100 } }
	P.pct[9806] = { { ScaleName = "a", PercentUpgrade = 0.004 } }
	return P
end
local function noPawn()
	_G.PawnShouldItemLinkHaveUpgradeArrow, _G.PawnGetItemData, _G.PawnIsItemAnUpgrade, _G.PawnBigUpgradeThreshold, _G.PawnCommon = nil, nil, nil, nil, nil
end

local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 9801, name = "Old Belt", q = 1, class = 4, subclass = 1, price = 5, equip = "INVTYPE_WAIST" })
	M.put(0, 2, { id = 9802, name = "Better Belt", q = 2, class = 4, subclass = 1, price = 50, equip = "INVTYPE_WAIST" })
	M.put(0, 3, { id = 9804, name = "First Ring", q = 2, class = 4, subclass = 0, price = 50, equip = "INVTYPE_FINGER" })
	M.put(0, 4, { id = 9805, name = "Level Only", q = 2, class = 4, subclass = 1, price = 50, equip = "INVTYPE_LEGS" })
	M.put(0, 5, { id = 9806, name = "Slight Gloves", q = 2, class = 4, subclass = 1, price = 50, equip = "INVTYPE_HAND" })
	M.put(0, 6, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	if o.bag1 then M.put(1, 1, { id = 9807, name = "Spare Boots", q = 1, class = 4, subclass = 1, price = 5, equip = "INVTYPE_FEET" }) end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = o.db and { version = 2, chars = {}, cache = {}, profiles = { Default = o.db } } or nil
	local n = M.loadAddon("BagSmith")
	if n.SettingsPanel then n.SettingsPanel.moreOpen = setmetatable({}, { __index = function() return true end }) end   -- (by design since 2.0.0-beta1: every More card open; the note at the top of this file)
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local main
	if not o.closed then
		ToggleAllBags(); M.runTimers()
		main = n.Window.main
		main.RowWidth = function() return o.width or 900 end   -- wide enough for every column, unless a case says otherwise
		n:RefreshViews(true); M.runTimers()
	end
	return n, M, main
end
local function row(v, id) for _, b in ipairs(v.used or {}) do if b:IsShown() and b.rec and b.filled and b.rec.itemID == id then return b end end end
local function cell(v, id, field) local b = row(v, id); local fs = b and b[field or "colX_pawn"]; return fs and fs.text or nil, fs end
local function keys(v) local t = {}; for _, c in ipairs((v:ColumnPlan())) do t[#t + 1] = c.key end; return table.concat(t, ",") end
local function col(v, key) for _, c in ipairs((v:ColumnPlan())) do if c.key == key then return c end end end
local function names(v) local t = {}; for _, b in ipairs(v.used or {}) do if b:IsShown() and b.rec and b.filled then t[#t + 1] = b.rec.name end end; return table.concat(t, " | ") end
local function tick(n, M, key, on, list)
	list = list or n.db.cols
	local i = n.IndexOf(list, key)
	if on and not i then table.insert(list, key) elseif not on and i then table.remove(list, i) end
	n:Fire("SETTINGS_CHANGED", "cols"); n:RefreshViews(true); M.runTimers()
end

local function settle(M) for _ = 1, 7 do M.runTimers() end end
local function label(v) return tostring(v.btnSort.label.text) end
local function lit(v) return v.btnSort.active and true or false end
local function click(M, v, key) local h = v.headerLabels[key]; h:GetScript("OnClick")(h); settle(M) end
local function sortButton(M, v) v.btnSort:GetScript("OnClick")(v.btnSort); settle(M) end
local function start()
	local P = fakePawn()
	local n, M, V = boot()
	n:Set("view", "list"); n:Set("grp", "none"); n:Set("sort", "quality")
	tick(n, M, "pawn", true); settle(M)
	n.Inventory:Settings().sort = "quality"
	return n, M, V, P
end
local QUALITY = "Better Belt | First Ring | Level Only | Slight Gloves | Linen Cloth | Old Belt"

------------------------------------------------------------------------
-- 1. The bags' sort by a column Global Inventory doesn't have
------------------------------------------------------------------------
do
	local n, M, V = start()
	check(keys(V) == "c,n,pawn,t,bd,v,w,age,fv,cc,jk" and names(V) == QUALITY and label(V) == "Sort: Rarity" and not lit(V), "(the bags as they start: by quality, no header sort)")
	V:SetGlobal(true); settle(M)
	local globalQuality = names(V)
	check(keys(V) == "c,n,who,w,v,t,bd" and label(V) == "Sort: Rarity" and not lit(V), "(Global Inventory as it starts: its own columns, by quality)")
	V:SetGlobal(false); settle(M)
	-- Pawn's: the auditor's case
	click(M, V, "pawn")
	check(label(V) == "Sort: Upgrade" and lit(V) and names(V):find("^Better Belt | Slight Gloves") ~= nil, "the bags sorted by Pawn's heading: " .. names(V))   -- (by design since 2.2.0-beta1: the column is Upgrade now, from whichever upgrade addon is in use; its key stays pawn)
	V:SetGlobal(true); settle(M)
	check(not col(V, "pawn") and not V:OffersColumn("pawn") and n:ActiveColSort(V.st, V) == nil, "Global Inventory has no Pawn column, so the bags' sort by it is not in use there")
	check(label(V) == "Sort: Rarity" and not lit(V), "its Sort button names its own sort and is not lit: " .. label(V))
	check(names(V) == globalQuality, "and its list is in that order, not by name: " .. names(V))
	check(V.st.colSort and V.st.colSort.key == "pawn" and V.st.colSort.dir == "desc", "the bags' choice is kept")
	V:SetGlobal(false); settle(M)
	check(label(V) == "Sort: Upgrade" and lit(V) and V.headerLabels.pawn:IsShown() and names(V):find("^Better Belt | Slight Gloves") ~= nil, "back in the bags: sorted by Pawn as they were left")   -- (by design since 2.2.0-beta1: the column is Upgrade now, from whichever upgrade addon is in use; its key stays pawn)
	-- BagSmith's own columns that Global Inventory never shows
	for _, c in ipairs({ { "fv", "Favorite" }, { "age", "Age" }, { "jk", "Junk" }, { "cc", "Currency" } }) do
		V.st.colSort = nil
		click(M, V, c[1])
		local inBags = label(V)
		V:SetGlobal(true); settle(M)
		check(inBags == "Sort: " .. c[2] and label(V) == "Sort: Rarity" and not lit(V) and names(V) == globalQuality and V.st.colSort.key == c[1],
			c[2] .. ": named on the bags' button, not on Global Inventory's, which keeps its own order")
		V:SetGlobal(false); settle(M)
		check(label(V) == "Sort: " .. c[2] and lit(V), c[2] .. ": back in the bags, still the sort")
	end
	-- one Global Inventory can show, but has unticked: Slot
	V.st.colSort = nil
	tick(n, M, "sl", true); settle(M)
	click(M, V, "sl")
	V:SetGlobal(true); settle(M)
	local G = n.Inventory:Settings()
	check(not n.IndexOf(G.cols, "sl") and not col(V, "sl") and label(V) == "Sort: Rarity" and not lit(V) and names(V) == globalQuality, "Slot, unticked in Global Inv Columns: the bags' sort by it is not in use there")
	table.insert(G.cols, "sl"); n:RefreshViews(true); settle(M)
	check(col(V, "sl") ~= nil and label(V) == "Sort: Slot" and lit(V), "ticked there, the column shows and the sort is in use: " .. label(V))
	table.remove(G.cols, n.IndexOf(G.cols, "sl")); n:RefreshViews(true); settle(M)
	check(label(V) == "Sort: Rarity" and not lit(V), "unticked again, it steps aside again")
	V:SetGlobal(false); settle(M)
	-- a column both sides show carries over, as it always has
	V.st.colSort = nil
	click(M, V, "c")
	V:SetGlobal(true); settle(M)
	check(label(V) == "Sort: Qty" and lit(V) and col(V, "c") ~= nil and names(V):find("^Linen Cloth") ~= nil, "(a sort by a column both have, Qty, is in use on both sides as before: " .. names(V):sub(1, 40) .. ")")
	V:SetGlobal(false); settle(M)
	check((n.errors or 0) == 0, "no errors")
	noPawn()
end

------------------------------------------------------------------------
-- 2. The other way round: Global Inventory's sort by a column the bags don't have
------------------------------------------------------------------------
do
	local n, M, V = start()
	V:SetGlobal(true); settle(M)
	click(M, V, "who")
	check(label(V) == "Sort: Who" and lit(V) and V.st.colSort.global == true, "Global Inventory sorted by Who's heading")
	V:SetGlobal(false); settle(M)
	check(not col(V, "who") and not V:OffersColumn("who") and label(V) == "Sort: Rarity" and not lit(V) and names(V) == QUALITY, "the bags have no Who column: their button names their own sort, not lit, the list in that order: " .. label(V))
	check(V.st.colSort and V.st.colSort.key == "who", "Global Inventory's choice is kept")
	V:SetGlobal(true); settle(M)
	check(label(V) == "Sort: Who" and lit(V), "and is in use again when it shows")
	V:SetGlobal(false); settle(M)
	check((n.errors or 0) == 0, "no errors")
	noPawn()
end

------------------------------------------------------------------------
-- 3. The Sort button leaves the other side's choice alone
------------------------------------------------------------------------
do
	local n, M, V = start()
	local G = n.Inventory:Settings()
	click(M, V, "pawn")
	check(V.st.colSort.global == nil, "(a heading clicked in the bags is the bags' choice)")
	V:SetGlobal(true); settle(M)
	sortButton(M, V)
	check(G.sort == "name" and label(V) == "Sort: Name" and n.db.sort == "quality", "the Sort button in Global Inventory changes Global Inventory's own sort: " .. label(V))
	check(V.st.colSort and V.st.colSort.key == "pawn", "and does not let go of the bags' sort by Pawn")
	V:SetGlobal(false); settle(M)
	check(label(V) == "Sort: Upgrade" and lit(V) and names(V):find("^Better Belt | Slight Gloves") ~= nil, "back in the bags: by Pawn still")   -- (by design since 2.2.0-beta1: the column is Upgrade now, from whichever upgrade addon is in use; its key stays pawn)
	-- the same from the bags, for Global Inventory's
	V.st.colSort = nil
	G.sort = "quality"
	V:SetGlobal(true); settle(M)
	click(M, V, "who")
	V:SetGlobal(false); settle(M)
	sortButton(M, V)
	check(n.db.sort == "name" and label(V) == "Sort: Name" and V.st.colSort and V.st.colSort.key == "who", "the Sort button in the bags changes the bags' sort and leaves Global Inventory's by Who")
	V:SetGlobal(true); settle(M)
	check(label(V) == "Sort: Who" and lit(V), "back in Global Inventory: by Who still")
	-- controls: a header sort in use is let go of, wherever it was chosen; so is this side's own that has stepped aside
	V.st.colSort = nil
	V:SetGlobal(false); settle(M)
	n:Set("sort", "quality"); settle(M)
	click(M, V, "c")
	V:SetGlobal(true); settle(M)
	check(label(V) == "Sort: Qty" and lit(V), "(the bags' sort by Qty, in use in Global Inventory)")
	sortButton(M, V)
	check(V.st.colSort == nil and not lit(V), "(the Sort button lets go of a header sort that is in use, as always)")
	V:SetGlobal(false); settle(M)
	click(M, V, "t")
	tick(n, M, "t", false); settle(M)
	check(V.st.colSort and V.st.colSort.key == "t" and not lit(V), "(the bags' own sort by Type, its column unticked: stepped aside)")
	sortButton(M, V)
	check(V.st.colSort == nil, "(the Sort button lets go of this side's own choice that has stepped aside, as it does for Pawn's with its advisor off)")
	check((n.errors or 0) == 0, "no errors")
	noPawn()
end

------------------------------------------------------------------------
-- 4. In one window: unticking the column a list is sorted by, in the bags and in the bank
------------------------------------------------------------------------
do
	local n, M, V = start()
	click(M, V, "t")
	local byType = names(V)
	check(label(V) == "Sort: Type" and lit(V) and byType ~= QUALITY, "(the bags sorted by Type's heading: " .. byType .. ")")
	tick(n, M, "t", false); settle(M)
	check(not col(V, "t") and label(V) == "Sort: Rarity" and not lit(V) and names(V) == QUALITY, "Type unticked in Bag Columns: the list is back on its usual sort and the button says so: " .. label(V))
	check(V.st.colSort and V.st.colSort.key == "t", "the choice is kept")
	tick(n, M, "t", true); settle(M)
	check(label(V) == "Sort: Type" and lit(V) and names(V) == byType, "ticked again: sorted by Type again")
	-- the bank has its own columns and its own sort
	n:Set("bankView", "list"); n:Set("bankGrp", "none"); n:Set("bankSort", "quality")
	M.bags[-1] = {}; M.sizes[-1] = 48
	M.put(-1, 1, { id = 9857, name = "Rare Unrated", q = 3, class = 4, subclass = 1, price = 50, equip = "INVTYPE_HEAD" })
	M.put(-1, 2, { id = 2589, name = "Linen Cloth", q = 1, count = 9, class = 7, subclass = 5, price = 13 })
	M.fire("BANKFRAME_OPENED"); settle(M)
	local B = n.Window.bank
	B.RowWidth = function() return 900 end
	n:RefreshViews(true); settle(M)
	check(names(B) == "Rare Unrated | Linen Cloth" and label(B) == "Sort: Rarity", "(the bank by quality)")
	click(M, B, "c")
	check(label(B) == "Sort: Qty" and lit(B) and names(B) == "Linen Cloth | Rare Unrated", "(the bank sorted by Qty's heading)")
	check(label(V) == "Sort: Type" and lit(V), "(the bags' sort is its own)")
	tick(n, M, "c", false, n.db.bankCols); settle(M)
	check(label(B) == "Sort: Rarity" and not lit(B) and names(B) == "Rare Unrated | Linen Cloth" and B.st.colSort.key == "c", "Qty unticked in Bank Columns: the bank is back on its usual sort, the choice kept")
	check(n.IndexOf(n.db.cols, "c") and label(V) == "Sort: Type", "(Bag Columns still has Qty, and the bags are untouched)")
	tick(n, M, "c", true, n.db.bankCols); settle(M)
	check(label(B) == "Sort: Qty" and lit(B) and names(B) == "Linen Cloth | Rare Unrated", "ticked again: by Qty again")
	check((n.errors or 0) == 0, "no errors")
	noPawn()
end

------------------------------------------------------------------------
-- 5. What does not step aside: a column a narrow window sets aside, and Icons view
------------------------------------------------------------------------
do
	local n, M, V = start()
	click(M, V, "t")
	local byType = names(V)
	V.RowWidth = function() return 430 end
	n:RefreshViews(true); settle(M)
	check(keys(V) == "c,n,pawn,bd,v,w,fv,cc,jk" and not col(V, "t"), "(at 430 px the window sets Type and Age aside for room: " .. keys(V) .. ")")
	check(V:OffersColumn("t") and n:ActiveColSort(V.st, V) == V.st.colSort and label(V) == "Sort: Type" and lit(V) and names(V) == byType, "a column set aside for room is still the window's: sorted by Type, and the button says so")
	V.RowWidth = function() return 900 end
	n:RefreshViews(true); settle(M)
	n:Set("view", "icons"); settle(M)
	check(n:ActiveColSort(V.st, V) == V.st.colSort and label(V) == "Sort: Type" and lit(V), "Icons view draws no columns and keeps a header sort chosen in List view, as before")
	n:Set("view", "list"); settle(M)
	-- the plan is the one 1.12.0 made, and what a window has is the plan before anything is set aside
	check(table.concat(V:OfferedColumns(), ",") == "c,n,pawn,t,bd,v,w,age,fv,cc,jk" and keys(V) == "c,n,pawn,t,bd,v,w,age,fv,cc,jk", "the bags' columns, as 1.12.0 planned them")
	V:SetGlobal(true); settle(M)
	check(table.concat(V:OfferedColumns(), ",") == "c,n,who,w,v,t,bd" and keys(V) == "c,n,who,w,v,t,bd", "Global Inventory's, as 1.12.0 planned them")
	V:SetGlobal(false); settle(M)
	check(table.concat(V:OfferedColumns({ "n", "c" }), ",") == "n,c", "(a small window's two columns pass through)")
	V.big = false; V.RowWidth = function() return 300 end
	check(keys(V) == "n,c", "(and its plan is those two, as before: " .. keys(V) .. ")")
	V.big = true; V.RowWidth = function() return 900 end
	n:RefreshViews(true); settle(M)
	-- Icons view with Sort: Off and empty slots shown: the grid follows the bags only while no header sort is in use,
	-- and one whose column is unticked is not in use
	n:Set("sort", "off"); n:Set("emptySlots", true)
	click(M, V, "t")
	M.bags[0][3] = nil; M.fire("BAG_UPDATE", 0); M.fire("BAG_UPDATE_DELAYED"); settle(M)
	n:Set("view", "icons"); settle(M)
	local function cells() local t = {}; for _, b in ipairs(V.used or {}) do if b:IsShown() and b.rec then t[#t + 1] = b.rec.empty and "-" or b.rec.name end end; return table.concat(t, " | ") end
	check(n:ActiveColSort(V.st, V) ~= nil and not cells():find("^Old Belt | Better Belt | %- | Level Only"), "(Icons view sorted by Type: the emptied slot is not in the middle: " .. cells():sub(1, 70) .. ")")
	tick(n, M, "t", false); settle(M)
	check(n:ActiveColSort(V.st, V) == nil and cells():find("^Old Belt | Better Belt | %- | Level Only | Slight Gloves | Linen Cloth") ~= nil, "Type unticked and Sort: Off: the grid follows the bags, the emptied slot where it really is: " .. cells():sub(1, 80))
	tick(n, M, "t", true); n:Set("view", "list"); n:Set("sort", "quality"); settle(M)
	-- asked without a window, only the first rule applies (1.12.0-beta7's)
	V.st.colSort = { key = "who", dir = "asc" }
	check(n:ActiveColSort(V.st) == V.st.colSort and n:ActiveColSort(V.st, V) == nil, "(asked without a window, a sort is not judged by any window's columns)")
	V.st.colSort = nil
	check((n.errors or 0) == 0, "no errors")
	noPawn()
end

------------------------------------------------------------------------
-- 6. The changelog, the What's New update and the version
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	local top = ("\n" .. log):match("\n## 1%.12%.1\n(.-)\n## 1%.12%.0\n")
	check(top ~= nil, "the changelog has 1.12.1, above 1.12.0")
	top = top or ""
	local flat = top:gsub("\n  ", " ")
	check(flat:find("\n- Global Inventory borrowed your bags' sort even when it has no such column. With your bags sorted by Pawn it said Sort: Pawn and listed everything by name; sorted by Favorite, Age, Junk or Currency, it was sorted that way with no heading to show it. It now uses its own sort, and your bags are sorted as you left them when you switch back.\n", 1, true),
		"Fixed: Global Inventory borrowing the bags' sort")
	check(flat:find("\n- The same the other way round: sorting Global Inventory by Who put Sort: Who on your bags' Sort button.\n", 1, true), "Fixed: the other way round")
	check((flat .. "\n"):find("\n- Untick a column you had sorted by (Settings > Bag Columns, Bank Columns or Global Inv Columns) and the list goes back to your usual sort, with the Sort button saying so. Tick the column again and its sort returns.\n", 1, true),
		"Changed: unticking the column a list is sorted by")
	local a, b = top:find("^\nFixed:\n"), top:find("\n\nChanged:\n")
	local entries, long, dash = 0, false, false
	for _ in ("\n" .. top):gmatch("\n%- ") do entries = entries + 1 end
	for line in (top .. "\n"):gmatch("(.-)\n") do
		if #line > 120 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	check(a and b and a < b and entries == 3 and not long and not dash, "Fixed, then Changed: three entries, no long line, no dashes")
	-- the page names the entry uses are the ones Settings shows
	local sp = dofile("tests/plainwords.lua")(slurp("BagSmith/Frames/SettingsPanel.lua"))
	check(sp:find('{ "bagcols", "Bag Columns", "columns" }', 1, true) and sp:find('{ "bankcols", "Bank Columns", "columns" }', 1, true) and sp:find('{ "globalcols", "Global Inv Columns", "columns" }', 1, true),
		"Bag Columns, Bank Columns and Global Inv Columns are the names of the Settings pages")
end
do
	local function wn(seen, version)
		package.loaded.mock = nil
		local M = require("mock")
		M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
		_G.BagSmithCharDB = { version = 1, firstSeen = {} }
		_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = seen }
		_G.BagSmithWhatsNew = nil
		local n = M.loadAddon("BagSmith")
		if n.SettingsPanel then n.SettingsPanel.moreOpen = setmetatable({}, { __index = function() return true end }) end   -- (by design since 2.0.0-beta1: every More card open; the note at the top of this file)
		n.version = version
		M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
		return n, M
	end
	local n, M = wn("1.12.0", "1.12.1-beta1")
	local WN = n.WhatsNew
	local e, at = (function() for i, x in ipairs(WN.ENTRIES) do if x.v == "1.12.1" then return x, i end end return { items = {} }, 0 end)()   -- (by design since 2.0.0-beta11: one more place down, after the 2.0 card on top of What's New; under the version this set runs as, newer cards are left out, so it is still the first one shown)   -- (by design since 2.1.0-beta1: one more place down, after the 2.1 card on top of What's New)   -- (by design since 2.2.0-beta1: one more place down, after the 2.2 card on top of What's New)   -- (by design since 2.3.0-beta1: the 2.3 card on top; the entry found by its version, not its place)
	check(e.v == "1.12.1" and e.heading == "BagSmith 1.12.1" and #e.items == 2 and not e.opens and (WN.ENTRIES[at + 1] or {}).v == "1.12.0", "What's New: 1.12.1's entry is first, two bullets, an ordinary update above the 1.12 card")   -- (by design since 2.0.0-beta11: one more place down, after the 2.0 card on top of What's New)   -- (by design since 2.1.0-beta1: one more place down, after the 2.1 card on top of What's New)   -- (by design since 2.2.0-beta1: one more place down, after the 2.2 card on top of What's New)   -- (by design since 2.3.0-beta1: the 2.3 card on top; the 1.12 card right under 1.12.1's, wherever it now stands)
	check(plain(e.items[1]) == "Sorting Stays Where You Chose It: Global Inventory no longer borrows a sort from your bags for a column it doesn't have, such as Pawn or Favorite, and your bags no longer borrow one from it. Each uses its own sort, and yours is still there when you switch back.", "its first bullet")
	check(plain(e.items[2]) == "Unticked Columns: untick a column you had sorted by and the list goes back to your usual sort. Tick it again and its sort returns.", "its second bullet")
	local lead, dash = true, false
	for _, item in ipairs(e.items) do
		if not item:find("^|cfffac775[^|]+:|r ") then lead = false end
		if item:find("\226\128\148") or item:find("\226\128\147") then dash = true end
	end
	check(lead and not dash, "each bullet leads with what it is about, in the accent; no dashes")
	check(#WN:UnseenReleases() == 0 and not WN:UnseenOpener() and not WN:Pending(), "coming from 1.12.0: the card does not open by itself for this update")
	ToggleAllBags(); M.runTimers(); M.runTimers()
	check(n.Window:IsShown() and not (BagSmithWhatsNew and BagSmithWhatsNew:IsShown()), "opening the bags: no card")
	local n2 = wn("1.11.0", "1.12.1-beta1")
	local unseen = n2.WhatsNew:UnseenReleases()
	check(#unseen == 1 and unseen[1].v == "1.12.0" and n2.WhatsNew:Pending(), "coming from 1.11.0: the 1.12 card is still what opens")
	check(n.SettingsPanel.NEW.release ~= "1.12" and not (n.SettingsPanel.NEW.added and n.SettingsPanel.NEW.added["1.12.1"]), "Settings: the patch adds no setting, so nothing is tagged NEW for it")   -- (by design since 2.0.0-beta11: Settings' NEW list is 2.0's, it was 1.11's; it has nothing added for 1.12.1 either)   -- (by design since 2.1.0-beta1: the list is 2.1's now)   -- (by design since 2.2.0-beta1: each release's NEW list replaces the last; it is 2.2's now)   -- (by design since 2.3.0-beta1: each release's NEW list replaces the last; it is 2.4's now)   -- (by design since 2.4.0-beta1: each release's NEW list replaces the last; it is 2.4's now)   -- (by design since 2.5.0-beta18: each release's NEW list replaces the last; it is 2.5's now, Teozard's two settings)   -- (by design since 2.7.1-beta2: the list is a later release's now, 2.7's; written as "no longer this release's" so the next release's list needs no change here)
	local toc = slurp("BagSmith/BagSmith.toc")
	-- (by design since 1.12.2 too: the hotfix moved the version on from 1.12.1 on its own line of releases, and widened
	-- this check the same way there; it read toc:find("\n## Version: 1%.12%.1"))
	check((function(t) local a, b, c = t:match("\n## Version: (%d+)%.(%d+)%.(%d+)"); a, b, c = tonumber(a) or 0, tonumber(b) or 0, tonumber(c) or 0; return a > 1 or (a == 1 and (b > 12 or (b == 12 and c >= 1))) end)(toc), "the TOC version is 1.12.1's or later (the exact one is pinned in tests/run.lua)")   -- (by design since 2.0.0-beta1: the TOC has moved on to 2.0.0)
	check(not toc:find("X%-BagSmith%-Dev"), "no development marker in the TOC")
	check((n.errors or 0) == 0 and (n2.errors or 0) == 0, "no errors")
end
