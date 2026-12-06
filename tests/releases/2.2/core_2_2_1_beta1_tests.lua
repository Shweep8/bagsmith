-- ======== 2.2.1-beta1 (Shweep, 5 Dec: "that fixed it, hotfix pronto!") ========
-- A player on 2.2.0 (DimciGarette): "Current CPU went to 85% again making the game drop to like 30fps, what fixed it is
-- me hovering over items". A timing probe in their game: 534 full redraws of the bags window in 22 seconds, about 24 a
-- second, nothing in the bags changing; each ran the scrollbar decision three times. Their setup: Window Size on Fit to
-- Items at its cap (600 by 720), Icons view in Split View, Classic, tabs along the bottom, UI scale 0.95; Scalable
-- stopped it. In the mock: a list that overflows its area by 3 px without the scrollbar and fits with it (what their
-- packing gave) made 2.2.0 redraw 75 times in 30 frames. The bar flipped on each redraw, and the size retry after each
-- flip (the list re-anchored, its width unreadable until the next frame) counted as a real change.
-- Fixed (Frames/ViewList.lua View:Refresh, Frames/View.lua View:UpdateBarSpace): a redraw the window asks for itself
-- ("layout") is not a change; a bar shown in this generation stays until a real one; and more than View.SELF_LAYOUTS
-- self-asked redraws with nothing changed stop until something does.
local KINDS = {
	{ class = 4, subclass = 2, equip = "INVTYPE_FEET", q = 2 }, { class = 0, subclass = 5 }, { class = 7, subclass = 5 },
	{ class = 12, subclass = 0, q = 1 }, { class = 0, subclass = 1 }, { class = 0, subclass = 7 },
	{ class = 9, subclass = 0 }, { class = 15, subclass = 0 }, { class = 5, subclass = 0 }, { class = 0, subclass = 8 },
	{ class = 13, subclass = 0 }, { class = 2, subclass = 7, equip = "INVTYPE_WEAPON", q = 2 },
}
local THEIRS = { skin = "classic", view = "icons", splitView = true, sizeMode = "auto", maxW = 600, maxH = 720,
	tabPosition = "bottom", tabStyle = "icons", grp = "type", sort = "oldest", scale = 0.95 }
local function boot(profile, nItems)
	package.loaded.mock = nil
	local M = require("mock")
	local G = dofile("tests/layout.lua"); G.mode = "deferred"; G.install(M)
	M.sizes[0], M.sizes[1], M.sizes[2], M.sizes[3], M.sizes[4] = 16, 20, 20, 20, 20
	local slots = {}
	for b = 0, 4 do M.bags[b] = M.bags[b] or {}; for sl = 1, M.sizes[b] do slots[#slots + 1] = { b, sl } end end
	for i = 1, nItems or 90 do
		local k = KINDS[(i % #KINDS) + 1]
		M.put(slots[i][1], slots[i][2], { id = 1000 + i, name = "Thing " .. i, q = k.q or 1, count = 1, class = k.class, subclass = k.subclass, equip = k.equip, price = 5 })
	end
	local p = {}
	for k, v in pairs(profile) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.2.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, G
end
local function frames(M, k) for _ = 1, k do M.tick(); M.runTimers() end end
local function counting(V)
	local c = { n = 0 }
	local real = V.Refresh
	V.Refresh = function(...) c.n = c.n + 1; return real(...) end
	c.stop = function() V.Refresh = nil end
	return c
end
-- The list's height as their packing gave it: mode "edge" overflows the capped area by 3 px without the bar and fits
-- with it; "fits" fits at both widths; "over" overflows at both; nil is the real layout.
local function shape(V, cap)
	local real = V.Layout
	V.Layout = function(self, ...)
		local h = real(self, ...)
		if self.shapeMode == "edge" then return self.barHidden and (cap + 3) or (cap - 20)
		elseif self.shapeMode == "fits" then return cap - 120
		elseif self.shapeMode == "over" then return cap + 200 end
		return h
	end
end

------------------------------------------------------------------------
-- 1. Their setup, at the edge: the bar settles, and no redraw loop
------------------------------------------------------------------------
for _, setup in ipairs({
	{ "their setup (Classic, Split View, Fit to Items at its cap, 0.95)", THEIRS },
	{ "Modern, List view, Fit to Items", { skin = "modern", view = "list", sizeMode = "auto", maxW = 600, maxH = 720 } },
	{ "Classic, Icons, Scalable", { skin = "classic", view = "icons", sizeMode = "fixed", fixW = 600, fixH = 720 } },
}) do
	local tag, prof = setup[1], setup[2]
	local n, M = boot(prof, 90)
	ToggleAllBags(); frames(M, 12)
	local V = n.Window.main
	local cap = math.floor(V.scroll:GetHeight())
	check(cap > 100, tag .. ": (set up: the list area is laid out, " .. cap .. " px)")
	shape(V, cap)
	V.shapeMode = "edge"
	n:RefreshViews(true); frames(M, 12)
	local c = counting(V)
	frames(M, 30)
	c.stop()
	check(c.n == 0, tag .. ": at the edge, 30 frames with nothing changing: no redraw (" .. c.n .. "; 2.2.0: 75)")
	check(V.barHidden == false and V.scroll.ScrollBar:IsShown(), tag .. ": the bar stays shown (the list overflows without it)")
	check(not V.layoutHalted, tag .. ": settled by the bar, not by the safety net")
	-- a real change (an item looted) starts again, and settles the same way
	local c2 = counting(V)
	M.bags[0][16] = nil; M.fire("BAG_UPDATE_DELAYED"); frames(M, 40)
	c2.stop()
	check(c2.n <= 6, tag .. ": an item change, then 40 frames: a few redraws at most (" .. c2.n .. ")")
	check((n.errors or 0) == 0, tag .. ": no errors")
end

------------------------------------------------------------------------
-- 2. The bar still follows real changes
------------------------------------------------------------------------
do
	local n, M = boot(THEIRS, 90)
	ToggleAllBags(); frames(M, 12)
	local V = n.Window.main
	local cap = math.floor(V.scroll:GetHeight())
	shape(V, cap)
	V.shapeMode = "edge"; n:RefreshViews(true); frames(M, 12)
	check(V.barHidden == false, "(set up: at the edge, the bar shown)")
	V.shapeMode = "fits"; n:RefreshViews(true); frames(M, 12)
	check(V.barHidden == true and not V.scroll.ScrollBar:IsShown(), "items gone so everything fits: the bar hides (a real change)")
	V.shapeMode = "over"; n:RefreshViews(true); frames(M, 12)
	check(V.barHidden == false and V.scroll.ScrollBar:IsShown(), "items added so the list overflows: the bar shows")
	-- the pointer over the window: hiding still waits for it, and nothing loops meanwhile
	V.shapeMode = "fits"
	V.frame.IsMouseOver = function() return true end
	n:RefreshViews(true); frames(M, 6)
	local c = counting(V)
	frames(M, 30)
	c.stop()
	check(V.held and c.n == 0, "the pointer over the window: the bar's hiding waits, with no redraws (" .. c.n .. ")")
	V.frame.IsMouseOver = function() return false end
	frames(M, 12)
	check(not V.held and V.barHidden == true, "the pointer leaves: the tidy-up hides it")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. The safety net
------------------------------------------------------------------------
do
	local n, M = boot(THEIRS, 60)
	ToggleAllBags(); frames(M, 12)
	local V = n.Window.main
	n.db.debug = true
	local said = {}
	local print0 = n.Print
	n.Print = function(self, fmt, ...) said[#said + 1] = select("#", ...) > 0 and fmt:format(...) or tostring(fmt); return print0(self, fmt, ...) end
	local layouts = 0
	local realLayout = V.Layout
	V.Layout = function(...) layouts = layouts + 1; return realLayout(...) end
	n:RefreshViews(true)   -- a real change: the count starts again
	layouts = 0
	for _ = 1, 30 do V:Refresh(true, "layout") end
	check(layouts == n.View.SELF_LAYOUTS, "30 self-asked redraws with nothing changed: only " .. n.View.SELF_LAYOUTS .. " lay out (" .. layouts .. ")")
	check(V.layoutHalted == true, "then the window waits")
	local lines = 0
	for _, l in ipairs(said) do if l:find("kept asking for itself", 1, true) then lines = lines + 1 end end
	check(lines == 1, "/bs debug says so once (" .. lines .. ")")
	layouts = 0
	n:RefreshViews(true)
	check(layouts == 1 and not V.layoutHalted, "a real change lays it out again and lifts the wait")
	check(n.View.SELF_LAYOUTS > 10, "the limit is above the size retries an opening may need (10)")
	n.Print, V.Layout, n.db.debug = print0, nil, false
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. Opening still lays the list out at its real width (the size retries are self-asked now)
------------------------------------------------------------------------
for _, prof in ipairs({ THEIRS, { skin = "modern", view = "list", sizeMode = "auto" } }) do
	local n, M = boot(prof, 40)
	ToggleAllBags(); frames(M, 12)
	local V = n.Window.main
	local w = V.scroll:GetWidth()
	check(V.trustedRowWidth and math.abs(V.trustedRowWidth - math.floor(w)) <= 1 and not V.layoutHalted,
		prof.skin .. " " .. prof.view .. ": opened, laid out at the list's real width (" .. tostring(V.trustedRowWidth) .. " of " .. tostring(w) .. ")")
	ToggleAllBags(); frames(M, 4); ToggleAllBags(); frames(M, 12)
	check(not V.layoutHalted and (n.errors or 0) == 0, prof.skin .. " " .. prof.view .. ": closed and opened again, fine")
end

------------------------------------------------------------------------
-- 5. The version and the changelog
------------------------------------------------------------------------
do
	local f = io.open("BagSmith/BagSmith.toc"); local toc = f:read("*a"); f:close()
	local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
	check(ver == "2.2.1-beta1" or ver == "2.2.1" or (tonumber(ver:match("^2%.(%d+)%.")) or 0) * 100 + (tonumber(ver:match("^2%.%d+%.(%d+)")) or 0) > 201, "the TOC says 2.2.1-beta1 or later: " .. ver)   -- (by design since 2.2.1: the version moves on, to the release)
	f = io.open("BagSmith/CHANGELOG.md"); local log = f:read("*a"); f:close()
	local sec = ("\n" .. log):match("\n## 2%.2%.1\n(.-)\n## 2%.2%.0\n") or ""   -- (by design since 2.3.0-beta1: the 2.3.0 section goes above 2.2.1's; the section found wherever it is)
	check(sec:find("Fit to Items", 1, true) ~= nil and sec:find("settle", 1, true) ~= nil, "the changelog's 2.2.1 section (it opened the changelog until 2.3.0) tells of the fix")   -- (by design since 2.3.0-beta1: the 2.3.0 section goes above 2.2.1's)
	local long = false
	for line in (sec .. "\n"):gmatch("(.-)\n") do if #line > 116 then long = true end end
	check(not long and not sec:find("\226\128\148", 1, true) and not sec:find(";", 1, true), "no line over 116 characters, no em dash, no semicolon")
end
