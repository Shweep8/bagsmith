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
-- (2.3.0-beta3, the test-speed standard: this set ran 58 s, so it is in two: sections 1 and 2 here, the settings and the
-- geometry sample; sections 3 to 10 in core_2_3_0_beta2_autosize_b_tests.lua. Same helpers at the top of each.)

------------------------------------------------------------------------
-- 1. The settings: both off for everyone, Icons Across 14, kept within its range
------------------------------------------------------------------------
do
	local n, M = boot({ skin = "modern", sizeMode = "auto" }, "few")
	check(n.db.autoWidth == false and n.db.autoHeight == false and n.db.iconsAcross == 14, "both off for everyone, Icons Across 14 to start")
	check(n.DEFAULTS.autoWidth == false and n.DEFAULTS.autoHeight == false and n.DEFAULTS.iconsAcross == 14, "and in a profile made new")
	n:Set("iconsAcross", 3); local lo = n.db.iconsAcross
	n:Set("iconsAcross", 99); local hi = n.db.iconsAcross
	n:Set("iconsAcross", 15.4); local mid = n.db.iconsAcross
	check(lo == 8 and hi == 40 and mid == 15, "Icons Across kept from 8 to 40, a whole number: " .. lo .. ", " .. hi .. ", " .. mid)
	check(n:Set("autoWidth", "yes") == false and n.db.autoWidth == false, "a switch takes true or false only")
	local V = open(n, M)
	-- an update changes nothing: with both off the bags window is as Fit to Items has always made it
	check(near(V.frame:GetWidth(), n.db.maxW) and not V.autoWide and V:AutoListWidth() == nil, "both off: the window is Max Width wide, as before (" .. V.frame:GetWidth() .. ")")
	check(V.frame:GetHeight() <= n.db.maxH, "and no taller than Max Height")
	check((n.errors or 0) == 0, "no errors")
	-- a 2.2 profile (no such keys) loads with both off
	local n2 = boot({ skin = "classic", sizeMode = "auto", maxW = 600, maxH = 640 }, "few")
	check(n2.db.autoWidth == false and n2.db.autoHeight == false and n2.db.iconsAcross == 14 and n2.db.maxW == 600, "a profile saved by 2.2 loads with both off, its own sizes kept")
end

------------------------------------------------------------------------
-- 2. The geometry, over Full, Split and Compact x Auto Width x Auto Height x both skins x tabs bottom, left and right x
--    small, default and large icons x Icons Across at its floor, odd and large x few, full and taller-than-the-screen
--    bags: a sample of the product with every value of every dimension, and the riskiest all there (Auto Width on with
--    the bar shown, by the screen or by Max Height, in every layout, skin and tab position).
------------------------------------------------------------------------
local LAYOUTS, SKINS, TABS = { "full", "split", "compact" }, { "modern", "classic" }, { "bottom", "left", "right" }
local ICONS, ACROSS = { 24, 37, 48 }, { 8, 13, 24 }
local combos = {}
local function add(c) combos[#combos + 1] = c end
do
	local k = 0
	-- the riskiest: Auto Width on with the bar shown, every layout and skin, both ways the bar comes: the list taller than
	-- the screen with Auto Height on (the screen stops it), and with Auto Height off (Max Height stops it); the tabs,
	-- icon sizes and Icons Across turning over (each tab position four times)
	for _, ah in ipairs({ true, false }) do for _, skin in ipairs(SKINS) do for _, layout in ipairs(LAYOUTS) do
		k = k + 1
		add({ skin = skin, layout = layout, tabs = TABS[k % 3 + 1], aw = true, ah = ah, bags = "tall", icon = ICONS[(k + 1) % 3 + 1], across = ACROSS[(k + 2) % 3 + 1] })
	end end end
	-- the rest: each switch both ways with few and full bags, the other dimensions turning over
	for _, aw in ipairs({ false, true }) do for _, ah in ipairs({ false, true }) do for _, bags in ipairs({ "few", "full" }) do
		k = k + 1
		add({ skin = SKINS[k % 2 + 1], layout = LAYOUTS[k % 3 + 1], tabs = TABS[(k + 1) % 3 + 1], aw = aw, ah = ah, bags = bags, icon = ICONS[(k + 1) % 3 + 1], across = ACROSS[(k + 2) % 3 + 1] })
	end end end
	-- off and off with tall bags too (Max Height and Max Width as ever)
	add({ skin = "classic", layout = "split", tabs = "left", aw = false, ah = false, bags = "tall", icon = 37, across = 14 })
	add({ skin = "modern", layout = "compact", tabs = "bottom", aw = false, ah = true, bags = "tall", icon = 37, across = 14 })
end
-- every value of every dimension is in the sample
do
	local seen = {}
	for _, c in ipairs(combos) do
		for _, d in ipairs({ "skin", "layout", "tabs", "aw", "ah", "bags", "icon", "across" }) do seen[d .. "=" .. tostring(c[d])] = true end
	end
	local missing = {}
	for d, list in pairs({ skin = SKINS, layout = LAYOUTS, tabs = TABS, aw = { true, false }, ah = { true, false }, bags = { "few", "full", "tall" }, icon = ICONS, across = ACROSS }) do
		for _, v in ipairs(list) do if not seen[d .. "=" .. tostring(v)] then missing[#missing + 1] = d .. "=" .. tostring(v) end end
	end
	check(#missing == 0, "(the sample covers every value of every dimension: " .. #combos .. " combinations; missing " .. table.concat(missing, ", ") .. ")")
end
-- one boot per skin and bag size; the rest set live
local byBoot = {}
for _, c in ipairs(combos) do
	local key = c.skin .. ":" .. c.bags
	byBoot[key] = byBoot[key] or {}
	table.insert(byBoot[key], c)
end
local bootKeys = {}
for key in pairs(byBoot) do bootKeys[#bootKeys + 1] = key end
table.sort(bootKeys)
local totals = { n = 0, barScreen = 0, barMax = 0, clampedW = 0 }
for _, key in ipairs(bootKeys) do
	local skin, bags = key:match("^(%a+):(%a+)$")
	-- taller than the screen: a small one (1366 by 640), and a Max Height that keeps the window on it
	local small = bags == "tall"
	local n, M, G = boot({ skin = skin, sizeMode = "auto", view = "icons", maxW = 680, maxH = small and 460 or 720 }, bags, nil, small and { 1366, 640 } or nil)
	local V = open(n, M)
	for _, c in ipairs(byBoot[key]) do
		local tag = ("%s %s, tabs %s, Auto Width %s, Auto Height %s, %s bags, icons %d, %d across"):format(c.skin, c.layout, c.tabs,
			c.aw and "on" or "off", c.ah and "on" or "off", c.bags, c.icon, c.across)
		for k, v in pairs(layoutOf(c.layout)) do n.db[k] = v end
		n.db.tabPosition = c.tabs
		n.db.iconSize, n.db.iconsAcross = c.icon, c.across
		n.db.autoWidth, n.db.autoHeight = c.aw, c.ah
		n:Fire("SETTINGS_CHANGED"); frames(M, 10)
		local f = V.frame
		local W, H = f:GetWidth(), f:GetHeight()
		local L, B, R, T = G.resolve(f)
		local bar = barShown(V)
		local chrome = V:AutoChrome()
		-- the width
		if c.aw then
			local want = formula(n, V)
			local lane = V:BarLane()
			local least = V:MinWidthNow() - chrome   -- (by design since 2.3.0-beta7: the least width keeps no lane for the bar, which is added outside while it shows)
			local room = (G.W - 80 - n.View.AUTO_MARGIN) - ((c.tabs == "left") and (V.tabs:GetWidth() - n.View.TAB_LAP[c.skin]) or 0) - chrome - lane
			local list = math.ceil(math.max(least, math.min(want, room)))
			if list ~= math.ceil(want) then totals.clampedW = totals.clampedW + 1 end
			check(near(V.planWidth, list) and near(W, math.max(list + chrome + (bar and lane or 0), V.minWidth or 0)),
				tag .. ": the list " .. tostring(V.planWidth) .. " wide (formula " .. want .. ", kept to " .. list .. "), the window " .. W .. " (chrome " .. chrome .. (bar and ", the bar's lane" or "") .. ")")
		else
			check(near(W, math.max(n.db.maxW, V.minWidth or 0)) and not V.autoWide, tag .. ": Auto Width off: Max Width as ever (" .. W .. ")")
		end
		-- nothing past the screen's edges, the tabs neither
		local tL, _, tR = G.resolve(V.tabs)
		check(L >= -0.5 and R <= G.W + 0.5 and T <= G.H + 0.5 and B >= -0.5 and (not V.tabs:IsShown() or not tL or (tL >= -0.5 and tR <= G.W + 0.5)),
			tag .. (": on the screen: %d,%d to %d,%d"):format(L, B, R, T))
		-- the height
		local roomH = G.H - 140 - n.View.AUTO_MARGIN
		-- (by design since 2.3.1-beta1: then the room below the bottom edge, 10 from the screen's bottom and clear of tabs
		-- hanging below)
		local hang = (V.tabsOut and not V.tabsSide and not V.tabsAway and V.tabs and V.tabs:IsShown()) and V.tabs:GetHeight() or 0
		local roomDown = math.max(0, math.floor(140 - hang - n.View.AUTO_MARGIN))
		if c.ah then
			local cap = math.max(300, math.floor(roomH) + roomDown)
			check(near(H, math.min(cap, math.max(V.autoHeight, V.tabMinHeight or 0))), tag .. ": as tall as the items need (" .. tostring(V.autoHeight) .. "), up to the screen (" .. cap .. "): " .. H)
			check(bar == (V.autoHeight > cap + 0.5), tag .. ": the bar shows only when the screen stops the height (" .. tostring(bar) .. ")")
			if bar then totals.barScreen = totals.barScreen + 1 end
		else
			check(H <= n.db.maxH + 0.5 and bar == (V.autoHeight > n.db.maxH + 0.5), tag .. ": Max Height as ever, the bar when it stops the list (" .. H .. ", " .. tostring(bar) .. ")")
			if bar and c.aw then totals.barMax = totals.barMax + 1 end
		end
		-- inside the list: nothing past its width, nothing under the bar, no two things on top of each other
		local items = placed(V, G)
		local sL, _, sR = G.resolve(V.scroll)
		local cL = G.resolve(V.child)
		local over, under, clash = 0, 0, 0
		for i, a in ipairs(items) do
			if a.x < -0.5 or a.x + a.w > V.planWidth + 0.5 then over = over + 1 end
			if cL + a.x + a.w > sR + 0.5 then under = under + 1 end
			for j = i + 1, #items do
				local b = items[j]
				if a.x < b.x + b.w - 0.5 and b.x < a.x + a.w - 0.5 and a.y < b.y + b.h - 0.5 and b.y < a.y + a.h - 0.5 then clash = clash + 1 end
			end
		end
		check(#items > 0 and over == 0 and under == 0 and clash == 0 and near(sR - sL, W - chrome - (bar and V:BarLane() or 0), 1),
			tag .. (": %d laid out, none past the list's width (%d), under the bar (%d) or on another (%d)"):format(#items, over, under, clash))
		-- Full Width: no row longer than Icons Across, and a row that wraps on to another is exactly that long (when the
		-- window isn't kept wider or narrower)
		if c.aw and c.layout == "full" and near(V.planWidth, math.ceil(formula(n, V))) then
			local rows, order = {}, {}
			for _, a in ipairs(items) do
				local y = math.floor(a.y + 0.5)
				if not rows[y] then rows[y] = { n = 0 }; order[#order + 1] = y end
				if a.head then rows[y].head = true else rows[y].n = rows[y].n + 1 end
			end
			table.sort(order)
			local longest, wrapsShort = 0, 0
			for i, y in ipairs(order) do
				local r, nx = rows[y], rows[order[i + 1] or -1]
				longest = math.max(longest, r.n)
				if r.n > 0 and nx and not nx.head and nx.n > 0 and r.n ~= c.across then wrapsShort = wrapsShort + 1 end
			end
			check(longest <= c.across and wrapsShort == 0, tag .. ": rows of at most " .. c.across .. " icons, a wrapping row exactly that (" .. longest .. ", " .. wrapsShort .. ")")
		end
		-- 30 frames with nothing changing: no redraw
		local cnt = counting(V)
		frames(M, 30)
		cnt.stop()
		check(cnt.n == 0 and not V.layoutHalted, tag .. ": 30 idle frames, no redraw (" .. cnt.n .. ")")
		totals.n = totals.n + 1
	end
	check((n.errors or 0) == 0, key .. ": no errors")
end
check(totals.n == #combos and totals.barScreen >= 5 and totals.barMax >= 5, ("(the sample ran: %d combinations, the bar shown by the screen in %d and by Max Height with Auto Width in %d; %d widths kept by the floor or the screen)"):format(totals.n, totals.barScreen, totals.barMax, totals.clampedW))

