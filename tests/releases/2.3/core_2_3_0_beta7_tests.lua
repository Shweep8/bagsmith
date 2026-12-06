-- ======== 2.3.0-beta7: Travel Mode and the scrollbar's lane under Auto Width and Auto Height (Shweep, 6 Dec) ========
-- His words, with two screenshots of the bags window in Travel Mode (Classic, Icons view, an empty strip at the right):
-- "noticed travel mode seems to reserve space for scroll bar with auto height and width and swapping into and out of
-- travel mode sometimes the [scroll] bar briefly shows behind the window". Found in the mock (tests/layout.lua now models
-- the game's scroll template, which shows its bar by itself whenever there is anything to scroll):
-- 1. a window held at its least width (a short Icons Across) kept the bar's lane empty whenever nothing scrolled: the
--    list was the least width less the lane. Travel Mode showed it most, its taller list area putting the bar away.
--    Now the list fills a window at its least width when nothing scrolls, and the bar's lane is added outside when the
--    bar shows, as everywhere else under Auto Width;
-- 2. turning Travel Mode off made the list area shorter at once, and the template showed the put-away bar outside the
--    window's edge until the next redraw. Now it goes back away in the same call, before it is drawn;
-- 3. the signpost is clicked on the window, so the pointer was over it, and the lane waited for the pointer to leave.
--    Now the click's own redraws give it back at once; a change that comes by itself (loot) still waits, as before.
-- Kept quick: one boot per case.

local function boot(profile, things, tall)
	package.loaded.mock = nil
	local M = require("mock")
	local G = dofile("tests/layout.lua"); G.mode = "deferred"; G.install(M)
	M.sizes[0], M.sizes[1], M.sizes[2], M.sizes[3], M.sizes[4] = 16, 36, 36, 36, 36
	local slots = {}
	for b = 0, 4 do M.bags[b] = M.bags[b] or {}; for sl = 1, M.sizes[b] do slots[#slots + 1] = { b, sl } end end
	for i = 1, things do M.put(slots[i][1], slots[i][2], { id = 1000 + i, name = "Thing " .. i, q = 1, count = 1, class = (i % 5 == 0) and 0 or 15, subclass = 0, price = 5 }) end
	-- (by design since 2.3.1-beta1: Auto Height goes on below the bottom edge once the room above is used; standing at the
	-- screen's bottom, with no room below, the window meets the screen's top as it did on 2.3.0's taller screens)
	local p = { grp = "type", tabStyle = "names", sizeMode = "auto", tabPosition = "left", point = { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -80, 10 } }
	for key, v in pairs(profile) do p[key] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.3.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	-- (a screen this tall: the bar shows out of Travel Mode and not in it, in either skin)
	G.screen(1920, tall or (profile.skin == "classic" and 570 or 540))
	ToggleAllBags()
	local V = n.Window.main
	return n, M, G, V, slots
end
local function frames(M, k) for _ = 1, k or 12 do M.tick(); M.runTimers() end end
local function near(a, b) return a and b and math.abs(a - b) <= 0.51 end
local function r(x) return tostring(math.floor((x or -1) + 0.5)) end
local LANE = 22
-- every frame the game would draw: the bar shown while the list has put it away (its lane taken by the list, so the bar
-- stands past the window's right edge), or standing past that edge anyway
local function watch(G, V)
	local seen = {}
	local pass = G.pass
	G.pass = function()
		pass()
		local bar = V.scroll.ScrollBar
		if V.frame:IsShown() and bar:IsShown() then
			local fr, sr = V.frame:GetRight(), V.scroll:GetRight()
			if V.barHidden or (fr and sr and sr + 6 > fr) then seen[#seen + 1] = V.watchTag or "?" end
		end
	end
	return seen, function() G.pass = pass end
end
-- the window's state: its width, the list's width (Auto Width's) and the list area's, the bar
local function state(V)
	return { w = V.frame:GetWidth(), list = V:AutoListWidth(), area = V.scroll:GetWidth(), bar = V.scroll.ScrollBar:IsShown(), hidden = V.barHidden, least = V:MinWidthNow(), chrome = V:AutoChrome() }
end
local function says(s) return ("window %s, list %s in %s, bar %s"):format(r(s.w), r(s.list), r(s.area), s.bar and "shown" or "away") end

for _, skin in ipairs({ "classic", "modern" }) do
	------------------------------------------------------------------------
	-- 1 and 2. At the least width: no empty lane in Travel Mode; the bar never drawn outside
	------------------------------------------------------------------------
	local n, M, G, V, slots = boot({ skin = skin, view = "icons", iconsAcross = 9, autoWidth = true, autoHeight = true }, 60)
	frames(M)
	local tag = skin .. ", Icons Across 9"
	local s = state(V)
	check(s.bar and not s.hidden and near(s.list, s.least - s.chrome) and near(s.area, s.list) and near(s.w, s.least + LANE),
		tag .. ": out of Travel Mode the bar shows: the list as wide as the least width leaves, its bar's lane added outside (" .. says(s) .. ")")
	local seen, stop = watch(G, V)
	for round = 1, 2 do
		V.watchTag = "on " .. round; n:ToggleTravel(); frames(M)
		s = state(V)
		check(V:TravelOn() and not s.bar and s.hidden and near(s.area, s.list) and near(s.w, s.least),
			tag .. ": Travel Mode on, nothing to scroll: the list fills its area, no lane kept (" .. says(s) .. ")")
		V.watchTag = "off " .. round; n:ToggleTravel(); frames(M)
		s = state(V)
		check(not V:TravelOn() and s.bar and not s.hidden and near(s.area, s.list) and near(s.w, s.least + LANE),
			tag .. ": Travel Mode off: the bar back in its lane (" .. says(s) .. ")")
	end
	stop()
	check(#seen == 0, tag .. ": switching back and forth twice, the bar is never drawn outside its lane (" .. table.concat(seen, ", ") .. ")")
	------------------------------------------------------------------------
	-- 3. The pointer over the window: the signpost's click gives the lane back at once; loot still waits
	------------------------------------------------------------------------
	local over = true
	V.frame.IsMouseOver = function() return over end
	n:ToggleTravel(); frames(M)
	s = state(V)
	check(V:TravelOn() and s.hidden and not s.bar and near(s.w, s.least), tag .. ": the signpost clicked with the pointer on the window: the lane goes at once (" .. says(s) .. ")")
	n:ToggleTravel(); frames(M)
	s = state(V)
	check(s.bar and near(s.w, s.least + LANE), tag .. ": and comes back with the bar (" .. says(s) .. ")")
	-- a change that isn't the signpost's click (here a setting, Icons Across wider, so nothing scrolls) with the pointer
	-- on the window: the bar is put away and its lane held for the pointer, as before; given back once it leaves
	n:Set("iconsAcross", 14); frames(M)
	s = state(V)
	check(not s.bar and not s.hidden and near(s.w, s.list + s.chrome + LANE), tag .. ": another change under the pointer: the bar away, its lane held for the pointer as before (" .. says(s) .. ")")
	over = false; frames(M)
	s = state(V)
	check(s.hidden and near(s.w, s.list + s.chrome), tag .. ": given back once the pointer leaves (" .. says(s) .. ")")
	n:Set("iconsAcross", 9); frames(M)
	over = true
	-- items leave by themselves (sold, used) with the pointer on the window: everything holds still, as before
	for i = 31, 60 do M.bags[slots[i][1]][slots[i][2]] = nil end
	M.fire("BAG_UPDATE", 0); M.fire("BAG_UPDATE", 1); M.fire("BAG_UPDATE_DELAYED"); frames(M)
	s = state(V)
	check(near(s.w, s.least + LANE) and not s.hidden, tag .. ": items gone by themselves under the pointer: the window and the bar's lane hold still, as before (" .. says(s) .. ")")
	over = false; frames(M)
	s = state(V)
	check(s.hidden and near(s.w, s.least) and near(s.area, s.list), tag .. ": and given back once the pointer leaves (" .. says(s) .. ")")
	check((n.errors or 0) == 0, tag .. ": no errors")
end

------------------------------------------------------------------------
-- 4. Wider than the least width: as before (the list's width never follows the bar)
------------------------------------------------------------------------
do
	local n, M, G, V = boot({ skin = "modern", view = "icons", iconsAcross = 14, autoWidth = true, autoHeight = true }, 90)
	frames(M)
	local tag = "modern, Icons Across 14"
	local s0 = state(V)
	local want = 14 * (37 + 6) - 6
	check(near(s0.list, want) and s0.w > s0.least, tag .. ": the list is Icons Across wide, the window wider than its least (" .. says(s0) .. ")")
	local seen, stop = watch(G, V)
	V.watchTag = "on"; n:ToggleTravel(); frames(M)
	local s1 = state(V)
	V.watchTag = "off"; n:ToggleTravel(); frames(M)
	local s2 = state(V)
	stop()
	check(near(s1.list, want) and near(s2.list, want) and near(s1.area, want) and near(s2.area, want), tag .. ": the list keeps its width with the bar and without (" .. says(s1) .. "; " .. says(s2) .. ")")
	check(near(s1.w - s1.chrome - (s1.bar and LANE or 0), want) and near(s2.w - s2.chrome - (s2.bar and LANE or 0), want), tag .. ": the window is the list, its chrome and the lane while the bar shows")
	check(#seen == 0, tag .. ": the bar never drawn outside its lane (" .. table.concat(seen, ", ") .. ")")
end

------------------------------------------------------------------------
-- 5. Auto Width off (Max Width): the bar never drawn outside either
------------------------------------------------------------------------
do
	local n, M, G, V = boot({ skin = "classic", view = "icons", autoWidth = false, autoHeight = true, maxW = 520 }, 90)
	frames(M)
	local s0 = state(V)
	local seen, stop = watch(G, V)
	for round = 1, 2 do
		V.watchTag = "on " .. round; n:ToggleTravel(); frames(M)
		V.watchTag = "off " .. round; n:ToggleTravel(); frames(M)
	end
	stop()
	local s = state(V)
	check(near(s.w, 520) and s.bar == s0.bar and s.hidden == s0.hidden and near(s.area, s0.area), "classic, Auto Width off: Max Width kept, everything back as it was after Travel Mode (" .. says(s) .. "; was " .. says(s0) .. ")")
	check(#seen == 0, "classic, Auto Width off: the bar never drawn outside its lane (" .. table.concat(seen, ", ") .. ")")
	check((n.errors or 0) == 0, "classic, Auto Width off: no errors")
end

------------------------------------------------------------------------
-- 6. The game's scroll template, as the mock models it: the bar put away stays away; shown, it stays shown
------------------------------------------------------------------------
do
	local n, M, G, V = boot({ skin = "modern", view = "icons", iconsAcross = 9, autoWidth = true, autoHeight = true }, 60)
	frames(M)
	local sc, bar = V.scroll, V.scroll.ScrollBar
	local fn = sc:GetScript("OnScrollRangeChanged")
	check(fn ~= nil, "the bags list's scroll frame has the template's range handler, with BagSmith's hook after it")
	V:ShowBar(false)
	fn(sc, 0, 120)
	check(not bar:IsShown(), "the bar put away, the range above nothing: the template shows it and the hook puts it back away in the same call")
	V:ShowBar(true)
	fn(sc, 0, 0)
	check(bar:IsShown(), "the bar shown, the range at nothing: it stays (the template hides only a hideable bar)")
	fn(sc, 0, 120)
	check(bar:IsShown(), "the bar shown, the range above nothing: still shown")
	check((n.errors or 0) == 0, "template: no errors")
end

------------------------------------------------------------------------
-- 7. The changelog says so, plainly
------------------------------------------------------------------------
do
	local f = io.open("BagSmith/CHANGELOG.md"); local log = f:read("*a"); f:close()
	local sec = log:match("## 2%.3%.0\n(.-)\n## ") or ""
	local fixed = sec:match("\nFixed:\n(.*)$") or ""
	check(fixed:find("- Turning Travel Mode on or off could leave an empty strip where the scrollbar goes, or flash the scrollbar past the\n  edge of your bags for a moment.\n", 1, true) ~= nil,
		"2.3.0's Fixed: Travel Mode's empty strip and the scrollbar's flash, in one line")
	check(not sec:find("\226\128\148", 1, true) and not sec:find("\226\128\147", 1, true), "2.3.0's section: no em or en dashes")
end
