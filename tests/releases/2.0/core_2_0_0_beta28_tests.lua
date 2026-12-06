-- ======== 2.0.0-beta28 (Shweep, 2 Dec: "ok ty, build") ========
-- The last of the tab work he settled for 2.0:
--   Tab Placement as one setting for every edge ("I like the one setting idea"): on a side, Inside puts the tabs in a
--     sidebar inside the window, under the toolbar and beside the items, with "a clear structural divider from the bag
--     window"; icons alone a narrow strip; no drawing at its foot ("no drawing").
--   Collapsible Tabs, for tabs outside the window only ("we only need collapse if they are outside the window"): a
--     handle built into the frame where the tabs meet it ("did you see how my collapsible was built into the frame of
--     the window?"), always there while the setting is on; open it points the way the tabs go, folded it points back.
--   Hide Tabs in Travel Mode, for every placement ("allow for them to hide / auto hide w/ travel mode as an option"):
--     with the handle they fold to it, and a click brings them back for that spell of Travel Mode; otherwise out of
--     sight; inside the window the items take the room. Turning on Collapsible Tabs turns it on.
--   Greyed choices say why when pointed at (his beta24 feedback): Tab Position's, Tab Placement's and Collapsible
--     Tabs' cards, Hide Tabs in Travel Mode's box, Open My Bags At's pills and Global Inventory's Width and Height; with
--     Show Help Tooltips off too; a greyed card gets no hover wash.
--   And, asked during the build: "Tabs Remember Their Setup" (it was "...Their View"); the Icons and Names drawings'
--     name lines lifted level with their icons.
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
-- (since 2.0.0-beta43) the sidebar's divider shown: Modern's line, or Classic's rail (View:TabRail)
local function divShown(V) return (V.tabDivider and V.tabDivider:IsShown()) or (V.tabRailV and V.tabRailV[1]:IsShown()) or false end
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
local function pointsOf(V, f, i) local p = f.points and f.points[i or 1]; if not p then return "" end local t = {}; for _, v in ipairs(p) do t[#t + 1] = (v == V.header and "header") or (v == V.footer and "footer") or (v == V.tabs and "tabs") or (v == V.frame and "frame") or tostring(v) end return table.concat(t, ",") end
local function lines() return table.concat(GameTooltip.lines or {}, " | ") end
local OWN = 66   -- "Consumables" in the mock's measure
local N, I

------------------------------------------------------------------------
-- 1. What is saved
------------------------------------------------------------------------
do
	local n = boot("modern")
	N, I = n.View.TAB_NAME, n.View.TAB_ICON
	check(n.db.tabsCollapsible == false and n.db.tabsFolded == false and n.db.tabsTravelHide == false, "a fresh profile: Collapsible Tabs, folded and Hide Tabs in Travel Mode all off")
	local n2 = boot("modern", { tabsCollapsible = "yes", tabsTravelHide = 1, tabsFolded = {} })
	check(n2.db.tabsCollapsible == false and n2.db.tabsTravelHide == false and n2.db.tabsFolded == false and (n2.errors or 0) == 0, "values that are not on or off: off")
	local n3 = boot("modern", { tabsCollapsible = true, tabsTravelHide = true, tabsFolded = true, tabPosition = "left", tabBottom = "inside" })
	check(n3.db.tabsCollapsible and n3.db.tabsTravelHide and n3.db.tabsFolded and n3.db.tabBottom == "inside" and n3.View.TabsInside("left") and not n3.View.TabsInside(nil), "saved on: as saved; Inside on a side is inside")
	local found
	for _, part in ipairs(n.PROFILE_PARTS) do for _, k in ipairs(part.keys) do if k == "tabsCollapsible" or k == "tabsTravelHide" or k == "tabsFolded" then found = k end end end
	check(found == nil, "the profile's own (in no part a character keeps for itself)")
end

------------------------------------------------------------------------
-- 2. Inside the window on a side: a sidebar, its divider, the list beside it
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	for _, side in ipairs({ "left", "right" }) do
		for _, kind in ipairs({ "text", "both", "icons" }) do
			local n, M = boot(skin, { sheets = SHEETS, tabStyle = kind, tabPosition = side, tabBottom = "inside" })
			local V = open(n, M)
			local tag = skin .. ", " .. side .. ", " .. kind
			-- (by design since 2.0.0-beta41, Shweep on the mockups: "work w/ B but make them full buttons", "framed buttons all
			-- the way around": in Classic the tabs are framed buttons of the tab art, their names inside its rim (artPad), and
			-- the divider the rail, the window's edge at three quarters (a plain bronze line, 2 wide, on this client, which has
			-- no edge art))
			local FR, RL = n.View.TAB_FRAMED, n.View.TAB_RAIL
			local classic = skin == "classic"
			local w = (kind == "icons") and (classic and FR.icon or I.w) or (OWN + 2 * (N.pad + (classic and N.artPad or 0)) + (kind == "both" and (N.icon + N.gap) or 0))
			local inset = w + 2 * n.View.TAB_SIDEBAR.gap + (classic and RL.thick or 1)   -- (by design since 2.0.0-beta43, Shweep: "why the classic dividers so dark?": in Classic the divider is the rail, 4 lines in the window edge's colors on the tab bar, its whole thickness in the sidebar's room)
			check(V.tabsInSide == side and V.tabsSide == nil and V.tabsOut == false and V.tabs:IsShown() and V.tabs:GetWidth() == w and V.tabsInset == inset, tag .. ": a sidebar inside the window, " .. w .. " wide (" .. tostring(V.tabs:GetWidth()) .. ")")
			if side == "left" then
				check(pointsOf(V, V.tabs, 1) == "TOPLEFT,header,TOPLEFT," .. -inset .. ",0" and pointsOf(V, V.tabs, 2) == "BOTTOMLEFT,footer,TOPLEFT,0,4", tag .. ": from the top of the list to the footer, at the window's left margin: " .. pointsOf(V, V.tabs, 1))
				check(V.header.points[1][4] == inset and V.header.points[2][4] == 0, tag .. ": the list's headers (and the list under them) step aside by the sidebar: " .. tostring(V.header.points[1][4]))
			else
				check(pointsOf(V, V.tabs, 1) == "TOPRIGHT,header,TOPRIGHT," .. inset .. ",0" and pointsOf(V, V.tabs, 2) == "BOTTOMRIGHT,footer,TOPRIGHT,0,4", tag .. ": at the window's right margin: " .. pointsOf(V, V.tabs, 1))
				check(V.header.points[2][4] == -inset and V.scroll.points[2][4] <= -inset, tag .. ": the headers and the list end short of it")
			end
			check(V.scroll.points[2][2] == V.footer, tag .. ": the list runs down to the footer")
			local d = V.tabDivider
			if classic then
				-- (by design since 2.0.0-beta43, Shweep: "why the classic dividers so dark?": in Classic the divider is the rail, 4 lines in the window edge's colors on the tab bar, its whole thickness in the sidebar's room; beta41 and beta42 drew the edge atlas, here a plain line)
				local r = V.tabRailV
				local ok = r ~= nil and #r == RL.thick and not (d and d:IsShown())
				for k = 1, RL.thick do
					local x = (side == "left") and (6 + k - 1) or (-6 - RL.thick + k - 1)
					if not (ok and r[k]:IsShown() and r[k].points[1][2] == V.tabs and r[k].points[1][4] == x and near(r[k].color[1], RL.colors[k][1])) then ok = false end
				end
				check(ok, tag .. ": the divider, the rail: 4 lines in the window edge's colors, 6 from the sidebar, between it and the items")
			else
				check(d and d:IsShown() and d.points[1][2] == V.tabs and d.points[2][2] == V.tabs and d.points[1][4] == (side == "left" and 6 or -6) and near(d.color[1], n.Skins:Current().line[1]), tag .. ": the divider, a line in the window's line color, between the sidebar and the items")
			end
			check(not (V.tabShelf and V.tabShelf:IsShown()) and V:TabsPast(side) == 0 and (V.frame.clamp == nil or (V.frame.clamp[1] == 0 and V.frame.clamp[2] == 0)), tag .. ": no shelf, nothing past the window's edge, nothing for the windows beside to step past")
			local b = tab(V, "Gear")
			local own
			if classic then own = b.tabFramed and b.tabFramed:IsShown() and b.tabLook == ((kind == "icons") and "framed" or "framedname") and b:GetHeight() == ((kind == "icons") and FR.icon or FR.h)
			else own = ((kind == "icons") and (b.tabLook == "chip" and b.tabChip:IsShown()) or (b.tabLook == nil and b.tabHover)) and b:GetHeight() == I.h end
			check(own and not (b.tabSlices and b.tabSlices:IsShown()) and not (b.tabArt and b.tabArt:IsShown()) and b:GetWidth() == w, tag .. ": BagSmith's own tabs (Classic: framed buttons of the art), as wide as the sidebar")
			if kind == "both" then check(b.tabMini:IsShown() and b.tabMiniFrame and (skin == "modern" and b.tabMiniFrame.edge[1]:IsShown() or skin == "classic" and b.tabMiniFrame.outline:IsShown()), tag .. ": the small icon framed, as elsewhere") end   -- (by design since 2.0.0-beta42, Shweep on beta41 in the game: "losing the frame breaks their consistency inside and out": the small icon framed inside as outside)
			-- the tools under the last tab: Classic's slim tabs, the sidebar's width, one under the other; Modern's bare
			local cloth = tab(V, "Cloth"); cloth:GetScript("OnClick")(cloth); settle(M)
			local add, edit = V.tabAdd, V.tabEdit
			if skin == "classic" then
				check(add.framedOn and add:GetWidth() == w and add:GetHeight() == FR.tool and edit.framedOn and add.points[1][4] == 0 and edit.points[1][4] == 0 and edit.points[1][5] == add.points[1][5] - FR.tool - FR.gap, tag .. ": the plus and the pencil on framed buttons across the sidebar, one under the other")
			else
				check(not add.slimOn and add:GetWidth() == n.View.TAB_TOOL and add.points[1][5] == edit.points[1][5], tag .. ": the bare plus and pencil, side by side")
			end
			check(V.minWidth and V.minWidth >= n.View.MinWidthFor(false) + inset, tag .. ": the window can't be made narrower than the list needs plus the sidebar")
			check((n.errors or 0) == 0, tag .. ": no errors")
		end
	end
end
do
	-- a short sidebar: the rest fold into the small more
	local n, M = boot("modern", { sheets = SHEETS, tabStyle = "text", tabPosition = "left", tabBottom = "inside" })
	local V = open(n, M)
	V.header.GetTop = function() return 500 end; V.footer.GetTop = function() return 300 end
	V:UpdateTabs()
	check(#V.tabFolded > 0 and V.tabMoreI:IsShown() and tab(V, "All") ~= nil, "a short sidebar (200 tall): the tabs that don't fit fold into the small more: " .. ids(V))
	-- back outside: the list takes its room back
	n:Set("tabBottom", "below"); settle(M)
	check(V.tabsInSide == nil and V.tabsSide == "left" and not divShown(V) --[[ (by design since 2.0.0-beta43: either look's divider) ]] and V.header.points[1][4] == 0 and V.tabsInset == 0, "Outside the Window again: no divider, the headers and the list back at the window's margin")
	n:Set("tabBottom", "inside"); settle(M)
	n:Set("tabPosition", "bottom"); settle(M)
	check(V.tabsInSide == nil and V.tabsOut == false and not divShown(V) --[[ (by design since 2.0.0-beta43: either look's divider) ]] and V.header.points[1][4] == 0 and V.scroll.points[2][2] == V.tabs, "along the bottom, inside: the row above the footer as before, the list ending at it")
	n:Set("skin", "classic"); n:Set("tabPosition", "right"); settle(M)
	check(V.tabsInSide == "right" and divShown(V) --[[ (by design since 2.0.0-beta43: either look's divider) ]] and V.header.points[2][4] == -V.tabsInset, "a change of skin and side: the sidebar follows")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. Settings: Tab Placement on a side, both ways
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { sheets = SHEETS, tabStyle = "both", tabPosition = "left" })
	local V = open(n, M)
	local P, S = settingsOpen(n, M)
	check(S.cards("tabBottom") == "Outside the Window*|Inside the Window" and S.help("tabBottom") == "", skin .. ": on a side, Outside in use and Inside can be chosen, no line: " .. S.cards("tabBottom"))
	S.press(S.card("tabBottom", "inside"))
	check(n.db.tabBottom == "inside" and V.tabsInSide == "left" and S.cards("tabBottom") == "Outside the Window|Inside the Window*", skin .. ": Inside picked: saved, and the tabs move into the sidebar")
	S.press(S.card("tabPosition", "bottom"))
	check(V.tabsOut == false and V.tabsInSide == nil and S.cards("tabBottom") == "Below the Window|Inside the Window*", skin .. ": one setting for every edge: at the bottom too, inside")
	S.press(S.card("tabBottom", "below")); S.press(S.card("tabPosition", "right"))
	check(V.tabsSide == "right" and V.tabsInSide == nil and S.cards("tabBottom") == "Outside the Window*|Inside the Window", skin .. ": Below at the bottom is Outside on a side")
	check(S.row("tabBottom").text.text == "Tab Placement" and n.SettingsPanel.TABS_SIDE_INSIDE_SOON == nil, skin .. ": the row is Tab Placement; beta26's \"next beta\" line is gone")
	P:Hide()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 4. Collapsible Tabs: the row, the handle, folding
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	for _, where in ipairs({ "left", "right", "bottom" }) do
		local prof = { sheets = SHEETS, tabStyle = "text", tabPosition = where, tabBottom = "below" }
		local n, M = boot(skin, prof)
		local V = open(n, M)
		local tag = skin .. ", " .. where
		check(not (V.tabHandle and V.tabHandle:IsShown()), tag .. ": Collapsible Tabs off: no handle")
		n:Set("tabsCollapsible", true); settle(M)
		-- (by design since 2.0.0-beta31, Shweep: "we should not set hide tabs in travel mode as a default": turning on Collapsible Tabs leaves it off; it
		-- turned it on)
		check(n.db.tabsTravelHide == false, tag .. ": turning it on leaves Hide Tabs in Travel Mode off")
		local h = V.tabHandle
		local H = n.View.TAB_HANDLE
		local side = where ~= "bottom"
		-- (by design since 2.0.0-beta29: the handle is his drawn tab, its click as deep as the tab and a little more, and
		-- it sits half way along the edge, the bottom's too; it was a 14 px strip, the bottom's at the right end)
		local across = H.deep + 5
		check(h and h:IsShown() and (side and (h:GetWidth() == across and h:GetHeight() == H.long) or (h:GetWidth() == H.long and h:GetHeight() == across)), tag .. ": the handle, " .. h:GetWidth() .. " by " .. h:GetHeight())
		local p = h.points[1]
		check(p[2] == V.frame and p[1] == "CENTER" and p[3] == (where == "left" and "LEFT" or where == "right" and "RIGHT" or "BOTTOM"), tag .. ": built into the window's edge, half way along it")
		check(h.dir == (where == "bottom" and "down" or where) and not h.folded, tag .. ": open, it points the way the tabs go (" .. tostring(h.dir) .. ")")
		local tc = h.arrow.texCoord
		check((where == "left" and tc[1] == 1 and tc[2] == 0) or (where == "right" and tc[1] == 0 and tc[2] == 1) or (where == "bottom" and tc[3] == 0 and tc[4] == 1), tag .. ": its arrow drawn that way")
		-- (by design since 2.0.0-beta29: with the handle in the bottom's middle, the bar runs the full width; it stopped short)
		if not side then check(V.tabs.points[2][4] == -12, tag .. ": along the bottom the bar runs the full width") end
		-- fold, and back
		h:GetScript("OnClick")(h); settle(M)
		check(n.db.tabsFolded == true and not V.tabs:IsShown() and h:IsShown() and h.folded and h.dir == (where == "left" and "right" or where == "right" and "left" or "up"), tag .. ": a click folds them away; the handle stays, pointing back (" .. tostring(h.dir) .. ")")
		check(V:TabsPast(where) == 0 and (V.frame.clamp == nil or (V.frame.clamp[1] == 0 and V.frame.clamp[2] == 0)), tag .. ": folded, nothing past the window's edge")
		h:GetScript("OnClick")(h); settle(M)
		check(n.db.tabsFolded == false and V.tabs:IsShown() and not h.folded and (not side or V:TabsPast(where) > 0), tag .. ": a second click brings them back")
		-- the tooltip, with help tips on
		h:GetScript("OnEnter")(h)
		check(GameTooltip.owner == h, tag .. ": it says what it does when pointed at")
		h:GetScript("OnLeave")(h)
		-- No Tabs: nothing shows, the handle neither; shown again, the handle is back
		n:Set("tabsHidden", true); settle(M)
		check(not h:IsShown() and not V.tabs:IsShown(), tag .. ": No Tabs: no handle either")
		n:Set("tabsHidden", false); settle(M)
		check(h:IsShown() and V.tabs:IsShown(), tag .. ": tabs back: the handle with them")
		n:Set("tabsCollapsible", false); settle(M)
		check(not h:IsShown() and V.tabs:IsShown(), tag .. ": off again: no handle, the tabs as they were")
		check((n.errors or 0) == 0, tag .. ": no errors")
	end
end
do
	-- inside the window there is no handle, and the setting is greyed, saying why
	local n, M = boot("modern", { sheets = SHEETS, tabStyle = "text", tabPosition = "left", tabBottom = "inside", tabsCollapsible = true, tabsFolded = true })
	local V = open(n, M)
	check(not (V.tabHandle and V.tabHandle:IsShown()) and V.tabs:IsShown() and V.tabsInSide == "left", "inside the window: no handle, and a saved fold doesn't hide them")
	local P, S = settingsOpen(n, M)
	-- (by design since 2.0.0-beta31, Shweep: "still think a player should be aware": while the tabs are inside, the row's line is the reason, in view;
	-- it was the help, the reason only on pointing at a card)
	-- (by design since 2.0.0-beta32, his Option A: in Settings a row none of whose choices can be made is one line, its
	-- name and the reason, with no cards; Quick Setup keeps the greyed cards, so what pointing at one says is read there)
	check(S.cards("tabsCollapsible") == "" and S.row("tabsCollapsible").compact and S.help("tabsCollapsible") == n.SettingsPanel.COLLAPSE_WHY:format("Outside the Window"), "Settings: Collapsible Tabs is one line while the tabs are inside, its reason: " .. S.cards("tabsCollapsible") .. ", " .. S.help("tabsCollapsible"))
	n.db.helpTips = false
	P.frame.quick:GetScript("OnClick")(P.frame.quick); settle(M); n.QuickSetup:Go(12); settle(M)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Collapsible is the ninth, after Auto Size)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	local c = S.card("tabsCollapsible", true)
	check(c and c.off, "(Quick Setup's Collapsible step: the greyed cards)")
	c:GetScript("OnEnter")(c)
	-- (by design since 2.0.0-beta31: "collapse", his word; it said "fold away")
	check(GameTooltip.owner == c and lines():find("Only tabs outside the window can collapse. Set Tab Placement to Outside the Window to use this.", 1, true), "pointed at, it says why, with help tooltips off too: " .. lines())
	check(not (c.hoverWash and c.hoverWash:IsShown()), "a greyed card gets no hover wash, while pointed at")
	c:GetScript("OnLeave")(c)
	P:ShowPage("sheets"); settle(M)
	local open_ = S.card("tabPosition", "right")
	open_:GetScript("OnEnter")(open_)
	check(open_.hoverWash and open_.hoverWash:IsShown(), "(a card that can be chosen does)")
	open_:GetScript("OnLeave")(open_)
	n.db.helpTips = true
	n:Set("tabPosition", "bottom"); settle(M); P:Refresh(); settle(M)
	-- (by design since 2.0.0-beta32: one line in Settings, its line the reason; it was read from a greyed card's tooltip)
	check(S.help("tabsCollapsible"):find("Set Tab Placement to Below the Window to use this.", 1, true), "along the bottom it names Below the Window: " .. S.help("tabsCollapsible"))
	n:Set("tabBottom", "below"); settle(M); P:Refresh(); settle(M)
	check(S.cards("tabsCollapsible") == "Off|On*" and S.help("tabsCollapsible") == "Adds a handle where your tabs meet the window. Click it to collapse the tabs, and again to bring them back.", "below the window: it can be chosen, and says what it does")
	GameTooltip.owner = nil
	c = S.card("tabsCollapsible", true); c:GetScript("OnEnter")(c)
	check(GameTooltip.owner ~= c, "a card that can be chosen says nothing extra")
	S.press(S.card("tabsCollapsible", false))
	check(n.db.tabsCollapsible == false and n.db.tabsTravelHide == false and S.cards("tabsCollapsible") == "Off*|On", "Off picked from the cards (Hide Tabs in Travel Mode as it was)")
	-- (by design since 2.0.0-beta31, Shweep: "we should not set hide tabs in travel mode as a default": On leaves it off; it turned it on with it)
	S.press(S.card("tabsCollapsible", true))
	check(n.db.tabsCollapsible == true and n.db.tabsTravelHide == false, "On picked: Hide Tabs in Travel Mode left off")
	n:Set("tabsTravelHide", true); settle(M)
	check(n.db.tabsCollapsible == true and n.db.tabsTravelHide == true, "and it can be turned on on its own")
	P:Hide()
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. Hide Tabs in Travel Mode
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	-- with the handle: folded while Travel Mode is on, a click brings them back for that spell only
	local n, M = boot(skin, { sheets = SHEETS, tabStyle = "text", tabPosition = "left", tabBottom = "below", tabsCollapsible = true, tabsTravelHide = true })
	local V = open(n, M)
	local h = V.tabHandle
	check(V.tabs:IsShown() and h:IsShown() and not h.folded, skin .. ": Travel Mode off: the tabs out, the handle open")
	n:Set("travelMode", true); settle(M)
	check(V:TravelOn() and not V.tabs:IsShown() and h:IsShown() and h.folded and n.db.tabsFolded == false, skin .. ": Travel Mode on: folded to the handle (the saved fold untouched)")
	h:GetScript("OnClick")(h); settle(M)
	check(V.tabs:IsShown() and not h.folded and n.ui.tabsTravelShown == true and n.db.tabsFolded == false, skin .. ": a click brings them back, for this spell of Travel Mode")
	n:Set("travelMode", false); settle(M)
	check(V.tabs:IsShown() and not h.folded and n.ui.tabsTravelShown == nil, skin .. ": Travel Mode off: as they were")
	n:Set("travelMode", true); settle(M)
	check(not V.tabs:IsShown() and h.folded, skin .. ": on again: folded again")
	n:Set("travelMode", false); settle(M)
	-- folded before Travel Mode: still folded after it
	h:GetScript("OnClick")(h); settle(M)
	n:Set("travelMode", true); settle(M); n:Set("travelMode", false); settle(M)
	check(n.db.tabsFolded == true and not V.tabs:IsShown() and h.folded, skin .. ": folded before Travel Mode, folded after it")
	h:GetScript("OnClick")(h); settle(M)
	-- without the handle: out of sight, nothing to click
	n:Set("tabsCollapsible", false); settle(M)
	n:Set("travelMode", true); settle(M)
	check(not V.tabs:IsShown() and not h:IsShown() and V:TabsPast("left") == 0, skin .. ": no handle: out of sight while Travel Mode is on")
	n:Set("travelMode", false); settle(M)
	check(V.tabs:IsShown() and V:TabsPast("left") > 0, skin .. ": and back after it")
	-- inside the window: the items take the room
	n:Set("tabBottom", "inside"); settle(M)
	n:Set("travelMode", true); settle(M)
	check(not V.tabs:IsShown() and V.tabsInSide == nil and V.tabsInset == 0 and not divShown(V) --[[ (by design since 2.0.0-beta43: either look's divider) ]] and V.header.points[1][4] == (V.belowShift or 0) and V.scroll.points[2][2] == V.footer, skin .. ": a sidebar: hidden, the headers and the list across the whole window (" .. tostring(V.header.points[1][4]) .. ")")
	n:Set("travelMode", false); settle(M)
	check(V.tabs:IsShown() and V.tabsInSide == "left" and divShown(V) --[[ (by design since 2.0.0-beta43: either look's divider) ]] and V.header.points[1][4] == V.tabsInset, skin .. ": back: the sidebar and its divider")
	n:Set("tabPosition", "bottom"); settle(M)
	n:Set("travelMode", true); settle(M)
	check(not V.tabs:IsShown() and V.scroll.points[2][2] == V.footer, skin .. ": inside along the bottom: hidden, the list down to the footer")
	n:Set("travelMode", false); settle(M)
	check(V.tabs:IsShown() and V.scroll.points[2][2] == V.tabs, skin .. ": back: the list ends at the tabs again")
	-- the setting off: Travel Mode leaves them
	n:Set("tabsTravelHide", false); settle(M)
	n:Set("travelMode", true); settle(M)
	check(V.tabs:IsShown(), skin .. ": Hide Tabs in Travel Mode off: the tabs stay in Travel Mode")
	n:Set("travelMode", false); settle(M)
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- the row, and greyed with No Tabs
	local n, M = boot("modern", { tabStyle = "text", tabPosition = "left" })
	open(n, M)
	local P, S = settingsOpen(n, M)
	local function check_(key) for _, w in ipairs(P.pools.check or {}) do if w:IsShown() and w.key == key then return w end end end
	-- (by design since 2.0.0-beta31, Shweep: "be sure to show the icon clearly with that setting in onboarding and in settings": Hide Tabs in Travel
	-- Mode is picture cards, the Travel Mode signpost before its name, its help naming it; it was a check box)
	local row = S.row("tabsTravelHide")
	check(row and row.text.text == P.IconText(P.SIGNPOST, 16) .. " Hide Tabs in Travel Mode" and S.help("tabsTravelHide") == P.TRAVEL_HIDE_HELP and S.cards("tabsTravelHide") == "Off*|On", "Settings > Tabs: Hide Tabs in Travel Mode, with its signpost and its line: " .. S.cards("tabsTravelHide"))
	n:Set("tabsHidden", true); settle(M); P:Refresh(); settle(M)
	-- (by design since 2.0.0-beta32, his Option A: in Settings each of these is one line with No Tabs, its reason and no
	-- cards; Quick Setup keeps the greyed cards, so what pointing at one says is read there, on its tab steps)
	local why = P.TABS_OFF_WHY
	check(S.cards("tabsTravelHide") == "" and S.help("tabsTravelHide") == why and S.cards("tabPosition") == "" and S.help("tabPosition") == why and S.cards("tabBottom") == "" and S.help("tabBottom") == why,
		"No Tabs, in Settings: Hide Tabs in Travel Mode, Tab Position and Tab Placement one line each, saying why")
	n.db.helpTips = false
	P.frame.quick:GetScript("OnClick")(P.frame.quick); settle(M); n.QuickSetup:Go(12); settle(M)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Collapsible is the ninth)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	local tc = S.card("tabsTravelHide", true)
	tc:GetScript("OnEnter")(tc)
	check(S.cards("tabsTravelHide"):gsub("%*", "") == "Off(off)|On(off)" and GameTooltip.owner == tc and lines():find("Your tabs are turned off. Set Tab Type to Names, Icons and Names, or Icons to use this.", 1, true), "No Tabs: greyed, and pointed at it says why: " .. lines())
	tc:GetScript("OnLeave")(tc)
	n.QuickSetup:Go(11); settle(M)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Position is the eighth)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
	local c = S.card("tabPosition", "left"); c:GetScript("OnEnter")(c)
	check(GameTooltip.owner == c and lines():find("Your tabs are turned off.", 1, true), "Tab Position's greyed cards say it too")
	c:GetScript("OnLeave")(c)
	c = S.card("tabBottom", "inside"); c:GetScript("OnEnter")(c)
	check(GameTooltip.owner == c and lines():find("Your tabs are turned off.", 1, true), "and Tab Placement's")
	c:GetScript("OnLeave")(c)
	n.db.helpTips = true
	P:ShowPage("sheets"); settle(M)
	n:Set("tabsHidden", false); settle(M); P:Refresh(); settle(M)
	GameTooltip.owner = nil
	tc = S.card("tabsTravelHide", true); tc:GetScript("OnEnter")(tc)
	check(GameTooltip.owner ~= tc, "shown again: a card that can be chosen says nothing extra")
	-- the rename
	local setup = check_("sheetViews")
	check(setup and setup.text.text == "Tabs Remember Their Setup", "Tabs Remember Their Setup (it was Tabs Remember Their View)")
	P:SetQuery("view"); settle(M)
	check(check_("sheetViews") ~= nil, "searching \"view\" still finds it")
	P:SetQuery(""); settle(M)
	P:Hide()
	check((n.errors or 0) == 0, "no errors")
end
do
	-- the bank window never travels: its tabs stay (and at the bank Travel Mode steps aside for the bags too)
	local n, M = boot("modern", { tabStyle = "text", tabPosition = "bottom", tabBottom = "below", tabsCollapsible = true, tabsTravelHide = true, travelMode = true })
	local V = open(n, M)
	check(V:TravelOn() and not V.tabs:IsShown() and V.tabHandle.folded, "Travel Mode on: the bags' tabs folded to the handle")
	M.fire("BANKFRAME_OPENED"); settle(M)
	local B = n.Window.bank
	check(B and B.tabs:IsShown() and B.tabHandle and B.tabHandle:IsShown() and not B.tabHandle.folded, "at the bank: the bank's tabs out, its handle open")
	check(not V:TravelOn() and V.tabs:IsShown(), "and Travel Mode steps aside at the bank, so the bags' tabs come back with it")
	M.fire("BANKFRAME_CLOSED"); settle(M)
	check(V:TravelOn() and not V.tabs:IsShown(), "leaving the bank: folded again")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 6. The other greyed choices: Open My Bags At, Global Inventory's size
------------------------------------------------------------------------
do
	local n, M = boot("modern", { replaceBlizzardBags = false, globalResize = false })
	local P = n.SettingsPanel
	P:Show(); settle(M); P:ShowPage("automation"); settle(M)
	local pill, bank
	for _, w in ipairs(P.pools.toggles or {}) do if w:IsShown() then for _, b in ipairs(w.pills) do if b:IsShown() and b.key == "autoOpenVendor" then pill = b end; if b:IsShown() and b.key == "autoOpenBank" then bank = b end end end end
	n.db.helpTips = false
	pill:GetScript("OnEnter")(pill)
	check(pill.disabled and GameTooltip.owner == pill and lines():find("Turn on Open with the Bag Keybind in Settings > General to use this.", 1, true), "Open My Bags At: a greyed pill says why, help tooltips off too: " .. lines())
	pill:GetScript("OnLeave")(pill)
	bank:GetScript("OnEnter")(bank)
	check(not bank.disabled and not lines():find("Turn on Open with", 1, true), "the Bank pill, never greyed, says nothing of it")
	bank:GetScript("OnLeave")(bank)
	n.db.helpTips = true
	-- Global Inventory's Width and Height, greyed while Custom Window Size for Global Inventory is off
	P.moreOpen = setmetatable({}, { __index = function() return true end })
	P:ShowPage("window"); settle(M)
	local step
	for _, w in ipairs(P.pools.step or {}) do if w:IsShown() and w.key == "__globalW" then step = w end end
	check(step and step.offCover and step.offCover:IsShown(), "Global Inventory's Width, greyed: a cover over its minus, number and plus")
	step.offCover:GetScript("OnEnter")(step.offCover)
	check(GameTooltip.owner == step.offCover and lines():find("Turn on Custom Window Size for Global Inventory, just above, to set this.", 1, true), "pointed at, it says why: " .. lines())
	step.offCover:GetScript("OnLeave")(step.offCover)
	n:Set("globalResize", true); settle(M); P:Refresh(); settle(M)
	for _, w in ipairs(P.pools.step or {}) do if w:IsShown() and w.key == "__globalW" then step = w end end
	check(not step.offCover:IsShown(), "turned on: the cover is gone and the stepper takes the pointer")
	P:Hide()
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 7. The drawings
------------------------------------------------------------------------
do
	local n = boot("modern")
	local pics = n.SettingsPanel.PICTURES
	-- Icons and Names: each name's line level with its icon's middle
	local spec = pics.tabStyle.both()
	local sq, ln = {}, {}
	for _, r in ipairs(spec) do if r[3] == 6 and r[4] == 6 then sq[#sq + 1] = r elseif r[4] == 3 and r[2] >= 38 then ln[#ln + 1] = r end end
	check(#sq == 3 and #ln == 3 and ln[1][2] == 42 and math.abs((sq[1][2] + 3) - (ln[1][2] + 1.5)) <= 0.5, "Tab Type's Icons and Names: the name lines lifted, level with the icons (" .. tostring(ln[1] and ln[1][2]) .. ")")
	local tabs = pics.tabPosition.left({ tabStyle = "both", tabPosition = "left" })
	local level = true
	for i, r in ipairs(tabs) do
		if r[3] == 5 and r[4] == 5 then
			local nx = tabs[i + 1]
			if not (nx and nx[4] == 3 and (nx[2] + 1.5) == (r[2] + 2.5)) then level = false end
		end
	end
	check(level, "Tab Position's drawings with Icons and Names: each name line centered on its icon")
	-- Collapsible Tabs: without and with the handle, the tabs drawn outside even while the tabs stand inside
	local off, on = pics.tabsCollapsible[false]({ tabStyle = "text", tabPosition = "left", tabBottom = "inside" }), pics.tabsCollapsible[true]({ tabStyle = "text", tabPosition = "left", tabBottom = "inside" })
	local function accentCount(sp) local c = 0; for _, r in ipairs(sp) do if r[5] == "accent" then c = c + 1 end end return c end
	local win
	for _, r in ipairs(on) do if r[5] == "panel" and not win then win = r end end
	-- (by design since 2.0.0-beta30, Shweep: "fix the skeleton for the collapsible tabs so the handle looks better and
	-- more like a pointy thing": the handle is one piece in the accent, drawn from a small file of the real one's shape;
	-- it was a box, its inside and a bar)
	check(#on == #off + 1 and accentCount(on) == accentCount(off) + 1 and on[#on].file ~= nil, "Collapsible Tabs' On card adds the handle (its edge and arrow) to the Off card's drawing")
	local tabPiece
	for _, r in ipairs(off) do if r[5] == "accentfill" then tabPiece = r end end
	check(tabPiece and win and tabPiece[1] + tabPiece[3] <= win[1], "and both show the tabs outside the window, what the setting needs")
	-- Tab Placement inside on a side: the sidebar and its divider in the window
	local ins = pics.tabBottom.inside({ tabStyle = "text", tabPosition = "left" })
	local divider = false
	for _, r in ipairs(ins) do if r[5] == "edge" and r[3] == 1 and r[4] > 30 then divider = true end end
	check(divider, "Tab Placement's Inside on a side: a sidebar with its divider")
end

------------------------------------------------------------------------
-- 8. The changelog, What's New and the version
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	-- (by design since 1.12.4 was merged back into the 2.0 line, 2 Dec: its section follows 2.0.0's; this read to 1.12.3's)
	local top = log:match("## 2%.0%.0\n(.-)\n## 1%.12%.4\n") or ""   -- (by design since 2.1.0-beta1: 2.1.0's section is above it now)
	local flat = top:gsub("\n  ", " ")
	-- (by design since 2.0.0-beta32, his Option A: Tab Placement and Collapsible Tabs are in the Tabs page's folded
	-- Placement and Collapsing, and the entries say so: "Tab Placement (Settings > Tabs > Placement and Collapsing)")
	check(flat:find("\n- Tabs outside or inside the window: Tab Placement (Settings > Tabs > Placement, Collapsing & Hiding) puts your tabs outside the window or inside it, along the bottom or on either side, in either skin. Inside on a side, they stand in a sidebar beside your items. Inside the window in the Classic skin, each tab is a framed button in Classic's own style, with a slim strip of the window's edge between your tabs and your items.\n", 1, true), "New: tabs outside or inside the window, on every side")   -- (by design since 2.0.0-beta39: the fold's new name; by design since 2.0.0-beta41: Classic's framed buttons inside)
	-- (by design since 2.0.0-beta31, Shweep: "collapse" for "fold"; Hide Tabs in Travel Mode names the signpost and is no
	-- longer turned on with Collapsible Tabs, his "we should not set hide tabs in travel mode as a default")
	check(flat:find("\n- Collapsible Tabs: with your tabs outside the window, Collapsible Tabs (Settings > Tabs > Placement, Collapsing & Hiding) adds a handle where they meet the window. Click it to collapse the tabs, and again to bring them back.\n", 1, true), "New: Collapsible Tabs")   -- (by design since 2.0.0-beta39: the fold's new name)
	check(flat:find("\n- Hide Tabs in Travel Mode: hides your tabs while Travel Mode (the signpost by the close button) is on, giving your items more room. With Collapsible Tabs on, they collapse to the handle instead: click it to bring them back anytime, and they collapse again when you close your bags. While it's on, Settings > Tabs reminds you, and so does the signpost's tooltip in Travel Mode: right-click the signpost to go to the setting.\n", 1, true), "New: Hide Tabs in Travel Mode")   -- (by design since 2.0.0-beta39, Shweep: "my concern is a player finding the setting": the entry says the reminder and the signpost; by design since 2.0.0-beta40, Shweep: "possibly should say hide/collapse if applicable": collapse with the handle, again on close)
	check(flat:find("\n- Greyed-out choices in Settings say why when you point at them, and what to change to use them.\n", 1, true) and flat:find("\n- Tabs Remember Their View is now called Tabs Remember Their Setup, since each tab keeps its view, sort and sections.\n", 1, true), "Changed: greyed choices say why; the rename")
	check(not top:find("\226\128\148", 1, true), "no em dashes in 2.0.0's section")
	local n = boot("modern")
	local e = (function() for _, x in ipairs(n.WhatsNew.ENTRIES) do if x.v == "2.0.0" then return x end end return { items = {} } end)()   -- (by design since 2.1.0-beta1: one more place down, after the 2.1 card on top of What's New)   -- (by design since 2.2.0-beta1: one more place down, after the 2.2 card on top of What's New)   -- (by design since 2.3.0-beta1: the 2.3 card on top; the 2.0 card found by its version, not its place)
	local all = (e and e.v == "2.0.0") and table.concat(e.items, "\n") or ""
	-- (by design since 2.0.0-beta32, Shweep: "can we somewhat condense the what's new verbage on tabs especially about
	-- sides and inside and outside": where the tabs stand is one bullet, and Collapsible Tabs is said in fewer words)
	check(all:find("Tabs Where You Want Them:|r along the bottom or on either side, outside the window or inside it.", 1, true) and all:find("Collapsible Tabs:|r a handle collapses tabs outside the window. Hide Tabs in Travel Mode gives your items more room while you travel.", 1, true)   --[[ (by design since 2.0.0-beta31: "collapses") ]], "What's New: placement on every side, and Collapsible Tabs")
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("## Version: ([^\r\n]+)")
	local beta = tonumber(ver and ver:match("^2%.0%.0%-beta(%d+)$"))
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	local final = ver and (ver:match("^2%.%d+%.%d+$") or ver:match("^[3-9]%.")) and true or false
	final = final or (ver and ("\n## Version: " .. ver):find("\n## Version: 2%.0%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: 2%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: [3-9]%.")) and true or false
	check((beta and beta >= 28) or final, "the TOC is at 2.0.0-beta28 or later (the exact version is pinned in tests/run.lua)")
end
