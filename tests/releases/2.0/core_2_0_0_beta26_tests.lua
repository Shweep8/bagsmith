-- ======== 2.0.0-beta26 (Shweep, 2 Dec: "this looks good, build") ========
-- The first part of the widened 2.0 he settled on after beta25, from his mockups and ours:
--   Names on a side ("maybe we do allow for side tabs with names ... if on the outside"): Left and Right are no longer
--     greyed with names; a side strip is as wide as its tabs (Modern 112 and a shelf margin, Classic's art 110).
--   The icon tabs' look for names too ("the new tabs we have for icons, I want to use that with names if on left, right,
--     or bottom"): Modern, BagSmith's own tab, as thick as an icon tab; Classic outside the window, the Professions
--     side tab cut in three so its ends keep their shape and its middle stretches to fit the name; Classic inside the
--     window, BagSmith's own tab in Classic's tones, as icons there.
--   Tab Type's fourth choice, Icons and Names ("I guess now we need to specify names, names + icons, icons only, and no
--     tabs?"): the small icon always before the name, on either side ("okay about icon always before name").
--   Tab Placement on every side; on a side Outside the Window for now, Inside greyed with a line (inside comes next beta).
--   The drawings follow Tab Type, Tab Position and Tab Placement ("and this will require some new skeletons?").
--   Quick Setup ("and updates to onboardig?"): "How should your tabs look?", and the column says "Left, outside".
-- The mock draws nothing: what is tested is what each piece is told. How it looks in the game is Shweep's to see.

local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
-- the side tab's atlases as the game reports them (beta3's set has the first from his dump of 29 Nov)
local ATLAS = {
	["common-sidetab"] = { width = 55, height = 60, file = 8124215, leftTexCoord = 0.00390625, rightTexCoord = 0.43359375, topTexCoord = 0.00390625, bottomTexCoord = 0.47265625 },
	["common-sidetab-selected"] = { width = 55, height = 60, file = 8124215, leftTexCoord = 0.5, rightTexCoord = 0.9, topTexCoord = 0.01, bottomTexCoord = 0.47 },
	["common-sidetab-hover"] = { width = 55, height = 60, file = 8124215, leftTexCoord = 0.01, rightTexCoord = 0.43, topTexCoord = 0.5, bottomTexCoord = 0.97 },
	["common-sidetab-mask"] = { width = 55, height = 60, file = 8254786, leftTexCoord = 0, rightTexCoord = 1, topTexCoord = 0, bottomTexCoord = 1 },
}
local function boot(skin, profile, o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	local realTex = M.tex
	M.tex = function() local t = realTex(); t.SetRotation = function(self, r) self.rotation = r end; t.SetBlendMode = function(self, m) self.blend = m end; return t end
	local realInfo = C_Texture.GetAtlasInfo
	if o.noAtlasInfo then C_Texture.GetAtlasInfo = function(name) if ATLAS[name] then return nil end return realInfo(name) end
	else C_Texture.GetAtlasInfo = function(name) return ATLAS[name] or realInfo(name) end end
	M.put(0, 1, { id = 25, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.0.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M
end
local function settle(M, times) for _ = 1, times or 3 do M.runTimers() end end
local function open(n, M)
	ToggleAllBags(); settle(M)
	local V = n.Window.main
	V.frame.SetClampRectInsets = function(self, l, r, t, b) self.clamp = { l, r, t, b } end   -- (the mock's frames have none)
	V:UpdateTabs()
	return V
end
local function tab(V, id) for _, b in ipairs(V.tabButtons) do if b:IsShown() and b.sheet == id then return b end end end
local function shownTabs(V) local t = {}; for _, b in ipairs(V.tabButtons) do if b:IsShown() then t[#t + 1] = b end end; return t end
local function ids(V) local t = {}; for _, b in ipairs(shownTabs(V)) do t[#t + 1] = b.sheet end; return table.concat(t, " ") end
local function pt(V, p)
	local t = {}
	for _, x in ipairs(p or {}) do
		if type(x) == "table" then t[#t + 1] = (x == V.frame and "frame") or (x == V.tabs and "tabs") or (x == V.footer and "footer") or "other" else t[#t + 1] = tostring(x) end
	end
	return table.concat(t, ",")
end
local function at(V, b) return pt(V, b.points[1]) end
local function near(a, b) return type(a) == "number" and type(b) == "number" and math.abs(a - b) < 0.0001 end
local function x(f) return f.points and f.points[1] and f.points[1][4] end
local function menu(n) local t = {}; if not n.menuFrame or not n.menuFrame:IsShown() then return "(closed)" end; for _, r in ipairs(n.menuFrame.rows) do if r:IsShown() and r.text.text and r.text.text ~= "" then t[#t + 1] = r.text.text end end; return table.concat(t, " | ") end
local LONG = "A fairly long tab name here"   -- 27 letters: 162 px in the mock's measure, longer than any tab holds
local SHEETS = { { n = "Cloth", f = { text = "cloth" }, i = 132889 } }
local SHEETS_LONG = { { n = "Cloth", f = { text = "cloth" }, i = 132889 }, { n = LONG, f = { text = "x" }, i = 134400 } }
local function settingsOpen(n, M)
	local P = n.SettingsPanel
	-- (by design since 2.0.0-beta32, his Option A: Tab Placement, Collapsible Tabs and Hide Tabs in Travel Mode are in the
	-- Tabs page's folded Placement and Collapsing; opened here, as a player opens it, so the checks below read them)
	P.moreOpen["sheets/" .. P.PLACEMENT_FOLD] = true   -- (by design since 2.0.0-beta39: the fold is Placement, Collapsing & Hiding)
	P:Show(); settle(M); P:ShowPage("sheets"); settle(M)
	local S = {}
	function S.row(key) for _, w in ipairs(P.pools.pick or {}) do if w:IsShown() and w.key == key then return w end end end
	function S.card(key, value) local r = S.row(key); for _, c in ipairs(r and r.cards or {}) do if c:IsShown() and c.value == value then return c end end end
	function S.press(w) w:GetScript("OnClick")(w); settle(M) end
	function S.cards(key)
		local t = {}
		for _, c in ipairs(S.row(key) and S.row(key).cards or {}) do if c:IsShown() then t[#t + 1] = c.label.text .. (c.active and "*" or "") .. (c.off and "(off)" or "") end end
		return table.concat(t, "|")
	end
	function S.help(key) local r = S.row(key); return (r and r.help:IsShown() and (r.help.text:gsub("\n", " "))) or "" end
	return P, S
end
local N, A, I = nil, nil, nil

------------------------------------------------------------------------
-- 1. What is saved: Tab Type's fourth value
------------------------------------------------------------------------
do
	local n = boot("modern", { tabStyle = "both", tabPosition = "left" })
	N, A, I = n.View.TAB_NAME, n.View.TAB_ART, n.View.TAB_ICON
	check(n.db.tabStyle == "both" and n.db.tabPosition == "left" and (n.errors or 0) == 0, "Icons and Names saved on the left: loads as saved")
	check(n.TabIcons:On() == true and n.View.TabKind() == "both", "Icons and Names counts as icons on the tabs (the chooser, the right-click menu), and the tabs know it")
	for _, v in ipairs({ "text", "icons" }) do
		local n2 = boot("modern", { tabStyle = v, tabPosition = "right" })
		check(n2.db.tabStyle == v and n2.db.tabPosition == "right", v .. " saved on the right: as saved")
	end
	local plain = boot("modern").db.tabStyle
	for _, bad in ipairs({ "Both", "names", "", 2, true, {} }) do
		local n2 = boot("modern", { tabStyle = bad })
		check(n2.db.tabStyle == plain and (n2.errors or 0) == 0, "a tab type this version does not know (" .. tostring(bad) .. "): the default")
	end
	local n3 = boot("modern", { tabStyle = "text" })
	check(n3.TabIcons:On() == false and n3.View.TabKind() == "text", "Names: no icons on the tabs")
end

-- (by design since 2.0.0-beta27, Shweep on beta26 in the game: "names on sides extend the width of tabs a bit more than
-- needed", and of the two ways put to him, "go w/ A": a side strip is as wide as the longest of the window's names
-- needs, no wider than the longest of BagSmith's own, "Consumables" (66 px in the mock's measure, 6 a letter), so with
-- these tabs 86 in Modern (its margins 10 and 10) and 90 in Classic's art (2 more inside the rim each side). It was 112
-- and 110 whatever the names; MW and CW below stand where N.side and N.artSide stood.)
local MW, CW = 66 + 2 * 10, 66 + 2 * (10 + 2)
------------------------------------------------------------------------
-- 2. Modern: names on a side, on the shelf
------------------------------------------------------------------------
for _, side in ipairs({ "left", "right" }) do
	local n, M = boot("modern", { sheets = SHEETS_LONG, tabStyle = "text", tabPosition = side })
	local V = open(n, M)
	local strip = MW + 2 * I.pad
	check(V.tabsSide == side and V.tabs:GetWidth() == strip and V.tabNameW == MW and n.View.TabStripW(false, V.tabNameW) == strip, "Modern, " .. side .. ", names: a strip " .. strip .. " wide (" .. tostring(V.tabs:GetWidth()) .. ")")
	local all, gear = tab(V, "All"), tab(V, "Gear")
	check(all:GetWidth() == MW and all:GetHeight() == I.h and at(V, all) == "TOPLEFT,tabs,TOPLEFT,4,-4" and at(V, gear) == "TOPLEFT,tabs,TOPLEFT,4,-44", "each tab as wide as the names need (86) and as tall as an icon tab (36), 4 px apart: " .. at(V, gear))
	check(all.label.text == "All" and all.label:GetJustifyH() == "LEFT" and x(all.label) == N.pad and all.tabIcon == nil and not (all.tabMini and all.tabMini:IsShown()), "the name from the tab's start, no icon")
	check(all.tip == nil and all.tabLook == nil and all.tabHover == true, "a name that fits needs no tooltip; BagSmith's own tab, lifting on hover")
	local long = tab(V, LONG)
	check(long and long.tip == LONG and long.tabIconTip == true and long.label.width == MW - 2 * N.pad, "a name too long for the tab is cut short, and its whole name is in the tooltip")
	local sh = V.tabShelf
	check(sh and sh:IsShown() and sh:GetWidth() == strip, "on the shelf, as wide as the strip")
	local reach = strip - n.View.TAB_LAP.modern
	check(V.frame.clamp and V.frame.clamp[side == "left" and 1 or 2] == (side == "left" and -reach or reach), "the window's hold on the screen reaches past the strip: " .. tostring(V.frame.clamp and V.frame.clamp[side == "left" and 1 or 2]))
	check(V:TabsPast(side) == strip and V:TabsPast(side == "left" and "right" or "left") == 0, "the windows that open beside the bags step past the strip on that side")
	-- icons and back: the strip follows
	n:Set("tabStyle", "icons"); settle(M)
	check(V.tabs:GetWidth() == I.w + 2 * I.pad and V:TabsPast(side) == I.w + 2 * I.pad and all.label.text == "" and all.tip == "All", "icons: the strip as narrow as before (52), the name in the tooltip")
	n:Set("tabStyle", "text"); settle(M)
	check(V.tabs:GetWidth() == strip and all.label.text == "All" and all.tip == nil and not all.tabChip:IsShown(), "names again: as wide again, the icon tab's chip put away")
	check((n.errors or 0) == 0, "Modern, " .. side .. ": no errors")
end

------------------------------------------------------------------------
-- 3. Classic: names on a side, in the Professions art cut to fit
------------------------------------------------------------------------
do
	local info = ATLAS["common-sidetab"]
	local l, r, top, bot = info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord
	local f1 = A.slice[1]
	local aw, ah = info.width * A.scale, info.height * A.scale
	for _, side in ipairs({ "right", "left" }) do
		local n, M = boot("classic", { sheets = SHEETS_LONG, tabStyle = "text", tabPosition = side })
		local V = open(n, M)
		check(V.tabsSide == side and V.tabs:GetWidth() == CW, "Classic, " .. side .. ", names: a strip as wide as the names need, 90 (" .. tostring(V.tabs:GetWidth()) .. ")")
		local all, gear = tab(V, "All"), tab(V, "Gear")
		check(all:GetWidth() == CW and all:GetHeight() == A.along and at(V, gear) == "TOPLEFT,tabs,TOPLEFT,0,-46", "each tab 90 wide and as long as an icon tab (44), 2 px apart: " .. at(V, gear))
		local s = all.tabSlices
		check(all.tabLook == "artname" and s and s:IsShown() and not (all.tabArt and all.tabArt:IsShown()) and not all.classicOn, "in the Professions art, not the game's tab art for words")
		local three = true
		for k = 1, 3 do local t = s.bg[k]; if not (t:IsShown() and t.texture == info.file) then three = false end end
		check(three, "three pieces of the art, each from the game's own file")
		local w1 = s.bg[1]
		local u1, u2 = l, l + (r - l) * f1
		if side == "right" then
			check(near(w1.texCoord[1], u1) and near(w1.texCoord[2], u2) and near(w1.texCoord[3], top) and near(w1.texCoord[4], bot) and near(w1.points[1][4], 0), "right: the art as drawn, its first end at the tab's start")
		else
			check(near(w1.texCoord[1], u2) and near(w1.texCoord[2], u1) and near(w1.points[1][4], CW - aw * f1), "left: mirrored, its first end at the tab's far side")
		end
		check(near(w1.w, aw * f1) and near(s.bg[3].w, aw * (1 - A.slice[2])) and near(s.bg[2].w, CW - aw * f1 - aw * (1 - A.slice[2])) and near(w1.h, ah), "the ends keep their size; the middle stretches to fill the rest")
		check(near(w1.points[1][5], -(A.along - ah) / 2), "the art centered along the tab, as the icon tabs' is")
		-- the open tab and the one pointed at: the art's own selected and hover pieces, and the name's colors
		local selOn = s.sel[1]:IsShown() and s.sel[2]:IsShown() and s.sel[3]:IsShown()
		local gs = gear.tabSlices
		check(all.active and selOn and not gs.sel[1]:IsShown() and all.label.textColor[1] == 1 and all.label.textColor[3] == 1 and gear.label.textColor[3] == 0, "the open tab wears the selected pieces and a white name; the rest gold")
		gear:GetScript("OnEnter")(gear)
		check(gs.hov[1]:IsShown() and gs.hov[2]:IsShown() and not gs.sel[1]:IsShown(), "pointed at: the hover pieces")
		gear:GetScript("OnLeave")(gear)
		check(not gs.hov[1]:IsShown(), "and off again")
		-- the name toward the window, as an icon in the art is
		local shift = math.floor(A.iconShift * A.scale + 0.5)
		check(x(all.label) == N.pad + N.artPad + (side == "right" and -shift or shift), "the name moved " .. shift .. " px toward the window, inside the art's opening: " .. tostring(x(all.label)))
		check(V.frame.clamp[side == "left" and 1 or 2] == (side == "left" and -(CW - 2) or (CW - 2)), "the window's hold reaches past the strip")
		check((n.errors or 0) == 0, "Classic, " .. side .. ": no errors")
	end
	-- a client that can't give the art's pieces: the whole art, stretched
	local n, M = boot("classic", { tabStyle = "text", tabPosition = "right" }, { noAtlasInfo = true })
	local V = open(n, M)
	local s = tab(V, "All").tabSlices
	check(s.bg[1]:IsShown() and s.bg[1].atlas == A.bg and not s.bg[2]:IsShown() and not s.bg[3]:IsShown() and (n.errors or 0) == 0, "a client that can't give the art's pieces: the art whole, stretched over the tab")
end

------------------------------------------------------------------------
-- 4. Along the bottom: as long as the name
------------------------------------------------------------------------
do
	local n, M = boot("modern", { sheets = SHEETS_LONG, tabStyle = "text", tabPosition = "bottom" })
	local V = open(n, M)
	V.tabs.GetWidth = function() return 3000 end
	V:UpdateTabs()
	local all, cons, long = tab(V, "All"), tab(V, "Consumables"), tab(V, LONG)
	check(all:GetWidth() == N.min and cons:GetWidth() == 11 * 6 + 2 * N.pad and long:GetWidth() == N.max and all:GetHeight() == I.h, "Modern: each tab as long as its name, from 44 to 160, as tall as an icon tab: " .. all:GetWidth() .. ", " .. cons:GetWidth() .. ", " .. long:GetWidth())
	check(cons.tip == nil and long.tip == LONG and long.tabIconTip, "the longest cut short, its whole name in the tooltip")
	local lx = x(cons.label)
	check(lx == math.floor((cons:GetWidth() - 66) / 2), "the name in the tab's middle")
	n:Set("tabStyle", "both"); settle(M)
	cons = tab(V, "Consumables")
	check(cons:GetWidth() == 66 + 2 * N.pad + N.icon + N.gap and cons.tabMini:IsShown() and x(cons.tabMini) < x(cons.label), "Icons and Names: longer by the small icon and its gap, the icon before the name: " .. cons:GetWidth())
	check(cons.tabMini.texture == n.TabIcons:For("Consumables", V), "the small icon is the tab's own")
	check((n.errors or 0) == 0, "Modern bottom: no errors")
	-- Classic below: the art turned a quarter turn, cut along its length
	local n2, M2 = boot("classic", { tabStyle = "text", tabPosition = "bottom", tabBottom = "below" })
	local V2 = open(n2, M2)
	local b = tab(V2, "Gear")
	local info = ATLAS["common-sidetab"]
	local l, r, top, bot = info.leftTexCoord, info.rightTexCoord, info.topTexCoord, info.bottomTexCoord
	local v2 = bot - (bot - top) * A.slice[1]
	local c = b.tabSlices.bg[1].texCoord
	check(b.tabLook == "artname" and b:GetWidth() == 4 * 6 + 2 * (N.pad + N.artPad) and b:GetHeight() == A.out and #c == 8, "Classic below: the art around each name, as long as the name and its margin inside the rim: " .. b:GetWidth())
	check(near(c[1], l) and near(c[2], bot) and near(c[3], r) and near(c[4], bot) and near(c[5], l) and near(c[6], v2) and near(c[7], r) and near(c[8], v2), "turned a quarter turn: its flat edge against the window, its first end from the art's bottom edge")
	local sl = b.tabSlices.bg
	local ah = info.height * A.scale
	-- (by design since 2.0.0-beta27, Shweep on beta26: the space between tabs along the bottom, "ref classic theme": the
	-- art reaches 2 px past each end of its tab, as the icon tabs' does; it ran exactly from end to end)
	local lap = (ah - A.along) / 2
	check(lap == 2 and near(sl[1].w, ah * A.slice[1]) and near(sl[3].w, ah * (1 - A.slice[2])) and near(sl[2].w, b:GetWidth() + 2 * lap - ah * A.slice[1] - ah * (1 - A.slice[2])) and near(sl[1].points[1][4], -lap) and near(sl[2].points[1][4], sl[1].w - lap), "along the bottom the ends keep their size and the middle stretches between them, the art 2 px past each end: " .. tostring(sl[2].w))
	check(x(b.label) == math.floor((b:GetWidth() - 24) / 2), "the name in the middle")
	check((n2.errors or 0) == 0, "Classic below: no errors")
end

------------------------------------------------------------------------
-- 5. Icons and Names: the small icon always before the name
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	for _, side in ipairs({ "left", "right" }) do
		local n, M = boot(skin, { tabStyle = "both", tabPosition = side })
		local V = open(n, M)
		local b = tab(V, "Gear")
		local mini = b.tabMini
		check(mini and mini:IsShown() and b.label.text == "Gear" and x(mini) < x(b.label) and b.tabIcon == nil, skin .. ", " .. side .. ": the small icon, then the name: " .. tostring(mini and x(mini)) .. " < " .. tostring(x(b.label)))
		check(mini.texture == n.TabIcons:For("Gear", V) and mini.w <= N.icon, skin .. ", " .. side .. ": the tab's own icon, small")
		check((n.errors or 0) == 0, skin .. ", " .. side .. ": no errors")
	end
end

------------------------------------------------------------------------
-- 6. Classic inside the window: BagSmith's own tab, as with icons (since 2.0.0-beta41, a framed button of the art)
------------------------------------------------------------------------
do
	local n, M = boot("classic", { tabStyle = "both", tabPosition = "bottom", tabBottom = "inside" })
	local V = open(n, M)
	local b = tab(V, "Gear")
	-- (by design since 2.0.0-beta41, Shweep on the mockups: "work w/ B but make them full buttons and not tabs inside":
	-- inside, Classic's tabs are framed buttons of the tab art, 40 tall, lit by the art's hover piece; the small icon with
	-- no frame of its own)
	local FR = n.View.TAB_FRAMED
	check(V.tabsOut == false and b.tabLook == "framedname" and b.tabFramed:IsShown() and not (b.tabSlices and b.tabSlices:IsShown()) and not b.classicOn and b:GetHeight() == FR.h and b.tabMini:IsShown() and b.tabMiniFrame.outline:IsShown(), "Classic inside, Icons and Names: a framed button of the art, the small icon")   -- (by design since 2.0.0-beta42, Shweep on beta41 in the game: "losing the frame breaks their consistency inside and out": the small icon framed inside as outside)
	b:GetScript("OnEnter")(b)
	local lit = b.tabFramed.hov[1]:IsShown()
	b:GetScript("OnLeave")(b)
	check(lit and not b.tabFramed.hov[1]:IsShown(), "it lights under the pointer")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 7. A short window: the tabs that don't fit fold into the small more
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { sheets = SHEETS, tabStyle = "text", tabPosition = "left" })
	local V = open(n, M)
	V.frame:SetHeight(300); V:UpdateTabs()
	check(#V.tabFolded > 0 and V.tabMoreI:IsShown() and V.tabMore == V.tabMoreI and tab(V, "All") ~= nil, skin .. ": a short window with names on the left: the rest fold, the small more shows: " .. ids(V))
	V.tabMoreI:GetScript("OnClick")(V.tabMoreI)
	local want = {}
	for _, id in ipairs(V.tabFolded) do want[#want + 1] = n.TAB_LABEL[id] or id end
	want[#want + 1] = "New Tab..."
	check(menu(n) == table.concat(want, " | "), skin .. ": its menu lists them, then New Tab...: " .. menu(n))
	n.menuFrame:Hide()
	V.frame:SetHeight(560); V:UpdateTabs()
	check(#V.tabFolded == 0 and not V.tabMoreI:IsShown(), skin .. ": tall again: every tab shows")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 8. Switching between names, icons and both leaves nothing behind
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { tabStyle = "text", tabPosition = "left" })
	local V = open(n, M)
	local b = tab(V, "Gear")
	n:Set("tabStyle", "icons"); settle(M)
	b = tab(V, "Gear")
	local iconLook = skin == "classic" and (b.tabArt and b.tabArt:IsShown()) or (b.tabChip and b.tabChip:IsShown())
	check(iconLook and b.label.text == "" and not (b.tabMini and b.tabMini:IsShown()) and not (b.tabSlices and b.tabSlices:IsShown()) and not b.tabHover, skin .. ": names to icons: the icon tab's look, no name, no small icon, no slices")
	n:Set("tabStyle", "both"); settle(M)
	b = tab(V, "Gear")
	check(not (b.tabArt and b.tabArt:IsShown()) and not (b.tabChip and b.tabChip:IsShown()) and b.tabMini:IsShown() and b.label.text == "Gear" and (skin == "modern" or b.tabSlices:IsShown()), skin .. ": icons to both: the icon tab's look put away, the name and the small icon")
	n:Set("tabStyle", "icons"); settle(M)
	b = tab(V, "Gear")
	check(not b.tabMini:IsShown() and b.label.text == "" and not (b.tabSlices and b.tabSlices:IsShown()), skin .. ": both to icons: the small icon and the name put away")
	n:Set("tabStyle", "both"); settle(M)
	n:Set("tabStyle", "text"); settle(M)
	b = tab(V, "Gear")
	check(not b.tabMini:IsShown() and b.label.text == "Gear", skin .. ": both to names: the small icon put away")
	n:Set("tabPosition", "bottom"); settle(M)
	n:Set("tabPosition", "right"); settle(M)
	b = tab(V, "Gear")
	check(V.tabsSide == "right" and b:GetWidth() == (skin == "classic" and CW or MW), skin .. ": to the bottom and to the right: each tab its side's width again")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- a skin change with names on the left: each skin's own look, nothing of the other's
	local n, M = boot("classic", { tabStyle = "text", tabPosition = "left" })
	local V = open(n, M)
	n:Set("skin", "modern"); settle(M)
	local b = tab(V, "Gear")
	check(V.tabs:GetWidth() == MW + 2 * I.pad and b.tabLook == nil and not (b.tabSlices and b.tabSlices:IsShown()) and V.tabShelf:IsShown(), "Classic to Modern, names on the left: the shelf and BagSmith's own tabs, the art put away")
	n:Set("skin", "classic"); settle(M)
	b = tab(V, "Gear")
	check(V.tabs:GetWidth() == CW and b.tabLook == "artname" and b.tabSlices:IsShown() and not V.tabShelf:IsShown(), "and back: the art again, no shelf")
	-- a tab given the game's tab art for words by anything else: its own art again at the next layout
	b:SetClassic(true, n.Classic.TabTemplate())
	V:UpdateTabs()
	check(not b.classicOn and not (b.classic and b.classic:IsShown()) and b.tabSlices:IsShown(), "a tab dressed in the game's tab art for words is back in its own at the next layout")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 9. Settings > Tabs: the four types, and Tab Placement on a side
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { sheets = SHEETS, tabStyle = "text", tabPosition = "bottom" })
	local V = open(n, M)
	local P, S = settingsOpen(n, M)
	check(S.cards("tabStyle") == "Names*|Icons and Names|Icons|No Tabs" and S.help("tabStyle") == "Right-click any tab to choose its icon. With Icons alone, its name shows in a tooltip on mouseover.", skin .. ": Tab Type's four cards, and its line: " .. S.help("tabStyle"))
	S.press(S.card("tabStyle", "both"))
	check(n.db.tabStyle == "both" and S.cards("tabStyle") == "Names|Icons and Names*|Icons|No Tabs" and tab(V, "Gear").tabMini:IsShown(), skin .. ": Icons and Names picked: saved, and the open window's tabs show both")
	S.press(S.card("tabPosition", "right"))
	-- (by design since 2.0.0-beta28, Shweep: "I like the one setting idea": on a side Inside can be chosen, so no line
	-- says it comes next beta, and Outside saves "below" like any choice. In beta26 Inside was greyed with that line,
	-- and a click on Outside saved nothing, keeping the bottom's own way.)
	check(V.tabsSide == "right" and S.cards("tabBottom") == "Outside the Window*|Inside the Window" and S.help("tabBottom") == "" and n.SettingsPanel.TABS_SIDE_INSIDE_SOON == nil, skin .. ": on the right with both: Tab Placement says outside, and Inside can be chosen")
	S.press(S.card("tabBottom", "below"))
	check(n.db.tabBottom == "below" and S.cards("tabBottom") == "Outside the Window*|Inside the Window", skin .. ": a click on Outside the Window saves it, for every edge (" .. tostring(n.db.tabBottom) .. ")")
	n:Set("tabPosition", "bottom"); settle(M)
	check(V.tabsOut == true, skin .. ": and at the bottom the tabs hang below, as chosen")
	n:Set("tabBottom", "auto"); settle(M)
	S.press(S.card("tabPosition", "right"))
	S.press(S.card("tabStyle", "none"))
	-- (by design since 2.0.0-beta32, his Option A: in Settings a row none of whose choices can be made is one line, its
	-- name and the reason its greyed cards gave, with no cards; Quick Setup keeps the greyed cards)
	check(n.db.tabsHidden and S.cards("tabPosition") == "" and S.cards("tabBottom") == "" and S.help("tabPosition"):gsub("\n", " ") == n.SettingsPanel.TABS_OFF_WHY and S.help("tabBottom"):gsub("\n", " ") == n.SettingsPanel.TABS_OFF_WHY, skin .. ": No Tabs: Tab Position and Tab Placement greyed, with the line: " .. S.cards("tabPosition"))
	S.press(S.card("tabStyle", "text"))
	check(not n.db.tabsHidden and n.db.tabStyle == "text" and V.tabsSide == "right" and tab(V, "Gear").label.text == "Gear", skin .. ": Names from No Tabs: back on the right, with names")
	P:Hide()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 10. The drawings follow Tab Type, Tab Position and Tab Placement
------------------------------------------------------------------------
do
	local n = boot("modern")
	local pics = n.SettingsPanel.PICTURES
	local function inField(spec) for _, r in ipairs(spec) do if r[1] < 0 or r[2] < 0 or r[1] + r[3] > 120 or r[2] + r[4] > 56 then return false end end return true end
	check(pics.tabStyle.both and inField(pics.tabStyle.both()), "Tab Type's fourth drawing, Icons and Names, inside the field")
	-- the selected tab in a drawing: its piece, and what is drawn on it
	local function selTab(spec)
		local tabPiece
		for _, r in ipairs(spec) do if r[5] == "accentfill" then tabPiece = r end end
		local on = {}
		for _, r in ipairs(spec) do if r[5] == "bar" and tabPiece and r[1] >= tabPiece[1] and r[1] + r[3] <= tabPiece[1] + tabPiece[3] and r[2] >= tabPiece[2] and r[2] + r[4] <= tabPiece[2] + tabPiece[4] then on[#on + 1] = r end end
		return tabPiece, on
	end
	for _, side in ipairs({ "left", "right" }) do
		local fn = pics.tabPosition[side]
		local t1, onBoth = selTab(fn({ tabStyle = "both", tabPosition = side }))
		local icon, name = onBoth[1], onBoth[2]
		if icon and name and icon[3] > name[3] then icon, name = name, icon end
		check(#onBoth == 2 and icon[3] == icon[4] and icon[1] < name[1], side .. "'s drawing with Icons and Names: the small icon before the name")
		local tn = selTab(fn({ tabStyle = "text", tabPosition = side }))
		local ti = selTab(fn({ tabStyle = "icons", tabPosition = side }))
		check(t1[3] > tn[3] and tn[3] > ti[3], side .. "'s drawing: the tabs as wide as their type makes them (both, names, icons)")
		check(inField(fn({ tabStyle = "both" })) and inField(fn({ tabStyle = "icons" })), side .. "'s drawings inside the field")
	end
	-- Tab Placement's two drawings on a side: outside the window, and inside it
	local function where(spec)
		local win, tabPiece
		for _, r in ipairs(spec) do if r[5] == "panel" and not win then win = r end; if r[5] == "accentfill" then tabPiece = r end end
		if tabPiece[1] + tabPiece[3] <= win[1] then return "left of it" end
		if tabPiece[1] >= win[1] + win[3] then return "right of it" end
		if tabPiece[2] >= win[2] + win[4] then return "below it" end
		return "inside it"
	end
	local db = { tabStyle = "text", tabPosition = "left" }
	check(where(pics.tabBottom.below(db)) == "left of it" and where(pics.tabBottom.inside(db)) == "inside it", "Tab Placement's drawings, tabs on the left: outside the window, and inside it")
	db.tabPosition = "right"
	check(where(pics.tabBottom.below(db)) == "right of it", "on the right: outside its right edge")
	db.tabPosition = "bottom"
	check(where(pics.tabBottom.below(db)) == "below it" and where(pics.tabBottom.inside(db)) == "inside it", "along the bottom: below the window, and inside it")
	-- Tab Position's drawing for the bottom follows where the tabs are placed there
	check(where(pics.tabPosition.bottom({ tabStyle = "text", tabBottom = "below" })) == "below it" and where(pics.tabPosition.bottom({ tabStyle = "text", tabBottom = "inside" })) == "inside it"
		and where(pics.tabPosition.bottom({ tabStyle = "text", tabBottom = "auto" })) == "inside it", "Tab Position's Bottom drawing: below or inside as placed, Modern's own way inside")
end

------------------------------------------------------------------------
-- 11. Quick Setup
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n = boot(skin, { tabStyle = "text", tabPosition = "left" })
	local QS = n.QuickSetup
	local tabs, pos
	-- (by design since 2.0.0-beta31, Shweep: "slightly indented under the first": the step is Position, under Tabs)
	for _, st in ipairs(QS.STEPS) do if st.name == "Tabs" then tabs = st elseif st.name == "Position" then pos = st end end
	check(tabs and tabs.ask == "How should your tabs look?", skin .. ": the Tabs step asks \"How should your tabs look?\"")
	check(QS.Says(tabs) == "Names" and QS.Says(pos) == "Left, outside", skin .. ": the column: Names; Left, outside: " .. QS.Says(pos))
	n:Set("tabStyle", "both")
	check(QS.Says(tabs) == "Icons and Names", skin .. ": Icons and Names")
	n:Set("tabPosition", "bottom")
	check(QS.Says(pos) == (skin == "classic" and "Bottom, below" or "Bottom, inside"), skin .. ": along the bottom, the look's own way: " .. QS.Says(pos))
	n:Set("tabsHidden", true)
	check(QS.Says(pos) == "", skin .. ": no tabs: nothing said for where")
	local rows = table.concat(pos.rows, ",")
	check(rows == "tabPosition,tabBottom", skin .. ": the step's rows are Tab Position and Tab Placement only")
end

------------------------------------------------------------------------
-- 12. The version, the changelog and What's New
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("## Version: ([^\r\n]+)")
	local beta = tonumber(ver and ver:match("^2%.0%.0%-beta(%d+)$"))
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	local final = ver and (ver:match("^2%.%d+%.%d+$") or ver:match("^[3-9]%.")) and true or false
	final = final or (ver and ("\n## Version: " .. ver):find("\n## Version: 2%.0%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: 2%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: [3-9]%.")) and true or false
	check((beta and beta >= 26) or final, "the TOC is at 2.0.0-beta26 or later (the exact version is pinned in tests/run.lua)")
	local log = slurp("BagSmith/CHANGELOG.md")
	-- (by design since 1.12.4 was merged back into the 2.0 line, 2 Dec: its section follows 2.0.0's; this read to 1.12.3's)
	local top = log:match("## 2%.0%.0\n(.-)\n## 1%.12%.4\n") or ""   -- (by design since 2.1.0-beta1: 2.1.0's section is above it now)
	local flat = top:gsub("\n  ", " ")
	check(flat:find("\n- *Tabs with names now look like icon tabs. In the Classic skin, that's the tabs of the Professions window.*\n", 1, true), "Heads up: the tabs with names look new")
	check(flat:find("set Tab Type to Icons and each tab shows an icon in place of its name, with its name in a tooltip on mouseover. Icons and Names shows both.", 1, true), "New: Icons and Names")
	-- (by design since 2.0.0-beta28: Tab Placement's entry and What's New's bullet speak of every edge; they said "hangs
	-- them below" and "puts them below the window or inside it")
	-- (by design since 2.0.0-beta32, his Option A: "Tab Placement (Settings > Tabs > Placement and Collapsing) puts")
	check(flat:find("to the window's left or right edge, with names, icons or both.", 1, true) and flat:find("Tab Placement (Settings > Tabs > Placement, Collapsing & Hiding) puts your tabs outside the window or inside it", 1, true), "New: names on a side; Tab Placement")   -- (by design since 2.0.0-beta39: the fold's new name)
	check(not top:find("\226\128\148", 1, true), "no em dashes in 2.0.0's section")
	local n = boot("modern")
	local e = (function() for _, x in ipairs(n.WhatsNew.ENTRIES) do if x.v == "2.0.0" then return x end end return { items = {} } end)()   -- (by design since 2.1.0-beta1: one more place down, after the 2.1 card on top of What's New)   -- (by design since 2.2.0-beta1: one more place down, after the 2.2 card on top of What's New)   -- (by design since 2.3.0-beta1: the 2.3 card on top; the 2.0 card found by its version, not its place)
	local all = (e and e.v == "2.0.0") and table.concat(e.items, "\n") or ""
	-- (by design since 2.0.0-beta32, Shweep: "can we somewhat condense the what's new verbage on tabs especially about
	-- sides and inside and outside": where the tabs stand is one bullet, in fewer words)
	check(all:find("set Tab Type to Icons, or Icons and Names, in Settings > Tabs.", 1, true) and all:find("Tabs Where You Want Them:|r along the bottom or on either side, outside the window or inside it.", 1, true) and not all:find("Tab Position moves your tabs", 1, true), "What's New: the three tab lines")
end
