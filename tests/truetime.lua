-- A session with a true clock, for sets about what a window does over seconds (2.7.4-beta1's flicker). Each timer runs at its
-- own time, a layout pass runs once a frame (tests/layout.lua, deferred), GetTime moves with the frames. And a model of
-- the game losing a list's place, two ways seen or suspected in Shweep's game:
--   "spot"    a list placed again in the very same spot is left without a place (1.9.0-beta15)
--   "canvas"  a list whose canvas is attached again while it waits for its place is left without one
-- local T = dofile("tests/truetime.lua"); local n, M, G, V, frames = T.boot({ view = "list" }, 60); frames(30) is one second
-- (T.FPS a second); T.drops(M, G, V.scroll, "spot") gives a function, true while the list has no place; T.watch opens or
-- closes the bags and counts, over so many frames, the redraws, the changes of width and the frames without a list.
local FPS = 30
local HIS = { skin = "classic", view = "icons", grp = "type", tabStyle = "icons", tabPosition = "left", compactCategories = true,
	sizeMode = "auto", autoWidth = true, autoHeight = false, iconsAcross = 10, maxW = 465, maxH = 594 }
local KINDS = { { 4, 2, "INVTYPE_FEET", 2 }, { 0, 5 }, { 7, 5 }, { 12, 0 }, { 0, 1 }, { 0, 7 }, { 9, 0 }, { 15, 0, nil, 0 }, { 5, 0 }, { 0, 8 }, { 13, 0 }, { 2, 7, "INVTYPE_WEAPON", 2 } }
local function boot(profile, count)
	package.loaded.mock = nil
	local M = require("mock")
	local G = dofile("tests/layout.lua"); G.mode = "deferred"; G.install(M)
	dofile("tests/controller.lua")(M, { on = true })
	M.sizes[0], M.sizes[1], M.sizes[2], M.sizes[3], M.sizes[4] = 16, 14, 12, 10, 10
	local at = {}
	for b = 0, 4 do M.bags[b] = M.bags[b] or {}; for sl = 1, M.sizes[b] do at[#at + 1] = { b, sl } end end
	for i = 1, count or 60 do
		local k = KINDS[i % #KINDS + 1]
		M.put(at[i][1], at[i][2], { id = 1000 + i, name = "Thing " .. i, q = k[4] or 1, count = 1, class = k[1], subclass = k[2], equip = k[3], price = 5 })
	end
	local p = {}
	for k, v in pairs(HIS) do p[k] = v end
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "9.9.9", quickOffered = true }
	local now, queue, seq = 100, {}, 0
	_G.GetTime = function() return now end
	C_Timer.After = function(d, fn) seq = seq + 1; queue[#queue + 1] = { at = now + (d or 0), seq = seq, fn = fn, born = now } end
	local function frame()
		now = now + 1 / FPS
		local run, keep = {}, {}
		for _, t in ipairs(queue) do if t.at <= now + 1e-9 and t.born < now then run[#run + 1] = t else keep[#keep + 1] = t end end
		queue = keep
		table.sort(run, function(a, b) if a.at ~= b.at then return a.at < b.at end return a.seq < b.seq end)
		for _, t in ipairs(run) do t.fn() end
		M.tick(); G.pass(); if M.stuck then M.stuck() end
	end
	M.runTimers = function() end
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD")
	local function frames(k) for _ = 1, k do frame() end end
	frames(20)
	local V = n.Window.main
	ToggleAllBags(); frames(70); ToggleAllBags(); frames(4)   -- opened and closed once, as in a session
	return n, M, G, V, frames
end
-- the client losing the list (see above); true while it has no place
local function drops(M, G, sc, model)
	local held, key, touched, bad = false, nil, false, false
	local function place()
		local t = {}
		for _, q in ipairs(sc.points or {}) do for k = 1, 5 do t[#t + 1] = tostring(q[k]) end end
		local L, B, R, T = G.resolve(sc)
		return table.concat(t, ";") .. tostring(L) .. "|" .. tostring(B) .. "|" .. tostring(R) .. "|" .. tostring(T)
	end
	local cap, ssc = sc.ClearAllPoints, sc.SetScrollChild
	sc.ClearAllPoints = function(...) touched = true; return cap(...) end
	sc.SetScrollChild = function(x, ...) if G.dirty(x) then bad = true end return ssc(x, ...) end
	M.stuck = function()
		local k = place()
		if model == "spot" and touched then held = (k == key)
		elseif model == "canvas" and bad then held = true
		elseif k ~= key then held = false end
		touched, bad, key = false, false, k
	end
	M.stuck(); held = false
	local valid, w, h = sc.IsRectValid, sc.GetWidth, sc.GetHeight
	sc.IsRectValid = function(x) if held then return false end return valid(x) end
	sc.GetWidth = function(x) if held then return 0 end return w(x) end
	sc.GetHeight = function(x) if held then return 0 end return h(x) end
	return function() return held end
end
-- an opening watched for k frames: the redraws, those in its last second, the changes of width, the frames the list is gone
local function watch(M, V, frames, k, gone)
	local r = { redraws = 0, late = 0, widths = 0, gone = 0, lateGone = 0 }
	local real, fr = V.Refresh, 0
	V.Refresh = function(...) r.redraws = r.redraws + 1; if fr > k - FPS then r.late = r.late + 1 end; return real(...) end
	ToggleAllBags()
	local last
	for i = 1, k do
		fr = i; frames(1)
		local w = math.floor((V.frame:GetWidth() or 0) + 0.5)
		if last and w ~= last then r.widths = r.widths + 1 end
		last = w
		if gone and gone() then r.gone = r.gone + 1; if i > k - FPS then r.lateGone = r.lateGone + 1 end end
	end
	V.Refresh = nil
	return r
end
local function told(r) return ("%d redraws, %d in the last second, width changed %d times, the list gone %d frames"):format(r.redraws, r.late, r.widths, r.gone) end

return { FPS = FPS, boot = boot, drops = drops, watch = watch, told = told }
