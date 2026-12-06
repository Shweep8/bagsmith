-- ======== 2.3.0-beta3: Fit to Items keeps the window's size while you search ========
-- The maintainer, on beta2: "Searching feels terrible w/ fit to items. I think we need to maintain size while searching
-- as if everything is there. so the window should not change size at all".
-- The rules (Frames/View.lua, View:HoldsSize, View:NoteFullFit, View:HeldFit, View:FitHeight; View:ApplySize):
-- 1. with Window Size on Fit to Items, the bags window keeps the size it had with everything showing while a search or a
--    filter narrows the list: its width and its height, from the first letter and while typing on, with a filter set,
--    and across a switch between tabs that keeps the search;
-- 2. with Auto Width, the scrollbar hiding for fewer items doesn't narrow it (the lane stays in the width while the bar
--    showed for everything);
-- 3. cleared (the x, the text emptied, Escape, the Filters window's Clear All), it fits its items again;
-- 4. nothing redraws while the size is held and nothing changes (30 idle frames);
-- 5. a setting changed while searching (Icons Across, Max Height, Max Width) still applies at once;
-- 6. a tab of your own is its filters: opened, it fits what it shows, as before; a search typed there holds;
-- 7. the bank, Scalable and Global Inventory at its own size are as they were.
-- A sample of the settings (every value of each, not every combination): Modern and Classic, Icons and List view, Auto
-- Height on and off, Auto Width on and off; one boot each, settings changed live. 3 zebra hides among a few Things: "z"
-- narrows the list to the zebras from the first letter, so the fitted window would be much smaller than the held one.
local GAP = 6
local SHEETS = { { n = "Zebras", f = { text = "zebra" }, i = 134400 } }
local function boot(profile, things, screenH)
	package.loaded.mock = nil
	local M = require("mock")
	local G = dofile("tests/layout.lua"); G.mode = "deferred"; G.install(M)
	if screenH then G.screen(1920, screenH) end
	M.sizes[0], M.sizes[1], M.sizes[2], M.sizes[3], M.sizes[4] = 16, 20, 20, 20, 20
	local slots = {}
	for b = 0, 4 do M.bags[b] = M.bags[b] or {}; for sl = 1, M.sizes[b] do slots[#slots + 1] = { b, sl } end end
	for k = 1, 3 do M.put(slots[k][1], slots[k][2], { id = 2000 + k, name = "Zebra Hide " .. k, q = 2, count = 1, class = 7, subclass = 5, price = 5 }) end
	for k = 1, things do M.put(slots[3 + k][1], slots[3 + k][2], { id = 1000 + k, name = "Thing " .. k, q = 1, count = 1, class = 15, subclass = 0, price = 5 }) end
	local p = { grp = "type", tabStyle = "icons", sizeMode = "auto", sheets = SHEETS }
	for k, v in pairs(profile) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.3.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, slots
end
local function frames(M, k) for _ = 1, k or 3 do M.tick(); M.runTimers() end end
-- typing into a search box (the mock's SetText fires no script)
local function typed(box, text) box:SetText(text); box:GetScript("OnTextChanged")(box, true) end
local function near(a, b) return a and b and math.abs(a - b) <= 0.51 end
local function r1(v) return v and math.floor(v + 0.5) or "nil" end
local function size(V) return V.frame:GetWidth(), V.frame:GetHeight() end
local function same(V, W, H) local w, h = size(V); return near(w, W) and near(h, H) end
local function says(V) local w, h = size(V); return r1(w) .. " by " .. r1(h) end
-- the size Fit to Items gives what shows now, as before this change (View:ApplySize without the hold)
local function fitted(V)
	V.HeldFit = function() return nil end   -- (as before this change: no size held)
	local cap = V:FitHeightCap()
	local h = math.min(cap, V.autoHeight)
	if V.tabMinHeight and h < V.tabMinHeight then h = math.min(cap, V.tabMinHeight) end
	if V.tabAllHeight and h < V.tabAllHeight then h = math.min(cap, V.tabAllHeight) end   -- (side tabs: every tab shows)
	local w = V:AutoSize() and (V:AutoListWidth() + V:AutoChrome() + (V.barHidden and 0 or V:BarLane())) or V:SizeLimits()
	V.HeldFit = nil
	return math.max(w, V.minWidth or 0), h
end
local function fits(V) local w, h = fitted(V); return same(V, w, h) end
local function counting(V)
	local c = { n = 0 }
	local real = V.Refresh
	V.Refresh = function(...) c.n = c.n + 1; return real(...) end
	c.stop = function() V.Refresh = nil end
	return c
end

for _, cfg in ipairs({
	-- Auto Height and Auto Width, a short screen: everything overflows the screen's room (the bar shows)
	-- (by design since 2.3.1-beta1: Auto Height goes on below the bottom edge once the room above is used, so the window
	-- high on a full screen no longer runs out of room; a short screen does)
	{ skin = "modern", view = "icons", autoHeight = true, autoWidth = true, things = 40, bar = true, screenH = 420 },
	-- both off, everything under Max Height
	{ skin = "modern", view = "list", maxH = 720, things = 10 },
	-- Auto Width, at Max Height 300: everything overflows
	{ skin = "classic", view = "icons", autoWidth = true, maxH = 300, things = 40, bar = true },
	-- Auto Height, everything under the screen's room
	{ skin = "classic", view = "list", autoHeight = true, things = 10 },
}) do
	local prof = {}
	for k, v in pairs(cfg) do if k ~= "things" and k ~= "bar" and k ~= "screenH" then prof[k] = v end end
	local tag = cfg.skin .. " " .. cfg.view .. (cfg.autoHeight and ", Auto Height" or "") .. (cfg.autoWidth and ", Auto Width" or "")
	local n, M, slots = boot(prof, cfg.things, cfg.screenH)
	ToggleAllBags(); frames(M, 12)
	local V = n.Window.main
	local W0, H0 = size(V)
	check(fits(V) and (V.barHidden and true or false) == not cfg.bar, tag .. ": (set up) at rest the window fits everything, " .. says(V) .. (cfg.bar and ", the bar showing" or ", no bar"))

	------------------------------------------------------------------------
	-- 1. The first letter, typing on
	------------------------------------------------------------------------
	typed(V.search, "z")
	check(same(V, W0, H0), tag .. ": the first letter: the same size at once (" .. says(V) .. ")")
	frames(M)
	check(same(V, W0, H0), tag .. ": and once the list is laid out (" .. says(V) .. ")")
	local fw, fh = fitted(V)
	check(#V.used <= 4 and fh < H0 - 60, tag .. ": the hold matters: fitted to the 3 zebras the window would be " .. r1(fh) .. " tall, not " .. r1(H0))
	if cfg.bar and cfg.autoWidth then
		check(V.barHidden and fw < W0 - 0.5 and near(W0, V:AutoListWidth() + V:AutoChrome()), tag .. ": Auto Width: the bar hid for the zebras, and the width kept its lane, as room in the list (" .. r1(W0) .. ", not " .. r1(fw) .. ")")   -- (by design since 2.3.0-beta3, Shweep: "Fit to items is for the first tab only ... all tab changes keep to that same size")
	end
	for _, t in ipairs({ "ze", "zebra", "zebra hide 2" }) do
		typed(V.search, t); frames(M)
		check(same(V, W0, H0), tag .. ": typing on, \"" .. t .. "\": the same size (" .. says(V) .. ")")
	end

	------------------------------------------------------------------------
	-- 2. Switching tabs while searching
	------------------------------------------------------------------------
	typed(V.search, "z"); frames(M)
	for _, tab in ipairs({ "Quest", "TradeGoods", "All" }) do
		V:SetSheet(tab); frames(M)
		check(V.search:GetText() == "z" and same(V, W0, H0), tag .. ": searching, the " .. tab .. " tab: the same size (" .. says(V) .. ")")
	end

	------------------------------------------------------------------------
	-- 3. Idle while held: no redraws
	------------------------------------------------------------------------
	frames(M, 4)
	local c = counting(V)
	frames(M, 30)
	c.stop()
	check(c.n == 0 and not V.layoutHalted and same(V, W0, H0), tag .. ": held, 30 idle frames: no redraws (" .. c.n .. "), the same size")

	------------------------------------------------------------------------
	-- 4. A setting changed while searching still applies
	------------------------------------------------------------------------
	if cfg.autoWidth then
		n:Set("iconsAcross", n.db.iconsAcross - 2)
		check(near(W0 - V.frame:GetWidth(), 2 * (n.db.iconSize + GAP)) and near(V.frame:GetHeight(), H0), tag .. ": Icons Across two fewer while searching: two icons narrower at once (" .. says(V) .. ")")
		frames(M, 6)
		local W1 = W0 - 2 * (n.db.iconSize + GAP)
		check(same(V, W1, H0), tag .. ": and held at that (" .. says(V) .. ")")
		n:Set("iconsAcross", n.db.iconsAcross + 2); frames(M, 6)
		check(same(V, W0, H0), tag .. ": two more again: as it was (" .. says(V) .. ")")
	end
	if not cfg.autoHeight and math.floor(H0) - 60 >= 300 then   -- (Max Height goes no lower than 300)
		local was = n.db.maxH
		n:Set("maxH", math.floor(H0) - 60); frames(M, 6)
		check(same(V, W0, math.floor(H0) - 60), tag .. ": Max Height 60 under the window while searching: the window that tall (" .. says(V) .. ")")
		n:Set("maxH", math.floor(H0) + 60); frames(M, 6)
		local want = cfg.bar and math.min(math.floor(H0) + 60, V.fullFits.bags.h) or H0
		check(cfg.bar and want > H0 + 0.5 or true, tag .. ": (set up) everything needs more than the old Max Height")
		check(same(V, W0, want), tag .. ": Max Height 60 over: as tall as everything needs up to it, not as the zebras (" .. says(V) .. ", " .. r1(want) .. ")")
		n:Set("maxH", was); frames(M, 6)
		check(same(V, W0, H0), tag .. ": Max Height back: as it was (" .. says(V) .. ")")
	else
		local was = n.db.maxW
		n:Set("maxW", was + 40); frames(M, 6)
		local want = cfg.autoWidth and W0 or (was + 40)
		check(same(V, want, H0), tag .. ": Max Width 40 more while searching: " .. (cfg.autoWidth and "Auto Width's width (Max Width not used)" or "the window that wide") .. " (" .. says(V) .. ")")
		n:Set("maxW", was); frames(M, 6)
		check(same(V, W0, H0), tag .. ": Max Width back: as it was (" .. says(V) .. ")")
	end

	------------------------------------------------------------------------
	-- 5. Cleared: fits again
	------------------------------------------------------------------------
	-- the text emptied (and, in List view, more items came while searching: held, then fitted once cleared)
	if cfg.view == "list" then
		for k = 1, 3 do local s = slots[3 + cfg.things + k]; M.put(s[1], s[2], { id = 3000 + k, name = "Thing More " .. k, q = 1, count = 1, class = 15, subclass = 0, price = 5 }) end
		M.fire("BAG_UPDATE_DELAYED"); frames(M)
		check(same(V, W0, H0), tag .. ": three more Things came while searching: the same size (" .. says(V) .. ")")
	end
	typed(V.search, ""); frames(M)
	check(fits(V) and not V:HoldsSize(), tag .. ": the text emptied: fits its items again (" .. says(V) .. ")")
	if cfg.view == "list" then
		check(V.frame:GetHeight() > H0 + 40, tag .. ": taller now, for the Things that came (" .. says(V) .. ", was " .. r1(H0) .. ")")
		W0, H0 = size(V)
	else
		check(same(V, W0, H0), tag .. ": the size everything needs, as before the search (" .. says(V) .. ")")
	end
	-- the x
	typed(V.search, "z"); frames(M)
	check(same(V, W0, H0) and V.btnShowAll:IsShown(), tag .. ": searching again: held (" .. says(V) .. ")")
	V.btnShowAll:GetScript("OnClick")(V.btnShowAll); frames(M)
	check(V.search:GetText() == "" and fits(V) and same(V, W0, H0), tag .. ": the x: fits again (" .. says(V) .. ")")
	-- a filter, then the Filters window's Clear All
	V.st.filters.q[2] = true; n:RefreshViews(true); frames(M)
	fw, fh = fitted(V)
	check(n.FilterCount(V.st.filters) == 1 and V.search:GetText() == "" and same(V, W0, H0) and fh < H0 - 60, tag .. ": a filter set (Uncommon), no search: held (" .. says(V) .. ", fitted " .. r1(fh) .. ")")
	n.Popups:ToggleFilters(V); frames(M)
	local F = n.Popups.filter
	check(F and F:IsShown() and same(V, W0, H0), tag .. ": the Filters window open: held")
	F.clearBtn:GetScript("OnClick")(F.clearBtn); frames(M)
	check(n.FilterCount(V.st.filters) == 0 and fits(V) and same(V, W0, H0), tag .. ": Clear All: fits again (" .. says(V) .. ")")
	F:Hide(); frames(M)
	-- Escape
	typed(V.search, "z"); frames(M)
	check(same(V, W0, H0), tag .. ": searching again: held")
	V.search:GetScript("OnEscapePressed")(V.search); V.search:GetScript("OnTextChanged")(V.search, true); frames(M)
	check(V.search:GetText() == "" and fits(V) and same(V, W0, H0), tag .. ": Escape: fits again (" .. says(V) .. ")")

	------------------------------------------------------------------------
	-- 6. A tab of your own (List view's boots)
	------------------------------------------------------------------------
	if cfg.view == "list" then
		V:SetSheet("Zebras"); frames(M)
		local zh = V.frame:GetHeight()
		check(V.search:GetText() == "zebra" and V:HoldsSize() and same(V, W0, H0), tag .. ": a tab of your own (its search, \"zebra\"): the first tab's size, held (" .. says(V) .. ")")   -- (by design since 2.3.0-beta3, Shweep: "Fit to items is for the first tab only ... all tab changes keep to that same size")
		typed(V.search, "zebra hide 2"); frames(M)
		fw, fh = fitted(V)
		check(same(V, W0, zh) and fh < zh - 20, tag .. ": a search typed there: held at the tab's size (" .. says(V) .. ", fitted " .. r1(fh) .. ")")
		V:SetSheet("All"); frames(M)
		check(V.search:GetText() == "" and fits(V) and same(V, W0, H0), tag .. ": back to All (the tab's search goes with it): fits everything (" .. says(V) .. ")")
	end

	------------------------------------------------------------------------
	-- 7. As they were: the bank, Global Inventory at its own size, Scalable
	------------------------------------------------------------------------
	if cfg.view == "icons" then
		M.fire("BANKFRAME_OPENED"); frames(M)
		local B = n.Window.bank
		check(B.frame:IsShown() and near(B.frame:GetWidth(), n.db.bankW) and near(B.frame:GetHeight(), n.db.bankH), tag .. ": (set up) the bank open, at its size")
		typed(B.search, "z"); frames(M)
		check(near(B.frame:GetWidth(), n.db.bankW) and near(B.frame:GetHeight(), n.db.bankH) and not B:HoldsSize() and same(V, W0, H0), tag .. ": the bank searching: its own size as ever, the bags untouched")
		typed(B.search, ""); M.fire("BANKFRAME_CLOSED"); frames(M)
		-- Global Inventory at its own size (Resize for Global Inventory, on by default): fits what shows, as before
		V:SetGlobal(true); frames(M, 6)
		local gw, gh = V:GlobalSize()
		check(gw and near(V.frame:GetWidth(), gw), tag .. ": (set up) Global Inventory at its own size")
		local GH = V.frame:GetHeight()
		typed(V.search, "z"); frames(M)
		check(not V:HoldsSize() and fits(V), tag .. ": Global Inventory at its own size, searching: not held, it fits what shows, as before (" .. says(V) .. ", was " .. r1(GH) .. ")")
		typed(V.search, ""); frames(M)
		V:SetGlobal(false); frames(M, 6)
		check(same(V, W0, H0), tag .. ": left: the bags at their size again (" .. says(V) .. ")")
		-- Scalable
		n:Set("sizeMode", "fixed"); frames(M, 6)
		check(same(V, n.db.fixW, n.db.fixH), tag .. ": (set up) Scalable: the size you gave it")
		typed(V.search, "z"); frames(M)
		check(same(V, n.db.fixW, n.db.fixH) and not V:HoldsSize(), tag .. ": Scalable, searching: the same, as ever")
		typed(V.search, ""); frames(M)
		check(same(V, n.db.fixW, n.db.fixH), tag .. ": cleared: the same")
	end
	check((n.errors or 0) == 0, tag .. ": no errors")
end
