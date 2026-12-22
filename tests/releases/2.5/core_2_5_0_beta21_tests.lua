-- ======== 2.5.0-beta21: the list in Icons view never hangs from the hidden column header ========
-- Shweep (12 Dec) on beta20: "Seeing some kind of issue w/ a blank bag (no item icons in All tab)", then "Seems to only
-- impact Icons View". His /bs debug, after going from All to another tab and back: "list area unplaced (check 1):
-- placing it again (header stale, footer 444x26, tabs 44x501)", then "list area 0x0 stale". In Icons view the list hung
-- from the column header (TOPLEFT to its TOPLEFT), which is hidden there, and the client can leave a hidden frame
-- unplaced: the list then had no place and drew nothing. The rescue (View:EnsureListPlaced) nudged the list, never the
-- header it hung from.
-- Frames/View.lua: View:PlaceScroll hangs the list where the header's top does (View:HeaderTopLeft); View:PlaceHeader
-- moves it with the header (after combat where the item buttons are protected); View:SetSheet runs the placement checks.
-- Frames/Scroll.lua: View:EnsureListPlaced nudges a stale header too.
-- The client is modeled as in his log: a frame hung (through any chain of anchors) from a hidden frame is unplaced.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end

local function boot(skin, prof, protected)
	package.loaded.mock = nil
	_G.MOCK_PROTECTED_ITEMS = protected or nil   -- (a client whose item buttons are protected in combat; Forever's aren't)
	local M = require("mock")
	_G.MOCK_PROTECTED_ITEMS = nil
	M.sizes[0] = 16
	for slot = 1, 14 do
		M.put(0, slot, { id = 2589 + slot, name = "Thing " .. slot, q = 1, count = 1, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 10 })
	end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local p = { skin = skin, view = "icons", grp = "type", sizeMode = "fixed", fixW = 620, fixH = 560 }
	for k, v in pairs(prof or {}) do p[k] = v end
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.4.0", quickOffered = true }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	ToggleAllBags(); for _ = 1, 4 do M.runTimers() end
	return n, M, n.Window.main
end
local function settle(M) for _ = 1, 4 do M.runTimers() end end
-- the client of his log: anything hung from a hidden frame (directly or through others) has no place
local function hungFromHidden(r, seen)
	seen = seen or {}
	if seen[r] then return false end
	seen[r] = true
	for i = 1, (r.GetNumPoints and r:GetNumPoints() or 0) do
		local _, rel = r:GetPoint(i)
		if type(rel) == "table" then
			if rel.IsShown and not rel:IsShown() then return true, rel end
			if hungFromHidden(rel, seen) then return true, rel end
		end
	end
	return false
end
local function topLeftOf(r)
	for i = 1, r:GetNumPoints() do
		local point, rel, relP, x, y = r:GetPoint(i)
		if point == "TOPLEFT" then return rel, relP, x, y end
	end
end
local function sameSpot(V)
	local a = { topLeftOf(V.scroll) }
	local b = { topLeftOf(V.header) }
	return a[1] == b[1] and a[2] == b[2] and a[3] == b[3] and a[4] == b[4]
end

------------------------------------------------------------------------
-- 1. Icons view: the list never hangs from the hidden header, wherever the tabs are, in both looks
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	for _, where in ipairs({ { tabPosition = "left" }, { tabPosition = "right", tabBottom = "inside" }, { tabPosition = "bottom" } }) do
		local S = skin .. ", tabs " .. where.tabPosition .. (where.tabBottom and (" " .. where.tabBottom) or "") .. ": "
		local n, M, V = boot(skin, where)
		check(V.frame:IsShown() and not V.header:IsShown(), S .. "(setup) the bags open in Icons view, the column header hidden")
		check(not hungFromHidden(V.scroll), S .. "the list doesn't hang from a hidden frame")
		check(sameSpot(V), S .. "it starts exactly where the header's top would")
		-- his steps: All, another tab, back to All (the scrollbar comes and goes with them)
		V:SetSheet("Recent"); settle(M)
		V:SetSheet("All"); settle(M)
		check(not hungFromHidden(V.scroll) and sameSpot(V), S .. "after another tab and back to All: still placed, in the same spot")
		check((n.errors or 0) == 0, S .. "no errors")
	end
end

------------------------------------------------------------------------
-- 2. The list follows the header wherever it moves (Travel Mode, the bag strip), and List view is as before
------------------------------------------------------------------------
do
	local n, M, V = boot("modern")
	n:Set("travelMode", true); settle(M)
	check(V.travelShown and sameSpot(V) and not hungFromHidden(V.scroll), "Travel Mode on: the list moves up with the header's spot")
	n:Set("travelMode", false); settle(M)
	check(not V.travelShown and sameSpot(V) and not hungFromHidden(V.scroll), "and off: back under the toolbar with it")
	n:Set("bagBar", true); settle(M)
	check(V.bagBarOpen and sameSpot(V) and not hungFromHidden(V.scroll), "the bag strip open: the list under it, with the header's spot")
	n:Set("bagBar", false); settle(M)
	check(not V.bagBarOpen and sameSpot(V), "and closed: back again")
	-- List view: the header shows, and the list hangs under it as always
	V:SetPref("view", "list"); n:RefreshViews(true); settle(M)
	local rel, relP = topLeftOf(V.scroll)
	check(V.header:IsShown() and rel == V.header and relP == "BOTTOMLEFT", "List view: the list hangs under the shown header, as before")
	V:SetPref("view", "icons"); n:RefreshViews(true); settle(M)
	check(not V.header:IsShown() and sameSpot(V) and not hungFromHidden(V.scroll), "back to Icons view: from the header's spot again")
	-- in combat, where the item buttons are protected, the list waits for the fight's end to follow
	-- a fight on Forever (its item buttons aren't protected): the list follows at once
	n:Set("bagBar", true); settle(M)
	M.combat = true; M.fire("PLAYER_REGEN_DISABLED"); settle(M)
	V.bagBarOpen = false; V:PlaceHeader()   -- the header moves up (as the strip closing would)
	check(not V:CombatLocked() and sameSpot(V), "in a fight on Forever (nothing protected): the list follows at once")
	M.combat = false; M.fire("PLAYER_REGEN_ENABLED"); settle(M)
	n:Set("bagBar", false); settle(M)
	check((n.errors or 0) == 0, "following the header: no errors" .. ((n.errorLog and n.errorLog[1]) and (" (" .. n.errorLog[1] .. ")") or ""))
end
do
	-- a client whose item buttons are protected in combat: the list waits for the fight's end, then follows
	local n, M, V = boot("modern", { bagBar = true }, true)
	settle(M)
	check(V.bagBarOpen and sameSpot(V), "(setup) protected buttons: the bag strip open, the list under it")
	M.combat = true; M.fire("PLAYER_REGEN_DISABLED"); settle(M)
	check(V:CombatLocked(), "(setup) a fight: the bags' item buttons are protected")
	V.bagBarOpen = false; V:PlaceHeader()
	check(not sameSpot(V), "in that fight: the header moves, the list waits (its item buttons can't be moved)")
	M.combat = false; M.fire("PLAYER_REGEN_ENABLED"); settle(M)
	check(sameSpot(V) and not hungFromHidden(V.scroll), "the fight over: the list follows")
	check((n.errors or 0) == 0, "protected buttons: no errors" .. ((n.errorLog and n.errorLog[1]) and (" (" .. n.errorLog[1] .. ")") or ""))
end

------------------------------------------------------------------------
-- 3. The rescue nudges a stale header too; a tab switch runs the checks
------------------------------------------------------------------------
do
	local n, M, V = boot("classic")
	local stale = true
	V.header.IsRectValid = function() return not stale end
	V.scroll.IsRectValid = function() return not stale end
	local xs = {}
	local place = V.PlaceHeader
	V.PlaceHeader = function(self, ...)
		place(self, ...)
		local _, _, x = topLeftOf(self.header)
		xs[#xs + 1] = x
	end
	V:EnsureListPlaced(1)
	local nudged = xs[#xs]
	stale = false
	M.runTimers(); settle(M)
	local back = xs[#xs]
	-- (by design since 2.7.4-beta1) in Icons view the header is hidden, the client never places it and nothing hangs from it:
	-- it is left alone. In List view, where the list does hang from it, it goes 1 px off and stays until the window closes.
	check(not V.header:IsShown() and nudged and nudged == back and V.headerNudge == nil and sameSpot(V), "a hidden header (Icons view): left alone, the list in its spot (" .. tostring(nudged) .. ", " .. tostring(back) .. ")")
	local shown = V.header.IsShown
	V.header.IsShown = function() return true end
	V.placeNudge = nil
	stale = true
	V:EnsureListPlaced(1)
	stale = false
	M.runTimers(); settle(M)
	check(xs[#xs] == back + 1 and V.headerNudge == 1, "a stale header that shows: placed 1 px off, and left there (" .. tostring(xs[#xs]) .. ")")
	V.header.IsShown = shown
	V.headerNudge, V.placeNudge = nil, nil
	V:PlaceHeader(); V:PlaceScroll()
	V.PlaceHeader = place
	-- a header that isn't stale (placed, with a width) is left where it is, through the check and the next frame
	stale = false
	local realW = V.header.GetWidth
	V.header.GetWidth = function() return 400 end
	local _, _, x0 = topLeftOf(V.header)
	xs = {}
	V.scroll.IsRectValid = function() return false end
	V.PlaceHeader = function(self, ...)
		place(self, ...)
		local _, _, x = topLeftOf(self.header)
		xs[#xs + 1] = x
	end
	V:EnsureListPlaced(1)
	M.runTimers(); settle(M)
	local same = true
	for i = 1, #xs do if xs[i] ~= x0 then same = false end end
	check(#xs > 0 and same, "a header already placed: never nudged (" .. table.concat(xs, ",") .. " against " .. tostring(x0) .. ")")
	V.PlaceHeader = place
	V.scroll.IsRectValid = nil
	V.header.GetWidth = realW
	-- a tab switch schedules the checks, as opening does
	local token = V.placeToken
	V:SetSheet("Recent"); settle(M)
	check(V.placeToken ~= token, "a tab switch runs the placement checks")
	V:SetSheet("All"); settle(M)
	check((n.errors or 0) == 0, "the rescue: no errors")
end

------------------------------------------------------------------------
-- 4. The notes and the version
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = ("\n" .. log):match("\n## 2%.5%.0\n(.-)\n## ")
	local flat = sec:gsub("\n%s*", " ")
	check(flat:find("Icons view", 1, true) ~= nil and flat:find("blank", 1, true) ~= nil, "the notes: a blank list in Icons view, fixed")
	check(not flat:find("%f[%a][ABXY]%f[%A]") and not flat:find("LT", 1, true) and not flat:find("RT", 1, true), "no button letters")
	local toc = slurp("BagSmith/BagSmith.toc")
	check(RELEASED_25 or (tonumber(toc:match("## Version: 2%.5%.0%-beta(%d+)")) or 0) >= 21, "the version: 2.5.0-beta21 (or a later beta)")   -- (by design since 2.5.0: RELEASED_25)
end
