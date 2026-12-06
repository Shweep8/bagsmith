-- ======== 2.3.1-beta1: a held size makes room for Travel Mode's toolbar row (a player via Shweep, 6 Dec) ========
-- A player (CookiesShorts, on Discord): "the 'compact' travel mode actually expands so no scroll is needed and the full
-- non-travel mode doesn't expand beyond the size the travel-mode had, so icons are cut off and scrolls. I have the max
-- size much larger than is needed"; then "It's because coming out of travel mode adds the character select to the top,
-- which pushes everything down by that amount, which is introducing the scroll. Probably should resize instead."
-- Found in the mock: on the first tab the window did resize; on another tab, holding the first tab's size (2.3.0-beta3),
-- it held the window's height, chrome and all, so the toolbar row came back inside it and the list lost that room.
-- Now a held size is the list's room: the fit's height less the chrome it was taken under, plus the chrome now.
-- 1. on the first tab, as before: the window grows by the toolbar row when Travel Mode turns off, and shrinks back;
-- 2. on another tab the same, so its list keeps the first tab's room either way (no scroll it didn't need, no strip);
-- 3. Auto Height and Compact View the same;
-- 4. a held tab in List view keeps its column headers inside the held size (2.3.0-beta3), Travel Mode or not.
-- Kept quick: one boot per case, Travel Mode switched live.

local function boot(profile)
	package.loaded.mock = nil
	local M = require("mock")
	local G = dofile("tests/layout.lua"); G.mode = "deferred"; G.install(M)
	M.sizes[0], M.sizes[1], M.sizes[2], M.sizes[3], M.sizes[4] = 16, 36, 36, 36, 36
	local slots = {}
	for b = 0, 4 do M.bags[b] = M.bags[b] or {}; for sl = 1, M.sizes[b] do slots[#slots + 1] = { b, sl } end end
	for i = 1, 70 do M.put(slots[i][1], slots[i][2], { id = 1000 + i, name = "Thing " .. i, q = 1, count = 1, class = (i % 4 == 0) and 0 or ((i % 4 == 1) and 7 or 15), subclass = 0, price = 5 }) end
	local p = { grp = "type", tabStyle = "names", sizeMode = "auto", view = "icons", maxH = 1000, autoHeight = false, travelMode = true }
	for key, v in pairs(profile) do p[key] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.3.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	G.screen(1920, 1080)
	ToggleAllBags()
	local function frames(c) for _ = 1, c or 12 do M.tick(); M.runTimers() end end
	frames()
	return n, M, n.Window.main, frames
end
local function near(a, b) return a and b and math.abs(a - b) <= 0.51 end
local function r(x) return tostring(math.floor((x or -1) + 0.5)) end

local CASES = {
	{ tag = "classic, Full Width, Auto Width off", p = { skin = "classic", autoWidth = false } },
	{ tag = "classic, Compact View, Auto Width on", p = { skin = "classic", autoWidth = true, compactCategories = true, iconsAcross = 10 } },
	{ tag = "modern, Compact View, Auto Width on", p = { skin = "modern", autoWidth = true, compactCategories = true, iconsAcross = 10 } },
	{ tag = "modern, Full Width, Auto Height on", p = { skin = "modern", autoWidth = true, autoHeight = true } },
}
for _, c in ipairs(CASES) do
	local n, M, V, frames = boot(c.p)
	local tag = c.tag
	local first = V:FirstTab()
	local other
	for _, s in ipairs(n.db.sheets or {}) do if s.n ~= first then other = s.n; break end end
	------------------------------------------------------------------------
	-- 1. The first tab
	------------------------------------------------------------------------
	local H1, L1 = V.frame:GetHeight(), V.scroll:GetHeight()
	check(V:TravelOn() and V:OnFirstTab() and not V:HoldsSize() and not V.scroll.ScrollBar:IsShown(), tag .. ": opened in Travel Mode on the first tab, measured, nothing to scroll")
	n:ToggleTravel(); frames()
	local H2, L2 = V.frame:GetHeight(), V.scroll:GetHeight()
	check(not V:TravelOn() and H2 > H1 and near(L2, L1) and not V.scroll.ScrollBar:IsShown(), tag .. ": Travel Mode off: the window grows by the toolbar row, the list keeps its room, nothing to scroll (" .. r(H1) .. " to " .. r(H2) .. ")")
	n:ToggleTravel(); frames()
	check(near(V.frame:GetHeight(), H1) and near(V.scroll:GetHeight(), L1), tag .. ": and back: as it was (" .. r(V.frame:GetHeight()) .. ")")
	------------------------------------------------------------------------
	-- 2. Another tab, holding the first tab's size
	------------------------------------------------------------------------
	V:SetSheet(other); frames()
	check(V:HoldsSize() and near(V.frame:GetHeight(), H1) and near(V.scroll:GetHeight(), L1), tag .. ": another tab (" .. tostring(other) .. ") holds the first tab's size in Travel Mode")
	n:ToggleTravel(); frames()
	check(V:HoldsSize() and near(V.frame:GetHeight(), H2) and near(V.scroll:GetHeight(), L1), tag .. ": Travel Mode off there: the window grows by the toolbar row too, the list keeps the first tab's room (" .. r(V.frame:GetHeight()) .. ", list " .. r(V.scroll:GetHeight()) .. " of " .. r(L1) .. ")")
	n:ToggleTravel(); frames()
	check(near(V.frame:GetHeight(), H1) and near(V.scroll:GetHeight(), L1), tag .. ": and Travel Mode on again: no empty strip, as it was (" .. r(V.frame:GetHeight()) .. ")")
	-- the other way round: measured out of Travel Mode, then another tab, then Travel Mode on
	V:SetSheet(first); frames(); n:ToggleTravel(); frames()
	check(not V:TravelOn() and near(V.frame:GetHeight(), H2), tag .. ": (the first tab, out of Travel Mode, measured again)")
	V:SetSheet(other); frames(); n:ToggleTravel(); frames()
	check(V:TravelOn() and near(V.frame:GetHeight(), H1) and near(V.scroll:GetHeight(), L1), tag .. ": measured out of Travel Mode, held on another tab, Travel Mode on: the window gives the row back, no empty strip (" .. r(V.frame:GetHeight()) .. ")")
	-- that tab in List view (each tab its own view): its column headers fit inside the held size, Travel Mode or not
	V:SetPref("view", "list"); n:RefreshViews(true); frames()
	check(V:Pref("view") == "list" and near(V.frame:GetHeight(), H1), tag .. ": the held tab in List view: the window the same size, its headers inside it (" .. r(V.frame:GetHeight()) .. ")")
	n:ToggleTravel(); frames()
	check(not V:TravelOn() and near(V.frame:GetHeight(), H2), tag .. ": and Travel Mode off: it grows by the toolbar row only (" .. r(V.frame:GetHeight()) .. " of " .. r(H2) .. ")")
	check((n.errors or 0) == 0, tag .. ": no errors")
end
