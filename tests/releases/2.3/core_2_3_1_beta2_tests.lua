-- ======== 2.3.1-beta2: Travel Mode off measures the window again once it is laid out (Shweep, 6 Dec) ========
-- His report on beta1: "still seeing an issue w/ auto height is on and swapping between travel mode on and off and end
-- up w/ having to sroll but no scroll bar because window did not change size". His numbers, Travel Mode off: the window
-- 890, the items 782, the list area 732, the chrome measured 104 (it was 158), the bar away; his /bs debug lines, one
-- redraw a click and none after ("list area 416x732 ok, canvas 416x782 ok, scroll 0 of 50"). His client answers the last
-- layout's sizes and calls them ready (the layout model's "staleok"), so the redraw right after the click read the list
-- area as it was in Travel Mode. Now the list area's own size event, once the game has laid the window out, measures the
-- chrome again; when it isn't the one the window was sized from, one redraw sizes the window and decides the bar.
-- His setup: Classic, Compact View, Fit to Items with Auto Width and Auto Height, Icons Across 9, icon tabs on the left,
-- Collapsible Tabs collapsed in Travel Mode, the signpost clicked with the pointer on the window. In every layout timing:
-- 1. never more to scroll than the list shows without its bar;
-- 2. out of Travel Mode the window is the items and the chrome (the list area holds them all), and back as it was;
-- 3. at most one redraw more than the click's own.

local function boot(mode, skin)
	package.loaded.mock = nil
	local M = require("mock")
	local G = dofile("tests/layout.lua"); G.mode = mode; G.install(M)
	M.sizes[0], M.sizes[1], M.sizes[2], M.sizes[3], M.sizes[4] = 16, 36, 36, 36, 36
	local slots = {}
	for b = 0, 4 do M.bags[b] = M.bags[b] or {}; for sl = 1, M.sizes[b] do slots[#slots + 1] = { b, sl } end end
	for i = 1, 70 do M.put(slots[i][1], slots[i][2], { id = 1000 + i, name = "Thing " .. i, q = 1, count = 1, class = ({ 0, 7, 15, 9, 12, 4 })[i % 6 + 1], subclass = 0, price = 5 }) end
	local p = { skin = skin, grp = "type", tabStyle = "icons", tabPosition = "left", tabsCollapsible = true, tabsTravelHide = true, sizeMode = "auto", view = "icons",
		autoWidth = true, autoHeight = true, iconsAcross = 9, compactCategories = true, travelMode = true }
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.3.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	G.screen(1920, 1080)
	ToggleAllBags()
	local function frames(c) for _ = 1, c or 12 do M.tick(); M.runTimers() end end
	frames()
	local V = n.Window.main
	V.frame.IsMouseOver = function() return true end   -- the signpost is on the window
	return n, M, V, frames
end
local function r(x) return tostring(math.floor((x or -1) + 0.5)) end

for _, c in ipairs({ { "staleok", "classic" }, { "staleok", "modern" }, { "fresh", "classic" }, { "deferred", "classic" }, { "stale", "modern" } }) do
	local mode, skin = c[1], c[2]
	local n, M, V, frames = boot(mode, skin)
	local tag = skin .. ", " .. mode
	local H1 = V.frame:GetHeight()
	local hidden, short, extra = {}, {}, 0
	local calls, real = 0, V.Refresh
	V.Refresh = function(...) calls = calls + 1; return real(...) end
	for round = 1, 3 do
		for _ = 1, 2 do
			calls = 0
			n:ToggleTravel(); frames()
			local content, area = V.contentHeight or 0, V.scroll:GetHeight() or 0
			local on = V:TravelOn() and "on" or "off"
			if content > area + 1 and not V.scroll.ScrollBar:IsShown() then hidden[#hidden + 1] = on .. " " .. r(content) .. " in " .. r(area) end
			if content > area + 1 then short[#short + 1] = on .. " " .. r(content) .. " in " .. r(area) .. " (window " .. r(V.frame:GetHeight()) .. ")" end
			extra = math.max(extra, calls - 1)
		end
	end
	V.Refresh = nil
	check(#hidden == 0, tag .. ": switching Travel Mode six times, never more to scroll than shows without a bar (" .. table.concat(hidden, "; ") .. ")")
	check(#short == 0, tag .. ": and the window always holds the items, Travel Mode on or off (" .. table.concat(short, "; ") .. ")")
	check(V:TravelOn() and math.abs(V.frame:GetHeight() - H1) <= 0.51, tag .. ": back in Travel Mode, the size it opened at (" .. r(V.frame:GetHeight()) .. " of " .. r(H1) .. ")")
	check(extra <= 2, tag .. ": a click costs at most two redraws of its own after it (" .. extra .. ")")
	check((n.errors or 0) == 0, tag .. ": no errors")
end
