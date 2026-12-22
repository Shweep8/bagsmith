-- ======== 2.7.4-beta1: the bags that flickered and never stopped ========
-- Shweep, 22 Dec: "I've noticed the last couple days on the gamepad that sometimes when I open the bag there's a ton of
-- flickering"; "it never stops tho, not just 4 times"; "after reload no flickering". His video: the items drawn for two or
-- three frames and gone for two or three, for as long as the bags were open, the window a scrollbar's lane wider each
-- time they were gone. His log: "list area unplaced (check 1)", "rebuilt (placed)" twice, "rebuilt (layout)", "canvas
-- (resize): list area 0x0 stale", and "check 1" again.
-- The rescue for a list the client left without a place (View:EnsureListPlaced, Frames/Scroll.lua) moved the list 1 px and
-- back, with three redraws, and those counted as real changes (View:Refresh), so 2.2.1's rule that a scrollbar just shown
-- stays until something changes never held. The bar came and went; with Auto Width that resizes the window; a resize
-- starts the rescue's checks over; and the move back left the list without a place again. Round and round.
-- Now: the rescue's redraw is no real change; a rescue is one move and one redraw; after four with nothing changed, one
-- every few seconds; the canvas waits for the list's place; the list is moved only when its place is another one. And the
-- window keeps a short record of what it did (/bs flicker), since what first sets it off in his game isn't known.
-- The client is modelled with a true clock and with two ways it loses a list (tests/truetime.lua).
--   1. The flicker, set off.  2. An ordinary opening.  3. A list that never keeps its place.
-- One rescue, the list's place, the record (/bs flicker) and the build: core_2_7_4_beta1_record_tests.lua.

local T = dofile("tests/truetime.lua")
local FPS, boot, drops, watch, told = T.FPS, T.boot, T.drops, T.watch, T.told

------------------------------------------------------------------------
-- 1. The flicker, set off
------------------------------------------------------------------------
-- The scrollbar's decision made to differ from one real change to the next, which is what the endless round needs. On 2.7.3:
-- about 150 redraws in 4 seconds, the width changing 60 times, two frames drawn and two gone, for as long as it is open.
for _, model in ipairs({ "spot", "canvas" }) do
	local n, M, G, V, frames = boot()
	local gone = drops(M, G, V.scroll, model)
	local L = V.Layout
	V.Layout = function(...) L(...); return (V.layoutGen or 0) % 2 == 0 and 300 or 480 end
	local r = watch(M, V, frames, 120, gone)
	check(r.late == 0, model .. ": it settles: nothing redraws in the last second (" .. told(r) .. ")")
	check(r.redraws <= 8 and r.widths <= 1, model .. ": within a few redraws, the window's width changed once at most")
	check(r.lateGone == 0 and r.gone <= 4, model .. ": and the items are there")
	-- the next opening makes the other decision: the same
	ToggleAllBags(); frames(4)
	r = watch(M, V, frames, 120, gone)
	check(r.late == 0 and r.redraws <= 10 and r.widths <= 1 and r.lateGone == 0, model .. ": the next opening, the other way round: the same (" .. told(r) .. ")")
	V.Layout = nil
	check((n.errors or 0) == 0, model .. ": no errors")
end

------------------------------------------------------------------------
-- 2. An ordinary opening
------------------------------------------------------------------------
for _, c in ipairs({ { "his window", {} }, { "Auto Height", { autoHeight = true } }, { "Scalable", { sizeMode = "fixed", fixW = 465, fixH = 560 } },
	{ "List view", { view = "list" } }, { "Modern", { skin = "modern" } }, { "a scrollbar", { maxH = 430 } } }) do
	local n, M, G, V, frames = boot(c[2])
	local gone = drops(M, G, V.scroll, "spot")
	local r = watch(M, V, frames, 90, gone)
	check(r.redraws <= 4 and r.late == 0 and r.widths == 0 and r.gone == 0, c[1] .. ": opens in a few redraws, the list never gone (" .. told(r) .. "; on 2.7.3 17 to 25 redraws, gone and back 8 times)")
	check(V.placeNudge == nil and (V.rescues or 0) == 0, c[1] .. ": no rescue was needed")
	check((n.errors or 0) == 0, c[1] .. ": no errors")
end

------------------------------------------------------------------------
-- 3. A list that never keeps its place
------------------------------------------------------------------------
do
	local n, M, G, V, frames = boot()
	V.scroll.IsRectValid = function() return false end
	V.scroll.GetWidth = function() return 0 end
	ToggleAllBags()
	local tries, last = {}, nil
	for _ = 1, FPS * 13 do frames(1); if V.rescueAt and V.rescueAt ~= last then last = V.rescueAt; tries[#tries + 1] = last end end
	local quick, slow, other = 0, 0, 0
	for i = 2, #tries do
		local gap = tries[i] - tries[i - 1]
		if i <= #n.View.PLACE_CHECKS then quick = quick + 1 elseif gap >= n.View.PLACE_SLOW - 0.05 then slow = slow + 1 else other = other + 1 end
	end
	check(quick == 3 and other == 0 and slow >= 2 and slow <= 4, ("four quick tries, then one every %s seconds: not given up on, never a flicker (%d tries in 13 seconds)"):format(tostring(n.View.PLACE_SLOW), #tries))
	-- a real change (an item looted) gives it the quick ones again; a window that closes stops them
	local before = #tries
	n:RefreshViews(true); V:ScheduleListPlaced("test")
	for _ = 1, FPS do frames(1); if V.rescueAt ~= last then last = V.rescueAt; tries[#tries + 1] = last end end
	check(#tries - before >= 2, "something changed: the quick tries again (" .. (#tries - before) .. " in a second)")
	ToggleAllBags(); frames(5)
	local at = V.rescueAt
	frames(FPS * 8)
	check(V.rescueAt == at, "the bags closed: no more tries")
	-- the checks started over and over (what a resize does) can't make it quicker either
	ToggleAllBags(); frames(FPS * 3)
	last, before = V.rescueAt, 0
	for _ = 1, FPS * 6 do V:ScheduleListPlaced("again"); frames(4); if V.rescueAt ~= last then last = V.rescueAt; before = before + 1 end end
	check(before <= 9, "its checks started again five times a second for 24 seconds: still one try every few seconds (" .. before .. ")")
	check((n.errors or 0) == 0, "a list that never keeps its place: no errors")
end
