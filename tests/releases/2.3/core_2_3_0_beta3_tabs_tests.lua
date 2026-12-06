-- ======== 2.3.0-beta3: Fit to Items sizes to the first tab; other tabs keep that size (Shweep, 6 Dec) ========
-- His words during the build: "we need to add a callout and clear messaging that Fit to items is for the first tab only
-- when bags load and all tab changes keep to that same size even if that means some scrolling.. otherwise the window
-- jumps all around and/or tabs disappear on selecting a new one if nothing ore listtle is inside it"; "this applies then
-- to height too, when tabs are on the side"; "list view still widens it tho". So, for the bags window in Fit to Items:
-- 1. the first tab (the first the strip shows), with nothing narrowing it, is measured: on opening, and as items come;
-- 2. every other tab keeps that width and height: an empty one doesn't shrink it, a crowded one scrolls inside it (its
--    bar's room taken from its list, not added to the window), a tab in List view where the first is in Icons view
--    (each tab its own view) lays out in that width;
-- 3. with the tabs on a side, the height shows every tab button (within Max Height or the screen), even when the
--    first tab is short;
-- 4. opened onto another tab with the first not measured yet: that tab's fit once, held; the first tab, once shown,
--    takes over;
-- 5. a size setting changed on another tab applies at once; no redraw while idle on a held tab.
-- The search and filter cases are in core_2_3_0_beta3_hold_tests.lua. Kept quick: one boot per case, settings live.

local GAP = 6
local function boot(profile, things, gear)
	package.loaded.mock = nil
	local M = require("mock")
	local G = dofile("tests/layout.lua"); G.mode = "deferred"; G.install(M)
	M.sizes[0], M.sizes[1], M.sizes[2], M.sizes[3], M.sizes[4] = 16, 36, 36, 36, 36
	local slots = {}
	for b = 0, 4 do M.bags[b] = M.bags[b] or {}; for sl = 1, M.sizes[b] do slots[#slots + 1] = { b, sl } end end
	local k = 0
	for i = 1, things do k = k + 1; M.put(slots[k][1], slots[k][2], { id = 1000 + i, name = "Thing " .. i, q = 1, count = 1, class = 15, subclass = 0, price = 5 }) end
	for i = 1, gear or 0 do k = k + 1; M.put(slots[k][1], slots[k][2], { id = 3000 + i, name = "Boots " .. i, q = 2, count = 1, class = 4, subclass = 1, price = 50, ilvl = 20, equip = "INVTYPE_FEET" }) end
	local p = { grp = "type", tabStyle = "names", sizeMode = "auto" }
	for key, v in pairs(profile) do p[key] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.3.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, slots, k
end
local function frames(M, k) for _ = 1, k or 6 do M.tick(); M.runTimers() end end
local function open(n, M)
	ToggleAllBags(); frames(M, 10)
	local V = n.Window.main
	V.child:ClearAllPoints(); V.child:SetPoint("TOPLEFT", V.scroll, "TOPLEFT", 0, 0)
	frames(M, 4)
	return V
end
local function near(a, b) return a and b and math.abs(a - b) <= 0.51 end
local function size(V) return V.frame:GetWidth(), V.frame:GetHeight() end
local function same(V, W, H) local w, h = size(V); return near(w, W) and near(h, H) end
local function says(V) local w, h = size(V); return math.floor(w + 0.5) .. " by " .. math.floor(h + 0.5) end
local function tab(V, id) V:SetSheet(id); end
local function folded(V) return #(V.tabFolded or {}) end

-- the cases: a sample of skin x tab side x Auto Width x Auto Height, every value of each
local CASES = {
	{ skin = "modern", side = "left", aw = true, ah = true },
	{ skin = "classic", side = "right", aw = false, ah = true },
	{ skin = "modern", side = "bottom", aw = true, ah = false },
	{ skin = "classic", side = "left", aw = true, ah = false },
}
for _, c in ipairs(CASES) do
	local tag = ("%s, tabs %s, Auto Width %s, Auto Height %s"):format(c.skin, c.side, tostring(c.aw), tostring(c.ah))
	------------------------------------------------------------------------
	-- 1 and 2. The first tab measures; the others keep its size
	------------------------------------------------------------------------
	local n, M, slots, used = boot({ skin = c.skin, view = "icons", tabPosition = c.side, autoWidth = c.aw, autoHeight = c.ah, maxH = 560 }, 40, 60)
	local V = open(n, M)
	local first = V:FirstTab()
	check(first == "All" and V.st.sheet == "All" and V:OnFirstTab() and not V:HoldsSize(), tag .. ": All is the first tab, shown on opening, measured (not held)")
	local W0, H0 = size(V)
	-- an empty tab (Quest): the same size
	tab(V, "Quest"); frames(M)
	check(V.st.sheet == "Quest" and V:HoldsSize() and same(V, W0, H0), tag .. ": an empty tab: the same size (" .. says(V) .. ", was " .. math.floor(H0 + 0.5) .. ")")
	if c.side ~= "bottom" then check(folded(V) == 0, tag .. ": and every tab button still shows on the side") end
	-- a tab with a few (Junk: none here, so Consumables: none; Gear: 60 boots, more than All's share? All has 100)
	tab(V, "Gear"); frames(M)
	check(same(V, W0, H0), tag .. ": the Gear tab: the same size (" .. says(V) .. ")")
	-- 30 idle frames on a held tab: no redraw
	local calls, real = 0, V.Refresh
	V.Refresh = function(...) calls = calls + 1; return real(...) end
	frames(M, 30)
	V.Refresh = nil
	check(calls == 0, tag .. ": held on another tab: 30 idle frames, no redraw (" .. calls .. ")")
	-- back on the first tab: the same, and loot there fits it again
	tab(V, "All"); frames(M)
	check(same(V, W0, H0) and not V:HoldsSize(), tag .. ": back on All: as it was")
	for i = 1, 30 do used = used + 1; M.put(slots[used][1], slots[used][2], { id = 5000 + i, name = "Loot " .. i, q = 1, count = 1, class = 15, subclass = 0, price = 5 }) end
	M.fire("BAG_UPDATE", 1); M.fire("BAG_UPDATE_DELAYED"); frames(M, 10)
	local W1, H1 = size(V)
	check(H1 >= H0 - 0.5, tag .. ": loot on All: it fits again (" .. says(V) .. ", was " .. math.floor(H0 + 0.5) .. ")")
	-- loot while on another tab: the size holds until All is shown
	tab(V, "Quest"); frames(M)
	for i = 1, 10 do used = used + 1; M.put(slots[used][1], slots[used][2], { id = 6000 + i, name = "More " .. i, q = 1, count = 1, class = 15, subclass = 0, price = 5 }) end
	M.fire("BAG_UPDATE", 2); M.fire("BAG_UPDATE_DELAYED"); frames(M, 10)
	check(same(V, W1, H1), tag .. ": loot while on Quest: the size holds (" .. says(V) .. ")")
	-- a setting changed on another tab applies at once
	if c.aw then
		n:Set("iconsAcross", n.db.iconsAcross - 2); frames(M)
		local w = size(V)
		check(near(W1 - w, 2 * (n.db.iconSize + GAP)), tag .. ": Icons Across two fewer on Quest: two icons narrower at once (" .. says(V) .. ")")
		n:Set("iconsAcross", n.db.iconsAcross + 2); frames(M)
		check(near(size(V), W1), tag .. ": two more: as it was")
	else
		n:Set("maxW", n.db.maxW + 40); frames(M)
		check(near(size(V), W1 + 40), tag .. ": Max Width 40 more on Quest: wider at once (" .. says(V) .. ")")
		n:Set("maxW", n.db.maxW - 40); frames(M)
	end
	check((n.errors or 0) == 0, tag .. ": no errors")
end

------------------------------------------------------------------------
-- A crowded tab scrolls inside the first tab's width; a tab in List view lays out in it
-- (Gear first in the tab order, with a few boots; a tab of your own, Stuff, with seventy things)
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local order = { "Gear", "All", "Consumables", "TradeGoods", "Quest", "Junk", "GearSets", "Bank", "Stuff" }
	local n, M = boot({ skin = skin, view = "icons", tabPosition = "bottom", autoWidth = true, autoHeight = false, maxH = 300, sheetViews = true,
		tabOrder = order, sheets = { { n = "Stuff", f = { text = "thing" } } } }, 70, 6)
	local V = open(n, M)
	tab(V, "Gear"); frames(M, 10)
	check(V:FirstTab() == "Gear" and V:OnFirstTab() and V.barHidden, skin .. ": (set up) Gear first, six boots, no bar")
	local W0, H0 = size(V)
	tab(V, "Stuff"); frames(M, 10)
	check(not V.barHidden and same(V, W0, H0), skin .. ": Stuff, crowded: its bar shows, the window as wide as Gear's (" .. says(V) .. ")")
	check(near(V:AutoListWidth() + V:AutoChrome() + V:BarLane(), W0), skin .. ": the bar's room taken from Stuff's list, not added to the window")
	local calls, real = 0, V.Refresh
	V.Refresh = function(...) calls = calls + 1; return real(...) end
	frames(M, 30)
	V.Refresh = nil
	check(calls == 0, skin .. ": and it settles: 30 idle frames, no redraw (" .. calls .. ")")
	-- Stuff in List view, Gear in Icons view (each tab its own view)
	V:SetPref("view", "list"); n:RefreshViews(true); frames(M, 10)
	check(V:Pref("view") == "list" and same(V, W0, H0), skin .. ": Stuff in List view: the window doesn't widen (" .. says(V) .. ")")
	check(V.planWidth and V.planWidth <= W0, skin .. ": its columns laid out in Gear's width (" .. tostring(V.planWidth) .. ")")
	tab(V, "Gear"); frames(M, 10)
	check(V:Pref("view") == "icons" and same(V, W0, H0), skin .. ": back on Gear, in Icons view: as it was")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 3. Side tabs: a short first tab still shows every tab
------------------------------------------------------------------------
for _, side in ipairs({ "left", "right" }) do
	local n, M = boot({ skin = "modern", tabPosition = side, autoHeight = true, sheets = {
		{ n = "One", f = { text = "a" } }, { n = "Two", f = { text = "b" } }, { n = "Three", f = { text = "c" } }, { n = "Four", f = { text = "d" } } } }, 2)
	local V = open(n, M)
	check(V.tabAllHeight and folded(V) == 0 and V.frame:GetHeight() >= V.tabAllHeight - 0.5, side .. ": two things on All and eleven tabs: the window is tall enough for every tab (" .. math.floor(V.frame:GetHeight()) .. ", " .. tostring(V.tabAllHeight) .. ")")
	local H0 = V.frame:GetHeight()
	tab(V, "Four"); frames(M)
	check(folded(V) == 0 and near(V.frame:GetHeight(), H0), side .. ": an empty tab of your own: the height and every button stay")
	check((n.errors or 0) == 0, side .. ": no errors")
end

------------------------------------------------------------------------
-- 4. Opened onto another tab
------------------------------------------------------------------------
do
	local n, M = boot({ skin = "modern", view = "icons", tabPosition = "bottom", autoHeight = true }, 40, 4)
	-- (the window lays the first tab out at login, so opening elsewhere usually has its size: shown here; then with none)
	n.ui.sheet = "Gear"
	local V = open(n, M)
	local fit = V:HeldFit()
	check(V.st.sheet == "Gear" and V:HoldsSize() and fit and not fit.provisional, "opened on Gear after the login's layout of All: All's size, held")
	ToggleAllBags(); frames(M); V.fullFits = nil
	ToggleAllBags(); frames(M, 10)
	fit = V:HeldFit()
	check(V.st.sheet == "Gear" and fit and fit.provisional, "opened on Gear with no measure of All: Gear's fit, held for now")
	local _, Hg = size(V)
	tab(V, "Quest"); frames(M)
	check(near(select(2, size(V)), Hg), "another tab: Gear's fit, held, until All is shown")
	tab(V, "All"); frames(M)
	local _, Ha = size(V)
	check(Ha > Hg + 40, "All shown: its own fit takes over (" .. math.floor(Ha) .. ", was " .. math.floor(Hg) .. ")")
	tab(V, "Quest"); frames(M)
	check(near(select(2, size(V)), Ha), "and holds from then on")
	check((n.errors or 0) == 0, "no errors")
end
