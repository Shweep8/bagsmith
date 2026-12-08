-- ======== 2.4.0-beta2: the frame drop on each looted item, in Modern ========
-- A tester (Discord, on 2.3.2): "I see the item in my bags immediately, and the loot time is also normal speed, but it
-- just causes a game stutter. Like an actual FPS drop almost"; then, in Classic: "Def better in classic. Stutter is much
-- less noticeable"; "i think there's still a tiny stutter, but nothing like with modern." Two things run after every
-- redraw in Modern only: the texture-smoothing walk (Frames/Scroll.lua), which went through every frame in the window,
-- the hidden pool of buttons too (in their bags, 510 of the 602 frames it walked), and the border driver
-- (Core/Buttons.lua), which measured every bordered icon on each of the next ten frames. Now the walk leaves hidden
-- frames for the redraw that shows them, and a redraw settles the borders in four frames (moving, resizing and scale
-- changes keep ten). The look is unchanged: the Modern texture and border sets still pass as they were.

------------------------------------------------------------------------
-- The smoothing walk: shown frames only, a template reset still put right
------------------------------------------------------------------------
do
	local signals = {}
	local ns = { View = {}, db = { skin = "modern" } }
	function ns:OnSignal(k, fn) signals[k] = fn end
	local function tex(snap, bias)
		return { snap = snap, bias = bias, IsSnappingToPixelGrid = function(s) return s.snap end, GetTexelSnappingBias = function(s) return s.bias end,
			SetSnapToPixelGrid = function(s, v) s.snap = v end, SetTexelSnappingBias = function(s, v) s.bias = v end }
	end
	local function frame(shown, regions, children)
		local f = { shown = shown, regions = regions or {}, children = children or {} }
		f.IsShown = function(s) return s.shown end
		f.GetRegions = function(s) return unpack(s.regions) end
		f.GetChildren = function(s) return unpack(s.children) end
		return f
	end
	local a, h, deep = tex(true, 0.3), tex(true, 0.5), tex(true, 0.7)
	local hiddenChild = frame(false, { h }, { frame(true, { deep }) })
	local shownChild = frame(true, { a })
	local root = frame(true, {}, { shownChild, hiddenChild })
	assert(loadfile("BagSmith/Frames/Scroll.lua"))("BagSmith", ns)
	signals.VIEW_LAYOUT({ child = root })
	check(a.snap == false and a.bias == 0, "a shown button's textures are smoothed, as before")
	check(h.snap == true and h.bias == 0.5 and deep.snap == true, "a hidden button, and everything under it, waits: nothing is asked of it")
	hiddenChild.shown = true
	signals.VIEW_LAYOUT({ child = root })
	check(h.snap == false and h.bias == 0 and deep.snap == false and deep.bias == 0, "the redraw that shows it smooths it")
	a.snap, a.bias = true, 0.4
	signals.VIEW_LAYOUT({ child = root })
	check(a.snap == false and a.bias == 0, "a texture a template reset is put right on the next redraw, as before")
	ns.db.skin = "classic"; signals.SETTINGS_CHANGED("skin")
	check(a.snap == true and a.bias == 0.3 and h.bias == 0.5, "Classic gets each texture's own settings back, as before")
end

------------------------------------------------------------------------
-- The border driver: four frames after a redraw, ten after a move
------------------------------------------------------------------------
do
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 3, count = 5, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = "2.4.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local B = n.Buttons
	check(B.LAYOUT_SETTLE == 4 and B.SETTLE_FRAMES == 10, "four frames to settle after a redraw, ten after a move")
	-- a looted item: the window redraws, and the driver runs four frames, not ten
	ToggleAllBags(); M.runTimers()
	local ticks, driver = 0, nil
	B:WakeModernBorders(B.LAYOUT_SETTLE)
	for _, f in ipairs(M.frames or {}) do if f.scripts and f.scripts.OnUpdate and f.events and f.events.UI_SCALE_CHANGED then driver = f end end
	if driver then
		while B.BorderDriverRunning() and ticks < 100 do driver.scripts.OnUpdate(driver, 0.016); ticks = ticks + 1 end
		check(ticks == 4, "a redraw: the borders settle in four frames (" .. ticks .. ")")
		B:WakeModernBorders(B.LAYOUT_SETTLE); B:WakeModernBorders()
		ticks = 0
		while B.BorderDriverRunning() and ticks < 100 do driver.scripts.OnUpdate(driver, 0.016); ticks = ticks + 1 end
		check(ticks == 10, "a move during it still gets all ten (" .. ticks .. ")")
		B:WakeModernBorders(); B:WakeModernBorders(B.LAYOUT_SETTLE)
		ticks = 0
		while B.BorderDriverRunning() and ticks < 100 do driver.scripts.OnUpdate(driver, 0.016); ticks = ticks + 1 end
		check(ticks == 10, "a redraw during a move doesn't cut the move's ten short (" .. ticks .. ")")
	else
		check(B.BorderDriverRunning ~= nil, "(the driver frame isn't reachable in this harness; the 1.7.3 set times it)")
	end
	check((n.errors or 0) == 0, "no errors")
end
