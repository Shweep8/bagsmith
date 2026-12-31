-- ======== 2.0.0-beta19 (Shweep, 1 Dec) ========
-- His feedback on beta18's header at the narrowest window, answered one pick at a time before his "build":
--   * the toolbar: "option B": the collapse arrows, Merge Stacks and List / Icons together at the row's right end,
--     Sections and Sort on the left (the arrows stood between them; List / Icons stood alone at the end).
--   * Classic: the top row of icons ends at the window's edge ("Yes"), in line with the search row and the toolbar;
--     the toolbar's collapse arrows are a square button ("yes"); Travel Mode's folded search is one too ("yes").
--   * the grid stays as he picked it ("I like the one I picked, don't want it to be lighter").
--   * "shouldn't that part at bottom of tabs be a callout?": "yes to both": Changing a Tab's Icon on Settings > Tabs,
--     and Search Shortcuts on Sorting & Filters.
--   * "modern's close icon is also smaller than other icons it is beside": "A and yes": every window's close button
--     wears a larger X (ui-close-window.tga), the small x on list rows keeps ui-close.tga; the collapse and expand
--     arrows are drawn larger.
--   * "wonder if merge stacks needs two icons"; "two boxes beside each other and two overlaping would make more sense";
--     "overlap a little more like the original icon": off, two boxes side by side (ui-merge-off.tga); on, the icon it
--     had with its plus taken out (ui-merge.tga), lit as before.
--
--   1. The toolbar's order.   2. Merge Stacks' two icons.   3. The window close X.   4. Classic's top row at the edge.
--   5. Classic's square arrows and folded search.   6. The callouts.   7. The files, the changelog, the version.
local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
local function boot(skin, profile, o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	M.put(0, 2, { id = 2589, name = "Linen Cloth", q = 1, count = 3, class = 7, subclass = 5, price = 13 })
	M.put(0, 3, { id = 6948, name = "Hearthstone", q = 1, count = 1, class = 15, subclass = 0, price = 0 })
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = o.cdb or { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.0.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	return n, M
end
local function open(n, M) ToggleAllBags(); M.runTimers(); return n.Window.main end
local function click(M, b, mouse) b:GetScript("OnClick")(b, mouse or "LeftButton"); M.runTimers() end
-- a checkbox's click, as the game makes it: the box flips, then its script runs
local function tick(M, w) w.box:SetChecked(not w.box:GetChecked()); click(M, w.box) end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function top(w) return -(w.points[1][5]) end
local function sorted(t) table.sort(t, function(a, b) return top(a) < top(b) end); return t end
local function rowOf(P, key) for _, pool in ipairs({ "pick", "seg", "check", "step" }) do for _, w in ipairs(shown(P, pool)) do if w.key == key then return w end end end end
local function more(P, title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
local function mores(P) local t = {}; for _, w in ipairs(sorted(shown(P, "more"))) do t[#t + 1] = w.title end; return table.concat(t, " | ") end
local function texts(P) local t = {}; for _, w in ipairs(sorted(shown(P, "text"))) do t[#t + 1] = (w.text.text or ""):gsub("\n", " ") end; return t end
local function hasText(P, s) for _, x in ipairs(texts(P)) do if x == s then return true end end return false end
local function button(P, label) for _, b in ipairs(shown(P, "btn")) do if b.label.text == label then return b end end end
local function cards(r)
	local t = {}
	for _, c in ipairs(r and r.cards or {}) do if c:IsShown() then t[#t + 1] = (c.off and "(" or "") .. c.label.text .. (c.off and ")" or "") .. (c.active and "*" or "") end end
	return table.concat(t, "|")
end
local function card(r, label) for _, c in ipairs(r and r.cards or {}) do if c:IsShown() and c.label.text == label then return c end end end
local function tag(w) return w and w.viewTag and w.viewTag:IsShown() and w.viewTag.view or nil end
local function help(w) return w and w.help and (w.help.text or ""):gsub("\n", " ") or nil end
local function page(P, id, heading) P.moreOpen = {}; P:Open(id, heading); return P end
local HIDDEN = "Your tabs are hidden. Turn them on in Settings > Tabs."
local SHOWN_ROW = "This applies when your tabs are shown."

local MEDIA = "Interface\\AddOns\\BagSmith\\Media\\"
local function leftOf(f) return f.points[1][4] end
local function note(P, title) for _, w in ipairs(P.pools.note or {}) do if w:IsShown() and w.title == title then return w end end end
local function notes(P) local t = {}; for _, w in ipairs(sorted(shown(P, "note"))) do t[#t + 1] = w.title end; return table.concat(t, " | ") end

------------------------------------------------------------------------
-- 1. The toolbar: Sections and Sort on the left, the three icon buttons together at the right end
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { view = "list", grp = "type" })
	local V = open(n, M)
	V:LayoutTools()
	local T, Mg, Vw, So = V.btnLanes, V.btnMergeIcon, V.btnViewIcon, V.btnSort
	local order = {}
	for _, it in ipairs(V.toolItems) do
		local f = it.frame
		order[#order + 1] = (f == T and "arrows") or (f == Mg and "merge") or (f == Vw and "view") or (f == So and "sort") or (f == V.btnGrpMenu and "menu") or (it.isLabel and "label") or (f == V.btnMerge and "words") or "sections"
	end
	check(table.concat(order, ",") == "label,sections,menu,sort,arrows,merge,view", skin .. ": the toolbar's pieces in order: " .. table.concat(order, ","))
	local function checkRow(where)
		local w = V.tools:GetWidth()
		local gapA, gapM = leftOf(Mg) - (leftOf(T) + T:GetWidth()), leftOf(Vw) - (leftOf(Mg) + Mg:GetWidth())
		check(leftOf(Vw) + Vw:GetWidth() == w, skin .. ": " .. where .. ": List / Icons ends the row")
		check(gapA == 4 and gapM == 4, skin .. ": " .. where .. ": the arrows, Merge Stacks and List / Icons together, 4 apart (" .. gapA .. ", " .. gapM .. ")")
		check(leftOf(So) + So:GetWidth() + 8 <= leftOf(T), skin .. ": " .. where .. ": Sort before them, at least 8 clear")
		check(T:IsShown() and Mg:IsShown() and Vw:IsShown() and So:IsShown(), skin .. ": " .. where .. ": all four shown")
		return leftOf(Mg)
	end
	check(V.toolsLevel == 0, skin .. ": (a wide window: the full toolbar)")
	local mFull = checkRow("full width")
	local sec = V.segBoxes[1] and V.segBoxes[1].box or nil
	for _, it in ipairs(V.toolItems) do if not it.isLabel and it.frame ~= T and it.frame ~= Mg and it.frame ~= Vw and it.frame ~= So and it.frame ~= V.btnGrpMenu and it.frame ~= V.btnMerge then sec = it.frame end end
	check(sec and leftOf(So) > leftOf(sec) + sec:GetWidth(), skin .. ": Sort right after the Sections switch")
	-- (the room between Sort and the three grows with the window; they stay together at the end)
	V.tools.w = 900; V:LayoutTools(); checkRow("a wider window")
	check(leftOf(So) + So:GetWidth() + 300 < leftOf(T), skin .. ": a wider window: the room is between Sort and the three")
	-- each narrower step, at the width that just fits it (a window can't be narrower than the last one fits)
	for lv = 1, n.View.TOOL_LEVELS do
		local w = V:ToolsTotal(lv)
		V.tools.w = w; V:LayoutTools()
		checkRow("at " .. w .. " (level " .. V.toolsLevel .. ")")
	end
	V.tools.w = nil; V:LayoutTools()
	-- the Classic skin: the collapse arrows a square button, as the other two
	if skin == "classic" then
		check(T.squareBg and T.squareOn and T:GetWidth() == 26 and Mg:GetWidth() == 26, skin .. ": the collapse arrows are a square button, as Merge Stacks and List / Icons are")
		check(T.tex.color and T.tex.color[1] == 1 and T.tex.color[3] < 0.2, skin .. ": in gold, as the other square buttons at rest")
	else
		check(not T.squareOn and T:GetWidth() == 24, skin .. ": Modern: the arrows as before, a plain icon")
	end
	-- no sections: the arrows hidden, Merge Stacks and List / Icons where they were
	n:Set("grp", "none"); n:Set("recentSection", false); M.runTimers(); n:RefreshViews(true); M.runTimers()
	V:LayoutTools()
	check(#(V.laneIds or {}) == 0 and not T:IsShown() and Mg:IsShown() and Vw:IsShown(), skin .. ": with no sections the arrows go, the other two stay")
	check(leftOf(Mg) == mFull and leftOf(Vw) + Vw:GetWidth() == V.tools:GetWidth(), skin .. ": and don't move")
	-- a click on each still does its job from its new place
	n:Set("grp", "type"); M.runTimers(); n:RefreshViews(true); M.runTimers()
	click(M, Vw)
	check(n.db.view == "icons", skin .. ": List / Icons switches the view")
	click(M, Vw)
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 2. Merge Stacks: two boxes side by side when off, overlapping when on
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { view = "list", mergeStacks = false })
	local V = open(n, M)
	local B = V.btnMergeIcon
	check(B.tex.texture == MEDIA .. "ui-merge-off.tga" and not B.active, skin .. ": off: two boxes side by side, unlit")
	check(B.tip == "Merge Stacks" and B.tipSub() == "Off: click to show each item once, with its total count", skin .. ": its tooltip as before")
	click(M, B)
	-- (by design since 2.0.0-beta21, Shweep: "seems odd that merge is the only one that changes color of those 3": Merge
	-- Stacks never lights; its picture says on (two boxes overlapping) or off (side by side), as its neighbours' do)
	check(n.db.mergeStacks == true and B.tex.texture == MEDIA .. "ui-merge.tga" and not B.active, skin .. ": on: the two boxes overlapping (not lit since beta21)")
	check(B.tipSub() == "On: each item shows once, with its total count", skin .. ": its tooltip says on")
	click(M, B)
	check(n.db.mergeStacks == false and B.tex.texture == MEDIA .. "ui-merge-off.tga" and not B.active, skin .. ": off again")
	if skin == "classic" then
		check(B.squareBg.texture == "Interface\\Buttons\\UI-SquareButton-Up" and B.tex.color[3] < 0.2, skin .. ": off: raised, a gold icon")
		click(M, B)
	-- (by design since 2.0.0-beta21: on, it stays raised with a gold icon, as the square buttons beside it; it was pushed
		-- in, with a white icon)
		check(B.squareBg.texture == "Interface\\Buttons\\UI-SquareButton-Up" and B.tex.color[3] < 0.2 and B.tex.texture == MEDIA .. "ui-merge.tga", skin .. ": on: raised, a gold icon, the overlapping boxes (pushed in and white until beta21)")
		click(M, B)
	end
	-- a profile saved with Merge Stacks on opens with the on icon; a game that can't see the new file yet (running when
	-- the update came) shows the old icon, never nothing
	local real = B.tex.SetTexture
	B.tex.SetTexture = function(self, p) if p:find("ui%-merge%-off") then return false end return real(self, p) end
	V:SyncGrpMenu()
	check(B.tex.texture == MEDIA .. "ui-merge.tga", skin .. ": the new file not seen yet: the old icon, not a blank")
	B.tex.SetTexture = real
	V:SetGlobal(true); M.runTimers()
	check(B.offReason ~= nil, skin .. ": greyed in Global Inventory, as before")
	V:SetGlobal(false); M.runTimers()
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	local n, M = boot("modern", { view = "list", mergeStacks = true })
	local V = open(n, M)
	-- (by design since 2.0.0-beta21, Shweep: "seems odd that merge is the only one that changes color of those 3": Merge
	-- Stacks never lights; its picture says on (two boxes overlapping) or off (side by side), as its neighbours' do)
	check(V.btnMergeIcon.tex.texture == MEDIA .. "ui-merge.tga" and not V.btnMergeIcon.active, "saved on: opens with the overlapping boxes (not lit since beta21)")
end

------------------------------------------------------------------------
-- 3. Every window's close button: the larger X; the small x on list rows as it was
------------------------------------------------------------------------
do
	local n, M = boot("modern", {})
	local V = open(n, M)
	check(V.closeBtn.tex.texture == MEDIA .. "ui-close-window.tga", "the bags' close button: the larger X")
	check(V.charReset and V.charReset.tex.texture == MEDIA .. "ui-close.tga", "Back to Your Own Bags keeps the small x")
	n.WhatsNew:ShowLatest(); M.runTimers()
	local wn = _G.BagSmithWhatsNew
	check(wn and wn.close and wn.close.tex.texture == MEDIA .. "ui-close-window.tga", "What's New's close button: the larger X")
	-- not seen yet (a game running when the update came): today's X, not a blank
	local b = n.IconButton(UIParent, MEDIA .. "ui-cog.tga", "Close", function() end)   -- (any other picture to start from)
	local real = b.tex.SetTexture
	b.tex.SetTexture = function(self, p) if p:find("ui%-close%-window") then return false end return real(self, p) end
	n.WindowCloseIcon(b)
	check(b.tex.texture == MEDIA .. "ui-close.tga", "the larger X not seen yet: the small X, not a blank")
	check((n.errors or 0) == 0, "no errors")
end
-- Every close button made with ns.IconButton gets the larger X on its next line; every other use of ui-close.tga (a
-- row's remove button) does not. Read from the files, so a window added later is held to it too.
do
	local files = { "Frames/SettingsPanel.lua", "Frames/IconPicker.lua", "Frames/Drawer.lua", "Frames/Popups.lua", "Frames/WhatsNew.lua", "Frames/RuleList.lua", "Core/MakeRoom.lua", "Core/Disenchant.lua", "Frames/View.lua" }
	local windows, rows, wrong = 0, 0, {}
	for _, f in ipairs(files) do
		local lines = {}
		for l in (dofile("tests/plainwords.lua")(slurp("BagSmith/" .. f)) .. "\n"):gmatch("([^\n]*)\n") do lines[#lines + 1] = l end
		for i, l in ipairs(lines) do
			if l:find('ui%-close%.tga"', 1) and l:find("IconButton%(") then
				local tip = l:match('ui%-close%.tga", "([^"]+)"')
				local closes = tip == "Close" or tip == "Ask Later"
				local next = lines[i + 1] or ""
				local has = next:find("WindowCloseIcon", 1, true) ~= nil
				if closes then windows = windows + 1 else rows = rows + 1 end
				if closes ~= has then wrong[#wrong + 1] = f .. ":" .. i .. " (" .. tostring(tip) .. ")" end
			end
		end
	end
	check(windows == 9 and rows >= 8 and #wrong == 0, "nine windows' close buttons take the larger X, the rows' remove x's don't (" .. windows .. " windows, " .. rows .. " rows; wrong: " .. table.concat(wrong, ", ") .. ")")
end

------------------------------------------------------------------------
-- 4. Classic: the top row of icons ends at the window's edge
------------------------------------------------------------------------
for _, travel in ipairs({ false, true }) do
	local n, M = boot("classic", { travelMode = travel })
	local V = open(n, M)
	local FR = n.View.FromRight
	local label = travel and "Travel Mode" or "normal"
	local p, rel, rp, x = V.btnSettings:GetPoint(1)
	check(p == "RIGHT" and rel == V.title and rp == "RIGHT" and x == 2, "Classic, " .. label .. ": the gear ends the row at its right edge, where the hidden close button ended")
	check(not V.closeBtn:IsShown(), "Classic, " .. label .. ": (Modern's close button is hidden in Classic, its red X in the title strip)")
	check(FR(V.btnSettings, V.title) == V.btnSettings:GetWidth() - 2, "Classic, " .. label .. ": nothing to its right")
	-- the toolbar and the search row end at the same edge: List / Icons' right is the tools' right
	if not travel then
		check(leftOf(V.btnViewIcon) + V.btnViewIcon:GetWidth() == V.tools:GetWidth(), "Classic: the toolbar ends there too")
	end
	-- back to Modern: the row as Modern has it
	n:Set("skin", "modern"); M.runTimers()
	local p2, rel2 = V.btnSettings:GetPoint(1)
	check(p2 == "RIGHT" and rel2 == V.titleDivider and V.closeBtn:IsShown(), "Classic, " .. label .. ", then Modern: the gear beside the divider again, the close button shown")
	n:Set("skin", "classic"); M.runTimers()
	local p3, rel3 = V.btnSettings:GetPoint(1)
	check(rel3 == V.title, "Classic again: at the edge again")
	check((n.errors or 0) == 0, "Classic, " .. label .. ": no errors")
end
-- In Travel Mode the search box has that room: at a row where the search used to fold by a little, it stays open.
do
	local n, M = boot("classic", { travelMode = true, grp = "type" })
	local V = open(n, M)
	local FR = n.View.FromRight
	local need = FR(V.btnLanesTravel, V.title) + 8 + 2 + 12 + n.View.TITLE_FIT.SEARCH_MIN + 8
	V.title.w = need; V:LayoutTitleRow()
	check(not V.searchFolded, "Classic Travel Mode: a row just wide enough keeps the search box (" .. need .. ")")
	V.title.w = need + 24 - 25; V:LayoutTitleRow()
	check(V.searchFolded, "Classic Travel Mode: narrower than that, it folds")
	-- (the room is the gear's: with the row stopping a button short, as before, the first width folds)
	V.btnSettings:ClearAllPoints(); V.btnSettings:SetPoint("RIGHT", V.closeBtn, "LEFT", 0, 0)
	V.title.w = need; V:LayoutTitleRow()
	check(V.searchFolded, "Classic Travel Mode: (with the row a button short, as in beta18, the same width folded)")
	V.btnSettings:ClearAllPoints(); V.btnSettings:SetPoint("RIGHT", V.title, "RIGHT", 2, 0)
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. Classic: the folded search a square button
------------------------------------------------------------------------
for _, skin in ipairs({ "classic", "modern" }) do
	local n, M = boot(skin, { travelMode = true })
	local V = open(n, M)
	V.title.w = 220; V:LayoutTitleRow(); M.runTimers()
	local F = V.btnSearchFold
	check(V.searchFolded and F:IsShown(), skin .. ": (a narrow row: the search folded into its icon)")
	if skin == "classic" then
		check(F.squareBg and F.squareOn and F:GetWidth() == 26 and F.squareBg.texture == "Interface\\Buttons\\UI-SquareButton-Up" and F.tex.color[3] < 0.2,
			"classic: the folded search is a raised square button with a gold magnifier, as the row's others")
		click(M, F)
		check(V.searchOpen and F.squareBg.texture == "Interface\\Buttons\\UI-SquareButton-Down" and F.tex.color[3] == 1, "classic: open, it is pushed in, white")
		click(M, F)
		check(not V.searchOpen and F.squareBg.texture == "Interface\\Buttons\\UI-SquareButton-Up", "classic: closed, raised again")
	else
		check(not F.squareOn and F:GetWidth() == 24, "modern: the folded search as before, a plain icon")
	end
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 6. The callouts: Changing a Tab's Icon, Search Shortcuts
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin, { tabStyle = "icons", tabPosition = "left" })
	local V = open(n, M)
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	page(P, "sheets"); M.runTimers()
	local c = note(P, "Changing a Tab's Icon")
	local words = "Click a tab's icon in Bag Tabs or Bank Tabs, or right-click the tab itself."
	check(c ~= nil and notes(P) == "Changing a Tab's Icon", skin .. ": Settings > Tabs: the callout Changing a Tab's Icon (" .. notes(P) .. ")")
	check(hasText(P, words), skin .. ": its words")
	local inside
	for _, w in ipairs(shown(P, "text")) do if (w.text.text or ""):gsub("\n", " ") == words then inside = top(w) > top(c) end end
	check(inside, skin .. ": its words under its title")
	local sv = rowOf(P, "sheetViews")
	check(sv and top(c) > top(sv), skin .. ": at the foot of the page, after Tabs Remember Their View")
	for _, x in ipairs(texts(P)) do check(not x:find("Your tabs show icons", 1, true), skin .. ": the old line is gone: " .. x) end
	-- names on the tabs, or no tabs: no callout
	click(M, card(rowOf(P, "tabStyle"), "Names"))
	check(note(P, "Changing a Tab's Icon") == nil, skin .. ": names on the tabs: no callout")
	click(M, card(rowOf(P, "tabStyle"), "Icons"))
	check(note(P, "Changing a Tab's Icon") ~= nil, skin .. ": icons again: the callout back")
	-- No Tabs picked while the tabs show icons (the icons are kept for when they come back): no callout
	click(M, card(rowOf(P, "tabStyle"), "No Tabs"))
	check(n.db.tabsHidden == true and n.db.tabStyle == "icons" and note(P, "Changing a Tab's Icon") == nil, skin .. ": no tabs (icons kept for later): no callout")
	click(M, card(rowOf(P, "tabStyle"), "Icons"))
	check(note(P, "Changing a Tab's Icon") ~= nil, skin .. ": shown again: the callout back")
	-- Sorting & Filters
	page(P, "sorting"); M.runTimers()
	local s = note(P, "Search Shortcuts")
	check(s ~= nil and hasText(P, "Type one in the search box: boe, bop, new, q:rare, t:herb, il>20."), skin .. ": Sorting & Filters: the callout Search Shortcuts, with its words")
	local hj = rowOf(P, "hideJunk")
	check(s and hj and top(s) > top(hj), skin .. ": at the foot of the page, after Hide Junk on the All Tab")
	for _, x in ipairs(texts(P)) do check(not x:find("Search shortcuts:", 1, true), skin .. ": the old line is gone: " .. x) end
	-- search finds both
	P:SetQuery("shortcuts"); M.runTimers()
	check(hasText(P, "Type one in the search box: boe, bop, new, q:rare, t:herb, il>20."), skin .. ": searching \"shortcuts\" finds it")
	page(P, "sheets"); M.runTimers()
	P:SetQuery("tab's icon"); M.runTimers()
	check(hasText(P, words), skin .. ": searching \"tab's icon\" finds the tab callout")
	P:SetQuery(""); M.runTimers()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 7. The files, the changelog, the version
------------------------------------------------------------------------
do
	local function header(name)
		local f = io.open("BagSmith/Media/" .. name, "rb"); if not f then return nil end
		local h = f:read(18); f:close()
		return h and { h:byte(3), h:byte(13) + 256 * h:byte(14), h:byte(15) + 256 * h:byte(16), h:byte(17), h:byte(18) }
	end
	for _, name in ipairs({ "ui-merge-off.tga", "ui-merge.tga", "ui-close-window.tga", "ui-close.tga", "ui-collapse.tga", "ui-expand.tga" }) do
		local h = header(name)
		check(h and h[1] == 10 and h[2] == 64 and h[3] == 64 and h[4] == 32 and h[5] == 8, name .. ": a 64 by 64 picture in the format of the others (RLE, 32-bit, alpha)")
	end
	local log = slurp("BagSmith/CHANGELOG.md")
	-- (by design since 1.12.4 was merged back into the 2.0 line, 2 Dec: its section follows 2.0.0's; this read to 1.12.3's)
	local sec = log:match("## 2%.0%.0\n(.-)\n## 1%.12%.4") or ""
	local flat = sec:gsub("\n  ", " ")
	check(flat:find("\n- Merge Stacks and the List and Icons switch at the top of your bags are icon buttons now, at the right end of the row with the collapse arrows. Merge Stacks shows two boxes side by side when it's off and overlapping when it's on. Travel Mode has the List and Icons button too, beside the collapse arrows.\n", 1, true) ~= nil,
		"the changelog's entry: the icon buttons at the right end, and Merge Stacks' two icons")
	local nH, nN, nC, nF, cur = 0, 0, 0, 0, nil
	for line in sec:gmatch("[^\n]+") do
		if line == "*Heads up:*" then cur = "H" elseif line == "New:" then cur = "N" elseif line == "Changed:" then cur = "C" elseif line == "Fixed:" then cur = "F"
		elseif line:find("^%- ") then
			if cur == "H" then nH = nH + 1 elseif cur == "N" then nN = nN + 1 elseif cur == "C" then nC = nC + 1 elseif cur == "F" then nF = nF + 1 end
		end
	end
	local long, dash = false, false
	for line in sec:gmatch("[^\n]+") do
		if #line > 116 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	-- (by design since 2.0.0-beta24: one more under Fixed, the pouch's retry, the beta23 re-audit's BS23-03: four fixed)
	-- (by design since 2.0.0-beta26: a fifth Heads up line, the new look of tabs with names, Shweep: "the new tabs we have for icons, I want to use that with names"; 37 "- " lines)
	-- (by design since 2.0.0-beta28: two more under New, Collapsible Tabs and Hide Tabs in Travel Mode, and two more under Changed, greyed choices saying why and Tabs Remember Their Setup: sixteen new, sixteen changed)
	-- (by design since 2.0.0-beta31: three more under New, TradeSkillMaster prices, price sources from other addons (BagSmith.API 1.3) and what plugins can do on Settings > Plugins: 39 entries, nineteen new; 44 "- " lines)
	-- (by design since 2.0.0-beta35, Shweep: "including your optional suggestions": two more under New, Quick Setup's Helpers step and one window at a time)
	check(nH == 5 and nN == 21 and nC == 16 and nF == 4 and not long and not dash, "the counts as beta18 left them, beta24's fourth fix, beta26's fifth Heads up and beta28's four and beta31's three; no long line, no dashes (" .. nH .. ", " .. nN .. ", " .. nC .. ", " .. nF .. ")")
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("## Version: ([^\r\n]+)")
	local beta = tonumber(ver and ver:match("^2%.0%.0%-beta(%d+)$"))
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	local final = ver and (ver:match("^2%.%d+%.%d+$") or ver:match("^[3-9]%.")) and true or false
	final = final or (ver and ("\n## Version: " .. ver):find("\n## Version: 2%.0%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: 2%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: [3-9]%.")) and true or false
	check((beta and beta >= 19) or final, "the TOC is at 2.0.0-beta19 or later (the exact version is pinned in tests/run.lua)")
end
