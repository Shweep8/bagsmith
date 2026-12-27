-- ======== The Recent tab (issue #35) ========
-- A tab of BagSmith's own that shows what the Recent section lists, laid out with the window's Sections. Off until
-- turned on (Settings > Dynamic Sections > Recent Tab), then right after All; the bank never has it, and Global
-- Inventory and another character's bags don't show it. On it the pinned Recent section and the bags' empty slots stay away, and its
-- right-click menu offers Clear Recent.

local ITEMS = {
	{ 0, 1, { id = 7001, name = "Sturdy Boots", q = 2, count = 1, class = 4, subclass = 2, type = "Armor", sub = "Leather", price = 452, ilvl = 23, equip = "INVTYPE_FEET" } },
	{ 0, 2, { id = 858, name = "Lesser Healing Potion", q = 1, count = 3, class = 0, subclass = 1, price = 5 } },
	{ 0, 3, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 1 } },
}
local function boot(profile)
	package.loaded.mock = nil
	local M = require("mock")
	M.sizes[0], M.sizes[1], M.sizes[2], M.sizes[3], M.sizes[4] = 16, 0, 0, 0, 0
	for b = 0, 4 do M.bags[b] = M.bags[b] or {} end
	for _, it in ipairs(ITEMS) do M.put(it[1], it[2], it[3]) end
	local p = { grp = "type", view = "icons", recentSection = true, emptySlots = true }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.3.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M
end
local function frames(M, k) for _ = 1, k or 4 do M.tick(); M.runTimers() end end
local function idx(list, v) for i, x in ipairs(list or {}) do if x == v then return i end end end
local function lanes(V) return "," .. table.concat(V.laneIds or {}, ",") .. "," end
local function shownIDs(V)
	local out = {}
	for _, b in ipairs(V.used or {}) do if b.rec and b.rec.itemID and b:IsShown() then out[b.rec.itemID] = true end end
	return out
end

------------------------------------------------------------------------
-- 1. Off until turned on; on, right after All; the bank never has it
------------------------------------------------------------------------
do
	local n, M = boot()
	check(n.TAB_LABEL.Recent == "Recent", "the tab is called Recent")
	check(idx(n.db.tabOrder, "Recent") == nil and not n:RecentTabShown(), "off to start: not among the tabs at all")
	n:SetRecentTab(true)
	check(idx(n.db.tabOrder, "Recent") == idx(n.db.tabOrder, "All") + 1 and n:RecentTabShown(), "turned on: right after All (" .. table.concat(n.db.tabOrder, ",") .. ")")
	check(idx(n.db.bankTabOrder, "Recent") == nil, "the bank has no Recent tab")
	-- hidden in Bag Tabs, it counts as off; Recent Tab turns it on again where it was
	n.db.tabOrder = { "Gear", "All", "Recent", "Consumables", "TradeGoods", "Quest", "Junk", "GearSets", "Bank" }
	table.insert(n.db.hiddenTabs, "Recent")
	check(not n:RecentTabShown(), "hidden in Bag Tabs: off")
	n:SetRecentTab(true)
	check(n:RecentTabShown() and idx(n.db.tabOrder, "Recent") == 3, "on again: shown where it was")
	n.ui.sheet = "Recent"
	n:SetRecentTab(false)
	check(idx(n.db.tabOrder, "Recent") == nil and n.ui.sheet == "All", "off: it leaves the tabs, and the window goes to All")
	check((n.errors or 0) == 0, "no errors")
	-- saved on, it stays where it was after a /reload
	local n2 = boot({ tabOrder = { "All", "Gear", "Recent", "Consumables", "TradeGoods", "Quest", "Junk", "GearSets", "Bank" } })
	check(idx(n2.db.tabOrder, "Recent") == 3 and n2:RecentTabShown(), "a saved profile keeps it where it was")
	-- a tab a player saved as "Recent" is renamed, not lost
	local n3 = boot({ sheets = { { n = "Recent", f = {} } }, tabOrder = { "All", "Recent", "Gear" } })
	local names = {}
	for _, sh in ipairs(n3.db.sheets) do names[#names + 1] = sh.n end
	check(names[1] == "Recent (2)" and idx(n3.db.tabOrder, "Recent (2)") ~= nil and not n3:RecentTabShown(), "a saved tab named Recent becomes Recent (2) (" .. table.concat(names, ",") .. ")")
end

------------------------------------------------------------------------
-- 2. What the tab shows
------------------------------------------------------------------------
do
	local n, M = boot()
	n:SetRecentTab(true)
	ToggleAllBags(); frames(M, 12)
	local V = n.Window.main
	-- the boots came in this session; the rest were there before it
	local now = time()
	n.cdb.recentSince = now - 100
	for _, it in ipairs(ITEMS) do n.cdb.firstSeen[M.bags[it[1]][it[2]].guid] = now - 1000 end
	n.cdb.firstSeen[M.bags[0][1].guid] = now - 10
	n:Scan(); n:RefreshViews(true); frames(M, 6)
	check(lanes(V):find(",~recent,", 1, true) ~= nil, "All: the pinned Recent section shows, as before (" .. lanes(V) .. ")")

	V:SetSheet("Recent"); frames(M, 6)
	check(V.st.sheet == "Recent", "the Recent tab can be picked")
	local ids = shownIDs(V)
	check(ids[7001] and not ids[858] and not ids[2589], "Recent shows only what came in this session")
	check(V.noteTotal == 1 and (V.noteText or "") == "", "Recent total counts only recent items, no bogus '1 of 3 shown' (" .. tostring(V.noteText) .. ")")
	V.st.filters.text = "nomatch"; V:Refresh(true); frames(M, 4)
	check(V.noteTotal == 1 and V.noteText == "0 of 1 shown", "searching on Recent compares against recent count (" .. tostring(V.noteText) .. ")")
	V.st.filters.text = ""; V:Refresh(true); frames(M, 4)
	check(not lanes(V):find(",~recent,", 1, true), "no pinned Recent section on the Recent tab (" .. lanes(V) .. ")")
	check(lanes(V):find(",Gear,", 1, true) ~= nil, "Recent is laid out by section, with the window's Sections (" .. lanes(V) .. ")")
	n:Set("grp", "none"); frames(M, 6)
	local empties = 0
	for _, b in ipairs(V.used or {}) do if b.rec and b.rec.empty then empties = empties + 1 end end
	check(empties == 0, "Combined on the Recent tab: no empty slots (" .. empties .. ")")
	n:Set("grp", "type"); frames(M, 6)

	-- Clear Recent from the tab's right-click menu
	local seen
	local real = n.ShowMenu
	n.ShowMenu = function(items) seen = items end
	V:TabMenu({ sheet = "Recent" })
	n.ShowMenu = real
	local clear
	for _, it in ipairs(seen or {}) do if it.text == "Clear Recent" then clear = it end end
	check(clear ~= nil, "the Recent tab's menu offers Clear Recent")
	if clear then clear.onClick(); frames(M, 6) end
	check(not shownIDs(V)[7001], "after Clear Recent the tab is empty")
	seen = nil; n.ShowMenu = function(items) seen = items end
	V:TabMenu({ sheet = "Gear" }); n.ShowMenu = real
	local other = false
	for _, it in ipairs(seen or {}) do if it.text == "Clear Recent" then other = true end end
	check(not other, "other tabs' menus don't offer it")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. Settings > Dynamic Sections: Recent Tab, right under Recent Items
------------------------------------------------------------------------
do
	local n, M = boot({ recentSection = false })
	local P = n.SettingsPanel
	P:Open("dynamic"); M.runTimers()
	local function row(key) for _, w in ipairs(P.pools.check or {}) do if w:IsShown() and w.key == key then return w end end end
	local function moreShown(title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return true end end return false end
	local rt = row("__recentTab")
	check(rt and rt.text.text == "Recent Tab" and rt.box:GetChecked() == false, "Recent Tab is on the page, off")
	check(not moreShown("Recent Items Options"), "with Recent Items and the tab off, Recent Items Options isn't shown")
	rt.box:SetChecked(true); rt.box:GetScript("OnClick")(rt.box); M.runTimers()
	check(n:RecentTabShown() and idx(n.db.tabOrder, "Recent") == 2, "ticking it adds the tab after All")
	check(row("__recentTab").box:GetChecked() == true, "and the box shows it on")
	check(moreShown("Recent Items Options"), "with the tab on, Recent Items Options is shown: its choices apply to the tab")
	rt = row("__recentTab"); rt.box:SetChecked(false); rt.box:GetScript("OnClick")(rt.box); M.runTimers()
	check(not n:RecentTabShown() and idx(n.db.tabOrder, "Recent") == nil, "unticking it takes the tab away")
	check((n.errors or 0) == 0, "settings: no errors")
end
