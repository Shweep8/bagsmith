-- ======== All Tab Shows Combined (issue #35) ========
-- With the setting on and the window set to By Section, the All tab lays out as Combined (one grid, no category
-- sections) while the other tabs keep their sections. By Bag, Global Inventory and the setting off are left alone.

local ITEMS = {
	{ 0, 1, { id = 7001, name = "Sturdy Boots", q = 2, count = 1, class = 4, subclass = 2, type = "Armor", sub = "Leather", price = 452, ilvl = 23, equip = "INVTYPE_FEET" } },
	{ 0, 2, { id = 858, name = "Lesser Healing Potion", q = 1, count = 3, class = 0, subclass = 1, price = 5 } },
	{ 0, 3, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 1 } },
	{ 0, 4, { id = 2996, name = "Bolt of Linen Cloth", q = 1, count = 2, class = 7, subclass = 5, price = 4 } },
}
local function boot(profile)
	package.loaded.mock = nil
	local M = require("mock")
	M.sizes[0], M.sizes[1], M.sizes[2], M.sizes[3], M.sizes[4] = 16, 0, 0, 0, 0
	for b = 0, 4 do M.bags[b] = M.bags[b] or {} end
	for _, it in ipairs(ITEMS) do M.put(it[1], it[2], it[3]) end
	local p = { grp = "type", view = "icons", recentSection = false }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.3.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M
end
local function frames(M, k) for _ = 1, k or 4 do M.tick(); M.runTimers() end end
local function lanes(V)
	local out = {}
	for _, id in ipairs(V.laneIds or {}) do out[#out + 1] = id end
	return table.concat(out, ",")
end
local function has(list, id) return (","..list..","):find(","..id..",", 1, true) ~= nil end

local n, M = boot()
ToggleAllBags(); frames(M, 12)
local V = n.Window.main
check(V and V:IsShown(), "the bags window opens")

-- off (the default): All is by section, as before
check(n.db.allCombined == false, "All Tab Shows Combined is off by default")
check(V:Pref("grp") == "type", "off: All asks By Section")
local off = lanes(V)
check(has(off, "Gear") and has(off, "TradeGoods"), "off: All shows its sections (" .. off .. ")")

-- on: All is one grid
n:Set("allCombined", true); n:RefreshViews(true); frames(M, 6)
check(V:Pref("grp") == "none", "on: All lays out as Combined")
check(n.db.grp == "type", "on: the window's own Sections choice is not changed")
local on = lanes(V)
check(not has(on, "Gear") and not has(on, "TradeGoods"), "on: no category sections on All (" .. on .. ")")
check(V.used and #V.used >= #ITEMS, "on: every item still shows on All (" .. (V.used and #V.used or 0) .. ")")

-- the other tabs keep their sections
V:SetSheet("TradeGoods"); frames(M, 6)
check(V:Pref("grp") == "type", "on: the Trade Goods tab stays By Section")
check(has(lanes(V), "TradeGoods"), "on: Trade Goods shows its section (" .. lanes(V) .. ")")
V:SetSheet("All"); frames(M, 6)
check(V:Pref("grp") == "none", "back on All: Combined again")

-- By Bag is left as it is
n:Set("grp", "bag"); frames(M, 4)
check(V:Pref("grp") == "bag", "By Bag: All stays By Bag")
n:Set("grp", "type"); frames(M, 4)

-- Global Inventory has its own Sections choice
if n.Inventory and V.SetGlobal then
	local ok = pcall(V.SetGlobal, V, true); frames(M, 6)
	if ok and n.ui.global then
		local G = n.Inventory:Settings()
		check(V:Pref("grp") == ((G.grp == "bag" and "type") or G.grp or "type"), "Global Inventory: its own Sections choice, not All Tab Shows Combined")
		pcall(V.SetGlobal, V, false); frames(M, 6)
	end
end

-- off again: as before
n:Set("allCombined", false); n:RefreshViews(true); frames(M, 6)
check(V:Pref("grp") == "type" and has(lanes(V), "Gear"), "off again: All by section")
check((n.errors or 0) == 0, "no errors")
