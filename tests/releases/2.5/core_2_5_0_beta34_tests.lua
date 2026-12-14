-- ======== 2.5.0-beta34: into the list from outside it, as it shows when pressed ========
-- A tester on beta32, through Shweep: "see how cursor from bottom buttons jumps to left top right section when i'm
-- pressing dpad up"; then Shweep: "Any issue with down from header after a scroll?" and "We also have scrolling in some
-- other places any similar issues there". Up from the buttons under the list (the footer), Down from the ones above it
-- (the lowest tool row, List view's headings) and a way round from outside the list that lands in it were set when the
-- bags were laid out, from what showed then; once the list scrolled they led to the row that was there before, or to a
-- button scrolled out of sight (the game follows a link to one, and the bags scroll back to it). The bags, the bank and
-- Global Inventory alike. Core/Controller.lua: C:IntoList and C:WrapIntoList, decided when the press is made.
-- tests/smartnav.lua: a link is followed to a button scrolled out of sight, as the game's Navigate does.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local S = dofile("tests/navsweep.lua")
local settle = S.settle
local KINDS = { { 0, 5, "Consumable", "Food & Drink" }, { 7, 5, "Trade Goods", "Cloth" }, { 7, 7, "Trade Goods", "Metal & Stone" },
	{ 9, 1, "Recipe", "Leatherworking" }, { 15, 0, "Miscellaneous", "Junk" }, { 12, 0, "Quest", "Quest" } }
local function item(i)
	local k = KINDS[(i % #KINDS) + 1]
	return { id = 1000 + i, name = k[4] .. " " .. i, q = 1, count = 1, stack = 20, class = k[1], subclass = k[2], type = k[3], sub = k[4], price = 1 }
end
local ITEMS = {}
for i = 1, 16 do ITEMS[i] = item(i) end
local function fill(M, bags, from)
	local i = from
	for _, b in ipairs(bags) do
		M.sizes[b] = 16
		for s = 1, 16 do M.put(b, s, item(i)); i = i + 1 end
	end
end
local function boot(profile, extra)
	local n, M, pad, N = S.boot(profile, ITEMS, extra)
	fill(M, { 1, 2, 3 }, 17); M.fire("BAG_UPDATE", 1); M.fire("BAG_UPDATE_DELAYED"); settle(M, 4)
	n:RefreshViews(true); settle(M, 8)
	return n, M, pad, N
end
local function midX(b) local l, _, w = b:GetRect(); return l + w / 2 end
local function nm(N, b) if type(b) == "table" and b.rec then return tostring(b.rec.name) end return N.name(b) end
-- as a player moves: down to the list's last item (the bags' own OnSelect keeps it in view, so the list scrolls)
local function moveToLast(n, M, pad, V)
	local els = n.Controller:Elements(V)
	table.sort(els, function(a, b) if a.y ~= b.y then return a.y < b.y end return a.x < b.x end)
	pad.select(V.frame, els[#els].b); settle(M, 3)
end
local function rowSet(list) local s = {} for _, x in ipairs(list) do s[x.b] = x end return s end
local function nearestIn(list, cx)
	local best, bd
	for _, x in ipairs(list) do local d = math.abs(x.x + x.w / 2 - cx); if not bd or d < bd then best, bd = x, d end end
	return best
end
local function footerButtons(n, V)
	local out = {}
	for _, c in ipairs({ V.footer:GetChildren() }) do if c:IsShown() and n.Controller.IsStop(c) then out[#out + 1] = c end end
	return out
end

------------------------------------------------------------------------
-- 1. The tester's bags: Split View, tabs inside on the left, Classic; up from the footer after moving down
------------------------------------------------------------------------
for _, cfg in ipairs({
	{ "Split View, tabs inside on the left (the tester's)", { skin = "classic", splitView = true, tabPosition = "left", tabBottom = "inside", fixW = 640, fixH = 330 } },
	-- (Modern's tabs sit inside, above the footer, by default: its Up goes to them; here they stand at the left)
	{ "one column, Modern, tabs on the left", { skin = "modern", tabPosition = "left", fixH = 330 } },
}) do
	local L = " (" .. cfg[1] .. ")"
	local n, M, pad, N = boot(cfg[2])
	local V, C = n.Window.main, n.Controller
	C:Link(V, true); settle(M, 3)
	local foot = footerButtons(n, V)
	local function footCheck(label)
		local bottom = C:ListBottomShown(V, C:Elements(V))
		local inB = rowSet(bottom)
		local into, wrong = 0, {}
		for _, c in ipairs(foot) do
			local to = pad.go(c, "up")
			if type(to) == "table" and (to.rec or to.laneId) then
				into = into + 1
				local want = nearestIn(bottom, midX(c))
				if not inB[to] or (want and math.abs(midX(to) - midX(want.b)) > 0.5) then wrong[#wrong + 1] = N.name(c):sub(1, 20) .. " -> " .. nm(N, to) end
			end
		end
		check(#bottom > 0 and into > 0 and #wrong == 0, ("%s: Up from the footer into the list goes to the last row in view, the item nearest across (%d; %s)"):format(label .. L, into, table.concat(wrong, ", ")))
	end
	footCheck("bags opened")
	local before = {}
	for _, c in ipairs(foot) do before[c] = pad.go(c, "up") end
	moveToLast(n, M, pad, V)
	check((V.scroll:GetVerticalScroll() or 0) > 0, "(setup) moving down scrolled the list" .. L)
	footCheck("moved down to the last item")
	local moved = 0
	for _, c in ipairs(foot) do if before[c] and pad.go(c, "up") ~= before[c] then moved = moved + 1 end end
	check(moved > 0, "and not where it went when the bags opened (the row it was, now higher up)" .. L)
	-- the right stick: the list scrolled with nothing chosen anew
	V:SetScrollTagged(0, "you"); settle(M, 2)
	footCheck("scrolled back to the top with the right stick")
	-- down from the lowest tool row: the first row in view as it is now
	moveToLast(n, M, pad, V)
	local top = C:ListTopShown(V, C:Elements(V))
	local inT = rowSet(top)
	local rows = C:TopRows(V)
	local into, wrong = 0, {}
	for _, e in ipairs(rows[#rows] or {}) do
		local to = pad.go(e.b, "down")
		if type(to) == "table" and (to.rec or to.laneId) then
			into = into + 1
			if not inT[to] then wrong[#wrong + 1] = N.name(e.b):sub(1, 20) .. " -> " .. nm(N, to) end
		end
	end
	check(#top > 0 and into > 0 and #wrong == 0, ("moved down: Down from the lowest tool row goes to the first row in view now (%d; %s)"):format(into, table.concat(wrong, ", ")) .. L)
	-- the same function each time the bags are linked again (nothing for the game to read again)
	local into1
	for _, c in ipairs(foot) do local o = pad.links[c] and pad.links[c].up; if type(o) == "function" and C.intoFns[o] then into1 = c; break end end
	local f1 = into1 and pad.links[into1].up
	C:Link(V, true); settle(M, 3)
	local f2 = into1 and pad.links[into1] and pad.links[into1].up
	check(type(f1) == "function" and f1 == f2 and pad.isWrap(f1), "the footer's way up is decided when pressed, the same each time the bags are linked" .. L)
	S.check("the bags, scrolled to the bottom" .. L, N, V.frame, pad.current, V)
	check((n.errors or 0) == 0, "no errors" .. L)
end

------------------------------------------------------------------------
-- 2. Every window built like the bags: after moving down, no way into the list from outside it leads to a button
--    scrolled out of sight (inside the list, a press past what shows scrolls on, as it should)
------------------------------------------------------------------------
local function hiddenOutside(n, M, pad, N, V)
	local C = n.Controller
	C:Link(V, true); settle(M, 3)
	moveToLast(n, M, pad, V)
	local isEl = {}
	for _, e in ipairs(C:Elements(V)) do isEl[e.b] = true end
	local _, sb, _, sh = V.scroll:GetRect()
	local function hidden(b) local _, y = N.mid(b); return not (y and y > sb and y < sb + sh) end
	local bad = {}
	for _, s in ipairs(N.stops(V.frame)) do
		if s.b:IsVisible() and not isEl[s.b] then
			for _, d in ipairs({ "up", "down", "left", "right" }) do
				local to = pad.go(s.b, d)
				if type(to) == "table" and isEl[to] and hidden(to) then bad[#bad + 1] = N.name(s.b):sub(1, 20) .. " " .. d end
			end
		end
	end
	return bad, (V.scroll:GetVerticalScroll() or 0)
end
for _, view in ipairs({ "icons", "list" }) do
	local n, M, pad, N = boot({ skin = "modern", view = view, fixH = 360 })
	local bad, off = hiddenOutside(n, M, pad, N, n.Window.main)
	check(off > 0 and #bad == 0, ("the bags, %s: nothing outside the list leads to a button scrolled out of sight (%s)"):format(view, table.concat(bad, "; ")))
	if view == "list" then
		-- List view's headings, over the list: Down to its first row in view
		local V, C = n.Window.main, n.Controller
		local inT = rowSet(C:ListTopShown(V, C:Elements(V)))
		local rows = C:TopRows(V)
		local ok, k = true, 0
		for _, e in ipairs(rows[#rows] or {}) do
			local to = pad.go(e.b, "down")
			if type(to) == "table" and to.rec then k = k + 1; if not inT[to] then ok = false end end
		end
		check(k > 0 and ok, "List view: Down from its headings goes to the first row in view now (" .. k .. ")")
	end
	check((n.errors or 0) == 0, "the bags, " .. view .. ": no errors")
end
do
	local n, M, pad, N = boot({ skin = "classic", fixH = 360 })
	M.sizes[-1] = 24
	for s = 1, 24 do M.put(-1, s, item(100 + s)) end
	fill(M, { 5, 6 }, 200)
	M.fire("BANKFRAME_OPENED"); settle(M, 8)
	local B = n.Window.bank
	check(B and B.frame:IsShown(), "(setup) the bank open")
	local bad, off = hiddenOutside(n, M, pad, N, B)
	check(off > 0 and #bad == 0, "the bank: nothing outside the list leads to a button scrolled out of sight (" .. table.concat(bad, "; ") .. ")")
	check((n.errors or 0) == 0, "the bank: no errors")
end
for _, view in ipairs({ "icons", "list" }) do
	local items = {}
	for i = 1, 70 do items[#items + 1] = { bag = 0, slot = i, itemID = 3000 + i, count = 1, name = "Thing " .. i, quality = 1, link = "|Hitem:" .. (3000 + i) .. "|h[Thing " .. i .. "]|h" } end
	local CACHE = { ["Brannoc - Forever"] = { name = "Brannoc", realm = "Forever", class = "PRIEST", level = 20, items = items } }
	local n, M, pad, N = boot({ skin = "modern", view = view, fixH = 360 }, { cache = CACHE })
	local V = n.Window.main
	V.btnGlobal:GetScript("OnClick")(V.btnGlobal); settle(M, 6)
	local bad, off = hiddenOutside(n, M, pad, N, V)
	check(off > 0 and #bad == 0, ("Global Inventory, %s: nothing outside the list leads to a button scrolled out of sight (%s)"):format(view, table.concat(bad, "; ")))
	check((n.errors or 0) == 0, "Global Inventory, " .. view .. ": no errors")
end

------------------------------------------------------------------------
-- 3. A way round into the list: the far end of the same column as it shows now; none with Wrap Around off
------------------------------------------------------------------------
do
	-- (Modern, tabs on the left: the search row's small buttons have nothing under them to the footer but the list)
	local n, M, pad, N = boot({ skin = "modern", tabPosition = "left", fixH = 360 })
	local V, C = n.Window.main, n.Controller
	C:Link(V, true); settle(M, 3)
	moveToLast(n, M, pad, V)
	-- the tool rows' buttons whose Up goes round into the list
	local rows = C:TopRows(V)
	local rounds = {}
	for _, row in ipairs(rows) do
		for _, e in ipairs(row) do
			local o = pad.links[e.b] and pad.links[e.b].up
			if type(o) == "function" and C.intoFns[o] then rounds[#rounds + 1] = { b = e.b, fn = o } end
		end
	end
	check(#rounds > 0, "(setup) buttons whose Up goes round into the list (" .. #rounds .. ")")
	local _, sb, _, sh = V.scroll:GetRect()
	local ok = true
	for _, r in ipairs(rounds) do
		local to = r.fn()
		if type(to) == "table" and (to.rec or to.laneId) then
			local _, y = N.mid(to)
			if not (y > sb and y < sb + sh) then ok = false end
			local _, _, w = r.b:GetRect()
			local _, _, tw = to:GetRect()
			if math.abs(midX(to) - midX(r.b)) > math.max(w, tw) / 2 then ok = false end
		end
	end
	local landed = 0
	for _, r in ipairs(rounds) do local to = r.fn(); if type(to) == "table" and (to.rec or to.laneId) then landed = landed + 1 end end
	check(ok and landed > 0, "Up round from the top into the list: in view, on the button's own column (" .. landed .. " of " .. #rounds .. ")")
	if #rounds > 0 then
		n.db.ctlWrap = false
		check(rounds[1].fn() == nil, "Wrap Around at the Edges off: no way round (the press decided then)")
		n.db.ctlWrap = true
	end
	check((n.errors or 0) == 0, "ways round: no errors")
end

------------------------------------------------------------------------
-- 3b. A note's buttons in the list area (an empty Gear Sets tab's Create Gear Set; below the sets when there are some):
--     in view or not as the list is scrolled when pressed, not as it was when laid out
------------------------------------------------------------------------
do
	local n, M, pad, N = boot({ skin = "modern", tabPosition = "left", fixH = 330 })
	local V, C = n.Window.main, n.Controller
	C:Link(V, true); settle(M, 3)
	local fake = CreateFrame("Button", nil, V.scroll)
	local sh = V.scroll:GetHeight()
	V.ctlArea = { { b = fake, x = 0, y = 0, w = 20, h = 20, inView = true, area = true }, { b = fake, x = 0, y = sh + 100, w = 20, h = 20, inView = true, area = true } }
	V:SetScrollTagged(0, "you"); settle(M, 1)
	local a = C:AreaNow(V)
	check(a[1].inView == true and a[2].inView == false, "scrolled to the top: the first in view, the one far below not (as laid out it said both)")
	moveToLast(n, M, pad, V)
	local off = V.scroll:GetVerticalScroll() or 0
	V.ctlArea = { { b = fake, x = 0, y = 0, w = 20, h = 20, inView = true, area = true }, { b = fake, x = 0, y = off + 10, w = 20, h = 20, inView = false, area = true } }
	a = C:AreaNow(V)
	check(off > 20 and a[1].inView == false and a[2].inView == true, "scrolled down: the one at the top out of sight, the one now in view in it")
end

------------------------------------------------------------------------
-- 4. The test model: a link to a button scrolled out of sight is followed, as the game's Navigate does
------------------------------------------------------------------------
do
	local n, M, pad, N = boot({ skin = "modern", tabPosition = "left", fixH = 330 })
	local V, C = n.Window.main, n.Controller
	C:Link(V, true); settle(M, 3)
	moveToLast(n, M, pad, V)
	local first = C:FirstItem(V)
	local _, sb, _, sh = V.scroll:GetRect()
	local _, fy = N.mid(first)
	check(not (fy > sb and fy < sb + sh), "(setup) the first item scrolled out of sight")
	local stops = N.stops(V.frame)
	local foot
	for _, c in ipairs(footerButtons(n, V)) do local to = pad.go(c, "up"); if type(to) == "table" and to.rec then foot = c; break end end
	check(foot ~= nil, "(setup) a footer button whose Up goes into the list")
	if not foot then return end
	local saved = pad.links[foot] and pad.links[foot].up
	pad.links[foot] = pad.links[foot] or {}
	pad.links[foot].up = first
	local to, how = N.move(stops, foot, "up")
	check(to == first and how == "override", "a link to a button out of sight is followed (" .. nm(N, to) .. ", " .. tostring(how) .. ")")
	pad.links[foot].up = saved
end

------------------------------------------------------------------------
-- The version
------------------------------------------------------------------------
do
	local toc = io.open("BagSmith/BagSmith.toc"):read("*a")
	check(RELEASED_25 or toc:find("## Version: 2.5.0-beta34", 1, true) ~= nil, "the version: 2.5.0-beta34")   -- (by design since 2.5.0: RELEASED_25)
end
