-- ======== 2.0.0-beta43, the release candidate (Shweep, 3 Dec: "build") ========
-- His look at beta42 in the game: "I think we can lose some of the extra padding here between inside tabs and scroll bar
-- and the scroll bar and the vert divider" ("seems fine w/ modern"); along the bottom, "space above divider here, can we
-- perfect that a bit more?" and, of three spacings mocked on his screenshot, "option B"; and "why the classic dividers so
-- dark?" (the dividers showed only the edge atlas's darker inner part, and down a sidebar lay under the Classic frame's
-- background). So, in Classic with the tabs inside the window, Modern as it was:
--   1. The rail drawn as 4 lines in the window edge's own colors (bronze, its bright highlight, dark brown, a shadow), on
--      the tab bar, over the frame's background; all of it shows, so its whole thickness is the room it takes.
--   2. Beside a right sidebar, the scrollbar's extra lane 1, not 6.
--   3. Along the bottom, the list ends 2 above the bar (his B), not 4.
-- This build replaces beta42 as the release candidate.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local L, R, T, B = 0.00390625, 0.43359375, 0.00390625, 0.47265625
local ATLAS = {
	["common-sidetab"] = { width = 55, height = 60, file = 8124215, leftTexCoord = L, rightTexCoord = R, topTexCoord = T, bottomTexCoord = B },
	["common-sidetab-selected"] = { width = 55, height = 60, file = 8124215, leftTexCoord = 0.5, rightTexCoord = 0.9, topTexCoord = 0.01, bottomTexCoord = 0.47 },
	["common-sidetab-hover"] = { width = 55, height = 60, file = 8124215, leftTexCoord = 0.01, rightTexCoord = 0.43, topTexCoord = 0.5, bottomTexCoord = 0.97 },
	["common-sidetab-mask"] = { width = 55, height = 60, file = 8254786, leftTexCoord = 0, rightTexCoord = 1, topTexCoord = 0, bottomTexCoord = 1 },
	["!UI-Frame-Metal-EdgeLeft"] = { width = 16, height = 128, file = 1, leftTexCoord = 0, rightTexCoord = 1, topTexCoord = 0, bottomTexCoord = 1, tilesVertically = true },
	["_UI-Frame-Metal-EdgeTop"] = { width = 128, height = 16, file = 2, leftTexCoord = 0, rightTexCoord = 1, topTexCoord = 0, bottomTexCoord = 1, tilesHorizontally = true },
}
local SHEETS = { { n = "Cloth", f = { text = "cloth" }, i = 132889 } }
local function boot(skin, profile, o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	local realTex = M.tex
	M.tex = function() local t = realTex(); t.SetRotation = function(self, r) self.rotation = r end; t.SetBlendMode = function(self, m) self.blend = m end
		t.SetHorizTile = function(self, v) self.horizTile = v end; t.SetVertTile = function(self, v) self.vertTile = v end
		t.SetWidth = function(self, w) self.w = w end; t.SetHeight = function(self, h) self.h = h end   -- (kept, to be read)
		return t end
	local realInfo = C_Texture.GetAtlasInfo
	C_Texture.GetAtlasInfo = function(name)
		if o.noAtlasInfo and name:find("sidetab", 1, true) then return nil end
		if o.noRail and name:find("UI-Frame", 1, true) then return nil end
		return (o.atlas and o.atlas[name]) or ATLAS[name] or realInfo(name)
	end
	if o.noMask then
		local create = _G.CreateFrame
		_G.CreateFrame = function(...) local f = create(...); f.CreateMaskTexture = nil; return f end
	end
	M.put(0, 1, { id = 25, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	local p = { skin = skin or "classic", sheets = SHEETS }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.0.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M
end
local function settle(M, times) for _ = 1, times or 3 do M.runTimers() end end
local function open(n, M) ToggleAllBags(); settle(M); local V = n.Window.main; V:UpdateTabs(); return V end
local function tab(V, id) for _, b in ipairs(V.tabButtons) do if b:IsShown() and b.sheet == id then return b end end end
local function near(a, b) return a and b and math.abs(a - b) < 1e-6 end
local function sum(ts) local s = 0; for k = 1, 3 do s = s + (ts[k].on and ts[k].w or 0) end return s end
local function shownPieces(ts) local c = 0; for k = 1, 3 do if ts[k]:IsShown() then c = c + 1 end end return c end
local F, RAIL
-- (since 2.0.0-beta43) the rail's lines (View:TabRail): all four shown, in the window edge's colors
local function railOn(set)
	if not set or #set ~= 4 then return false end
	for k, t in ipairs(set) do if not t:IsShown() or not near(t.color[1], RAIL.colors[k][1]) then return false end end
	return true
end
local function railAny(set) return (set and set[1] and set[1]:IsShown()) and true or false end
local function divAny(V) return (V.tabDivider and V.tabDivider:IsShown()) or railAny(V.tabRailV) end


------------------------------------------------------------------------
-- 1. The rail: 4 lines in the window edge's colors, on the tab bar
------------------------------------------------------------------------
for _, side in ipairs({ "left", "right", "bottom" }) do
	local n, M = boot("classic", { tabStyle = "text", tabPosition = side, tabBottom = "inside" })
	F, RAIL = n.View.TAB_FRAMED, n.View.TAB_RAIL
	local V = open(n, M)
	local set = (side == "bottom") and V.tabRailB or V.tabRailV
	local ok = set ~= nil and #set == 4
	for k = 1, 4 do
		local t = set and set[k]
		local c = RAIL.colors[k]
		if not (t and t:IsShown() and t.parentFrame == V.tabs and t.texture == "Interface\\Buttons\\WHITE8X8" and near(t.color[1], c[1]) and near(t.color[2], c[2]) and near(t.color[3], c[3]) and t.color[4] == 1) then ok = false end
	end
	check(ok, side .. ": 4 lines in the window edge's colors, on the tab bar (over the Classic frame's background)")
	local function close(x, y) return math.abs(x - y) < 0.002 end   -- (kept to three places)
	check(close(RAIL.colors[1][1], 119 / 255) and close(RAIL.colors[2][1], 152 / 255) and close(RAIL.colors[3][1], 66 / 255) and close(RAIL.colors[4][1], 9 / 255), side .. ": bronze, the highlight, dark brown, a shadow (read from his screenshot of the window's edge)")
	if side == "bottom" then
		local y = true
		for k = 1, 4 do if not (set[k].points[1][1] == "TOPLEFT" and set[k].points[1][5] == ((k == 1) and 0 or -(k - 1)) and set[k].points[2][1] == "TOPRIGHT" and set[k].h == 1) then y = false end end
		check(y, side .. ": across the bar's top, one pixel each, top to bottom")
		check(not (V.tabDivider and V.tabDivider:IsShown()) and not (V.tabRailV and V.tabRailV[1]:IsShown()), side .. ": no sidebar divider")
	else
		local x = true
		for k = 1, 4 do
			local want = (side == "left") and (6 + k - 1) or (-6 - 4 + k - 1)
			if not (set[k].points[1][4] == want and set[k].points[1][3] == ((side == "left") and "TOPRIGHT" or "TOPLEFT") and set[k].points[2][3] == ((side == "left") and "BOTTOMRIGHT" or "BOTTOMLEFT") and set[k].w == 1) then x = false end
		end
		check(x, side .. ": down beside the sidebar, 6 from it, one pixel each, left to right")
		check(not (V.tabDivider and V.tabDivider:IsShown()), side .. ": no 1 px line besides")
		check(V.tabsInset == V.tabs:GetWidth() + 2 * 6 + 4, side .. ": the sidebar's room: the tabs, 6, the rail's 4, 6: " .. V.tabsInset)
	end
	check((n.errors or 0) == 0, side .. ": no errors")
end

------------------------------------------------------------------------
-- 2. The scrollbar beside a right sidebar
------------------------------------------------------------------------
do
	check(RAIL.lane == 1, "Classic's extra lane beside a right sidebar: 1")
	for _, case in ipairs({ { "classic", "right", 22 + 1 }, { "classic", "left", 22 }, { "modern", "right", 22 + 6 }, { "modern", "left", 22 } }) do
		local skin, side, want = case[1], case[2], case[3]
		local n, M = boot(skin, { tabStyle = "text", tabPosition = side, tabBottom = "inside" })
		local V = open(n, M)
		check(V:BarLane() == want, skin .. ", " .. side .. ": the scrollbar's lane " .. want .. " (" .. V:BarLane() .. ")")
		check((n.errors or 0) == 0, skin .. ", " .. side .. ": no errors")
	end
	-- Classic outside on the right, and Classic without the art: as before
	local n, M = boot("classic", { tabStyle = "text", tabPosition = "right", tabBottom = "inside" }, { noAtlasInfo = true })
	local V = open(n, M)
	check(V:BarLane() == 22 + 6 and V.tabsInset == V.tabs:GetWidth() + 12 + 1, "Classic without the tab art (BagSmith's own tabs, the 1 px line): the lane and the room as before")
end

------------------------------------------------------------------------
-- 3. Along the bottom: the list ends 2 above the bar (his B)
------------------------------------------------------------------------
do
	check(RAIL.above == 2, "2 above the bar, not 4")
	for _, case in ipairs({ { "classic", {}, 2 }, { "modern", {}, 4 }, { "classic", { noAtlasInfo = true }, 4 } }) do
		local skin, o, want = case[1], case[2], case[3]
		local n, M = boot(skin, { tabStyle = "text", tabPosition = "bottom", tabBottom = "inside" }, o)
		local V = open(n, M)
		local p = V.scroll.points[2]
		check(p[1] == "BOTTOMRIGHT" and p[2] == V.tabs and p[5] == want, skin .. (o.noAtlasInfo and " without the art" or "") .. ": the list ends " .. want .. " above the bar (" .. tostring(p[5]) .. ")")
		check((n.errors or 0) == 0, skin .. ": no errors")
	end
	-- the space seen: from the list's end to the rail's top 2, the rail 4, then 5 to the row
	local n, M = boot("classic", { tabStyle = "text", tabPosition = "bottom", tabBottom = "inside" })
	local V = open(n, M)
	check(tab(V, "All").points[1][5] == -(RAIL.thick + RAIL.gap) and V.tabs:GetHeight() == F.h + 2 + RAIL.thick + RAIL.gap, "the row 9 down the bar, under the rail: as beta42")
	-- and outside or in a sidebar, the list's end as before
	n:Set("tabBottom", "below"); settle(M)
	check(V.scroll.points[2][2] == V.footer and V.scroll.points[2][5] == 6, "below the window: the list ends at the footer, as before")
end

------------------------------------------------------------------------
-- 4. Modern as it was; Classic's rail and room follow a change of skin and placement
------------------------------------------------------------------------
do
	local n, M = boot("modern", { tabStyle = "both", tabPosition = "right", tabBottom = "inside" })
	local V = open(n, M)
	local d = V.tabDivider
	check(d:IsShown() and d.w == 1 and d.parentFrame == V.frame and not (V.tabRailV and V.tabRailV[1]:IsShown()) and V.tabsInset == V.tabs:GetWidth() + 12 + 1, "Modern: its 1 px line, its room, as before")
	n:Set("skin", "classic"); settle(M); V:UpdateTabs()
	check(not d:IsShown() and V.tabRailV[1]:IsShown() and V.tabsInset == V.tabs:GetWidth() + 12 + 4 and V:BarLane() == 23, "to Classic: the rail, its room, the lane")
	n:Set("tabPosition", "bottom"); settle(M); V:UpdateTabs()
	check(not V.tabRailV[1]:IsShown() and V.tabRailB[1]:IsShown() and V.scroll.points[2][5] == 2, "along the bottom: the rail over the row, the list 2 above")
	n:Set("skin", "modern"); settle(M); V:UpdateTabs()
	check(not V.tabRailB[1]:IsShown() and V.scroll.points[2][5] == 4, "to Modern: no rail, the list 4 above")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. The notes and the TOC
------------------------------------------------------------------------
do
	local cl = slurp("BagSmith/CHANGELOG.md")
	local top = (cl:match("## 2%.0%.0\n(.-)\n## 1%.") or ""):gsub("\n  ", " ")   -- (by design since 2.1.0-beta1: 2.1.0's section is above it now)
	check(top:find("with a slim strip of the window's edge between your tabs and your items.", 1, true) ~= nil, "the CHANGELOG's entry as before (it still says what it does)")
	check(not slurp("BagSmith/Frames/View.lua"):find("\226\128\148", 1, true), "no em dashes")
	local toc = slurp("BagSmith/BagSmith.toc")
	-- (by design since 2.0.0: the version moves on, to the release itself, which counts as later than any beta)
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	local v = (toc:find("\n## Version: 2%.0%.0\n") or (toc:find("\n## Version: 2%.0%.[1-9]") or toc:find("\n## Version: 2%.[1-9]") or toc:find("\n## Version: [3-9]%."))) and math.huge or tonumber(toc:match("\n## Version: 2%.0%.0%-beta(%d+)\n") or "0")
	check(v >= 43 and toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "the TOC is 2.0.0-beta43 or later, with a date")
end
