-- ======== 2.5.0-beta17: Move to Section as a list beside the menu; into the bags' list at its nearest row ========
-- Shweep: "add both to beta17 and build", after a tester's two reports on beta15 (Discord): the item menu ("anyway to
-- change this buttons order? or like hide 'Move to Section' group because i need to press down a lot in this to get to
-- share or disenchant opt"; Shweep: "can we do something about this, maybe a subpop out menu and condense? can bring
-- this to mouse users too", then "yes flyout, mockup"), and "[BETA][Controller] Moving from down buttons group to up
-- skips nearest item section" (Shweep: "saying goes from footer buttons to section above the most bottom one?", the
-- tester: "yes"). Frames/SectionsUI.lua: ns.DrawMenu, ns.MenuOpenSub, ns.MenuCloseSub, ns.MenuBack, ns.MenuHover,
-- S:ItemMenu's Move to Section row, BagSmith_MoveToSection; Core/Controller.lua: C:ListEntry, C:LinkListOpeners,
-- C:MenuListShown, MenuChosen's strip under the list, StripList's "Move Here", StripPlace; C:ListBottomShown, LinkTop's
-- way down into the list, LinkViewLines' way up into it. tests/navsweep.lua: the entry rule by design.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local S = dofile("tests/navsweep.lua")
local settle = S.settle
local function rowsOf(f)
	local out = {}
	for _, r in ipairs(f and f.rows or {}) do if r:IsShown() and r.text then out[#out + 1] = r end end
	return out
end
local function texts(f)
	local t = {}
	for _, r in ipairs(rowsOf(f)) do t[#t + 1] = (r.text:GetText() or "") end
	return t
end
local function rowNamed(f, s)
	for _, r in ipairs(rowsOf(f)) do if (r.text:GetText() or "") == s then return r end end
end
local function has(list, s) for _, x in ipairs(list) do if x == s then return true end end return false end
local function itemButton(C, V, id)
	for _, e in ipairs(C:Elements(V)) do if e.b.rec and e.b.rec.itemID == id then return e.b end end
end
local function checkedRow(f)
	for _, r in ipairs(rowsOf(f)) do if r.radio and r.ringed then return r end end
end

------------------------------------------------------------------------
-- 1. The mouse (the Controller UI off): one row, its list beside the menu when pointed at
------------------------------------------------------------------------
do
	local n, M, pad = S.boot({ skin = "modern" })
	pad.switch(false)
	settle(M)
	local V, C, Sec = n.Window.main, n.Controller, n.Sections
	local jerky = itemButton(C, V, 117)
	check(jerky ~= nil, "(setup) the Tough Jerky in the bags")
	local m = Sec:ItemMenu(jerky.rec, jerky)
	local t = texts(m)
	local move = rowNamed(m, "Move to Section")
	check(m:IsShown() and move ~= nil and not has(t, "Move to Section:") and not has(t, "Share in Chat"), "Alt+click: one Move to Section row (" .. table.concat(t, " | ") .. ")")
	check(#t <= 6 and has(t, "Favorite") and has(t, "Mark as Junk") and has(t, "Track as Currency"), "the menu is short: the name, the row, Favorite, Mark as Junk, Track as Currency")
	local val = move.value and move.value:IsShown() and move.value:GetText()
	check(val and val ~= "" and move.subArrow and move.subArrow:IsShown(), "the row shows the item's section on its right, and the list's arrow (" .. tostring(val) .. ")")
	for _, r in ipairs(rowsOf(m)) do check(not r.radio, "no section rows in the menu itself: " .. (r.text:GetText() or "")) end
	-- pointed at: the list opens beside the menu, level with the row
	move:GetScript("OnEnter")(move)
	local sub = m.sub
	check(sub and sub:IsShown() and m:IsShown(), "pointing at Move to Section opens its list, the menu stays")
	local p = sub.points[#sub.points]
	check(p and p[1] == "TOPLEFT" and p[2] == m and p[3] == "TOPRIGHT" and p[5] == -(move.topOff or 0) + (sub.pad or 0) and sub.side == "right",
		"beside the menu on the right, its first row level with Move to Section")
	local st = texts(sub)
	local cr = checkedRow(sub)
	check(#st >= 4 and cr and (cr.text:GetText() or ""):find(val, 1, true) == 1 and st[#st - 1] == "New Section..." and st[#st] == "New Section From This Item...",
		"the list: the sections, a round mark on the item's own, then New Section... and New Section From This Item... (" .. table.concat(st, " | ") .. ")")
	local dflt = false
	for _, x in ipairs(st) do if x:find("(default)", 1, true) then dflt = true end end
	check(dflt, "the item's default section says (default)")
	-- another row pointed at: the list goes after a moment, unless the pointer is on it
	local fav = rowNamed(m, "Favorite")
	sub.IsMouseOver = function() return true end
	fav:GetScript("OnEnter")(fav)
	settle(M)
	check(sub:IsShown(), "pointing at Favorite on the way to the list: it stays while the pointer is on it")
	sub.IsMouseOver = nil
	fav:GetScript("OnEnter")(fav)
	check(sub:IsShown(), "not at once")
	settle(M)
	check(not sub:IsShown() and m:IsShown(), "then it closes; the menu stays")
	-- a click on the row opens it too; a section picked moves the item and closes both
	move:GetScript("OnClick")(move, "LeftButton")
	check(sub:IsShown() and m:IsShown(), "a click on Move to Section opens the list, the menu stays")
	local target
	for _, r in ipairs(rowsOf(sub)) do if r.radio and not r.ringed then target = r; break end end
	local name = target and target.text:GetText()
	target:GetScript("OnClick")(target, "LeftButton")
	settle(M)
	local moved = Sec:MovedTo(117)
	check(moved ~= nil and name and name:find(Sec:Label(moved), 1, true) == 1 and not m:IsShown() and not sub:IsShown(), "a section picked: the item moves there, the menu and its list close (" .. tostring(name) .. ")")
	Sec:Clear(117); settle(M)
	-- the Move to Section key: the menu with the list already out
	jerky = itemButton(C, V, 117)
	_G.GetMouseFoci = function() return { jerky } end
	BagSmith_MoveToSection()
	_G.GetMouseFoci = nil
	check(n.menuFrame:IsShown() and n.menuFrame.sub and n.menuFrame.sub:IsShown(), "the Move to Section key: the menu opens with its sections already out")
	-- no room on the right: the list opens on the left
	n.menuFrame:Hide()
	m = Sec:ItemMenu(jerky.rec, jerky)
	local realRight = m.GetRight
	m.GetRight = function() return (UIParent:GetWidth() or 1920) - 20 end
	move = rowNamed(m, "Move to Section")
	move:GetScript("OnEnter")(move)
	p = m.sub.points[#m.sub.points]
	check(m.sub.side == "left" and p[1] == "TOPRIGHT" and p[3] == "TOPLEFT", "near the screen's right edge, the list opens on the menu's left")
	m.GetRight = realRight
	-- another menu (a section's) closes the list
	n.ShowMenu({ { text = "Other", title = true }, { text = "Something", onClick = function() end } })
	check(not m.sub:IsShown(), "another menu drawn: the list closes")
	check(not (rowNamed(m, "Something").subArrow and rowNamed(m, "Something").subArrow:IsShown()), "its rows wear no list arrow")
	m:Hide()
	-- the item's menu drawn again on those rows: the arrow is back on Move to Section
	m = Sec:ItemMenu(jerky.rec, jerky)
	move = rowNamed(m, "Move to Section")
	check(move.subArrow and move.subArrow:IsShown(), "drawn again after another menu: Move to Section's arrow is back")
	m:Hide()
	check((n.errors or 0) == 0, "no errors (mouse)")
end

------------------------------------------------------------------------
-- 2. A controller: the row, A or Right into the list, Left or B back; the strip under the list says Move Here
------------------------------------------------------------------------
do
	local n, M, pad = S.boot({ skin = "classic" })
	local V, C, Sec = n.Window.main, n.Controller, n.Sections
	C:Link(V, true); settle(M, 3)
	local jerky = itemButton(C, V, 117)
	pad.select(V.frame, jerky); C:MoreActions(); settle(M)
	local m = n.menuFrame
	local t = texts(m)
	check(m:IsShown() and m.ctlOpen and rowNamed(m, "Move to Section") and has(t, "Share in Chat") and has(t, "Destroy") and not has(t, "Move to Section:"),
		"Y on an item: the menu with one Move to Section row (" .. table.concat(t, " | ") .. ")")
	-- the tester's count: Share in Chat a few presses down
	local live, at = {}, nil
	for _, r in ipairs(m.rows) do if C.LiveRow(r) then live[#live + 1] = r; if (r.text:GetText() or "") == "Share in Chat" then at = #live end end end
	check(at and at <= 6, ("Share in Chat is %s presses down from the first entry (24 on beta16 with these sections)"):format(tostring(at and at - 1)))
	local move = rowNamed(m, "Move to Section")
	-- with a controller, the game's selection on a row (its OnEnter) never opens the list by itself
	move:GetScript("OnEnter")(move)
	check(not (m.sub and m.sub:IsShown()), "the selection on Move to Section: the list waits for A or Right")
	-- Right: into the list, on the item's own section; the strip goes under the list and says Move Here
	local right = pad.go(move, "right")
	check(type(right) == "function", "Move to Section's Right is decided when pressed (it opens the list)")
	local into = right()
	local sub = m.sub
	check(sub and sub:IsShown() and into == checkedRow(sub), "Right: the list opens and the choice goes to the item's own section")
	C:MenuChosen(m, into)
	check(m.ctlInList and m.ctlStripUnder == sub, "the strip goes under the list")
	local sel = C:StripList("menu")[1]
	check(type(sel.label) == "function" and sel.label() == "Move Here", "and A's word there is Move Here")
	check(C:StripPlace(m) == sub, "placed under the list")
	-- the list's ends stay; Left goes back to the row and the list closes
	local liveSub = {}
	for _, r in ipairs(sub.rows) do if C.LiveRow(r) then liveSub[#liveSub + 1] = r end end
	local l1, lN = liveSub[1], liveSub[#liveSub]
	check(pad.go(l1, "up") ~= nil and pad.go(lN, "down") == true and pad.go(l1, "right") == true, "the list's first row up and last row down stay (or scroll), and Right from it stays")
	local left = pad.go(into, "left")
	check(type(left) == "function", "Left from the list is decided when pressed")
	local back = left()
	check(back == move and not sub:IsShown() and m:IsShown(), "Left: back to Move to Section, the list closes, the menu stays")
	C:MenuChosen(m, move)
	check(not m.ctlInList and m.ctlStripUnder == nil and sel.label() ~= "Move Here", "the strip back under the menu, A's word Select again")
	-- A on the row: the list opens, the choice in it
	move:GetScript("OnClick")(move, "LeftButton")
	check(sub:IsShown() and m:IsShown() and pad.current == checkedRow(sub), "A on Move to Section: the list opens, the choice on the item's own section")
	-- B: out of the list first, then the menu
	check(m.SmartNavigationCloseHandler and m.SmartNavigationCloseHandler() and not sub:IsShown() and m:IsShown() and pad.current == move, "B in the list: back to Move to Section, the menu stays")
	m.SmartNavigationCloseHandler()
	check(not m:IsShown(), "B again: the menu closes")
	-- A on a section moves the item there and closes the menu
	pad.select(V.frame, itemButton(C, V, 117)); C:MoreActions(); settle(M)
	m = n.menuFrame; move = rowNamed(m, "Move to Section")
	move:GetScript("OnClick")(move, "LeftButton")
	local other
	for _, r in ipairs(rowsOf(m.sub)) do if r.radio and not r.ringed then other = r; break end end
	other:GetScript("OnClick")(other, "LeftButton")
	settle(M)
	check(Sec:MovedTo(117) ~= nil and not m:IsShown(), "A on a section: the item moves there, the menu closes")
	Sec:Clear(117); settle(M)
	-- opened on the left: Left goes in, Right stays
	pad.select(V.frame, itemButton(C, V, 117)); C:MoreActions(); settle(M)
	m = n.menuFrame; move = rowNamed(m, "Move to Section")
	local realRight = m.GetRight
	m.GetRight = function() return (UIParent:GetWidth() or 1920) - 20 end
	check(pad.go(move, "right")() == true and not m.sub:IsShown(), "the list would open on the left: Right stays")
	local inL = pad.go(move, "left")()
	check(m.sub:IsShown() and m.sub.side == "left" and inL == checkedRow(m.sub) and type(pad.go(inL, "right")) == "function", "Left opens it and goes in; Right comes back out")
	m.GetRight = realRight
	m:Hide()
	-- the Classic look: the list wears the menu's frame
	check(m.sub.classicState and m.sub.classicState.on, "Classic: the list wears the menu's own frame")
	-- another menu's row that once opened a list keeps no stale links
	n.ShowMenu({ { text = "Other", title = true }, { text = "Something", onClick = function() end }, { text = "More", onClick = function() end } }, V.frame)
	settle(M)
	local r2 = n.menuFrame.rows[3]
	check(not (pad.links[r2] and type(pad.go(r2, "right")) == "function"), "a menu with no list: no row opens one")
	n.menuFrame:Hide()
	check((n.errors or 0) == 0, "no errors (controller)")
end

------------------------------------------------------------------------
-- 3. Into the bags' list at its nearest row: up from the footer, down from the tool rows (both looks)
------------------------------------------------------------------------
-- a short first section (two potions at the left) and a long last one whose last row is one item at the left: on
-- beta16 Up from the footer's right buttons went to the row above (the section above, in the tester's bags), and Down
-- from most tool buttons skipped the first section
local ITEMS = {
	{ id = 929, name = "Healing Potion", q = 1, count = 3, stack = 5, class = 0, subclass = 1, type = "Consumable", sub = "Potion", price = 5 },
	{ id = 858, name = "Lesser Healing Potion", q = 1, count = 3, stack = 5, class = 0, subclass = 1, type = "Consumable", sub = "Potion", price = 5 },
}
for i = 1, 14 do ITEMS[#ITEMS + 1] = { id = 4300 + i, name = "Cloth " .. i, q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 10 } end
for _, skin in ipairs({ "classic", "modern" }) do
	local n, M, pad, N = S.boot({ skin = skin, fixW = 620 }, ITEMS)   -- (by design since 2.5.0-beta20: new players start 540 wide, where the tabs along the bottom reach over every footer button; this set's case is at 620)
	local V, C = n.Window.main, n.Controller
	C:Link(V, true); settle(M, 3)
	local stops = N.stops(V.frame)
	local els = C:Elements(V)
	local low, high = nil, nil
	for _, e in ipairs(els) do
		if not low or e.y > low then low = e.y end
		if not high or e.y < high then high = e.y end
	end
	local function lastRow(b) for _, e in ipairs(els) do if e.b == b then return e.y >= low - 1 end end return false end
	local function firstRow(b) for _, e in ipairs(els) do if e.b == b then return e.y <= high + 1 end end return false end
	local inList = {}
	for _, e in ipairs(els) do inList[e.b] = true end
	local ups, wrong = 0, {}
	for _, c in ipairs({ V.footer:GetChildren() }) do
		if c:IsShown() and C.IsStop(c) then
			local to = N.move(stops, c, "up")
			if type(to) == "table" and inList[to] then
				ups = ups + 1
				if not lastRow(to) then wrong[#wrong + 1] = N.name(c) .. " -> " .. N.name(to) end
			end
		end
	end
	check(ups > 0 and #wrong == 0, ("%s: Up from the footer into the list lands on its last row (%d; %s)"):format(skin, ups, table.concat(wrong, ", ")))
	local rows = C:TopRows(V)
	local downs, wrongD = 0, {}
	for _, e in ipairs(rows[#rows] or {}) do
		local to = N.move(stops, e.b, "down")
		if type(to) == "table" and inList[to] then
			downs = downs + 1
			if not firstRow(to) then wrongD[#wrongD + 1] = N.name(e.b) .. " -> " .. N.name(to) end
		end
	end
	check(downs > 0 and #wrongD == 0, ("%s: Down from the lowest tool row into the list lands on its first row (%d; %s)"):format(skin, downs, table.concat(wrongD, ", ")))
	-- the nearest across, on that row (a last row of several: the one most nearly above the button)
	local function midX(f) local l, _, w = f:GetRect(); return l + w / 2 end
	local farOff = {}
	for _, c in ipairs({ V.footer:GetChildren() }) do
		if c:IsShown() and C.IsStop(c) then
			local to = N.move(stops, c, "up")
			if type(to) == "table" and inList[to] and lastRow(to) then
				local best
				for _, e in ipairs(els) do
					if e.y >= low - 1 then
						local d = math.abs(midX(e.b) - midX(c))
						if not best or d < best then best = d end
					end
				end
				if math.abs(midX(to) - midX(c)) > best + 0.5 then farOff[#farOff + 1] = N.name(c) .. " -> " .. N.name(to) end
			end
		end
	end
	check(#farOff == 0, skin .. ": on the last row, the item nearest across from the button (" .. table.concat(farOff, ", ") .. ")")
	-- the last row is one item at the left (Classic here): every footer button goes to it
	local lastItems = {}
	for _, e in ipairs(els) do if e.y >= low - 1 then lastItems[#lastItems + 1] = e.b end end
	if #lastItems == 1 then
		local all = true
		for _, c in ipairs({ V.footer:GetChildren() }) do
			if c:IsShown() and C.IsStop(c) then
				local to = N.move(stops, c, "up")
				if type(to) == "table" and inList[to] and to ~= lastItems[1] then all = false end
			end
		end
		check(all, skin .. ": the last row's one item, from every footer button whose Up goes into the list")
	end
	-- the sweep: every stop reached, every other press along its line (the entry rule by design)
	S.check(skin .. " bags, short first and last sections", N, V.frame, itemButton(C, V, 929), V)
	-- scrolled to the middle: the rows in view
	if skin == "classic" then
		local function sc(v) V.scroll:SetVerticalScroll(v); if V.OnScrollMoved then V:OnScrollMoved(v) end end
		local range = V.ScrollRange and V:ScrollRange() or 0
		if range > 0 then
			sc(math.floor(range / 2)); settle(M, 2); C:Link(V, true); settle(M)
			local bottom = C:ListBottomShown(V, C:Elements(V))
			local top = C:ListTopShown(V, C:Elements(V))
			local okB = true
			for _, c in ipairs({ V.footer:GetChildren() }) do
				if c:IsShown() and C.IsStop(c) then
					local to = pad.go(c, "up")
					local inB = false
					for _, s in ipairs(bottom) do if s.b == to then inB = true end end
					if type(to) == "table" and C:Elements(V) and not inB then
						for _, e in ipairs(C:Elements(V)) do if e.b == to then okB = false end end
					end
				end
			end
			check(okB, "scrolled: Up from the footer goes to the lowest row in view")
			sc(0); settle(M, 2)
		end
	end
	check((n.errors or 0) == 0, skin .. ": no errors")
end
-- List view: up from the footer to the last row, down from the tool rows to the first
do
	local n, M, pad, N = S.boot({ skin = "modern", view = "list", fixW = 620 }, ITEMS)   -- (by design since 2.5.0-beta20: at 620, as written)
	local V, C = n.Window.main, n.Controller
	C:Link(V, true); settle(M, 3)
	local stops = N.stops(V.frame)
	local els = C:Elements(V)
	-- (the list scrolls here: its last row in view)
	local bottom = C:ListBottomShown(V, els)
	local inB = {}
	for _, x in ipairs(bottom) do inB[x.b] = true end
	local into, bad = 0, 0
	for _, c in ipairs({ V.footer:GetChildren() }) do
		if c:IsShown() and C.IsStop(c) then
			local to = N.move(stops, c, "up")
			for _, e in ipairs(els) do
				if e.b == to then into = into + 1; if not inB[to] then bad = bad + 1 end end
			end
		end
	end
	check(#bottom > 0 and into > 0 and bad == 0, "List view, scrolled: Up from the footer into the list goes to its last row in view")
	S.check("List view bags", N, V.frame, els[1] and els[1].b, V)
	check((n.errors or 0) == 0, "List view: no errors")
end

------------------------------------------------------------------------
-- 4. The notes and the version
------------------------------------------------------------------------
do
	local log = io.open("BagSmith/CHANGELOG.md"):read("*a")
	local sec = ("\n" .. log):match("\n## 2%.5%.0\n(.-)\n## ")
	local flat = sec:gsub("\n%s*", " ")
	check(flat:find("Move to Section", 1, true) ~= nil and flat:find("beside the menu", 1, true) ~= nil, "the notes: Move to Section's list beside the menu")
	local toc = io.open("BagSmith/BagSmith.toc"):read("*a")
	check(RELEASED_25 or (tonumber(toc:match("## Version: 2%.5%.0%-beta(%d+)")) or 0) >= 17, "the version: 2.5.0-beta17 (or a later beta)")   -- (by design since 2.5.0: RELEASED_25)
end
