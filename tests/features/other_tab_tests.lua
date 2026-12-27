-- ======== The Other tab ========
-- An optional tab of BagSmith's own that shows every item no other visible tab shows (visible kind tabs and your own
-- saved bag tabs; All, Recent, Gear Sets and Bank don't count). Off until turned on (Settings > Tabs > Bag Tabs >
-- Other Tab), then right after Junk; the bank and Global Inventory never have it. On it the bags' empty slots stay
-- away, and hiding another tab moves its items into Other.

local ITEMS = {
	{ 0, 1, { id = 7001, name = "Sturdy Boots", q = 2, count = 1, class = 4, subclass = 2, type = "Armor", sub = "Leather", price = 452, ilvl = 23, equip = "INVTYPE_FEET" } },
	{ 0, 2, { id = 858, name = "Lesser Healing Potion", q = 1, count = 3, class = 0, subclass = 1, type = "Consumable", sub = "Potion", price = 5 } },
	{ 0, 3, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 1 } },
	{ 0, 4, { id = 4234, name = "Ruined Pelt", q = 0, count = 2, class = 15, subclass = 0, type = "Miscellaneous", sub = "Junk", price = 5 } },
	{ 0, 5, { id = 17020, name = "Arcane Powder", q = 1, count = 10, class = 5, subclass = 0, type = "Reagent", sub = "Reagent", price = 25 } },
	{ 0, 6, { id = 2555, name = "Recipe: Swiftness Potion", q = 2, count = 1, class = 9, subclass = 6, type = "Recipe", sub = "Alchemy", price = 10 } },
	{ 0, 7, { id = 6948, name = "Hearthstone", q = 1, count = 1, class = 15, subclass = 0, type = "Miscellaneous", sub = "Junk", price = 0 } },
}

local function boot(profile)
	package.loaded.mock = nil
	local M = require("mock")
	M.sizes[0], M.sizes[1], M.sizes[2], M.sizes[3], M.sizes[4] = 16, 0, 0, 0, 0
	for b = 0, 4 do M.bags[b] = M.bags[b] or {} end
	for _, it in ipairs(ITEMS) do M.put(it[1], it[2], it[3]) end
	local p = { grp = "type", view = "icons", recentSection = false, emptySlots = true }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.7.4" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M
end

local function frames(M, k) for _ = 1, k or 4 do M.tick(); M.runTimers() end end
local function idx(list, v) for i, x in ipairs(list or {}) do if x == v then return i end end end
local function shownIDs(V)
	local out = {}
	for _, b in ipairs(V.used or {}) do if b.rec and b.rec.itemID and b:IsShown() then out[b.rec.itemID] = true end end
	return out
end

------------------------------------------------------------------------
-- 1. Off until turned on; on, right after Junk; never in bank or Global Inventory
------------------------------------------------------------------------
do
	local n, M = boot()
	check(n.TAB_LABEL.Other == "Other", "the tab is called Other")
	check(n.TabIcons:Default("Other") == 133641, "default icon is set for Other")
	check(idx(n.db.tabOrder, "Other") == nil and not n:OtherTabShown(), "off to start: not among the tabs at all")
	n:SetOtherTab(true)
	check(idx(n.db.tabOrder, "Other") == idx(n.db.tabOrder, "Junk") + 1 and n:OtherTabShown(),
		"turned on: right after Junk (" .. table.concat(n.db.tabOrder, ",") .. ")")
	check(idx(n.db.bankTabOrder, "Other") == nil, "the bank has no Other tab")
	check(not n.Sections:IsTabChoice("Other"), "the section editor doesn't offer Other")

	-- hidden in Bag Tabs counts as off; SetOtherTab(true) unhides it where it was
	n.db.tabOrder = { "All", "Gear", "Other", "Consumables", "TradeGoods", "Quest", "Junk", "GearSets", "Bank" }
	table.insert(n.db.hiddenTabs, "Other")
	check(not n:OtherTabShown(), "hidden in Bag Tabs: counts as off")
	n:SetOtherTab(true)
	check(n:OtherTabShown() and idx(n.db.tabOrder, "Other") == 3, "on again: shown where it was")

	n.ui.sheet = "Other"
	n:SetOtherTab(false)
	check(idx(n.db.tabOrder, "Other") == nil and n.ui.sheet == "All", "off: leaves tabOrder and window returns to All")
	check((n.errors or 0) == 0, "no errors")

	-- saved on, keeps its position after reload
	local n2 = boot({ tabOrder = { "All", "Gear", "Other", "Consumables", "TradeGoods", "Quest", "Junk", "GearSets", "Bank" } })
	check(idx(n2.db.tabOrder, "Other") == 3 and n2:OtherTabShown(), "a saved profile keeps Other where it was")

	-- a player's saved custom tab named "Other" is renamed, not lost
	local n3 = boot({ sheets = { { n = "Other", f = { text = "recipe" } } }, tabOrder = { "All", "Other", "Gear" } })
	local names = {}
	for _, sh in ipairs(n3.db.sheets) do names[#names + 1] = sh.n end
	check(names[1] == "Other (2)" and idx(n3.db.tabOrder, "Other (2)") ~= nil and not n3:OtherTabShown(),
		"a saved tab named Other becomes Other (2) (" .. table.concat(names, ",") .. ")")
end

------------------------------------------------------------------------
-- 2. What the Other tab shows (and reacts to hidden / custom tabs)
------------------------------------------------------------------------
do
	local n, M = boot()
	n:SetOtherTab(true)
	ToggleAllBags(); frames(M, 12)
	local V = n.Window.main

	V:SetSheet("Other"); frames(M, 6)
	check(V.st.sheet == "Other", "the Other tab can be picked")
	local ids = shownIDs(V)
	check(ids[17020] and ids[2555] and ids[6948], "Other shows Reagent, Recipe and Hearthstone")
	check(not ids[7001] and not ids[858] and not ids[2589] and not ids[4234],
		"Other excludes Gear, Consumables, TradeGoods and Junk while those tabs are visible")

	-- Combined mode on Other: no empty slots
	n:Set("grp", "none"); frames(M, 6)
	local empties = 0
	for _, b in ipairs(V.used or {}) do if b.rec and b.rec.empty then empties = empties + 1 end end
	check(empties == 0, "Combined on the Other tab: no empty slots (" .. empties .. ")")
	n:Set("grp", "type"); frames(M, 6)

	-- Hiding a kind tab moves its items into Other
	table.insert(n.db.hiddenTabs, "TradeGoods")
	n:Fire("SETTINGS_CHANGED", "hiddenTabs"); frames(M, 6)
	ids = shownIDs(V)
	check(ids[2589], "hiding TradeGoods moves Linen Cloth into Other")
	n.db.hiddenTabs = {}
	n:Fire("SETTINGS_CHANGED", "hiddenTabs"); frames(M, 6)
	ids = shownIDs(V)
	check(not ids[2589], "showing TradeGoods again removes Linen Cloth from Other")

	-- A visible saved custom tab pulls its matching items out of Other
	table.insert(n.db.sheets, { n = "Recipes", f = { text = "Recipe" } })
	table.insert(n.db.tabOrder, "Recipes")
	n:Fire("SETTINGS_CHANGED", "sheets"); frames(M, 6)
	ids = shownIDs(V)
	check(not ids[2555] and ids[17020], "visible saved tab matching Recipe removes Recipe from Other, keeps Reagent")

	-- Hiding that saved custom tab moves its items back into Other
	table.insert(n.db.hiddenTabs, "Recipes")
	n:Fire("SETTINGS_CHANGED", "hiddenTabs"); frames(M, 6)
	ids = shownIDs(V)
	check(ids[2555], "hiding the saved tab moves Recipe back into Other")

	-- A visible saved tab with empty filters (e.g. a renamed leftover sheet) does not empty Other
	table.insert(n.db.sheets, { n = "Other (2)", f = {} })
	table.insert(n.db.tabOrder, "Other (2)")
	n:Fire("SETTINGS_CHANGED", "sheets"); frames(M, 6)
	ids = shownIDs(V)
	check(ids[17020] and ids[2555] and ids[6948], "an empty-filter saved tab does not wipe Other")

	-- Sections:OnTab agrees Other is a bags-only tab
	check(n.Sections:OnTab(n.items[1], "Other", false) == true and n.Sections:OnTab(n.items[1], "Other", true) == false,
		"Sections:OnTab treats Other as a bag tab, not a bank tab")

	-- Switching to a profile where Other is off returns the window to All
	n.Profiles:Use("Plain"); n.Profiles:Reset(); n.Profiles:Use("Default")
	V:SetSheet("Other"); frames(M, 6)
	n.Profiles:Use("Plain"); frames(M, 6)
	check(not n:OtherTabShown() and V.st.sheet == "All", "switching to a profile without Other returns the window to All")
	n.Profiles:Use("Default"); V:SetSheet("Other"); frames(M, 6)

	-- Global Inventory does not include Other and switches to All when entered from Other
	if n.Inventory and V.SetGlobal then
		local ok = pcall(V.SetGlobal, V, true); frames(M, 6)
		if ok and n.ui.global then
			local G = n.Inventory:Settings()
			check(idx(G.tabOrder, "Other") == nil, "Global Inventory has no Other tab")
			check(V.st.sheet == "All", "entering Global Inventory from Other switches to All")
			pcall(V.SetGlobal, V, false); frames(M, 6)
		end
	end
	check((n.errors or 0) == 0, "filtering: no errors")
end

------------------------------------------------------------------------
-- 3. Settings > Tabs > Bag Tabs: Other Tab switch
------------------------------------------------------------------------
do
	local n, M = boot()
	local P = n.SettingsPanel
	P:Open("bagsheets"); M.runTimers()
	local function row(key) for _, w in ipairs(P.pools.check or {}) do if w:IsShown() and w.key == key then return w end end end
	local ot = row("__otherTab")
	check(ot and ot.text.text == "Other Tab" and ot.box:GetChecked() == false, "Other Tab is on Bag Tabs, off by default")
	ot.box:SetChecked(true); ot.box:GetScript("OnClick")(ot.box); M.runTimers()
	check(n:OtherTabShown() and idx(n.db.tabOrder, "Other") == idx(n.db.tabOrder, "Junk") + 1, "checking it adds Other after Junk")
	check(row("__otherTab").box:GetChecked() == true, "and the box shows it on")
	ot = row("__otherTab"); ot.box:SetChecked(false); ot.box:GetScript("OnClick")(ot.box); M.runTimers()
	check(not n:OtherTabShown() and idx(n.db.tabOrder, "Other") == nil, "unchecking it removes Other")

	-- Search finds Other Tab
	P:SetQuery("other tab"); M.runTimers()
	check(row("__otherTab") ~= nil, "Settings search finds Other Tab")
	P:SetQuery(""); M.runTimers()
	check((n.errors or 0) == 0, "settings: no errors")
end
