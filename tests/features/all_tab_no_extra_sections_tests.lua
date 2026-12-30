-- ======== Hide Extra Sections on All ========
-- With allNoExtraSections on and All Tab Shows Combined active (By Section + allCombined), Recent, Favorites, Gear
-- Sets and pinned sections are hidden on All so items sit in one plain grid, while Keys keep their own setting and
-- the other tabs keep all of those sections. Combined directly, By Section without All Tab Shows Combined, By Bag
-- and Global Inventory are left alone.

local ITEMS = {
	{ 0, 1, { id = 7001, name = "Sturdy Boots", q = 2, count = 1, class = 4, subclass = 2, type = "Armor", sub = "Leather", price = 452, ilvl = 23, equip = "INVTYPE_FEET" } },
	{ 0, 2, { id = 858, name = "Lesser Healing Potion", q = 1, count = 3, class = 0, subclass = 1, price = 5 } },
	{ 0, 3, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 1 } },
	{ 0, 4, { id = 2996, name = "Bolt of Linen Cloth", q = 1, count = 2, class = 7, subclass = 5, price = 4 } },
}
local KEY_ITEM = { id = 5396, name = "Key to Searing Gorge", q = 1, count = 1, class = 13, subclass = 0, type = "Key", sub = "Key", price = 0 }

local function boot(profile)
	package.loaded.mock = nil
	local M = require("mock")
	M.installEquipmentSets()
	_G.Enum.BagIndex.Keyring = -1
	M.sizes[0], M.sizes[1], M.sizes[2], M.sizes[3], M.sizes[4] = 16, 0, 0, 0, 0
	M.sizes[-1] = 4
	for b = 0, 4 do M.bags[b] = M.bags[b] or {} end
	M.bags[-1] = {}
	for _, it in ipairs(ITEMS) do M.put(it[1], it[2], it[3]) end
	M.put(-1, 1, KEY_ITEM)
	-- Put Sturdy Boots in a gear set so Gear Sets has a live section
	M.addSet("Questing", { [8] = M.bagLoc(0, 1) })
	local p = {
		grp = "type",
		view = "icons",
		allCombined = true,
		recentSection = true,
		favSection = true,
		gearSetSections = true,
		keys = true,
		shareFavorites = true,
		sharePinnedSections = true,
		favItems = { 858 },
		pinnedSections = { TradeGoods = true },
	}
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.7.4" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	-- Ensure Recent has a newly looted item (Bolt of Linen Cloth) after the initial scan boundary
	n.cdb.recentSince = time() - 10
	for _, r in ipairs(n.items or {}) do
		if r.itemID == 2996 then r.firstSeen = time() end
	end
	return n, M
end

local function frames(M, k) for _ = 1, k or 4 do M.tick(); M.runTimers() end end
local function lanes(V)
	local out = {}
	for _, id in ipairs(V.laneIds or {}) do out[#out + 1] = id end
	return table.concat(out, ",")
end
local function has(list, id) return ("," .. list .. ","):find("," .. id .. ",", 1, true) ~= nil end
local function hasItem(V, id)
	for _, b in ipairs(V.used or {}) do
		if b:IsShown() and b.rec and b.rec.itemID == id then return true end
	end
	return false
end

local n, M = boot()
ToggleAllBags(); frames(M, 12)
local V = n.Window.main
check(V and V:IsShown(), "the bags window opens")

-- Off by default: All (Combined) still shows Recent, Favorites, Gear Sets, Pinned and Keys
check(n.db.allNoExtraSections == false, "Hide Extra Sections on All is off by default")
check(not V:PlainAllHere(), "off: PlainAllHere is false")
local off = lanes(V)
check(has(off, "~recent"), "off: Recent shows on All (" .. off .. ")")
check(has(off, "~fav"), "off: Favorites shows on All (" .. off .. ")")
check(has(off, "~gs:Questing"), "off: Gear Set shows on All (" .. off .. ")")
check(has(off, "TradeGoods"), "off: Pinned TradeGoods shows on All (" .. off .. ")")
check(has(off, "~ky"), "off: Keys shows in its own section (" .. off .. ")")

-- Turn on: Recent, Favorites, Gear Sets and Pinned disappear on All; items stay in the grid; Keys stays in its section
n:Set("allNoExtraSections", true); frames(M, 6)
check(V:PlainAllHere(), "on: PlainAllHere is true on All while Combined")
local on = lanes(V)
check(not has(on, "~recent"), "on: Recent hidden on All (" .. on .. ")")
check(not has(on, "~fav"), "on: Favorites hidden on All (" .. on .. ")")
check(not has(on, "~gs:Questing"), "on: Gear Set hidden on All (" .. on .. ")")
check(not has(on, "TradeGoods"), "on: Pinned TradeGoods hidden on All (" .. on .. ")")
check(has(on, "~ky"), "on: Keys stays in its own section (" .. on .. ")")
for _, it in ipairs(ITEMS) do
	check(hasItem(V, it[3].id), "on: item " .. it[3].name .. " still shows on All")
end

-- Other tabs keep Favorites, Gear Sets, Pinned and Recent
V:SetSheet("Consumables"); frames(M, 6)
check(not V:PlainAllHere(), "on Consumables: PlainAllHere is false")
local cons = lanes(V)
check(has(cons, "~fav"), "on Consumables: Favorites still shows (" .. cons .. ")")

V:SetSheet("Gear"); frames(M, 6)
local gear = lanes(V)
check(has(gear, "~gs:Questing"), "on Gear: Gear Set still shows (" .. gear .. ")")

V:SetSheet("TradeGoods"); frames(M, 6)
local tg = lanes(V)
check(has(tg, "~recent") and has(tg, "TradeGoods"), "on TradeGoods: Recent and TradeGoods still show (" .. tg .. ")")

-- Back on All: plain grid again
V:SetSheet("All"); frames(M, 6)
check(V:PlainAllHere(), "back on All: PlainAllHere is true again")
local back = lanes(V)
check(not has(back, "~recent") and not has(back, "~fav") and not has(back, "~gs:Questing") and not has(back, "TradeGoods"),
	"back on All: no extra sections (" .. back .. ")")

-- Left alone when Open with Sections is Combined directly (allCombined off)
n:Set("allCombined", false); n:Set("grp", "none"); frames(M, 6)
check(not V:PlainAllHere(), "grp=none: PlainAllHere is false when All Tab Shows Combined is off")
local direct = lanes(V)
check(has(direct, "~recent") and has(direct, "~fav") and has(direct, "~gs:Questing") and has(direct, "TradeGoods"),
	"grp=none: extra sections still show on All (" .. direct .. ")")

-- Left alone when All is By Section (grp=type, allCombined=false)
n:Set("grp", "type"); frames(M, 6)
check(not V:PlainAllHere(), "grp=type, allCombined=false: PlainAllHere is false")
local bySec = lanes(V)
check(has(bySec, "~recent") and has(bySec, "~fav") and has(bySec, "~gs:Questing"),
	"grp=type, allCombined=false: extra sections show on All (" .. bySec .. ")")

-- Left alone when By Bag
n:Set("grp", "bag"); frames(M, 6)
check(not V:PlainAllHere(), "grp=bag: PlainAllHere is false")

-- SettingsPanel: indented under All Tab Shows Combined, enabled only when By Section + All Tab Shows Combined is on
local P = n.SettingsPanel
P:Show(); P:ShowPage("sections"); M.runTimers()
local function checkRow(key)
	for _, w in ipairs(P.pools.check or {}) do if w:IsShown() and w.key == key then return w end end
end
local parentRow, childRow = checkRow("allCombined"), checkRow("allNoExtraSections")
check(parentRow and childRow and childRow.points[1][4] > parentRow.points[1][4], "Settings: Hide Extra Sections on All is indented under All Tab Shows Combined")
check(childRow and not childRow.box:IsEnabled(), "Settings (By Bag): Hide Extra Sections on All is disabled")
n:Set("grp", "none"); P:Refresh(); M.runTimers()
check(checkRow("allNoExtraSections") and not checkRow("allNoExtraSections").box:IsEnabled(), "Settings (Combined): disabled")
n:Set("grp", "type"); n:Set("allCombined", false); P:Refresh(); M.runTimers()
check(checkRow("allNoExtraSections") and not checkRow("allNoExtraSections").box:IsEnabled(), "Settings (By Section, allCombined off): disabled")
n:Set("allCombined", true); P:Refresh(); M.runTimers()
check(checkRow("allNoExtraSections") and checkRow("allNoExtraSections").box:IsEnabled(), "Settings (By Section, allCombined on): enabled")

-- Settings search finds the setting
P:SetQuery("extra sections"); M.runTimers()
check(checkRow("allNoExtraSections") ~= nil, "Settings search finds Hide Extra Sections on All")
P:SetQuery(""); M.runTimers()

-- Global Inventory is left alone
if n.Inventory and V.SetGlobal then
	local ok = pcall(V.SetGlobal, V, true); frames(M, 6)
	if ok and n.ui.global then
		check(not V:PlainAllHere(), "Global Inventory: PlainAllHere is false")
		pcall(V.SetGlobal, V, false); frames(M, 6)
	end
end

-- List view, empty pinned custom section, and LayoutSig stability under PlainAllHere
n:Set("view", "list"); frames(M, 6)
local listLanes = lanes(V)
check(V:PlainAllHere() and not has(listLanes, "~recent") and not has(listLanes, "~fav") and not has(listLanes, "~gs:Questing") and not has(listLanes, "TradeGoods"),
	"list view: extra sections stay hidden on All (" .. listLanes .. ")")
n:Set("view", "icons"); frames(M, 6)

local emptyId = n.Sections:Create("EmptyPinned")
n.Sections:SetPinned(emptyId, true)
n:Set("showEmptyPinned", true); frames(M, 6)
check(not has(lanes(V), emptyId), "empty pinned custom section stays hidden on All while PlainAllHere (" .. lanes(V) .. ")")

-- LayoutSig ignores Recent changes while PlainAllHere is true
local shownBefore, totalBefore, allBefore = V:Filtered()
local sig1 = V:LayoutSig(shownBefore, totalBefore, false, allBefore)
for _, r in ipairs(n.items or {}) do if r.itemID == 2589 then r.firstSeen = time() + 5 end end
local sig2 = V:LayoutSig(shownBefore, totalBefore, false, allBefore)
check(sig1 ~= nil and sig1 == sig2, "LayoutSig ignores Recent changes while PlainAllHere is true")

-- Off again: restores all extra sections on All (including the empty pinned custom section)
n:Set("allNoExtraSections", false); frames(M, 6)
local restored = lanes(V)
check(has(restored, "~recent") and has(restored, "~fav") and has(restored, "~gs:Questing") and has(restored, "TradeGoods") and has(restored, emptyId),
	"off again: extra sections restored on All (" .. restored .. ")")

M.removeEquipmentSets()
check((n.errors or 0) == 0, "no errors")
