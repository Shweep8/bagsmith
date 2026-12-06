-- ======== 2.3.0-beta2: Auto Width and Auto Height, four rules the larger set doesn't reach ========
-- tests/releases/2.3/core_2_3_0_beta2_autosize_tests.lua covers the geometry. Its deliberate breaks found four rules it
-- doesn't hold, so this short set does (few items, quick to run, so a break aimed at one of these runs in seconds):
-- 1. Auto Height's cap is never below View.AUTO_LEAST_H, however high the window sits;
-- 2. List view's Item column counts the names in your bags only, not the bank's or another character's;
-- 3. under Auto Width, the list area changing width asks for no redraw (the list's width is the settings', not the
--    area's: View:WatchRowWidth stands down);
-- 4. turning a switch, or changing Icons Across, resizes the window at once, and lays the list out again for the new size
--    on the next frame, as Max Width does.

local GAP = 6
local function boot(profile, screen, count)
	package.loaded.mock = nil
	local M = require("mock")
	local G = dofile("tests/layout.lua"); G.mode = "deferred"; G.install(M)
	if screen then G.screen(screen[1], screen[2]) end
	M.sizes[0], M.sizes[1], M.sizes[2], M.sizes[3], M.sizes[4] = 16, 20, 20, 20, 20
	local slots = {}
	for b = 0, 4 do M.bags[b] = M.bags[b] or {}; for sl = 1, M.sizes[b] do slots[#slots + 1] = { b, sl } end end
	for i = 1, count or 12 do M.put(slots[i][1], slots[i][2], { id = 1000 + i, name = "Thing " .. i, q = 1, count = 1, class = 15, subclass = 0, price = 5 }) end
	local p = { grp = "type", tabStyle = "icons" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.3.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, G
end
local function frames(M, k) for _ = 1, k or 4 do M.tick(); M.runTimers() end end
local function open(n, M)
	ToggleAllBags(); frames(M, 12)
	local V = n.Window.main
	V.child:ClearAllPoints(); V.child:SetPoint("TOPLEFT", V.scroll, "TOPLEFT", 0, 0)
	frames(M, 4)
	return V
end
local function near(a, b) return a and b and math.abs(a - b) <= 0.51 end

for _, skin in ipairs({ "modern", "classic" }) do
	------------------------------------------------------------------------
	-- 1. Auto Height's floor
	------------------------------------------------------------------------
	do
		local n, M = boot({ skin = skin, sizeMode = "auto", view = "icons", autoHeight = true, point = { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -80, 140 } })
		local V = open(n, M)
		-- (by design since 2.3.1-beta1: the room above the window's bottom edge, then the room below it)
		local _, roomH, down = V:AutoRoom()
		check(roomH > n.View.AUTO_LEAST_H and V:FitHeightCap() == roomH + math.max(0, down), skin .. ": low on the screen: Auto Height stops at the screen's room, above and below (" .. V:FitHeightCap() .. ")")
		n.db.point = { "BOTTOMRIGHT", "UIParent", "BOTTOMRIGHT", -80, 900 }; n:Fire("SETTINGS_CHANGED", "point"); frames(M, 12)
		_, roomH, down = V:AutoRoom()
		check(n.View.AUTO_LEAST_H == 300 and roomH < 300 and V:FitHeightCap() == math.max(300, roomH + down) and V:FitHeightCap() > 300,
			skin .. ": its bottom edge high on the screen (room above " .. roomH .. "): it grows down into the room below (" .. V:FitHeightCap() .. ")")
		check((n.errors or 0) == 0, skin .. ": no errors")
	end

	------------------------------------------------------------------------
	-- 2. List view: your bags' names only
	------------------------------------------------------------------------
	do
		local n, M = boot({ skin = skin, sizeMode = "auto", view = "list", autoWidth = true })
		local V = open(n, M)
		local base = V:AutoColumnsWidth()
		local LONG = "A Rather Long Name Of Something"
		local rec = { bag = -1, slot = 1, name = LONG, itemID = 4242, count = 1, quality = 1 }
		n.items[#n.items + 1] = rec
		check(V:AutoColumnsWidth() == base, skin .. ": a long name in the bank: the Item column as it was (" .. V:AutoColumnsWidth() .. ")")
		rec.bag = 7
		check(V:AutoColumnsWidth() == base, skin .. ": in a bank bag: as it was")
		rec.bag = 2
		check(V:AutoColumnsWidth() > base, skin .. ": the same name in your bags: wider (" .. base .. " to " .. V:AutoColumnsWidth() .. ")")
		table.remove(n.items)
		check(V:AutoColumnsWidth() == base, skin .. ": gone again: as it was")
		check((n.errors or 0) == 0, skin .. ": no errors")
	end

	------------------------------------------------------------------------
	-- 3. The list area changing width asks for no redraw under Auto Width
	------------------------------------------------------------------------
	do
		local n, M = boot({ skin = skin, sizeMode = "auto", view = "icons" })
		local V = open(n, M)
		local real = V.Refresh
		local function nudge(k)
			local calls = 0
			V.Refresh = function(...) calls = calls + 1; return real(...) end
			V.scroll:GetScript("OnSizeChanged")(V.scroll, (V.trustedRowWidth or 400) + 60, 300)
			frames(M, k)
			V.Refresh = nil
			return calls
		end
		-- Auto Width off: the watcher works as before
		local made = V.trustedRowWidth
		local calls = nudge(2)
		check(made and not V.autoWide and calls >= 1, skin .. ": Auto Width off: the list area 60 wider than the plan redraws the list, as before (" .. calls .. ")")
		-- turned on: the plan it was watching stands, but the list's width is the settings' now
		n:Set("autoWidth", true); frames(M, 12)
		calls = nudge(6)
		check(V.autoWide and V.trustedRowWidth and calls == 0, skin .. ": Auto Width on: the same change asks for no redraw (" .. calls .. ")")
		check((n.errors or 0) == 0, skin .. ": no errors")
	end

	------------------------------------------------------------------------
	-- 4. A switch, or Icons Across, resizes the window at once
	------------------------------------------------------------------------
	do
		local n, M = boot({ skin = skin, sizeMode = "auto", view = "icons", maxW = 900, maxH = 300 }, nil, 80)
		local V = open(n, M)
		local W0 = V.frame:GetWidth()
		n:Set("autoWidth", true)
		local W1 = V.frame:GetWidth()
		check(not near(W1, W0) and near(W1, V:AutoListWidth() + V:AutoChrome() + (V.barHidden and 0 or V:BarLane())), skin .. ": Auto Width on: the window resized at once (" .. W0 .. " to " .. W1 .. ")")
		n:Set("iconsAcross", n.db.iconsAcross - 2)
		check(near(W1 - V.frame:GetWidth(), 2 * (n.db.iconSize + GAP)), skin .. ": Icons Across two fewer: two icons narrower at once (" .. V.frame:GetWidth() .. ")")
		n:Set("autoWidth", false)
		check(near(V.frame:GetWidth(), 900), skin .. ": Auto Width off: Max Width at once (" .. V.frame:GetWidth() .. ")")
		n:Set("autoHeight", true)
		check(V:FitHeightCap() > 300 and V.frame:GetHeight() > 300.5, skin .. ": Auto Height on: past Max Height at once (" .. V.frame:GetHeight() .. ")")
		n:Set("autoHeight", false)
		check(V.frame:GetHeight() <= 300.5, skin .. ": Auto Height off: back to Max Height at once (" .. V.frame:GetHeight() .. ")")
		-- and once the game has the new size, the list is laid out again for it, as for Max Width (Frames/Window.lua)
		for _, key in ipairs({ "autoWidth", "autoHeight", "iconsAcross" }) do
			local whys, realCanvas = {}, V.RefreshCanvas
			V.RefreshCanvas = function(self, why, ...) whys[#whys + 1] = why; return realCanvas(self, why, ...) end
			n:Set(key, key == "iconsAcross" and (n.db.iconsAcross + 1) or not n.db[key]); frames(M, 2)
			V.RefreshCanvas = nil
			local seen = false
			for _, w in ipairs(whys) do if w == key then seen = true end end
			check(seen, skin .. ": " .. key .. " changed: the list laid out again for the new size on the next frame")
		end
		check((n.errors or 0) == 0, skin .. ": no errors")
	end
end
