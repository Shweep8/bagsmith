-- ======== 2.5.0-beta14: rows and columns everywhere; every window handed over; folding from inside ========
-- After a tester's report on beta13 ("Can't navigate to tabs section if they inside bag window"), Shweep: "Can we look
-- across the entire addon so we stop fixing this one at a time"; then, of what the audit found and was asked about
-- (Settings' folded cards, Global Inventory's rows, the Currency Drawer, the Helpers, the icon picker, the windows the
-- controller never had), "add it all to beta14 and build". Core/Controller.lua: the line rule (C:LinePick, C:LineWant,
-- C:ApplyLines, C:LinkLines, C:LinkViewLines, C:LineFrom), the tabs inside the window (C:EdgePieces), a choice in a
-- window's scroll area kept in its middle (C:WindowChosen), a button with one laid over it (C:PassUnder), a bag's own
-- window (C:Views, C:AddView), the shoulders and X in a window (ctlShoulder, ctlUse; the icon picker's strip),
-- Global Inventory's rows (C:GlobalRowsBack), Move & Size's line in the middle. Frames: the icon picker's grid scrolling
-- (Picker:ControllerLinks), Settings' B (Panel:FoldFromInside), the windows handed over. tests/mock.lua and
-- tests/layout.lua: a frame's true parent kept apart, a scroll frame's child placed by it. The sweep of every window is
-- its own two sets (core_2_5_0_beta14_nav_*).
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local S = dofile("tests/navsweep.lua")
local settle = S.settle

------------------------------------------------------------------------
-- 1. The test stand-ins: a frame's true parent; a scroll frame's child
------------------------------------------------------------------------
do
	local n, M, pad, N = S.boot({ skin = "modern" })
	local P = n.SettingsPanel
	P:Open("window"); settle(M)
	local sub
	for _, b in ipairs(P.navButtons or {}) do if type(b.parent) == "string" then sub = b; break end end
	check(sub ~= nil and sub:GetParent() ~= nil and type(sub:GetParent()) == "table",
		"a Settings page button keeps its parent page's id in .parent, and GetParent still answers its frame")
	P:Hide(); settle(M)
	check(sub and not sub:IsVisible(), "and with Settings closed it isn't visible (the mock had lost its parent and said it was)")
	local host = CreateFrame("Frame", nil, UIParent); host:SetSize(200, 100); host:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 100, -100); host:Show()
	local sf = CreateFrame("ScrollFrame", nil, host); sf:SetAllPoints(host); sf:Show()
	local child = CreateFrame("Frame", nil, sf); child:SetSize(200, 400); child:Show()
	sf:SetScrollChild(child)
	check(child:GetLeft() == host:GetLeft() and child:GetTop() == host:GetTop(), "a scroll frame's child with no anchors sits at its top left")
	sf:SetVerticalScroll(50)
	check(child:GetTop() == host:GetTop() + 50, "and moves up by the scroll")
end

------------------------------------------------------------------------
-- 2. The line rule itself
------------------------------------------------------------------------
do
	local n, M, pad = S.boot({ skin = "modern" })
	local C = n.Controller
	local function st(name, x, y, w, h, inView) return { b = { name = name }, x = x, y = y, w = w, h = h, inView = inView ~= false } end
	-- a row of narrow keys beside wide ones, and a row above them offset
	local shift, comma, dot, space = st("shift", 0, 0, 80, 40), st(",", 84, 0, 40, 40), st(".", 128, 0, 40, 40), st("space", 172, 0, 80, 40)
	local x, b = st("x", 80, 44, 40, 40), st("b", 132, 44, 40, 40)
	local all = { shift, comma, dot, space, x, b }
	local function pick(s, d) local t = C:LinePick(s, d, all); return t and t.b.name end
	check(pick(comma, "LEFT") == "shift" and pick(dot, "RIGHT") == "space", "Left from ',' is Shift and Right from '.' is Space, on their own row (the game's guess went up a row)")
	check(pick(comma, "UP") == "x" and pick(dot, "UP") == "b", "Up goes to the key over each")
	check(pick(shift, "LEFT") == nil and pick(space, "RIGHT") == nil, "nothing on the line that way: no link (the game's own guess, as before)")
	-- two columns side by side: a press along its row stays on it; a stop out of view is never linked to
	local list, page1, page2 = st("list", 0, 100, 100, 20), st("page1", 200, 100, 100, 20), st("page2", 200, 50, 100, 20)
	local hidden = st("hidden", 200, 150, 100, 20, false)
	local all2 = { list, page1, page2, hidden }
	check(C:LinePick(list, "RIGHT", all2).b.name == "page1", "the list's Right goes to the page's control on its row")
	check(C:LinePick(page2, "UP", all2).b.name == "page1" and C:LinePick(page1, "UP", all2) == nil, "Up in the page's column; a stop out of view is never linked to")
	-- applying: set only what changed, clear what's no longer wanted, leave another's ways alone
	local a, bb, c = CreateFrame("Button", nil, UIParent), CreateFrame("Button", nil, UIParent), CreateFrame("Button", nil, UIParent)
	local owner = {}
	local calls = pad.setCalls
	C:ApplyLines(owner, { [a] = { RIGHT = bb, UP = c } })
	check(pad.go(a, "right") == bb and pad.go(a, "up") == c and pad.setCalls == calls + 2, "the rule's links are set")
	C:ApplyLines(owner, { [a] = { RIGHT = bb, UP = c } })
	check(pad.setCalls == calls + 2, "and set again only when they change")
	C:SetLink(a, "DOWN", c)
	C:ApplyLines(owner, { [a] = { RIGHT = bb, DOWN = bb } }, function(b2, d) return d == "DOWN" end)
	check(pad.go(a, "up") == nil and pad.go(a, "down") == c, "a way it no longer wants is cleared; another's way is left alone, even one it would set")
	-- the game's own rule for frames passed over: alone (its children still stops), or with its children
	local parent = CreateFrame("Frame", nil, UIParent); local kid = CreateFrame("Button", nil, parent)
	parent.smartNavigationIgnoredDontPropagate = true
	local alone = C.IgnoredNav(kid)
	parent.smartNavigationIgnoredDontPropagate, parent.smartNavigationIgnored = nil, true
	check(alone == false and C.IgnoredNav(kid) == true and C.IgnoredNav(parent) == true, "a frame passed over alone keeps its children stops; passed over whole, they go with it")
end

------------------------------------------------------------------------
-- 3. The bags: tabs inside the window, a search that finds nothing, List view, the bank's slot for sale
------------------------------------------------------------------------
for _, side in ipairs({ "left", "right" }) do
	local n, M, pad, N = S.boot({ skin = "classic", tabPosition = side, tabBottom = "inside" })
	local V, C = n.Window.main, n.Controller
	C:Link(V, true); settle(M, 3)
	local sideK, h, tab, tabs, inside = C:EdgePieces(V)
	check(sideK == side and inside == true and tab ~= nil and #tabs > 1, "tabs inside on the " .. side .. ": linked as the outside ones are (they never were)")
	local dir = side == "left" and "left" or "right"
	local edge
	for _, e in ipairs(C:Elements(V)) do if e.item and C:AtRowEdge(C:Elements(V), e, side) then edge = e.b; break end end
	-- (by design since 2.5.0-beta23, Shweep: "moving from tabs into sections is a little odd, it's not a true left to
	-- right feeling") out to the tab on its line, not the current tab; the tabs into the list on their lines, not back
	-- to the item chosen last
	local lines = C:SideLines(V)
	local isTab = {}
	for _, t in ipairs(tabs) do isTab[t] = true end
	check(edge and lines and isTab[pad.go(edge, dir)] and pad.go(edge, dir) == lines.fromList[edge], "a row's " .. side .. " end leads to a tab, the one on its line (the tester: \"Can't navigate to tabs section\")")
	local into = pad.go(tab, side == "left" and "right" or "left")
	check(into ~= nil and lines and into == lines.toList[tab] and (into.rec ~= nil or into.laneId ~= nil), "the tabs lead into the list, to what's on their line")
	local other
	for _, e in ipairs(C:Elements(V)) do if e.item and e.b ~= into then other = e.b end end
	pad.select(V.frame, other); settle(M)
	check(pad.go(tab, side == "left" and "right" or "left") == into, "and not to the item chosen last")
end
do
	local n, M, pad, N = S.boot({ skin = "modern", tabPosition = "bottom", tabBottom = "below" })
	local V, C = n.Window.main, n.Controller
	V.search:SetText("zzzz"); settle(M)
	C:Link(V, true); settle(M, 3)
	local rows = C:TopRows(V)
	local low = rows[#rows]
	local ok = low and #low > 0
	for _, e in ipairs(low or {}) do if pad.go(e.b, "down") == true then ok = false end end
	check(ok, "a search that finds nothing: the lowest tool row's Down goes on below (it was held, and the tabs and footer couldn't be reached)")
end
do
	local n, M, pad, N = S.boot({ skin = "modern", view = "list", tabPosition = "bottom", tabBottom = "below" })
	local V, C = n.Window.main, n.Controller
	C:Link(V, true); settle(M, 3)
	local wraps = 0
	for _, e in ipairs(C:Elements(V)) do
		local l, r = pad.go(e.b, "left"), pad.go(e.b, "right")
		if (type(l) == "table" and l.rec) or (type(r) == "table" and r.rec) then wraps = wraps + 1 end
	end
	check(wraps == 0, "List view: Left and Right no longer step to the row before or after (" .. wraps .. ")")
	-- the footer's buttons along their row
	local fb = {}
	for _, c in ipairs({ V.footer:GetChildren() }) do if c:IsShown() and c.GetObjectType and c:GetObjectType() == "Button" then fb[#fb + 1] = c end end
	table.sort(fb, function(a, b) return a:GetLeft() < b:GetLeft() end)
	local along = #fb > 1
	for i = 2, #fb do if pad.go(fb[i], "left") ~= fb[i - 1] then along = false end end
	check(along, "the footer: Left goes along its row (it jumped up to the tabs)")
end
do
	local n, M, pad, N = S.boot({ skin = "modern" })
	local C = n.Controller
	n.Bank.BlizzardPurchaseButton = function() return _G.BankFramePurchaseButton or CreateFrame("Button", "BankFramePurchaseButton", UIParent) end
	M.fire("BANKFRAME_OPENED"); settle(M, 8)
	local B = n.Window.bank
	local sale
	for _, b in ipairs(B.bankBar and B.bankBar.slots or {}) do if b.secureBuy and b.secureBuy:IsShown() then sale = b end end
	if not sale then
		for _, f in ipairs(M.frames) do if f.secureBuy and f.secureBuy:IsShown() then sale = f end end
	end
	check(sale and sale.smartNavigationIgnoredDontPropagate == true and not sale.secureBuy.smartNavigationIgnored,
		"the bank's slot for sale: passed over alone, so the controller stops on its purchase button (both had one middle)")
	if sale then
		C:PassUnder(sale, false)
		check(not sale.smartNavigationIgnoredDontPropagate, "and a slot no longer for sale is a stop again")
	end
end

------------------------------------------------------------------------
-- 4. A choice in a window's scroll area stays in its middle; the windows' links follow
------------------------------------------------------------------------
do
	local n, M, pad, N = S.boot({ skin = "modern" })
	local C, V = n.Controller, n.Window.main
	n.Popups:OpenFilters(V, "browse")
	local f, linked = n.Popups.filter, 0
	for _, s in ipairs(C:StopsIn(f)) do if pad.links[s.b] and next(pad.links[s.b]) then linked = linked + 1 end end
	check(pad.focused == f and linked > 0, "a pop-up's stops are linked the moment it's handed over, before any timer (" .. linked .. ")")
	f:Hide(); settle(M)
	pad.select(V.frame, V.search); pad.click(V.search); settle(M)
	C:KeySet("li"); settle(M)
	local calls = pad.setCalls
	C:KeyLinks(C.kb); C:KeyLinks(C.kb)
	check(pad.setCalls == calls, "the keyboard linked again: nothing changes (the rule leaves the suggestions' own ways to them)")
	pad.back(C.kb); settle(M)
end
do
	local n, M, pad, N = S.boot({ skin = "modern" })
	local P, C = n.SettingsPanel, n.Controller
	P:Open("window"); settle(M)
	local f = P.frame
	check(pad.focused == f and f.SmartNavigationOnSelect ~= nil, "Settings is handed over, with a choice handler")
	local sf = P.scroll
	local low
	for _, s in ipairs(C:StopsIn(f)) do if sf and s.sf == sf and s.inView and (not low or s.y < low.y) then low = s end end
	if low then
		local before = sf:GetVerticalScroll()
		pad.select(f, low.b); settle(M, 2)
		local _, sMid = sf:GetCenter()
		local _, bMid = low.b:GetCenter()
		local range = math.max(0, sf.child:GetHeight() - sf:GetHeight())
		check(sf:GetVerticalScroll() > before and (math.abs(sMid - bMid) < 40 or math.abs(sf:GetVerticalScroll() - range) < 1),
			"the lowest control in view, chosen: the page scrolls to keep it in the middle (or to its end), as the game's own moves do")
	else
		check(false, "Settings' page has a scroll area with controls in view")
	end
end

------------------------------------------------------------------------
-- 5. The icon picker: the grid scrolls as you move, LB/RB a page, X Use Icon, its strip
------------------------------------------------------------------------
do
	local n, M, pad, N = S.boot({ skin = "modern" })
	local P, C = n.IconPicker, n.Controller
	local many = {}
	for i = 1, 500 do many[i] = 100000 + i end
	n.TabIcons.All = function() return many end
	P:Open("Gear", n.Window.main); settle(M)
	P:SetMode("all"); settle(M)
	local f = P.frame
	check(pad.focused == f and f.track.smartNavigationIgnored == true, "the picker is handed over; its scroll track and thumb are passed over (A did nothing there)")
	local cell = f.cells[#f.cells - 4]
	local icon = cell.entry and cell.entry.icon
	local down = pad.go(cell, "down")
	local r = type(down) == "function" and down()
	check(r == true and P.offset == 1 and cell.entry.icon == icon + 9, "Down from the bottom row: the grid moves a row and the choice stays on its cell (the next row's icon)")
	local up = pad.go(f.cells[3], "up")
	check(type(up) == "function" and up() == true and P.offset == 0, "Up from the top row: back a row")
	local out = up()
	check(out ~= true and out ~= nil and out.mode ~= nil, "at the top, Up goes on to the page buttons above")
	P.offset = P:MaxOffset(); P:Draw(); C:LinkLines(f)
	local atEnd = pad.go(cell, "down")
	check(type(atEnd) == "function" and atEnd() == f.use and P.offset == P:MaxOffset(), "at the list's end, Down goes on to Use Icon")
	P.offset = 0; P:Draw(); C:LinkLines(f)
	pad.press("PADRSHOULDER"); check(P.offset == P.ROWS, "RB: a page down (" .. tostring(P.offset) .. ")")
	pad.press("PADLSHOULDER"); check(P.offset == 0, "LB: a page up")
	f.cells[5]:GetScript("OnClick")(f.cells[5])
	check(table.concat(pad.prompts(f.ctlStrip), " | ") == "PAD1 Select | PAD3 Use Icon | PADLSHOULDER/PADRSHOULDER Page | PADLTRIGGER/PADRTRIGGER Switch Window | PAD2 Back",
		"its strip: Select, Use Icon, Page, Switch Window, Back (" .. table.concat(pad.prompts(f.ctlStrip), " | ") .. ")")   -- (by design since 2.5.0-beta19: Switch Window on the triggers, the bags being open too, as under every window)
	local used
	P.Accept = function() used = P.selected.icon; f:Hide() end
	pad.press("PAD3")
	check(used == 100005, "X uses the icon picked, wherever the grid is (Use Icon is past the list's end once it scrolls)")
	settle(M)
	check(not (C.catcher and C.catcher:IsShown()) or C.boundView ~= nil, "the picker closed: the shoulders and X are the bags' again")
end

------------------------------------------------------------------------
-- 6. Settings: B inside an open folded card folds it
------------------------------------------------------------------------
do
	local n, M, pad, N = S.boot({ skin = "modern" })
	local P, C = n.SettingsPanel, n.Controller
	P:Open("window"); settle(M)
	local f = P.frame
	local line
	for _, w in ipairs(P.pools.more or {}) do if w:IsShown() then line = w; break end end
	check(line ~= nil, "Windows has a folded card")
	pad.select(f, line); pad.click(line); settle(M)
	local key = line.key
	check(P.moreOpen[key], "A on its line opens it (as before)")
	local open = P:FoldLine(key)
	local inside
	for _, s in ipairs(C:StopsIn(f)) do
		local _, y = s.b:GetCenter()
		if s.b ~= open and y < open:GetBottom() and y > open:GetBottom() - P.openSpan.h and s.inView then inside = s.b; break end
	end
	check(inside ~= nil, "a control inside the open card")
	pad.select(f, inside); settle(M)
	pad.back(f); settle(M)
	check(not P.moreOpen[key] and f:IsShown() and pad.current == P:FoldLine(key), "B there folds the card, and the choice goes back to its line (Settings stays open)")
	pad.back(f); settle(M)
	check(not f:IsShown(), "B on the line, nothing open: Settings closes, as before")
	P:Open("window"); settle(M)
	line = P:FoldLine(key)
	pad.select(f, line); pad.click(line); settle(M)
	local outside
	for _, b in ipairs(P.navButtons or {}) do if b:IsShown() then outside = b; break end end
	pad.select(f, outside); settle(M)
	pad.back(f); settle(M)
	check(not f:IsShown(), "B with a card open but the choice outside it (the page list): Settings closes")
end

------------------------------------------------------------------------
-- 7. Global Inventory: A and B on the rows per character; the strip says what A does
------------------------------------------------------------------------
do
	local CACHE = { ["Brannoc - Forever"] = { name = "Brannoc", realm = "Forever", class = "PRIEST", level = 20,
		items = { { bag = 0, slot = 1, itemID = 2589, count = 3, name = "Linen Cloth", quality = 1, link = "|Hitem:2589|h[Linen Cloth]|h" } } } }
	local n, M, pad, N = S.boot({ skin = "modern", view = "list" }, nil, { cache = CACHE })
	local V, C = n.Window.main, n.Controller
	V.btnGlobal:GetScript("OnClick")(V.btnGlobal); settle(M)
	C:Link(V, true); settle(M, 3)
	local function rowOf(want)
		for _, e in ipairs(C:Elements(V)) do local r = e.b.rec; if r and r.itemID == 2589 and want(r) then return e.b end end
	end
	local item = rowOf(function(r) return r.globalKids ~= nil end)
	check(item ~= nil, "Linen Cloth, two characters' in Global Inventory")
	pad.select(V.frame, item)
	check(C.SelectLabel() == "Show Characters", "the strip: A says Show Characters on it (it said Select)")
	pad.click(item); settle(M); C:Link(V, true); settle(M, 2)
	item = rowOf(function(r) return r.globalKids ~= nil end)
	pad.select(V.frame, item)
	check(n.ui.globalOpen[2589] and C.SelectLabel() == "Hide Characters" and C.BackLabel() == "Hide Characters", "open: A and B both say Hide Characters")
	-- (the last character's row: once they're hidden, the row nearest where it was is another item's)
	local kid
	for _, e in ipairs(C:Elements(V)) do local r = e.b.rec; if r and r.itemID == 2589 and r.globalChild and (not kid or e.y > kid.y) then kid = e end end
	kid = kid and kid.b
	pad.select(V.frame, kid)
	check(C.SelectLabel() == "Hide Characters", "and on a character's row")
	pad.target = nil
	pad.click(kid); settle(M); C:Link(V, true); settle(M, 2)
	check(not n.ui.globalOpen[2589] and pad.target and pad.target.rec and pad.target.rec.globalKids ~= nil and pad.target.rec.itemID == 2589,
		"A on a character's row hides the rows, the choice set back on the item (it did nothing)")
	pad.click(pad.current); settle(M); C:Link(V, true); settle(M, 2)
	kid = rowOf(function(r) return r.globalChild end)
	pad.select(V.frame, kid)
	pad.back(V.frame); settle(M); C:Link(V, true); settle(M, 2)
	check(V.frame:IsShown() and not n.ui.globalOpen[2589] and pad.current and pad.current.rec and pad.current.rec.globalKids ~= nil, "B on a character's row: the same, and the bags stay open (B closed them)")
	pad.back(V.frame); settle(M)
	check(not V.frame:IsShown(), "B with no rows open closes the bags, as before")
end

------------------------------------------------------------------------
-- 8. Move & Size's line: the middle of the window, over everything
------------------------------------------------------------------------
do
	local n, M, pad, N = S.boot({ skin = "classic" })
	local V, C = n.Window.main, n.Controller
	C:MoveSizeStart(V); settle(M)
	local h = V.ctlMove
	local p, rel, rp = h.label:GetPoint(1)
	check(p == "CENTER" and rel == V.frame and rp == "CENTER" and h.label:GetFrameStrata() == "FULLSCREEN_DIALOG",
		"the size line is in the middle of the window, over everything (Shweep: \"can't see everything\": Classic's title art covered it)")
	C:MoveSizeEnd(false); settle(M)
end

------------------------------------------------------------------------
-- 9. The version and the changelog
------------------------------------------------------------------------
do
	local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
	local toc = slurp("BagSmith/BagSmith.toc")
	check((tonumber(toc:match("## Version: 2%.5%.0%-beta(%d+)\n") or 0) >= 14) or toc:find("## Version: 2%.5%.%d+\n") or toc:find("## Version: 2%.[6-9]") or toc:find("## Version: [3-9]%."), "the version: 2.5.0-beta14 or later")   -- (by design since 2.6.0-beta1: a later release too)   -- (by design since 2.5.0-beta20: any later beta, beta20 and on too)
	local cl = (slurp("BagSmith/CHANGELOG.md"):match("## 2%.5%.0\n(.-)\n## 2%.4%.1") or ""):gsub("\n  ", " ")
	check(RELEASED_25 or cl:find("inside the window or out", 1, true) and cl:find("along the row or column", 1, true), "the changelog: the tabs wherever they are, every move along its row or column")   -- (by design since 2.5.0: RELEASED_25)
	check(RELEASED_25 or cl:find("Back folds the card you're in", 1, true) and cl:find("the icons scroll as you move", 1, true) and cl:find("shows or hides an item's characters", 1, true),   -- (by design since 2.5.0: RELEASED_25)
		"and Settings' B, the icon picker, Global Inventory's rows")
	check(RELEASED_25 or cl:find("each bag's own window", 1, true) and cl:find("its size shown right in the middle", 1, true), "and every window handed over, Move & Size's line")   -- (by design since 2.5.0: RELEASED_25)
	check(not cl:find("\226\128\148", 1, true), "no em dashes in the changelog")
end
