-- ======== 2.0.0-beta41, the release candidate (Shweep, 3 Dec: "this looks great, please make sure we have no clipping of
-- icons outside the frames, otherwise let's build") ========
-- His look at the mockups of Classic's tabs inside the window: "Name / Names + Icons inside, could we work w/ B but make
-- them full buttons and not tabs inside?"; for icons, "first option but making them more like framed buttons all the way
-- around"; and, while it was built, "parellel or horizontal dividers can be thinner than those mockups are, maybe 25% less
-- thick for when they are inside". So, in Classic with the tabs inside the window (a sidebar, or along the bottom):
--   1. Each tab a full button of the art its tabs wear outside, framed at both ends (the art's framed end mirrored, its
--      middle stretched): names alone in the middle; Icons and Names, the small icon with no frame of its own, then the
--      name; the chosen one with the art's selected piece, the pointed-at one with its hover piece.
--   2. Icons: square buttons of that art, the icon inside the rim on every side and cut to the shape items have, so none
--      of it reaches past the frame; without masks, a wider inset.
--   3. The plus, the pencil and the small more on framed buttons of the art too.
--   4. Between the tabs and the items, the window's own edge art at three quarters of its thickness: down a sidebar, and
--      over the row along the bottom.
--   Modern, and Classic outside the window, as before; a client without the art's pieces keeps beta40's inside look.
-- This build replaces beta40 as the release candidate.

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

-- the art cut as a full button: the framed end mirrored, the middle, the framed end
local function framedOK(ts, w, h, atlas, tag)
	local info = ATLAS[atlas]
	local l, r, top, bot = info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord
	local u1, u2 = l + (r - l) * 0.42, l + (r - l) * 0.58
	local ew = math.min(w / 2, 55 * 0.42 * h / 60)
	local c1, c2, c3 = ts[1].texCoord, ts[2].texCoord, ts[3].texCoord
	local ok = c1 and near(c1[1], r) and near(c1[2], u2) and near(c2[1], u1) and near(c2[2], u2) and near(c3[1], u2) and near(c3[2], r)
		and near(c1[3], top) and near(c1[4], bot) and ts[1].texture == info.file
	ok = ok and near(ts[1].w, ew) and near(ts[3].w, ew) and near(sum(ts), w) and ts[1].h == h and ts[2].h == h and ts[3].h == h
	ok = ok and ts[1].points[1][4] == 0 and near(ts[2].points[1][4], ew) and near(ts[3].points[1][4], w - ew)
	check(ok, tag .. ": the art framed at both ends, " .. w .. " by " .. h)
end

------------------------------------------------------------------------
-- 1. Names inside on a side: full buttons of the art
------------------------------------------------------------------------
for _, side in ipairs({ "left", "right" }) do
	for _, kind in ipairs({ "text", "both" }) do
		local tag = side .. ", " .. kind
		local n, M = boot("classic", { tabStyle = kind, tabPosition = side, tabBottom = "inside" })
		F, RAIL = n.View.TAB_FRAMED, n.View.TAB_RAIL
		local V = open(n, M)
		local N = n.View.TAB_NAME
		check(V.tabsFramed == true and V.tabsInSide == side, tag .. ": framed buttons in the sidebar")
		local all, gear = tab(V, "All"), tab(V, "Gear")
		local w = V.tabs:GetWidth()
		check(all.tabLook == "framedname" and all.tabFramed:IsShown() and not (all.tabChip and all.tabChip:IsShown()) and not (all.tabSlices and all.tabSlices:IsShown()) and not (all.tabArt and all.tabArt:IsShown()),
			tag .. ": the art's button, not BagSmith's own tab nor the outside tab's art")
		check(all:GetWidth() == w and all:GetHeight() == F.h and gear.points[1][5] == all.points[1][5] - F.h - F.gap, tag .. ": as wide as the sidebar, " .. F.h .. " tall, " .. F.gap .. " apart")
		framedOK(all.tabFramed.bg, w, F.h, "common-sidetab", tag .. ": plain")
		framedOK(all.tabFramed.sel, w, F.h, "common-sidetab-selected", tag .. ": chosen")
		framedOK(all.tabFramed.hov, w, F.h, "common-sidetab-hover", tag .. ": pointed at")
		check(not all.tabFramed.icon:IsShown(), tag .. ": no icon of the button's own (a name)")
		-- the chosen one, the pointed-at one, the rest
		check(V.st.sheet == "All" and shownPieces(all.tabFramed.sel) == 3 and shownPieces(gear.tabFramed.sel) == 0 and shownPieces(gear.tabFramed.hov) == 0 and shownPieces(gear.tabFramed.bg) == 3, tag .. ": the chosen one lit, the rest plain")
		check(near(all.label.textColor[1], 1) and near(all.label.textColor[3], 1) and near(gear.label.textColor[2], 0.82), tag .. ": the chosen one's name white, the rest gold")
		gear:GetScript("OnEnter")(gear)
		check(shownPieces(gear.tabFramed.hov) == 3 and shownPieces(gear.tabFramed.sel) == 0, tag .. ": pointed at: the art's hover piece")
		gear:GetScript("OnLeave")(gear)
		check(shownPieces(gear.tabFramed.hov) == 0, tag .. ": and gone again")
		gear:GetScript("OnClick")(gear); settle(M)
		check(V.st.sheet == "Gear" and shownPieces(gear.tabFramed.sel) == 3 and shownPieces(tab(V, "All").tabFramed.sel) == 0, tag .. ": another chosen: it lights, the first goes plain")
		-- the name: alone, in the middle; with its icon, from the button's start, the icon with no frame of its own
		local lab = all.label
		if kind == "text" then
			local x = lab.points[1][4]
			check(lab.points[1][1] == "LEFT" and x > N.pad and math.abs((x + math.min(lab.width, lab:GetStringWidth())) - (w - x)) <= 1, tag .. ": the name in the button's middle (" .. x .. ")")
			check(not (all.tabMini and all.tabMini:IsShown()), tag .. ": no small icon")
		else
			local mini, f = all.tabMini, all.tabMiniFrame
			check(mini:IsShown() and mini.points[1][4] == N.pad + N.artPad and mini.w <= F.h - 16 and lab.points[1][4] == N.pad + N.artPad + mini.w + N.gap, tag .. ": the small icon at the start, inside the rim, then the name")
			-- (by design since 2.0.0-beta42, Shweep on beta41 in the game: "losing the frame breaks their consistency inside and out": the small icon framed inside as outside)
			check(f and f.outline:IsShown() and not f.edge[1]:IsShown() and f.mask and f.mask.texture == n.Buttons.CLASSIC_MASK, tag .. ": the small icon cut to the items' shape, in the outline it wears outside")
		end
		-- the tools: framed buttons of the art too, the sidebar's width, F.tool tall, one under the other
		local cloth = tab(V, "Cloth"); cloth:GetScript("OnClick")(cloth); settle(M)
		local add, edit = V.tabAdd, V.tabEdit
		check(add.framedOn and add.toolFramed:IsShown() and add:GetWidth() == w and add:GetHeight() == F.tool and edit.framedOn and edit.points[1][5] == add.points[1][5] - F.tool - F.gap, tag .. ": the plus and the pencil on framed buttons, one under the other")
		framedOK(add.toolFramed.bg, w, F.tool, "common-sidetab", tag .. ": the plus's button")
		check(not add.slimOn and not (add.slim and add.slim[1]:IsShown()) and not (add.toolBg and add.toolBg:IsShown()), tag .. ": not the slim tab, nor the outside's small tab")
		add:GetScript("OnEnter")(add)
		check(shownPieces(add.toolFramed.hov) == 3, tag .. ": the plus lit when pointed at")
		add:GetScript("OnLeave")(add)
		check(shownPieces(add.toolFramed.hov) == 0, tag .. ": and not after")
		-- the divider: the window's edge, three quarters as thick
		-- (by design since 2.0.0-beta43, Shweep on beta42 in the game: "why the classic dividers so dark?": the rail drawn as 4 lines in the window edge's own colors on the tab bar, in place of the edge atlas)
		local railT = RAIL.thick
		check(railOn(V.tabRailV) and not (V.tabDivider and V.tabDivider:IsShown()) and V.tabRailV[1].points[1][2] == V.tabs, tag .. ": the divider, the rail: 4 lines in the window edge's colors")
		check(V.tabsInset == w + 2 * n.View.TAB_SIDEBAR.gap + railT, tag .. ": the list steps aside by the sidebar, the gaps and the rail: " .. V.tabsInset)
		if side == "left" then check(V.header.points[1][4] == V.tabsInset, tag .. ": the headers too")
		else check(V.header.points[2][4] == -V.tabsInset, tag .. ": the headers end short of it") end
		check((n.errors or 0) == 0, tag .. ": no errors")
	end
end

------------------------------------------------------------------------
-- 2. Icons inside on a side: square framed buttons, the icon inside the rim
------------------------------------------------------------------------
for _, mask in ipairs({ true, false }) do
	local tag = mask and "icons" or "icons, no masks"
	local n, M = boot("classic", { tabStyle = "icons", tabPosition = "left", tabBottom = "inside" }, { noMask = not mask })
	local V = open(n, M)
	local all, gear = tab(V, "All"), tab(V, "Gear")
	check(V.tabsFramed and V.tabs:GetWidth() == F.icon and all:GetWidth() == F.icon and all:GetHeight() == F.icon and gear.points[1][5] == all.points[1][5] - F.icon - F.gap, tag .. ": square buttons, " .. F.icon .. " a side, as wide as the sidebar")
	check(all.tabLook == "framed" and all.tabFramed:IsShown() and not (all.tabChip and all.tabChip:IsShown()) and not (all.tabArt and all.tabArt:IsShown()), tag .. ": the art's button")
	framedOK(all.tabFramed.bg, F.icon, F.icon, "common-sidetab", tag .. ": plain")
	framedOK(all.tabFramed.sel, F.icon, F.icon, "common-sidetab-selected", tag .. ": chosen")
	local fr = all.tabFramed
	local inset = mask and F.inset or F.insetBare
	local ic = fr.icon
	check(ic:IsShown() and all.tabIcon == ic and ic.texture == all.tabIconID and ic.points[1][1] == "CENTER" and ic.points[1][2] == fr and ic.points[1][4] == 0 and ic.points[1][5] == 0, tag .. ": the icon in the button's middle")
	-- his "make sure we have no clipping of icons outside the frames": the icon's box inside the rim on every side
	check(ic.w == ic.h and ic.w + 2 * inset == F.icon and fr.iconInset == inset and inset >= F.inset, tag .. ": the icon " .. ic.w .. " a side, " .. inset .. " in from every edge: inside the rim")
	if mask then
		check(fr.mask and ic.mask == fr.mask and fr.mask.texture == n.Buttons.CLASSIC_MASK, tag .. ": and cut to the shape items have, its corners clear of the rim's cut corners")
	else
		check(fr.mask == nil and ic.mask == nil and F.insetBare > F.inset, tag .. ": a client without masks: a wider inset, so its square corners stay inside")
	end
	check(near(ic.texCoord[1], 0.07) and near(ic.texCoord[2], 0.93), tag .. ": the icon's own thin border trimmed, as elsewhere")
	check(shownPieces(fr.sel) == 3 and shownPieces(gear.tabFramed.sel) == 0, tag .. ": the chosen one lit")
	check(near(ic.color[1], 1) and near(gear.tabFramed.icon.color[1], 0.9), tag .. ": the others a touch quieter")
	gear:GetScript("OnEnter")(gear)
	check(shownPieces(gear.tabFramed.hov) == 3 and near(gear.tabFramed.icon.color[1], 1), tag .. ": pointed at: lit")
	gear:GetScript("OnLeave")(gear)
	check(all.tip ~= nil and all.tabIconTip, tag .. ": its name as its tooltip, as before")
	check(V.tabAdd.framedOn and V.tabAdd:GetWidth() == F.icon and V.tabAdd:GetHeight() == F.tool, tag .. ": the plus on a framed button across the sidebar")
	check((n.errors or 0) == 0, tag .. ": no errors")
end

------------------------------------------------------------------------
-- 3. Along the bottom inside: the rail over the row
------------------------------------------------------------------------
for _, kind in ipairs({ "text", "both", "icons" }) do
	local tag = "bottom, " .. kind
	local n, M = boot("classic", { tabStyle = kind, tabPosition = "bottom", tabBottom = "inside" })
	local V = open(n, M)
	-- (by design since 2.0.0-beta42, Shweep on beta41 in the game: "the hr has a bit too much space above the tabs": the row
	-- under the rail's line, not under its clear part; by design since 2.0.0-beta43, Shweep on beta42 in the game: "why the classic dividers so dark?": the rail drawn as 4 lines in the window edge's own colors on the tab bar, in place of the edge atlas, all of it showing)
	local railT = RAIL.thick
	local drop = RAIL.thick + RAIL.gap
	local thick = (kind == "icons") and F.icon or F.h
	local all, gear = tab(V, "All"), tab(V, "Gear")
	check(V.tabsFramed and V.tabsInSide == nil and V.tabsOut == false and all.tabFramed:IsShown() and all:GetHeight() == thick, tag .. ": framed buttons along the bottom, " .. thick .. " tall")
	check(all.points[1][4] == 0 and all.points[1][5] == -drop and gear.points[1][5] == -drop and gear.points[1][4] == all:GetWidth() + F.gap, tag .. ": the row under the rail, " .. F.gap .. " apart")
	check(V.tabs:GetHeight() == thick + 2 + drop, tag .. ": the bar as tall as the row and the rail: " .. tostring(V.tabs:GetHeight()))
	local r = V.tabRailB
	check(railOn(r) and r[1].points[1][1] == "TOPLEFT" and r[1].points[1][2] == V.tabs and r[1].points[2][1] == "TOPRIGHT" and r[1].h == 1 and r[4].points[1][5] == -3,
		tag .. ": the rail, 4 lines in the window edge's colors across the bar's top")   -- (by design since 2.0.0-beta43, Shweep on beta42 in the game: "why the classic dividers so dark?": the rail drawn as 4 lines in the window edge's own colors on the tab bar, in place of the edge atlas)
	check(V.scroll.points[2][2] == V.tabs and V.scroll.points[2][5] == RAIL.above, tag .. ": the list ends above it, " .. RAIL.above .. " px")   -- (by design since 2.0.0-beta43, his "option B": 2 above, not 4)
	if kind ~= "icons" then
		local N = n.View.TAB_NAME
		local cons = tab(V, "Consumables")
		local want = 11 * 6 + 2 * (N.pad + N.artPad) + ((kind == "both") and (N.icon + N.gap) or 0)   -- (the mock measures 6 a letter)
		check(cons and cons:GetWidth() == want, tag .. ": each as long as its name and its margins inside the rim: " .. tostring(cons and cons:GetWidth()) .. " (" .. want .. ")")
		framedOK(cons.tabFramed.bg, want, F.h, "common-sidetab", tag .. ": Consumables")
	else
		check(all:GetWidth() == F.icon and all.tabFramed.icon.w == F.icon - 2 * F.inset, tag .. ": square, the icon inside the rim")
	end
	local add = V.tabMoreI:IsShown() and V.tabMoreI or V.tabAdd   -- (the small more where the row is full, else the plus)
	check(add:IsShown() and add.framedOn and add:GetHeight() == thick and add:GetWidth() == F.tool and add.points[1] and add.points[1][5] == -drop, tag .. ": the " .. (add == V.tabAdd and "plus" or "small more") .. " on a framed button in the row, under the rail")
	-- a button shorter than its two framed ends: each end held to half of it, nothing past its edges
	framedOK(add.toolFramed.bg, F.tool, thick, "common-sidetab", tag .. ": the " .. F.tool .. " px tool, its ends at half each")
	check(not divAny(V), tag .. ": no sidebar divider")
	check((n.errors or 0) == 0, tag .. ": no errors")
end

------------------------------------------------------------------------
-- 4. The rail's art
-- (by design since 2.0.0-beta43, Shweep on beta42 in the game: "why the classic dividers so dark?": the rail drawn as 4 lines in the window edge's own colors on the tab bar, in place of the edge atlas). beta41 read the window's own edge atlas, then two known names, then a plain line; there is no atlas
-- now, so the rail is the same on every client.
------------------------------------------------------------------------
do
	check(RAIL.thick == 4 and #RAIL.colors == 4 and near(RAIL.colors[2][1], 0.596) and RAIL.colors[2][1] > RAIL.colors[1][1] and RAIL.colors[4][1] < 0.05,
		"4 lines: bronze, the bright highlight, dark brown, a shadow (the window edge's own colors)")
	local n2, M2 = boot("classic", { tabStyle = "text", tabPosition = "left", tabBottom = "inside" }, { noRail = true })
	local V2 = open(n2, M2)
	check(railOn(V2.tabRailV) and V2.tabsInset == V2.tabs:GetWidth() + 2 * n2.View.TAB_SIDEBAR.gap + RAIL.thick, "no edge atlas on the client: the same rail, the same room")
	n2:Set("tabPosition", "bottom"); settle(M2)
	check(railOn(V2.tabRailB) and V2.tabs:GetHeight() == F.h + 2 + RAIL.thick + RAIL.gap, "along the bottom, the same")
	check((n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. Everything else as before
------------------------------------------------------------------------
do
	-- a client without the tab art's pieces: beta40's inside look (BagSmith's own tabs, slim tools, a 1 px line)
	local n, M = boot("classic", { tabStyle = "text", tabPosition = "left", tabBottom = "inside" }, { noAtlasInfo = true })
	local V = open(n, M)
	local b = tab(V, "Gear")
	check(not V.tabsFramed and b.tabLook == nil and b.tabHover and not (b.tabFramed and b.tabFramed:IsShown()) and V.tabAdd.slimOn and not V.tabAdd.framedOn, "no art to hand: BagSmith's own tabs and slim tools, as before")
	check(V.tabDivider.rail == nil and V.tabDivider.w == 1 and V.tabsInset == V.tabs:GetWidth() + 2 * n.View.TAB_SIDEBAR.gap + 1, "and the 1 px line")
	check(b:GetHeight() == n.View.TAB_ICON.h, "as tall as before")
	check((n.errors or 0) == 0, "no errors")
end
for _, case in ipairs({ { "modern", "inside" }, { "classic", "below" } }) do
	local skin, where = case[1], case[2]
	for _, kind in ipairs({ "text", "icons" }) do
		local tag = skin .. ", " .. (where == "inside" and "inside" or "outside") .. ", " .. kind
		local n, M = boot(skin, { tabStyle = kind, tabPosition = "left", tabBottom = where })
		local V = open(n, M)
		local b = tab(V, "Gear")
		check(not V.tabsFramed and not (b.tabFramed and b.tabFramed:IsShown()) and not V.tabAdd.framedOn and not railAny(V.tabRailB) and not railAny(V.tabRailV), tag .. ": no framed buttons, no rail")
		if skin == "modern" then
			check(V.tabDivider.rail == nil and V.tabDivider.w == 1 and (kind == "icons" and b.tabLook == "chip" or b.tabLook == nil), tag .. ": BagSmith's own tabs and its line, as before")
		else
			check(kind == "icons" and (b.tabLook == "art" and b.tabArt:IsShown()) or (b.tabLook == "artname" and b.tabSlices:IsShown()), tag .. ": the Professions tabs outside, as before")
		end
		check((n.errors or 0) == 0, tag .. ": no errors")
	end
end
do
	-- a change of skin, placement or kind takes the framed pieces away, and brings them back
	local n, M = boot("classic", { tabStyle = "icons", tabPosition = "left", tabBottom = "inside" })
	local V = open(n, M)
	local b = tab(V, "Gear")
	check(b.tabFramed:IsShown() and V.tabAdd.toolFramed:IsShown(), "(setup) framed")
	n:Set("skin", "modern"); settle(M); V:UpdateTabs()
	b = tab(V, "Gear")
	check(not V.tabsFramed and not b.tabFramed:IsShown() and b.tabLook == "chip" and b.tabChip:IsShown() and not V.tabAdd.toolFramed:IsShown() and V.tabDivider.w == 1 and V.tabDivider.texture == "Interface\\Buttons\\WHITE8X8", "to Modern: BagSmith's own tabs, the line")
	n:Set("skin", "classic"); settle(M); V:UpdateTabs()
	b = tab(V, "Gear")
	check(V.tabsFramed and b.tabFramed:IsShown() and not b.tabChip:IsShown() and railOn(V.tabRailV), "back to Classic: framed again")
	n:Set("tabStyle", "text"); settle(M); V:UpdateTabs()
	b = tab(V, "Gear")
	check(b.tabLook == "framedname" and b.tabFramed:IsShown() and not b.tabFramed.icon:IsShown(), "icons to names: the icon put away, the button kept")
	n:Set("tabStyle", "icons"); settle(M); V:UpdateTabs()
	b = tab(V, "Gear")
	check(b.tabLook == "framed" and b.tabFramed.icon:IsShown() and b.label.text == "", "and back: the icon, no name")
	n:Set("tabBottom", "below"); settle(M); V:UpdateTabs()
	b = tab(V, "Gear")
	check(not b.tabFramed:IsShown() and b.tabLook == "art" and b.tabArt:IsShown() and not divAny(V), "outside: the outside's tab art; no divider")
	n:Set("tabBottom", "inside"); n:Set("tabPosition", "bottom"); settle(M); V:UpdateTabs()
	check(railOn(V.tabRailB) and not divAny(V), "inside along the bottom: the rail over the row, no sidebar divider")
	n:Set("tabPosition", "right"); settle(M); V:UpdateTabs()
	check(not railAny(V.tabRailB) and railOn(V.tabRailV), "to a side: the bottom's rail put away, the sidebar's divider instead")
	n:Set("tabPosition", "bottom"); settle(M); V:UpdateTabs()
	check(railOn(V.tabRailB) and not railAny(V.tabRailV), "and back along the bottom: the rail again")
	n:Set("tabsHidden", true); settle(M)
	check(not V.tabs:IsShown(), "No Tabs: the bar and its rail gone")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- the bank window inside, framed too
	local n, M = boot("classic", { tabStyle = "icons", tabPosition = "bottom", tabBottom = "inside" })
	open(n, M)
	M.fire("BANKFRAME_OPENED"); settle(M)
	local B = n.Window.bank
	B:UpdateTabs()
	local b = tab(B, "All") or B.tabButtons[1]
	check(B.tabsFramed and b.tabFramed and b.tabFramed:IsShown() and railOn(B.tabRailB), "the bank's tabs inside: framed, the rail over them")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 6. The notes and the TOC
------------------------------------------------------------------------
do
	local cl = slurp("BagSmith/CHANGELOG.md")
	local top = (cl:match("## 2%.0%.0\n(.-)\n## 1%.") or ""):gsub("\n  ", " ")   -- (by design since 2.1.0-beta1: 2.1.0's section is above it now)
	check(top:find("Inside on a side, they stand in a sidebar beside your items. Inside the window in the Classic skin, each tab is a framed button in Classic's own style, with a slim strip of the window's edge between your tabs and your items.\n", 1, true) ~= nil,
		"the CHANGELOG: Classic's tabs inside, framed buttons and the window's edge")
	for line in (cl:match("## 2%.0%.0\n(.-)\n## 1%.") or ""):gmatch("[^\n]+") do   -- (by design since 2.1.0-beta1: 2.1.0's section is above it now)
		if #line > 116 then check(false, "a 2.0.0 line over 116: " .. line) end
	end
	for _, f in ipairs({ "BagSmith/CHANGELOG.md", "BagSmith/Frames/View.lua" }) do
		check(not slurp(f):find("\226\128\148", 1, true), f .. ": no em dashes")
	end
	local toc = slurp("BagSmith/BagSmith.toc")
	-- (by design since 2.0.0-beta42: the version moves on; this build's set pins it and its date)
	-- (by design since 2.0.0: the release itself, 2.0.0 with no beta mark, is later than any beta)
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	local v = (toc:find("\n## Version: 2%.0%.0\n") or (toc:find("\n## Version: 2%.0%.[1-9]") or toc:find("\n## Version: 2%.[1-9]") or toc:find("\n## Version: [3-9]%."))) and math.huge or tonumber(toc:match("\n## Version: 2%.0%.0%-beta(%d+)\n") or "0")
	check(v >= 41 and toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "the TOC is 2.0.0-beta41 or later, with a date")
end
