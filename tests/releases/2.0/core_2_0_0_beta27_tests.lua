-- ======== 2.0.0-beta27 (Shweep, 2 Dec: "build") ========
-- His look at beta26 in the game ("checked everything and only a few issues"), and his answers on the plan for them:
--   "floating +, > tab when names are shown w/ or w/o icons": in Classic's art on a side, the small tabs stand against
--     the window's edge, one under the other, as with icons ("small tab is fine when below in classic": unchanged there).
--   The space between tabs along the bottom ("ref classic theme"): each name tab's art reaches 2 px past both ends, as
--     the icon tabs' art does, so the art's own clear ends no longer widen the gap.
--   "names on sides extend the width of tabs a bit more than needed", and of the ways put to him, "go w/ A": a side strip
--     as wide as the longest of the window's tabs needs, never wider than the longest of BagSmith's own names needs.
--   "classic when tabs inside the \">\" needs a slim tab of some kind": the more, the plus and the pencil on a slim tab
--     of BagSmith's own, as tall as the tabs ("bare is fine in modern I think": Modern keeps its bare glyphs).
--   "there are no slim frames around icons when shown w/ names": Icons and Names' small icon in a slim frame like an
--     item slot's, each look's own.
-- The mock draws nothing: what is tested is what each piece is told. How it looks in the game is Shweep's to see.
-- In the mock a letter is 6 px wide: "Consumables", the longest of BagSmith's own names, is 66.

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
local N, A, I
local OWN = 66   -- "Consumables" (and "Trade Goods"), in the mock's measure
local function sideW(skin, both) return OWN + 2 * (N.pad + (skin == "classic" and N.artPad or 0)) + (both and (N.icon + N.gap) or 0) end
local function strip(skin, w) return skin == "classic" and w or (w + 2 * I.pad) end

------------------------------------------------------------------------
-- 1. A side strip as wide as the names need, never wider than BagSmith's own longest
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	for _, side in ipairs({ "left", "right" }) do
		local n, M = boot(skin, { sheets = SHEETS_LONG, tabStyle = "text", tabPosition = side })
		N, A, I = n.View.TAB_NAME, n.View.TAB_ART, n.View.TAB_ICON
		local V = open(n, M)
		local w = sideW(skin, false)
		check(V.tabNameW == w and V.tabs:GetWidth() == strip(skin, w) and tab(V, "Gear"):GetWidth() == w, skin .. ", " .. side .. ": names: the strip as wide as \"Consumables\" needs, " .. w .. " (" .. tostring(V.tabNameW) .. ")")
		local long = tab(V, LONG)
		check(long and long.tip == LONG and tab(V, "Consumables").tip == nil, skin .. ", " .. side .. ": a longer name of your own is cut short, whole in the tooltip, and does not widen the strip; \"Consumables\" fits")
		local reach = strip(skin, w) - n.View.TAB_LAP[skin]
		check(V.frame.clamp[side == "left" and 1 or 2] == (side == "left" and -reach or reach) and V:TabsPast(side) == strip(skin, w), skin .. ", " .. side .. ": the window's hold and the windows beside follow the strip")
		-- a short window: the folded tabs still count, so the strip keeps its width
		V.frame:SetHeight(260); V:UpdateTabs(); V:UpdateTabs()   -- (laid out again at that height, as any redraw does)
		check(#V.tabFolded > 0 and V.tabNameW == w and V.tabs:GetWidth() == strip(skin, w), skin .. ", " .. side .. ": a short window, tabs folded: the same width")
		V.frame:SetHeight(560); V:UpdateTabs()
		-- Icons and Names: wider by the small icon, and "Consumables" still fits
		n:Set("tabStyle", "both"); settle(M)
		local wb = sideW(skin, true)
		check(V.tabNameW == wb and V.tabs:GetWidth() == strip(skin, wb) and tab(V, "Consumables").tip == nil, skin .. ", " .. side .. ": Icons and Names: wider by the small icon and its gap, " .. wb .. ", \"Consumables\" not cut (it was in beta26)")
		n:Set("tabStyle", "icons"); settle(M)
		check(V.tabNameW == nil and V.tabs:GetWidth() == (skin == "classic" and A.out or I.w + 2 * I.pad), skin .. ", " .. side .. ": icons: the icon strip, as before")
		check((n.errors or 0) == 0, skin .. ", " .. side .. ": no errors")
	end
	-- short names only: narrower, down to its floor
	local n, M = boot(skin, { tabStyle = "text", tabPosition = "left", hiddenTabs = { "Consumables", "TradeGoods", "GearSets" } })
	local V = open(n, M)
	check(V.tabNameW == N.sideMin and V.tabs:GetWidth() == strip(skin, N.sideMin) and tab(V, "Consumables") == nil, skin .. ": the longest name shown is short (\"Quest\"): the strip at its floor, " .. N.sideMin .. " (" .. tostring(V.tabNameW) .. ")")
	n.db.hiddenTabs = { "Consumables", "GearSets" }; V:UpdateTabs()
	check(V.tabNameW == OWN + 2 * (N.pad + (skin == "classic" and N.artPad or 0)), skin .. ": Trade Goods shown again: as wide as it needs")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- the art cut to the measured width; Modern's shelf as wide as the strip
	local n, M = boot("classic", { tabStyle = "text", tabPosition = "right" })
	local V = open(n, M)
	local info = ATLAS["common-sidetab"]
	local aw = info.width * A.scale
	local w = sideW("classic", false)
	local sl = tab(V, "All").tabSlices.bg
	check(near(sl[1].w, aw * A.slice[1]) and near(sl[3].w, aw * (1 - A.slice[2])) and near(sl[2].w, w - aw * A.slice[1] - aw * (1 - A.slice[2])), "Classic: the art's middle stretched to the measured width")
	local n2, M2 = boot("modern", { tabStyle = "text", tabPosition = "right" })
	local V2 = open(n2, M2)
	check(V2.tabShelf:IsShown() and V2.tabShelf:GetWidth() == strip("modern", sideW("modern", false)), "Modern: the shelf as wide as the strip")
end

------------------------------------------------------------------------
-- 2. Classic on a side: the small tabs against the window's edge, one under the other
------------------------------------------------------------------------
for _, kind in ipairs({ "text", "both", "icons" }) do
	for _, side in ipairs({ "left", "right" }) do
		local n, M = boot("classic", { sheets = SHEETS, tabStyle = kind, tabPosition = side })
		local V = open(n, M)
		local thick = V.tabs:GetWidth()
		local TS = n.View.TAB_TOOL_ART.size
		local x = side == "left" and (thick - TS) or 0
		local addAt = V.tabAdd.points[1]
		check(V.tabAdd:IsShown() and V.tabAdd.toolBg:IsShown() and addAt[4] == x, kind .. ", " .. side .. ": the plus on its small tab, against the window's edge (" .. tostring(addAt[4]) .. ", want " .. x .. ")")
		local cloth = tab(V, "Cloth"); cloth:GetScript("OnClick")(cloth); settle(M)
		addAt = V.tabAdd.points[1]
		local editAt = V.tabEdit.points[1]
		check(V.tabEdit:IsShown() and editAt[4] == x and editAt[5] == addAt[5] - TS - A.gap, kind .. ", " .. side .. ": the pencil under it, against the same edge")
		check((n.errors or 0) == 0, kind .. ", " .. side .. ": no errors")
	end
end
do
	-- Modern on a side keeps them side by side, in the middle of its shelf
	local n, M = boot("modern", { sheets = SHEETS, tabStyle = "text", tabPosition = "left" })
	local V = open(n, M)
	local cloth = tab(V, "Cloth"); cloth:GetScript("OnClick")(cloth); settle(M)
	local a, e = V.tabAdd.points[1], V.tabEdit.points[1]
	check(a[5] == e[5] and e[4] == a[4] + n.View.TAB_TOOL + 4, "Modern on a side: the plus and the pencil side by side, as before")
	-- Classic below: the small tab as it was (his "small tab is fine when below in classic")
	local n2, M2 = boot("classic", { tabStyle = "text", tabPosition = "bottom", tabBottom = "below" })
	local V2 = open(n2, M2)
	check(V2.tabAdd.toolBg:IsShown() and V2.tabAdd:GetWidth() == n2.View.TAB_TOOL_ART.size and not V2.tabAdd.slimOn, "Classic below: the plus on its small tab of the art, as in beta26")
end

------------------------------------------------------------------------
-- 3. Classic along the bottom: the art laps past each end, as the icon tabs' does
------------------------------------------------------------------------
do
	local n, M = boot("classic", { tabStyle = "text", tabPosition = "bottom", tabBottom = "below" })
	local V = open(n, M)
	local info = ATLAS["common-sidetab"]
	local ah = info.height * A.scale
	local lap = (ah - A.along) / 2
	local b = tab(V, "Gear")
	local all = true
	for _, key in ipairs({ "bg", "sel", "hov" }) do
		local t = b.tabSlices[key]
		local len = t[1].w + t[2].w + t[3].w
		if not (near(t[1].points[1][4], -lap) and near(len, b:GetWidth() + 2 * lap)) then all = false end
	end
	check(lap == 2 and all, "Classic below: every piece of the art (its own, selected and hover) runs 2 px past each end of the tab")
	local g2 = tab(V, "Consumables")
	check(x(g2) - (x(b) + b:GetWidth()) == A.gap, "the tabs themselves stay 2 px apart: what you click is unchanged")
	-- on a side the art already laps along the tab's length (centered), and keeps its width
	local n2, M2 = boot("classic", { tabStyle = "text", tabPosition = "left" })
	local V2 = open(n2, M2)
	local s = tab(V2, "Gear").tabSlices.bg
	check(near(s[1].points[1][5], -(A.along - ah) / 2) and near(s[1].w + s[2].w + s[3].w, V2.tabNameW), "on a side: the art centered along the tab, across exactly the strip's width")
end

------------------------------------------------------------------------
-- 4. Classic inside: the more, the plus and the pencil on slim tabs (since 2.0.0-beta41, framed buttons of the art)
------------------------------------------------------------------------
for _, kind in ipairs({ "text", "both", "icons" }) do
	local n, M = boot("classic", { sheets = SHEETS, tabStyle = kind, tabPosition = "bottom", tabBottom = "inside" })
	local V = open(n, M)
	local realWidth = V.tabs.GetWidth
	V.tabs.GetWidth = function() return 3000 end   -- (room for every tab first: with both, eight do not fit the mock's bar)
	V:UpdateTabs()
	-- (by design since 2.0.0-beta41, Shweep on the mockups: "framed buttons all the way around": inside, Classic's tabs are
	-- framed buttons of the tab art, under a rail (a plain line on this client, which has no edge art), and the more, the
	-- plus and the pencil stand on framed buttons of the art too, F.tool wide and as tall as the tabs, F.gap apart; the
	-- slim tab, beta27's, is what a client without the art keeps)
	local FR, RL = n.View.TAB_FRAMED, n.View.TAB_RAIL
	local add = V.tabAdd
	local SW, TH, drop = FR.tool, (kind == "icons") and FR.icon or FR.h, RL.thick + RL.gap   -- (by design since 2.0.0-beta43, Shweep: "why the classic dividers so dark?": the rail drawn as 4 lines in the window edge's colors, all of it showing; and his "option B": the list ends 2 px above the bar there, not 4)
	check(add:IsShown() and add.framedOn and add:GetWidth() == SW and add:GetHeight() == TH and add.toolFramed:IsShown() and add.toolFramed.bg[1]:IsShown() and not add.slimOn and not (add.toolBg and add.toolBg:IsShown()), kind .. ": the plus on a framed button, " .. SW .. " wide and as tall as the tabs (" .. add:GetWidth() .. " by " .. add:GetHeight() .. ")")
	check(add.toolFramed.bg[1].texture == 8124215 and add.toolFramed.bg[3]:IsShown(), kind .. ": the tab art, framed at both ends")
	local shown = shownTabs(V)
	local last = shown[#shown]
	check(add.points[1][4] == x(last) + last:GetWidth() + FR.gap and add.points[1][5] == -drop, kind .. ": in the row, a tab's gap past the last tab, level with the tabs under the rail")
	add:GetScript("OnEnter")(add)
	local lit = add.toolFramed.hov[1]:IsShown()
	add:GetScript("OnLeave")(add)
	check(lit and not add.toolFramed.hov[1]:IsShown(), kind .. ": it lights on hover (the art's hover piece), and back")
	local cloth = tab(V, "Cloth"); cloth:GetScript("OnClick")(cloth); settle(M)
	check(V.tabEdit.framedOn and V.tabEdit:GetHeight() == TH and V.tabEdit.points[1][4] == add.points[1][4] + SW + FR.gap, kind .. ": the pencil on its own framed button, beside the plus")
	-- a narrow bar: the more on a slim tab, and nothing past the bar's end
	-- the tools' room is counted to the pixel: at the width that just holds every tab and the plus, nothing folds; a
	-- pixel less, everything still ends inside the bar
	local function rightEdge()
		local r = 0
		for _, b in ipairs(shownTabs(V)) do r = math.max(r, x(b) + b:GetWidth()) end
		for _, t in ipairs({ V.tabMoreI, V.tabAdd, V.tabEdit }) do if t:IsShown() then r = math.max(r, t.points[1][4] + t:GetWidth()) end end
		return r
	end
	local fit = rightEdge()
	V.tabs.GetWidth = function() return fit end; V:UpdateTabs()
	check(#V.tabFolded == 0 and rightEdge() <= fit, kind .. ": at the width that just holds them (" .. fit .. "), every tab and the tools, nothing folded")
	V.tabs.GetWidth = function() return fit - 1 end; V:UpdateTabs()
	check(#V.tabFolded > 0 and rightEdge() <= fit - 1, kind .. ": a pixel less: a tab folds, and nothing runs past the bar (" .. rightEdge() .. ")")
	V.tabs.GetWidth = function() return 260 end
	V:UpdateTabs()
	local more = V.tabMoreI
	local right = 0
	for _, b in ipairs(shownTabs(V)) do right = math.max(right, x(b) + b:GetWidth()) end
	for _, t in ipairs({ more, V.tabEdit }) do if t:IsShown() then right = math.max(right, t.points[1][4] + t:GetWidth()) end end
	check(more:IsShown() and more.framedOn and more:GetHeight() == TH and right <= 260, kind .. ": a narrow bar: the more on a framed button, everything inside the bar (" .. right .. ")")   -- (by design since 2.0.0-beta41)
	V.tabs.GetWidth = realWidth; V:UpdateTabs()
	-- below, or Modern: no slim tabs
	n:Set("tabBottom", "below"); settle(M)
	-- (by design since 2.0.0-beta41: the framed button where the slim tab was)
	check(not add.framedOn and not add.toolFramed:IsShown() and add.toolBg:IsShown(), kind .. ": below: the framed button put away, the small art tab instead")
	n:Set("tabBottom", "inside"); settle(M)
	check(add.framedOn and add.toolFramed:IsShown() and not add.toolBg:IsShown(), kind .. ": inside again: the framed button back")
	n:Set("tabBottom", "inside"); n:Set("skin", "modern"); settle(M)
	check(not add.slimOn and not add.framedOn and not add.toolFramed:IsShown() and add:GetWidth() == n.View.TAB_TOOL, kind .. ": Modern inside: the bare glyph (his \"bare is fine in modern\")")
	check((n.errors or 0) == 0, kind .. ": no errors")
end

------------------------------------------------------------------------
-- 5. Icons and Names: the small icon in a slim frame, each look's own
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	for _, place in ipairs({ { "left" }, { "bottom", "below" }, { "bottom", "inside" } }) do
		local n, M = boot(skin, { tabStyle = "both", tabPosition = place[1], tabBottom = place[2] or "auto" })
		local V = open(n, M)
		local b = tab(V, "Gear")
		local f, mini = b.tabMiniFrame, b.tabMini
		local tag = skin .. ", " .. place[1] .. (place[2] and (" " .. place[2]) or "")
		-- (the tone is the outline Classic's bags give an ordinary item, 0.72 grey: Buttons' defaultFrame)
		if skin == "modern" then
			local edges = true
			for k = 1, 4 do if not (f.edge[k]:IsShown() and near(f.edge[k].color[1], 0.72)) then edges = false end end
			check(f and edges and not f.outline:IsShown() and near(mini.texCoord[1], 0.08), tag .. ": a 1 px edge round the small icon, in the ordinary item's tone")
			check(f.edge[1].points[1][2] == mini and f.edge[1].points[1][4] == -1 and f.edge[3].points[1][2] == mini, tag .. ": the edge just outside the icon")
		else
			local edges = false
			for k = 1, 4 do if f.edge[k]:IsShown() then edges = true end end
			-- (by design since 2.0.0-beta41, his pick on the mockups, "the icon alone, then the name": on Classic's framed
			-- buttons inside the window, the small icon has no frame of its own; outside, the outline as before)
			-- (by design since 2.0.0-beta42, Shweep on beta41 in the game: "losing the frame breaks their consistency inside and out": the small icon framed inside as outside)
			check(f and f.outline:IsShown() and f.outline.texture:find("ui%-icon%-frame") and near(f.outline.color[1], 0.72) and not edges, tag .. ": the cut-corner outline Classic's ordinary items wear")
			check(f.mask and mini.mask == f.mask and f.mask.texture == n.Buttons.CLASSIC_MASK and near(mini.texCoord[1], 0.07), tag .. ": the icon masked to the same contour")
		end
		check((n.errors or 0) == 0, tag .. ": no errors")
	end
end
do
	-- the frame goes with the small icon, and follows the look
	local n, M = boot("modern", { tabStyle = "both", tabPosition = "left" })
	local V = open(n, M)
	local b = tab(V, "Gear")
	local f = b.tabMiniFrame
	n:Set("tabStyle", "text"); settle(M)
	check(not f.edge[1]:IsShown() and not f.outline:IsShown(), "names alone: no frame")
	n:Set("tabStyle", "both"); settle(M); n:Set("tabStyle", "icons"); settle(M)
	check(not f.edge[1]:IsShown() and not f.outline:IsShown() and not b.tabMini:IsShown(), "icons alone: the small icon and its frame put away")
	n:Set("tabStyle", "both"); settle(M)
	n:Set("skin", "classic"); settle(M)
	check(f.outline:IsShown() and not f.edge[1]:IsShown() and f.mask.texture == n.Buttons.CLASSIC_MASK, "to Classic: Classic's outline, the edge put away")
	n:Set("borderWeight", "bold"); settle(M); n:RefreshViews(true); settle(M)
	check(f.outline.texture:find("ui%-icon%-frame%-bold") ~= nil, "Icon Frame Weight bold: the bold outline, as the items' is")
	n:Set("skin", "modern"); settle(M)
	check(f.edge[1]:IsShown() and not f.outline:IsShown() and f.mask.texture == "Interface\\Buttons\\WHITE8X8", "and back to Modern: the edge, the mask a plain square")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 6. The version
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("## Version: ([^\r\n]+)")
	local beta = tonumber(ver and ver:match("^2%.0%.0%-beta(%d+)$"))
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	local final = ver and (ver:match("^2%.%d+%.%d+$") or ver:match("^[3-9]%.")) and true or false
	final = final or (ver and ("\n## Version: " .. ver):find("\n## Version: 2%.0%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: 2%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: [3-9]%.")) and true or false
	check((beta and beta >= 27) or final, "the TOC is at 2.0.0-beta27 or later (the exact version is pinned in tests/run.lua)")
end
