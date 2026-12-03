-- ======== 2.0.0-beta42, the release candidate (Shweep, 3 Dec: "build") ========
-- His look at beta41 in the game (screenshots of Classic's tabs inside, in a sidebar and along the bottom): "icons-only:
-- think there is some room to improve the inside glow"; "a tad too much space between each - maybe reduce 25%"; "on
-- bottom the hr has a bit too much space above the tabs"; and "for icon and name losing the frame breaks their consistency
-- inside and out". So, in Classic with the tabs inside the window:
--   1. On an icon button the selected and pointed-at pieces of the art are drawn over the icon, as the outside tabs'
--      are, so their gold rim and glow lap its edge (under it, only a thin square of gold showed); a name's button keeps
--      them under the name. The icon stays inside the rim, masked.
--   2. 3 px between buttons (it was 5): about 7 seen, not 9.
--   3. Along the bottom, the row under the rail's line (the share of the edge art that shows), not under its clear part.
--   4. Icons and Names' small icon in the outline it wears outside.
-- This build replaces beta41 as the release candidate.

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


------------------------------------------------------------------------
-- 1. The glow over an icon, under a name
------------------------------------------------------------------------
for _, side in ipairs({ "left", "bottom" }) do
	local n, M = boot("classic", { tabStyle = "icons", tabPosition = side, tabBottom = "inside" })
	F, RAIL = n.View.TAB_FRAMED, n.View.TAB_RAIL
	local V = open(n, M)
	local all, gear = tab(V, "All"), tab(V, "Gear")
	local fr = all.tabFramed
	local over = true
	for k = 1, 3 do if fr.sel[k].layer ~= "OVERLAY" or fr.hov[k].layer ~= "OVERLAY" then over = false end end
	check(over and fr.icon.layer == "ARTWORK" and fr.bg[1].layer == "BACKGROUND", side .. ": icons: the selected and pointed-at pieces over the icon, the plain one under it")
	check(shownPieces(fr.sel) == 3 and shownPieces(gear.tabFramed.sel) == 0, side .. ": the chosen one's gold shown, the others' not")
	gear:GetScript("OnEnter")(gear)
	check(shownPieces(gear.tabFramed.hov) == 3 and gear.tabFramed.hov[1].layer == "OVERLAY", side .. ": pointed at: its hover piece, over its icon")
	gear:GetScript("OnLeave")(gear)
	-- still inside the rim (his "no clipping of icons outside the frames")
	check(fr.icon.w == F.icon - 2 * F.inset and fr.icon.mask == fr.mask and fr.mask.texture == n.Buttons.CLASSIC_MASK, side .. ": the icon inside the rim and masked, as before")
	-- names and Icons and Names: under the name
	for _, kind in ipairs({ "text", "both" }) do
		n:Set("tabStyle", kind); settle(M); V:UpdateTabs()
		local b = tab(V, "All")
		local under = true
		for k = 1, 3 do if b.tabFramed.sel[k].layer ~= "BORDER" or b.tabFramed.hov[k].layer ~= "BORDER" then under = false end end
		check(under and not b.tabFramed.icon:IsShown(), side .. ", " .. kind .. ": a name's button: its pieces under the name")
	end
	n:Set("tabStyle", "icons"); settle(M); V:UpdateTabs()
	check(tab(V, "All").tabFramed.sel[2].layer == "OVERLAY", side .. ": icons again: over the icon again")
	check((n.errors or 0) == 0, side .. ": no errors")
end

------------------------------------------------------------------------
-- 2. 3 px between buttons
------------------------------------------------------------------------
check(F.gap == 3, "3 px between buttons (it was 5)")
for _, case in ipairs({ { "left", "text" }, { "left", "icons" }, { "bottom", "both" }, { "bottom", "icons" } }) do
	local side, kind = case[1], case[2]
	local tag = side .. ", " .. kind
	local n, M = boot("classic", { tabStyle = kind, tabPosition = side, tabBottom = "inside" })
	local V = open(n, M)
	local all, gear = tab(V, "All"), tab(V, "Gear")
	if side == "left" then
		check(gear.points[1][5] == all.points[1][5] - all:GetHeight() - 3, tag .. ": the next one 3 px under the last")
		local cloth = tab(V, "Cloth"); cloth:GetScript("OnClick")(cloth); settle(M)
		check(V.tabEdit.points[1][5] == V.tabAdd.points[1][5] - F.tool - 3, tag .. ": the tools 3 px apart too")
	else
		check(gear.points[1][4] == all.points[1][4] + all:GetWidth() + 3, tag .. ": the next one 3 px along")
	end
	check((n.errors or 0) == 0, tag .. ": no errors")
end

------------------------------------------------------------------------
-- 3. Along the bottom: the row under the rail's line
------------------------------------------------------------------------
do
	local railT = math.floor(16 * 0.75 + 0.5)                  -- 12: the edge art at three quarters
	local line = math.floor(railT * 0.35 + 0.5)                -- 4 of it show
	check(RAIL.shows == 0.35 and RAIL.gap == 5, "the edge art's line: about a third of it; 5 px under it")
	for _, kind in ipairs({ "text", "icons" }) do
		local n, M = boot("classic", { tabStyle = kind, tabPosition = "bottom", tabBottom = "inside" })
		local V = open(n, M)
		local thick = (kind == "icons") and F.icon or F.h
		local all = tab(V, "All")
		local r = V.tabRailB
		check(r:IsShown() and r.h == railT and r.points[1][2] == V.tabs, kind .. ": the rail as before, " .. railT .. " tall at the bar's top")
		check(all.points[1][5] == -(line + RAIL.gap) and V.tabs:GetHeight() == thick + 2 + line + RAIL.gap, kind .. ": the row " .. (line + RAIL.gap) .. " down (it was " .. (railT + RAIL.gap) .. "): the line's " .. line .. " and 5")
		check(line + RAIL.gap < railT + RAIL.gap and line + RAIL.gap > line, kind .. ": under the line, over the art's clear part")
		local tool = V.tabMoreI:IsShown() and V.tabMoreI or V.tabAdd
		check(tool.points[1][5] == -(line + RAIL.gap), kind .. ": the tools in the row with it")
		check((n.errors or 0) == 0, kind .. ": no errors")
	end
	-- the plain line shows whole: the row 2 + 5 down, as before
	local n, M = boot("classic", { tabStyle = "text", tabPosition = "bottom", tabBottom = "inside" }, { noRail = true })
	local V = open(n, M)
	check(V.tabRailB.rail == "plain" and tab(V, "All").points[1][5] == -(RAIL.plain + RAIL.gap), "a plain line: the row under it, as before")
	-- the window's own edge, thicker: the share that shows of it
	local n2, M2 = boot("classic", { tabStyle = "text", tabPosition = "bottom", tabBottom = "inside" }, { atlas = { ["Edge-Along"] = { width = 128, height = 12 } } })
	local V2 = open(n2, M2)
	V2.classicChrome.NineSlice = { TopEdge = { GetAtlas = function() return "Edge-Along" end } }
	V2:UpdateTabs()
	local t2 = math.floor(12 * 0.75 + 0.5)
	check(V2.tabRailB.rail == "Edge-Along" and V2.tabRailB.h == t2 and tab(V2, "All").points[1][5] == -(math.floor(t2 * 0.35 + 0.5) + RAIL.gap), "the window's own top edge (" .. t2 .. " tall): the row under its line")
	-- a thick edge, kept to 14: 14 at a third is 4.9, so 5 show (the line rounded, not cut short)
	V2.classicChrome.NineSlice = { TopEdge = { GetAtlas = function() return "Edge-Thick" end } }
	C_Texture.GetAtlasInfo = (function(get) return function(name) if name == "Edge-Thick" then return { width = 128, height = 20 } end return get(name) end end)(C_Texture.GetAtlasInfo)
	V2:UpdateTabs()
	check(V2.tabRailB.rail == "Edge-Thick" and V2.tabRailB.h == RAIL.max and tab(V2, "All").points[1][5] == -(5 + RAIL.gap), "a thick top edge (" .. RAIL.max .. " tall): its line rounded, 5 show: the row " .. (5 + RAIL.gap) .. " down")
	check((n.errors or 0) + (n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. Icons and Names: the small icon framed inside as outside
------------------------------------------------------------------------
do
	local looks = {}
	for _, place in ipairs({ { "left", "inside" }, { "bottom", "inside" }, { "left", "below" }, { "bottom", "below" } }) do
		local n, M = boot("classic", { tabStyle = "both", tabPosition = place[1], tabBottom = place[2] })
		local V = open(n, M)
		local b = tab(V, "Gear")
		local f = b.tabMiniFrame
		local tag = place[1] .. " " .. place[2]
		check(b.tabMini:IsShown() and f and f.outline:IsShown() and f.outline.texture:find("ui%-icon%-frame") and near(f.outline.color[1], 0.72) and f.mask.texture == n.Buttons.CLASSIC_MASK, tag .. ": the small icon in Classic's item outline, masked to it")
		looks[#looks + 1] = f.outline.texture .. "|" .. f.outline.color[1]
		if place[2] == "inside" then check(b.tabLook == "framedname" and b.tabFramed:IsShown(), tag .. ": (on the framed button)") end
		n:Set("borderWeight", "bold"); settle(M); n:RefreshViews(true); settle(M); V:UpdateTabs()
		check(f.outline.texture:find("ui%-icon%-frame%-bold") ~= nil, tag .. ": Icon Frame Weight bold: the bold outline, as the items'")
		check((n.errors or 0) == 0, tag .. ": no errors")
	end
	check(looks[1] == looks[3] and looks[2] == looks[4] and looks[1] == looks[2], "the same outline inside and out")
end

------------------------------------------------------------------------
-- 5. The notes and the TOC
------------------------------------------------------------------------
do
	local cl = slurp("BagSmith/CHANGELOG.md")
	local top = (cl:match("^## 2%.0%.0\n(.-)\n## 1%.") or ""):gsub("\n  ", " ")
	check(top:find("Inside the window in the Classic skin, each tab is a framed button in Classic's own style, with a slim strip of the window's edge between your tabs and your items.", 1, true) ~= nil, "the CHANGELOG's entry as beta41's (it still says what it does)")
	check(not slurp("BagSmith/Frames/View.lua"):find("\226\128\148", 1, true), "no em dashes")
	local toc = slurp("BagSmith/BagSmith.toc")
	check(toc:find("\n## Version: 2%.0%.0%-beta42\n") ~= nil and toc:find("\n## X%-Date: 2026%-12%-03\n") ~= nil, "the TOC is 2.0.0-beta42, dated the day it was built")
end
