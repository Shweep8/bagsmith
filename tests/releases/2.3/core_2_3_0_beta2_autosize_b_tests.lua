-- ======== 2.3.0-beta2 (the maintainer, 5 Dec: "I want width covered from day 1. how we make sure this and compact work
-- well together?" and "also this will need to come into quick setup"; the design settled with the mockups) ========
-- Auto Width and Auto Height, Fit to Items' two switches, for the bags window (not the bank, not Global Inventory at its
-- own size). Both off for everyone, Icons Across 14 to start.
--   Auto Height: as tall as the items need, up to the top of the screen above the window's bottom edge, less a margin;
--     Max Height not used; the scrollbar only when the screen stops the height.
--   Auto Width: Icons view, the list is Icons Across icons wide (iconsAcross * (iconSize + GAP) - GAP + 2 * gutter);
--     List view, the Item column as wide as the longest name in your bags plus each shown column. The window is that
--     and its chrome; at least its least width, at most the screen from its anchored side. The list's width comes from
--     the settings alone: the bar's lane is outside it, so the bar showing widens the window and never re-packs the list
--     (2.2.1's lesson). Split View keeps both halves at halfW, the right one against the right edge; Compact View packs
--     to the same width.
--   Settings > Windows > Width & Height: Auto Width, Icons Across under it, Max Width; Auto Height, Max Height; Global
--     Inventory's size; a stronger line between the three groups and no hairlines; the card's line follows the switches.
--   Quick Setup: Auto Size, a step under Windows: Auto Height and Auto Width as Off and On cards, Settings' own number
--     rows beside them behind a soft rule, greyed on Scalable; it fits the room without scrolling.
local KINDS = {
	{ class = 4, subclass = 2, equip = "INVTYPE_FEET", q = 2 }, { class = 0, subclass = 5 }, { class = 7, subclass = 5 },
	{ class = 12, subclass = 0, q = 1 }, { class = 0, subclass = 1 }, { class = 0, subclass = 7 },
	{ class = 9, subclass = 0 }, { class = 15, subclass = 0 }, { class = 5, subclass = 0 }, { class = 0, subclass = 8 },
	{ class = 13, subclass = 0 }, { class = 2, subclass = 7, equip = "INVTYPE_WEAPON", q = 2 },
}
local GAP, PAD, LANE = 6, 12, 22   -- Frames/View.lua's GAP and PAD, and the scrollbar's lane (BAR_ROOM)
local BAGS = { few = 12, full = 90, tall = 130 }
-- size: "few", "full" or "tall" (bigger bags, more items); names: item names by slot, when they matter
local function boot(profile, size, names, screen)
	package.loaded.mock = nil
	local M = require("mock")
	local G = dofile("tests/layout.lua"); G.mode = "deferred"; G.install(M)
	if screen then G.screen(screen[1], screen[2]) end
	local tall = size == "tall"
	M.sizes[0], M.sizes[1], M.sizes[2], M.sizes[3], M.sizes[4] = 16, tall and 40 or 20, tall and 40 or 20, tall and 40 or 20, tall and 40 or 20
	local slots = {}
	for b = 0, 4 do M.bags[b] = M.bags[b] or {}; for sl = 1, M.sizes[b] do slots[#slots + 1] = { b, sl } end end
	for i = 1, BAGS[size or "full"] do
		local k = KINDS[(i % #KINDS) + 1]
		M.put(slots[i][1], slots[i][2], { id = 1000 + i, name = (names and names[i]) or ("Thing " .. i), q = k.q or 1, count = 1, class = k.class, subclass = k.subclass, equip = k.equip, price = 5 })
	end
	local p = { grp = "type", tabStyle = "icons" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.3.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, G
end
local function frames(M, k) for _ = 1, k or 4 do M.tick(); M.runTimers() end end
local function counting(V)
	local c = { n = 0 }
	local real = V.Refresh
	V.Refresh = function(...) c.n = c.n + 1; return real(...) end
	c.stop = function() V.Refresh = nil end
	return c
end
-- the bags open, the list's canvas placed where the game places a scroll child (the mock gives it no place)
local function open(n, M)
	ToggleAllBags(); frames(M, 12)
	local V = n.Window.main
	V.child:ClearAllPoints(); V.child:SetPoint("TOPLEFT", V.scroll, "TOPLEFT", 0, 0)
	frames(M, 4)
	return V
end
local function layoutOf(name)
	if name == "split" then return { splitView = true, compactCategories = false } end
	if name == "compact" then return { splitView = false, compactCategories = true } end
	return { splitView = false, compactCategories = false }
end
local function near(a, b, tol) return a and b and math.abs(a - b) <= (tol or 0.51) end
local function barShown(V) return V.scroll.ScrollBar:IsShown() and not V.barHidden end
-- what's laid out in the list: item buttons and section headers, by their rectangles relative to the list's canvas
local function placed(V, G)
	local out = {}
	local cL, _, _, cT = G.resolve(V.child)
	for _, b in ipairs(V.used or {}) do
		if b:IsShown() then
			local L, B, R, T = G.resolve(b)
			if L and cL then out[#out + 1] = { b = b, x = L - cL, y = cT - T, w = R - L, h = T - B, head = b.laneId ~= nil } end
		end
	end
	return out
end
local function positions(V, G)
	local t = {}
	for _, p in ipairs(placed(V, G)) do t[#t + 1] = ("%s:%d,%d"):format(tostring(p.b.laneId or ((p.b.bag or "?") .. "/" .. (p.b.slot or p.b:GetID() or "?"))), math.floor(p.x + 0.5), math.floor(p.y + 0.5)) end
	table.sort(t)
	return table.concat(t, ";")
end
-- the list's width as the design gives it (Icons view)
local function formula(n, V)
	local db = n.db
	local gutter = db.skin == "classic" and 3 * n.Buttons.PixelSize(V.frame) or 0
	return db.iconsAcross * (db.iconSize + GAP) - GAP + 2 * gutter
end
-- (2.3.0-beta3, the test-speed standard: sections 3 to 10 of core_2_3_0_beta2_autosize_tests.lua, which ran 58 s in one;
-- the same helpers at the top.)

local LAYOUTS, SKINS, TABS = { "full", "split", "compact" }, { "modern", "classic" }, { "bottom", "left", "right" }   -- (as in the first part)

------------------------------------------------------------------------
-- 3. The bar showing widens the window and never re-packs the list (2.2.1's lesson), in every layout and both skins
------------------------------------------------------------------------
for _, skin in ipairs(SKINS) do
	local n, M, G = boot({ skin = skin, sizeMode = "auto", view = "icons", autoWidth = true, autoHeight = true, iconsAcross = 13, tabPosition = "bottom" }, "full")
	local V = open(n, M)
	for _, layout in ipairs(LAYOUTS) do
		local tag = skin .. " " .. layout
		for k, v in pairs(layoutOf(layout)) do n.db[k] = v end
		n:Fire("SETTINGS_CHANGED"); frames(M, 10)
		check(not barShown(V) and V.barHidden == true, tag .. ": (set up: everything fits the screen, no bar)")
		local W0, list0, at0 = V.frame:GetWidth(), V.planWidth, positions(V, G)
		-- a smaller screen: now the screen stops the height
		G.screen(1920, 520); n:RefreshViews(true); frames(M, 12)
		local lane = V:BarLane()
		-- (by design since 2.3.1-beta1: Auto Height goes on below the window's bottom edge once the room above is used, so the
		-- whole screen stops it, 10 from each edge and clear of tabs hanging below)
		local hang = (V.tabsOut and not V.tabsSide and not V.tabsAway and V.tabs and V.tabs:IsShown()) and V.tabs:GetHeight() or 0
		check(barShown(V) and near(V.frame:GetHeight(), 520 - 2 * n.View.AUTO_MARGIN - hang), tag .. ": the screen stops the height: the bar shows (" .. V.frame:GetHeight() .. ")")
		check(near(V.frame:GetWidth(), W0 + lane) and V.planWidth == list0, tag .. ": the window " .. lane .. " wider for the bar's lane, the list as wide as before (" .. V.frame:GetWidth() .. ", " .. tostring(V.planWidth) .. ")")
		check(positions(V, G) == at0, tag .. ": every icon and section where it was: nothing re-packed")
		local c = counting(V); frames(M, 30); c.stop()
		check(c.n == 0 and not V.layoutHalted, tag .. ": then 30 idle frames, no redraw (" .. c.n .. ")")
		-- and back
		G.screen(1920, 1080); n:RefreshViews(true); frames(M, 12)
		check(not barShown(V) and near(V.frame:GetWidth(), W0) and positions(V, G) == at0, tag .. ": the screen big again: no bar, the window as it was, nothing moved")
		c = counting(V); frames(M, 30); c.stop()
		check(c.n == 0, tag .. ": 30 idle frames, no redraw (" .. c.n .. ")")
		check((n.errors or 0) == 0, tag .. ": no errors")
	end
end

------------------------------------------------------------------------
-- 4. Split View: Icons Across counts the whole window; both halves keep halfW, the right one against the right edge
------------------------------------------------------------------------
for _, skin in ipairs(SKINS) do
	local n, M, G = boot({ skin = skin, sizeMode = "auto", view = "icons", splitView = true, autoWidth = true }, "full")
	local V = open(n, M)
	for _, across in ipairs({ 13, 14, 20 }) do
		n:Set("autoWidth", true); n:Set("iconsAcross", across); frames(M, 10)
		local width = V.planWidth
		local halfW = math.floor((width - 14) / 2)   -- (by design since 2.7.2-beta1, Shweep: "go from 16 to 14": the gap between sections side by side)
		local lefts, rights, other = 0, 0, 0
		for _, p in ipairs(placed(V, G)) do
			if p.head then
				if near(p.x, 0) and near(p.w, halfW) then lefts = lefts + 1
				elseif near(p.x, width - halfW) and near(p.w, halfW) then rights = rights + 1
				else other = other + 1 end
			end
		end
		check(V.twoColumn and lefts > 0 and rights > 0 and other == 0 and near(V.planWidth, formula(n, V), 1),
			("%s, %d across: sections in two halves %d wide, the right one ending at the list's right edge (%d left, %d right, %d other)"):format(skin, across, halfW, lefts, rights, other))
		-- Auto Width off: as Split View has always placed them
		n:Set("autoWidth", false); frames(M, 10)
		local w2 = V.planWidth
		local h2 = math.floor((w2 - 14) / 2)   -- (by design since 2.7.2-beta1, Shweep: "go from 16 to 14": the gap between sections side by side)
		local okOld = true
		for _, p in ipairs(placed(V, G)) do if p.head and not near(p.x, 0) and not near(p.x, h2 + 14) then okOld = false end end
		check(okOld, skin .. ", " .. across .. " across, Auto Width off: the right half where it always was")
		check((n.errors or 0) == 0, skin .. ", " .. across .. " across: no errors")
	end
end

------------------------------------------------------------------------
-- 5. List view: the Item column as wide as the longest name in all your bags, plus each shown column
------------------------------------------------------------------------
do
	local LONG = "Formula: Enchant Chest - Major Health"   -- (the mock measures 6 a letter)
	local names = { [1] = "Linen Cloth", [7] = LONG, [20] = "Wool Cloth" }
	local n, M, G = boot({ skin = "modern", sizeMode = "auto", view = "list", autoWidth = true }, "full", names)
	local V = open(n, M)
	local View = n.View
	local itemNeed = #LONG * 6 + 26 + 12 + 10   -- its name, the icon, the item menu's dots, the column's own margin
	local cols = 0
	for _, key in ipairs(V:OfferedColumns()) do
		if key ~= "n" then cols = cols + ((key == "jk" or key == "fv" or key == "cc") and 30 or math.floor(View.AUTO_COL_ROW * View.C.COLW[key])) end
	end
	local want = itemNeed + cols
	local bar = barShown(V)
	check(V.planWidth == want and near(V.frame:GetWidth(), want + 2 * PAD + (bar and LANE or 0)),
		"List view: the list " .. tostring(V.planWidth) .. " wide (the longest name's Item column " .. itemNeed .. " and the columns' " .. cols .. "), the window " .. V.frame:GetWidth())
	local plan = V:ColumnPlan()
	local item
	for _, col in ipairs(plan) do if col.key == "n" then item = col end end
	check(item and item.colW >= itemNeed and #plan.dropped == 0 and not plan.squeezed, "the Item column holds the longest name (" .. tostring(item and item.colW) .. "), no column set aside or squeezed")
	-- the same on every tab: all your bags count, not the tab shown
	local W0 = V.frame:GetWidth()
	local allBar = barShown(V)
	V:SetSheet("Gear"); frames(M, 10)
	-- (by design since 2.3.0-beta3, Shweep: "all tab changes keep to that same size": the window keeps All's width; with
	-- All's bar showing and Gear's not, Gear's list keeps the bar's lane as room)
	local room = (allBar and not barShown(V)) and LANE or 0
	check(near(V.frame:GetWidth(), W0) and V.planWidth == want + room, "on the Gear tab (no long name there): the window as wide as on All, the list the same width and the bar's room (" .. tostring(V.planWidth) .. ")")
	V:SetSheet("All"); frames(M, 10)
	-- a dragged column counts at its own width
	n.db.colWidths = { t = 150 }; n:Fire("SETTINGS_CHANGED", "colWidths"); frames(M, 10)
	check(V.planWidth == want - math.floor(View.AUTO_COL_ROW * View.C.COLW.t) + 150, "a column dragged to 150: counted at 150 (" .. tostring(V.planWidth) .. ")")
	n.db.colWidths = {}; n:Fire("SETTINGS_CHANGED", "colWidths"); frames(M, 10)
	-- a very long name: the Item column stops at View.AUTO_ITEM_MAX
	M.put(0, 2, { id = 9999, name = string.rep("Very Long Name ", 8), q = 1, count = 1, class = 15, subclass = 0, price = 1 })
	M.fire("BAG_UPDATE", 0); M.fire("BAG_UPDATE_DELAYED"); frames(M, 12)
	check(V.planWidth == View.AUTO_ITEM_MAX + cols, "a name too long: the Item column stops at " .. View.AUTO_ITEM_MAX .. " (" .. tostring(V.planWidth) .. ")")
	local c = counting(V); frames(M, 30); c.stop()
	check(c.n == 0, "List view: 30 idle frames, no redraw (" .. c.n .. ")")
	-- Icons view on the same window: Icons Across again
	n:Set("view", "icons"); frames(M, 12)
	check(near(V.planWidth, math.ceil(formula(n, V))), "switched to Icons view: Icons Across's width (" .. tostring(V.planWidth) .. ")")
	check((n.errors or 0) == 0, "List view: no errors")
end

------------------------------------------------------------------------
-- 6. The bank and Global Inventory's own size are left as they are; settings changes apply at once
------------------------------------------------------------------------
do
	local n, M, G = boot({ skin = "modern", sizeMode = "auto", view = "icons", autoWidth = true, autoHeight = true, globalResize = true, bankW = 640, bankH = 500 }, "full")
	local V = open(n, M)
	local B = n.Window.bank
	B:Show(); frames(M, 10)
	check(near(B.frame:GetWidth(), 640) and near(B.frame:GetHeight(), 500) and B:AutoSize() == false, "the bank keeps its own size (" .. B.frame:GetWidth() .. " by " .. B.frame:GetHeight() .. ")")
	B:Hide(); frames(M, 4)
	V:SetGlobal(true); frames(M, 12)
	check(near(V.frame:GetWidth(), n.View.GLOBAL_W) and near(V.frame:GetHeight(), n.View.GLOBAL_H) and not V.autoWide, "Global Inventory at its own size: as ever (" .. V.frame:GetWidth() .. " by " .. V.frame:GetHeight() .. ")")
	V:SetGlobal(false); frames(M, 12)
	check(V.autoWide and near(V.planWidth, math.ceil(formula(n, V))), "back to the bags: Auto Width again")
	-- live changes
	local W14 = V.frame:GetWidth()
	n:Set("iconsAcross", 12); frames(M, 12)
	check(near(W14 - V.frame:GetWidth(), 2 * (n.db.iconSize + GAP)), "Icons Across 14 to 12: two icons narrower (" .. W14 .. " to " .. V.frame:GetWidth() .. ")")
	local W10 = V.frame:GetWidth()
	n:Set("maxW", 900); n:Set("maxH", 320); frames(M, 12)
	check(near(V.frame:GetWidth(), W10) and V.frame:GetHeight() > 320, "Max Width and Max Height are not used while the switches are on")
	n:Set("autoWidth", false); frames(M, 12)
	check(near(V.frame:GetWidth(), 900), "Auto Width off: Max Width again (" .. V.frame:GetWidth() .. ")")
	n:Set("autoHeight", false); frames(M, 12)
	check(V.frame:GetHeight() <= 320.5, "Auto Height off: Max Height again (" .. V.frame:GetHeight() .. ")")
	n:Set("autoWidth", true); n:Set("autoHeight", true); n:Set("sizeMode", "fixed"); frames(M, 12)
	check(near(V.frame:GetWidth(), n.db.fixW) and near(V.frame:GetHeight(), n.db.fixH) and not V.autoWide, "Scalable: the switches do nothing, the window the size set")
	check((n.errors or 0) == 0, "no errors")
	-- the window's Scale: the screen's room in the window's own units
	local n2, M2, G2 = boot({ skin = "classic", sizeMode = "auto", view = "icons", autoWidth = true, autoHeight = true, scale = 0.8 }, "few")
	local V2 = open(n2, M2)
	local rw, rh = V2:AutoRoom()
	check(rw == math.floor(1920 / 0.8 - 80 - n2.View.AUTO_MARGIN) and rh == math.floor(1080 / 0.8 - 140 - n2.View.AUTO_MARGIN), "at Scale 80%: the screen's room in the window's units (" .. rw .. " by " .. rh .. ")")
	check((n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 7. The floor and the ceiling: the window's least width, and the screen from its anchored side
------------------------------------------------------------------------
do
	-- small icons at the floor: narrower than the window may be; the least width wins, the list fills it
	local n, M, G = boot({ skin = "modern", sizeMode = "auto", view = "icons", autoWidth = true, iconSize = 24, iconsAcross = 8 }, "few")
	local V = open(n, M)
	-- (by design since 2.3.0-beta7: the list fills the least width when nothing scrolls, no lane kept for the bar)
	check(formula(n, V) + 2 * PAD < V.minWidth and near(V.frame:GetWidth(), V.minWidth) and V.barHidden and near(V.planWidth, V.minWidth - 2 * PAD),
		"8 across at 24: narrower than the least width; the window is that (" .. V.frame:GetWidth() .. "), the list " .. tostring(V.planWidth) .. " (no lane kept)")
	-- many across on a small screen: up to the screen's edge from the window's right edge, which stays put
	local n2, M2, G2 = boot({ skin = "classic", sizeMode = "auto", view = "icons", autoWidth = true, iconSize = 48, iconsAcross = 40, tabPosition = "left" }, "full", nil, { 1280, 720 })
	local V2 = open(n2, M2)
	local L, _, R = G2.resolve(V2.frame)
	local tL = G2.resolve(V2.tabs)
	check(near(R, 1280 - 80) and L >= n2.View.AUTO_MARGIN - 0.5 and tL and tL >= -0.5 and V2.planWidth < formula(n2, V2),
		("40 across at 48 on a 1280 screen: kept to the screen, the right edge where it was (%d to %d, tabs from %d)"):format(L, R, tL or -1))
	local c = counting(V2); frames(M2, 30); c.stop()
	check(c.n == 0, "kept by the screen: 30 idle frames, no redraw (" .. c.n .. ")")
	-- anchored at the left: it grows to the right
	n2.db.point = { "BOTTOMLEFT", "UIParent", "BOTTOMLEFT", 300, 100 }; n2:Fire("SETTINGS_CHANGED", "point"); frames(M2, 12)
	L, _, R = G2.resolve(V2.frame)
	check(near(L, 300) and R <= 1280 - n2.View.AUTO_MARGIN + 0.5, ("anchored at its left: the left edge stays, the right stops short of the screen's (%d to %d)"):format(L, R))
	check((n.errors or 0) == 0 and (n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 8. Settings > Windows > Width & Height
------------------------------------------------------------------------
local function bootPanel(skin, profile)
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.3.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, n.SettingsPanel, n.QuickSetup
end
local function settle(M) for _ = 1, 3 do M.runTimers() end end
local function shownIn(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function yOf(w) return w.rowY or -(w.points[1][5]) end
-- the rows inside the Width & Height card, top to bottom, as "kind:key"
-- (by design since 2.3.1-beta3, Shweep: "we really need to bring over what we have in quick setup to settings for this
-- Autho width and auto height": the card's picture-card rows count too; a number beside cards is marked "(beside)")
local function cardRows(P)
	local t = {}
	for _, pool in ipairs({ "pick", "check", "step" }) do for _, w in ipairs(shownIn(P, pool)) do w.pool_ = pool; t[#t + 1] = w end end
	table.sort(t, function(a, b) return yOf(a) < yOf(b) end)
	local out, from = {}, nil
	for _, w in ipairs(t) do
		if w.key == "autoHeight" or w.key == "autoWidth" or w.key == "fixW" then from = true end
		if from then out[#out + 1] = w end
	end
	local names = {}
	for _, w in ipairs(out) do names[#names + 1] = w.pool_ .. ":" .. tostring(w.key) .. (w.rowX and w.rowX > 100 and "(beside)" or (w.rowX and w.rowX > 10 and "(in)") or "") end
	return table.concat(names, " > "), out
end
local function byKey(list, key) for _, w in ipairs(list) do if w.key == key then return w end end end
local function openCard(P, M)
	P:Show(); settle(M); P:Open("window"); P:OpenMore("window/Width & Height", true); P:Refresh(); settle(M)
end
local function more(P, title) for _, w in ipairs(shownIn(P, "more")) do if w.title == title then return w end end end
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = bootPanel(skin, { sizeMode = "auto" })
	openCard(P, M)
	local order, list = cardRows(P)
	-- (by design since 2.3.1-beta3: Quick Setup's Auto Size rows, in its order: Auto Height's cards with Max Height beside
	-- them, then Auto Width's with Icons Across and Max Width; it was Auto Width's check box, Icons Across under it, Max
	-- Width, then Auto Height's and Max Height. More in core_2_3_1_beta3_tests.lua)
	check(order == "pick:autoHeight > step:maxH(beside) > pick:autoWidth > step:iconsAcross(beside) > step:maxW(beside) > check:globalResize > step:__globalW(in) > step:__globalH(in)",
		skin .. ": Width & Height in Fit to Items: Auto Height's cards, Max Height beside; Auto Width's, Icons Across and Max Width beside; Global Inventory's size: " .. order)
	local aw, ia, mw, ah, mh = byKey(list, "autoWidth"), byKey(list, "iconsAcross"), byKey(list, "maxW"), byKey(list, "autoHeight"), byKey(list, "maxH")
	local function cardsSay(w) local t = {}; for _, c in ipairs(w.cards) do if c:IsShown() then t[#t + 1] = c.label.text .. (c.active and "*" or "") end end; return table.concat(t, "|") end
	check(aw.text.text == "Auto Width" and aw.help.text == "You set the width with Max Width." and cardsSay(aw) == "Off*|On",
		skin .. ": Auto Width, Off and On cards, Off's help: " .. tostring(aw.help.text))
	check(ah.text.text == "Auto Height" and ah.help.text == "You set the height with Max Height. Longer lists scroll." and cardsSay(ah) == "Off*|On",
		skin .. ": Auto Height, Off and On cards, Off's help (no red line while it is off): " .. tostring(ah.help.text))
	check(ia.text.text == "Icons Across", skin .. ": Icons Across, beside Auto Width's cards")
	-- greyed as the switches stand
	local function greyed(w) return w.value.alpha == 0.5 and w.plus.enabled == false and w.minus.enabled == false end
	check(greyed(ia) and ia.help:IsShown() and ia.help.text == "Works only while Auto Width is on." and ia.offCover and ia.offCover.why == "Works only while Auto Width is on.",
		skin .. ": both off: Icons Across greyed, saying why")
	check(not greyed(mw) and not greyed(mh) and not mw.help:IsShown() and not mh.help:IsShown(), skin .. ": Max Width and Max Height in use")
	check(more(P, "Width & Height").sum.text == "Up to 680 wide and 720 tall", skin .. ": the card's line as before: " .. more(P, "Width & Height").sum.text)
	-- turning Auto Width on with its On card (by design since 2.3.1-beta3: it was its box)
	aw.cards[2]:GetScript("OnClick")(aw.cards[2]); settle(M)
	check(n.db.autoWidth == true, skin .. ": the On card turns Auto Width on")
	_, list = cardRows(P)
	ia, mw = byKey(list, "iconsAcross"), byKey(list, "maxW")
	check(not greyed(ia) and not ia.help:IsShown() and greyed(mw) and mw.help.text == "Not used while Auto Width is on.", skin .. ": Icons Across in use, Max Width greyed: " .. tostring(mw.help.text))
	check(more(P, "Width & Height").sum.text == "14 icons across, up to 720 tall", skin .. ": the line follows: " .. more(P, "Width & Height").sum.text)
	n:Set("autoHeight", true); P:Refresh(); settle(M)
	_, list = cardRows(P)
	mh = byKey(list, "maxH")
	check(greyed(mh) and mh.help.text == "Not used while Auto Height is on.", skin .. ": Auto Height on: Max Height greyed, saying why")
	check(more(P, "Width & Height").sum.text == "14 icons across, as tall as needed", skin .. ": both on: " .. more(P, "Width & Height").sum.text)
	n:Set("autoWidth", false); P:Refresh(); settle(M)
	check(more(P, "Width & Height").sum.text == "Up to 680 wide, as tall as needed", skin .. ": Auto Height alone: " .. more(P, "Width & Height").sum.text)
	-- the plus on Icons Across
	n:Set("autoWidth", true); P:Refresh(); settle(M)
	_, list = cardRows(P)
	ia = byKey(list, "iconsAcross")
	ia.plus:GetScript("OnClick")(ia.plus); settle(M)
	check(n.db.iconsAcross == 15, skin .. ": its plus: 15 across")
	-- the group lines: two, between the groups, stronger than a hairline; no hairline inside the card
	-- (by design since 2.3.1-beta3: the height group first, then the width group with the List view note)
	_, list = cardRows(P)
	local lines = shownIn(P, "groupline")
	local top, bottom = yOf(list[1]), yOf(list[#list]) + list[#list]:GetHeight()
	local hair = 0
	for _, t in ipairs(shownIn(P, "sep")) do local y = -(t.points[1][5]) - 1; if y > top and y < bottom then hair = hair + 1 end end
	local g1, g2 = lines[1] and -(lines[1].points[1][5]), lines[2] and -(lines[2].points[1][5])
	local ahW, mhW, awW, mwW, giW = byKey(list, "autoHeight"), byKey(list, "maxH"), byKey(list, "autoWidth"), byKey(list, "maxW"), byKey(list, "globalResize")
	local hEnd = math.max(yOf(ahW) + ahW:GetHeight(), yOf(mhW) + mhW:GetHeight())
	local wEnd = math.max(yOf(awW) + awW:GetHeight(), yOf(mwW) + mwW:GetHeight())
	check(#lines == 2 and g1 >= hEnd and g1 < yOf(awW) and g2 > wEnd and g2 < yOf(giW) and hair == 0,
		skin .. ": a line between the height group and the width group, and between that and Global Inventory's; no hairlines (" .. #lines .. ", " .. hair .. ")")
	check(lines[1].color[4] > 0.45 and lines[1].color[4] == P.GROUP_LINE.alpha and yOf(awW) - hEnd >= 1 + P.GROUP_LINE.above + P.GROUP_LINE.below,
		skin .. ": stronger than a hairline (" .. lines[1].color[4] .. " to 0.45), with a little room")
	-- Scalable: Width and Height as they were
	-- (by design since 2.3.1-beta3, Shweep: "the hr between reg width and height and that for global needs more of a
	-- diffeentiator": the stronger group line between them, no hairlines; a "Drag the corner" note under them)
	n:Set("sizeMode", "fixed"); P:Refresh(); settle(M)
	order = cardRows(P)
	check(order == "step:fixW > step:fixH > check:globalResize > step:__globalW(in) > step:__globalH(in)" and #shownIn(P, "groupline") == 1,
		skin .. ": Scalable: Width and Height, then the group line, then Global Inventory's: " .. order)
	check(more(P, "Width & Height").sum.text == "540 wide and 560 tall", skin .. ": its line as before")   -- (by design since 2.5.0-beta20: new players start 540 wide)
	-- found by a search
	n:Set("sizeMode", "auto"); P:SetQuery("icons across"); settle(M)
	local found = false
	for _, w in ipairs(shownIn(P, "step")) do if w.key == "iconsAcross" then found = true end end
	check(found and #shownIn(P, "groupline") == 0, skin .. ": a search for icons across finds it (no group lines while searching)")
	P:SetQuery(""); settle(M)
	-- NEW
	check(P.NEW.release ~= "2.3" and P.NEW.keys.autoWidth == nil and P.NEW.keys.autoHeight == nil and P.NEW.keys.iconsAcross == nil
		and P.NEW.heads["window/Width & Height"] == nil,   -- (by design since 2.7.1-beta2: the list is a later release's now, 2.7's; written as "no longer this release's" so the next release's list needs no change here)
		skin .. ": Auto Width, Auto Height, Icons Across and the card were NEW in 2.3; 2.4's list does not carry them")   -- (by design since 2.4.0-beta1: each release's NEW list replaces the last; 2.4's no longer carries 2.3's)   -- (by design since 2.5.0-beta18: each release's NEW list replaces the last; it is 2.5's now, Teozard's two settings)
	P:Hide()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 9. Quick Setup: Auto Size, under Windows
------------------------------------------------------------------------
local function startQS(P, M) P:Show(); settle(M); P.frame.quick:GetScript("OnClick")(P.frame.quick); settle(M) end
local function cards(w)
	local t = {}
	for _, c in ipairs(w.cards) do if c:IsShown() then t[#t + 1] = c.label.text .. (c.off and "(off)" or "") .. (c.active and "*" or "") end end
	return table.concat(t, "|")
end
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P, QS = bootPanel(skin, { sizeMode = "auto" })
	startQS(P, M)
	local i = QS.IndexOf("autosize")
	local s = QS.STEPS[i]
	check(i == 4 and QS.STEPS[3].key == "windows" and s.name == "Auto Size" and s.sub == true and s.ask == "Grow with your items?" and s.line == nil,
		skin .. ": the fourth step, Auto Size, under Windows: Grow with your items?")
	check(#QS.STEPS == 15 and QS.KeyOf(i) == "autosize", skin .. ": thirteen steps now")   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	-- Your Setup: one step in, as Position and Collapsible
	local b = QS.col.rows[i]
	check(b.name.text == "Auto Size" and b.inset == QS.SUB_IN and b.guide and b.guideFirst and b.guideLast, skin .. ": in Your Setup, one step in under Windows, on its guide")
	QS:Go(i); settle(M)
	local picks, steps = shownIn(P, "pick"), shownIn(P, "step")
	table.sort(picks, function(a, b2) return yOf(a) < yOf(b2) end)
	local ah, aw = picks[1], picks[2]
	check(#picks == 2 and ah.key == "autoHeight" and aw.key == "autoWidth" and ah.text.text == "Auto Height" and aw.text.text == "Auto Width",
		skin .. ": Auto Height, then Auto Width")
	check(cards(ah) == "Off*|On" and cards(aw) == "Off*|On", skin .. ": each Off and On cards, Off chosen: " .. cards(ah) .. ", " .. cards(aw))
	check(ah.help.text == "You set the height with Max Height. Longer lists scroll." and aw.help.text == "You set the width with Max Width.", skin .. ": the help follows the card (Off)")   -- (by design since 2.3.1-beta3, Shweep: "the red text should only show when auto height or width is selected": no tradeoff line while Auto Height is off)   -- (by design since 2.3.0-beta3, his "go" on the reworded Auto Width and Auto Height: what each adjusts the size from)
	-- the numbers beside the cards, behind a soft rule
	local mh, ia, mw = byKey(steps, "maxH"), byKey(steps, "iconsAcross"), byKey(steps, "maxW")
	local function besideOf(pick, w) return w and w.rowX >= pick.rowX + pick.cardsW + P.BESIDE_GAP - 0.5 and yOf(w) >= yOf(pick) + pick.cardsTop - 0.5 and yOf(w) + w:GetHeight() <= yOf(pick) + pick.cardsTop + pick.cardsH + 0.5 end
	check(#steps == 3 and besideOf(ah, mh) and besideOf(aw, ia) and besideOf(aw, mw) and yOf(ia) < yOf(mw),
		skin .. ": Max Height beside Auto Height's cards; Icons Across and Max Width beside Auto Width's")
	check(ah.cards[1]:GetWidth() == P.BESIDE_CARD_W and ah.cardsW == 2 * P.BESIDE_CARD_W + 8, skin .. ": the cards narrower beside numbers (" .. ah.cards[1]:GetWidth() .. ")")
	local rules = shownIn(P, "vrule")
	check(#rules == 2 and rules[1].color[4] == 0.45, skin .. ": a soft rule between the cards and the numbers, each row")
	check(ia.offCover and ia.offCover.why == "Works only while Auto Width is on." and ia.help.text == "Works only while Auto Width is on." and not (ia.viewTag and ia.viewTag:IsShown()),
		skin .. ": Icons Across greyed while Auto Width is off, saying why (no view tag here: the help line says List view's way)")
	check(not mw.offCover or not mw.offCover:IsShown(), skin .. ": Max Width in use")
	-- the cards set the switches
	aw.cards[2]:GetScript("OnClick")(aw.cards[2]); settle(M)
	check(n.db.autoWidth == true, skin .. ": the On card turns Auto Width on")
	ah.cards[2]:GetScript("OnClick")(ah.cards[2]); settle(M)
	picks, steps = shownIn(P, "pick"), shownIn(P, "step")
	table.sort(picks, function(a, b2) return yOf(a) < yOf(b2) end)
	ah, aw = picks[1], picks[2]
	mh, ia, mw = byKey(steps, "maxH"), byKey(steps, "iconsAcross"), byKey(steps, "maxW")
	check(cards(ah) == "Off|On*" and cards(aw) == "Off|On*" and (ah.help.text:gsub("\n", " ")) == "Adjusts the height for you: to the items on your first tab. It grows upward, then downward once it reaches the top of your screen. " .. (n.SettingsPanel.HeightHelp(""):gsub("\n", ""))
		and (aw.help.text:gsub("\n", " ")) == "Adjusts the width for you: to your Icons Across in Icons view, or to your columns and longest item name in List view.", skin .. ": On: the help follows the card")   -- (by design since 2.3.0-beta3, his "go" on the reworded Auto Width and Auto Height: what each adjusts the size from)
	check(mh.help.text == "Not used while Auto Height is on." and mw.help.text == "Not used while Auto Width is on." and not ia.help:IsShown(), skin .. ": Max Height and Max Width greyed, saying why")
	check(QS.Says(s) == "Height and width" and QS.col.rows[i].value.text == "Height and width", skin .. ": Your Setup says it: " .. QS.Says(s))
	n:Set("autoWidth", false); settle(M)
	check(QS.Says(s) == "Height", skin .. ": Auto Height alone: " .. QS.Says(s))
	n:Set("autoHeight", false); n:Set("autoWidth", true); settle(M)
	check(QS.Says(s) == "Width", skin .. ": Auto Width alone: " .. QS.Says(s))
	n:Set("autoWidth", false); settle(M)
	check(QS.Says(s) == "Off", skin .. ": neither: " .. QS.Says(s))
	-- it fits the room a step has, in every state
	local room = 520 - (skin == "classic" and 34 or 50) - 46   -- (by design since 2.3.1: Classic's pages start under the title strip since 2.3.0-beta6, 34 down)
	local worst = 0
	for _, st in ipairs({ { "auto", false, false }, { "auto", true, false }, { "auto", false, true }, { "auto", true, true }, { "fixed", true, true } }) do
		n:Set("sizeMode", st[1]); n:Set("autoWidth", st[2]); n:Set("autoHeight", st[3]); QS:Go(i); settle(M)
		worst = math.max(worst, P.frame.child:GetHeight())
		-- the number rows never reach the help line under the cards
		picks = shownIn(P, "pick")
		for _, pk in ipairs(picks) do
			for _, w in ipairs(shownIn(P, "step")) do
				if yOf(w) > yOf(pk) and yOf(w) < yOf(pk) + pk:GetHeight() then
					local helpTop = yOf(pk) - pk.help.points[1][3]
					check(yOf(w) + w:GetHeight() <= helpTop + 0.5, skin .. ": " .. st[1] .. ": " .. w.key .. " ends above the help line")
				end
			end
		end
	end
	check(worst <= room, skin .. ": the step fits without scrolling in every state: " .. worst .. " of " .. room)
	-- Scalable: greyed, saying why
	n:Set("sizeMode", "fixed"); QS:Go(i); settle(M)
	-- (by design since 2.3.1-beta3, Shweep: "Fit to Items maybe gold"; "use \"set to\" not \"on\"". Next passes the step by
	-- now, on Scalable; it is opened here by QS:Go, as its greyed row in Your Setup still opens it)
	local WHY = "Works only with Window Size set to |cfffac775Fit to Items|r."
	picks, steps = shownIn(P, "pick"), shownIn(P, "step")
	table.sort(picks, function(a, b2) return yOf(a) < yOf(b2) end)
	local allGrey = true
	for _, w in ipairs(steps) do if not (w.offCover and w.offCover:IsShown() and w.offCover.why == WHY) then allGrey = false end end
	check(cards(picks[1]) == "Off(off)|On(off)" and cards(picks[2]) == "Off(off)|On(off)" and picks[1].help.text == WHY
		and picks[2].help.text == WHY and allGrey and #steps == 3, skin .. ": Scalable: every row greyed, saying why")
	check(QS.Says(s) == "", skin .. ": and Your Setup says nothing for it")
	-- where to find them
	local where = QS.Where(s)
	check(where == "Find these later in Settings > Windows.", skin .. ": " .. tostring(where))
	P:Hide()
	check((n.errors or 0) == 0, skin .. ": no errors")
end
-- the drawings: Auto Height's Off stops and scrolls, its On grows up; Auto Width's two the same window, a line with an
-- arrowhead at each end (Off) or end caps (On)
do
	local n = bootPanel("modern")
	local P = n.SettingsPanel
	local pics = P.PICTURES
	local function sig(spec) local t = {}; for _, r in ipairs(spec) do t[#t + 1] = table.concat({ r[1], r[2], r[3], r[4], r[5] }, ",") end; return table.concat(t, ";") end
	local hOff, hOn, wOff, wOn = pics.autoHeight[false](), pics.autoHeight[true](), pics.autoWidth[false](), pics.autoWidth[true]()
	local function has(spec, x, y, w, h) for _, r in ipairs(spec) do if r[1] == x and r[2] == y and r[3] == w and r[4] == h and r[5] == "accent" then return true end end end
	check(has(hOff, 85, 11, 3, 14) and not has(hOn, 85, 11, 3, 14) and has(hOn, 59, 4, 2, 3), "Auto Height: Off has the scrollbar's thumb, On the arrow up")
	local same = 0
	for i = 1, 16 do if sig({ wOff[i] }) == sig({ wOn[i] }) then same = same + 1 end end
	check(same == 16 and has(wOn, 26, 7, 1, 7) and has(wOn, 93, 7, 1, 7) and not has(wOff, 26, 7, 1, 7) and has(wOff, 24, 10, 1.6, 1.2) and has(wOff, 94.4, 10, 1.6, 1.2),
		"Auto Width: the same window both ways; On has end caps, Off an arrowhead at each end")
	check(sig(hOff) ~= sig(hOn) and sig(wOff) ~= sig(wOn), "each row's two drawings differ")
	for _, spec in ipairs({ hOff, hOn, wOff, wOn }) do
		local inside = true
		for _, r in ipairs(spec) do if r[1] < 0 or r[2] < 0 or r[1] + r[3] > 120 or r[2] + r[4] > 56 then inside = false end end
		check(inside, "every piece on the 120 by 56 field")
	end
end

------------------------------------------------------------------------
-- 10. The words: no dashes, Title Case names
------------------------------------------------------------------------
do
	local n = bootPanel("modern")
	local P, QS = n.SettingsPanel, n.QuickSetup
	local words = { P.AUTO_SIZE_WHY, P.SizeSummary(n.db), QS.TELL.autoBoth, QS.TELL.autoHeight, QS.TELL.autoWidth }
	for _, v in pairs(P.AUTO) do words[#words + 1] = v end
	local bad = {}
	for _, w in ipairs(words) do if w:find("\226\128\148", 1, true) or w:find("\226\128\147", 1, true) or w:lower():find("tick", 1, true) then bad[#bad + 1] = w end end
	check(#bad == 0, "no em or en dashes, no \"tick\": " .. table.concat(bad, " | "))
	for _, id in ipairs({ "autoHeight", "autoWidth", "iconsAcross", "maxW", "maxH" }) do
		local label = P.ROWS[id].label
		local title = label:gsub("(%a)(%w*)", function(a, b) return a:upper() .. b end)
		check(label == title, "the row's name in Title Case: " .. label)
	end
end
