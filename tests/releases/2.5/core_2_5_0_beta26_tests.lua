-- ======== 2.5.0-beta26: Split View, Left and Right along the line ========
-- Shweep after beta25 (12 Dec): "there is some oddity to how it decides where to move you to when in icons view > split
-- view where you don't always end up where you next expect to when going in any direction", then "option A": in Split
-- View, Left and Right go along the line across both columns, never up or down a row inside a column; a row's end with
-- nothing level beside it to the other column's nearest line; at the window's edge round within the list's own line
-- (or the tabs or drawer beside it); a section's name never a sideways stop from an item, nor an item from a name.
-- Up and Down as before; one column as before (reading order). Core/Controller.lua: C:Neighbours(els, { split }),
-- C:Link (the line rule's pick, the way round), C.IsName, C.SKIP_NAMES, C.SKIP_ITEMS, C.ConeHas.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local S = dofile("tests/navsweep.lua")
local settle = S.settle
local function item(id, name, class, subclass, typ, sub) return { id = id, name = name, q = 1, count = 1, stack = 20, class = class, subclass = subclass, type = typ, sub = sub, price = 1 } end
-- the tester's bags, near enough: a short Consumables beside a tall Trade Goods, then Recipes beside Quest
local BAG0, BAG1 = {}, {}
for i = 1, 2 do BAG0[#BAG0 + 1] = item(100 + i, "Food " .. i, 0, 5, "Consumable", "Food & Drink") end
for i = 1, 14 do BAG0[#BAG0 + 1] = item(200 + i, "Cloth " .. i, 7, 5, "Trade Goods", "Cloth") end
for i = 15, 24 do BAG1[#BAG1 + 1] = item(200 + i, "Cloth " .. i, 7, 5, "Trade Goods", "Cloth") end
for i = 1, 3 do BAG1[#BAG1 + 1] = item(300 + i, "Recipe " .. i, 9, 1, "Recipe", "Leatherworking") end
for i = 1, 3 do BAG1[#BAG1 + 1] = item(400 + i, "Quest " .. i, 12, 0, "Quest", "Quest") end
local function boot(p)
	local prof = { skin = "modern", splitView = true, tabPosition = "bottom", fixW = 700, fixH = 640 }
	for k, v in pairs(p or {}) do prof[k] = v end
	local n, M, pad, N = S.boot(prof, BAG0)
	for i, it in ipairs(BAG1) do M.put(1, i, it) end
	M.fire("BAG_UPDATE", 1); M.fire("BAG_UPDATE_DELAYED"); settle(M, 4)
	local V, C = n.Window.main, n.Controller
	n:RefreshViews(true); settle(M, 8); C:Link(V, true); settle(M, 3)
	return n, M, pad, N, V, C
end
local function nm(b) if b == nil then return "-" end if b == true then return "held" end if type(b) ~= "table" then return tostring(b) end if b.rec then return tostring(b.rec.name) end if b.laneId then return "[" .. tostring(b.laneId) .. "]" end return (b.GetName and b:GetName()) or "a button" end
local function mid(b) local l, bt, w, h = b:GetRect(); return l + w / 2, bt + h / 2, w, h end
local function onLine(a, b) local _, ay, _, ah = mid(a); local _, by, _, bh = mid(b); return math.abs(ay - by) <= math.max(ah, bh) / 2 end

for _, pos in ipairs({ "bottom", "left", "right" }) do
	local n, M, pad, N, V, C = boot({ tabPosition = pos })
	check(V.twoColumn, pos .. ": (setup) Split View, two columns")
	local els = C:Elements(V)
	local isEl, isItem = {}, {}
	for _, e in ipairs(els) do isEl[e.b] = true; isItem[e.b] = e.item and true or false end
	local ps = N.stops(V.frame)
	local function go(b, d) return (N.move(ps, b, d)) end
	local sideways, rowSkips, kinds, offTheList = 0, {}, {}, {}
	for _, e in ipairs(els) do
		for _, d in ipairs({ "left", "right" }) do
			local t = go(e.b, d)
			if t and t ~= "stay" and isEl[t] then
				sideways = sideways + 1
				-- never another row of its own column: the same line, or the other column
				local half = V.frame:GetLeft() + V.frame:GetWidth() / 2
				local x = mid(e.b)
				local tx = mid(t)
				local sameColumn = (x < half) == (tx < half)
				if sameColumn and not onLine(e.b, t) then rowSkips[#rowSkips + 1] = nm(e.b) .. " " .. d .. " to " .. nm(t) end
				if isItem[e.b] ~= isItem[t] then kinds[#kinds + 1] = nm(e.b) .. " " .. d .. " to " .. nm(t) end
			elseif t and t ~= "stay" and not isEl[t] then
				-- out of the list sideways: only to the tabs or drawer at that side, on the line (never round onto them)
				local x = mid(e.b)
				local tx = mid(t)
				if (d == "right" and tx < x) or (d == "left" and tx > x) then offTheList[#offTheList + 1] = nm(e.b) .. " " .. d .. " round to " .. nm(t) end
			end
		end
	end
	check(sideways > 20 and #rowSkips == 0, ("%s: Left and Right never up or down a row inside a column (%s)"):format(pos, table.concat(rowSkips, "; ")))
	check(#kinds == 0, ("%s: an item never sideways to a section's name, nor a name to an item (%s)"):format(pos, table.concat(kinds, "; ")))
	check(#offTheList == 0, ("%s: round within the list's own line, never out onto the tabs (%s)"):format(pos, table.concat(offTheList, "; ")))
	S.check("Split View, tabs " .. pos, N, V.frame, C:FirstItem(V), V)
	-- Up and Down as before: the same as with one column's rule
	local a, b = C:Elements(V), C:Elements(V)
	local withSplit, without = C:Neighbours(a, { split = true }), C:Neighbours(b)
	local same = true
	for _, e in ipairs(a) do
		local p, q = withSplit[e.b] or {}, without[e.b] or {}
		if p.UP ~= q.UP or p.DOWN ~= q.DOWN then same = false end
	end
	check(same, pos .. ": Up and Down as before")
end

-- the tester's own: in the bags above (tabs along the bottom)
do
	local n, M, pad, N, V, C = boot({})
	local byName = {}
	for _, e in ipairs(C:Elements(V)) do byName[nm(e.b)] = e.b end
	local ps = N.stops(V.frame)
	local function go(name, d) return (N.move(ps, byName[name], d)) end
	check(go("Food 2", "right") == byName["Cloth 1"] and go("Cloth 1", "left") == byName["Food 2"], "a row's end across to the other column on its line, and back")
	check(go("Cloth 15", "right") == byName["Food 1"], "the right column's row end, nothing further right: round along its line (" .. nm(go("Cloth 15", "right")) .. ")")
	check(go("Cloth 21", "right") == byName["Cloth 16"], "a line with nothing in the other column: round to its own row's start (" .. nm(go("Cloth 21", "right")) .. ")")
	check(go("Cloth 16", "left") == byName["Food 2"], "a row's start with nothing level beside it: across to the other column's nearest line (" .. nm(go("Cloth 16", "left")) .. ")")
	check(go("Quest 3", "right") == byName["Recipe 1"], "the last item: round along its line, not up to its section's name (" .. nm(go("Quest 3", "right")) .. ")")
	check(go("Food 1", "left") == byName["Cloth 15"], "the left column's first item: round along its line (" .. nm(go("Food 1", "left")) .. ")")
	check(go("[TradeGoods]", "right") == byName["[Consumables]"] and go("[Consumables]", "right") == byName["[TradeGoods]"], "a section's name sideways to the name beside it, round at the edge")
	check(go("Cloth 7", "down") == byName["[Quest]"] and go("[Quest]", "up") == byName["Cloth 7"], "Up and Down to names as before")
	-- the way round a function decided when pressed, as everywhere (C:WrapLink)
	local raw = pad.links[byName["Quest 3"]] and pad.links[byName["Quest 3"]].right
	check(pad.isWrap(raw), "the way round decided when pressed")
end

-- one column: as before (reading order)
do
	local n, M, pad, N = S.boot({ skin = "modern", tabPosition = "bottom" }, BAG0)
	local V, C = n.Window.main, n.Controller
	C:Link(V, true); settle(M, 3)
	check(not V.twoColumn, "(setup) one column")
	local els = C:Elements(V)
	local last
	local rowY
	for _, e in ipairs(els) do if e.item and (not rowY or e.y == rowY) then rowY = e.y; if not last or e.x > last.x then last = e end end end
	local nextRow
	for _, e in ipairs(els) do if e.y > rowY and (not nextRow or e.y < nextRow.y or (e.y == nextRow.y and e.x < nextRow.x)) then nextRow = e end end
	check(last and nextRow and pad.go(last.b, "right") == nextRow.b, "one column: a row's end on to the next row's first, as before")
end

-- the Currency Drawer open beside Split View: every row's end toward it goes in, and the column away from it goes across
for _, pos in ipairs({ "bottom", "right" }) do
	local n, M, pad, N, V, C = boot({ tabPosition = pos })
	local byName = {}
	for _, e in ipairs(C:Elements(V)) do byName[nm(e.b)] = e.b end
	local wallet = V.btnCurrency
	pad.select(V.frame, wallet); pad.click(wallet); settle(M, 6)
	local D = n.Drawer.frame
	check(D:IsShown(), pos .. ": (setup) the wallet opens the drawer")
	local isD = {}
	for _, st in ipairs(C:StopsIn(D)) do isD[st.b] = true end
	local ps = N.stops(V.frame, { D })
	local els = C:Elements(V)
	local side = n.Drawer.side
	local ends, endsIn, wrong = 0, 0, {}
	-- (by design since 2.5.0-beta27: a row's end with the section beside it that way goes across to it, not past it into
	-- the drawer; C:Neighbours' second answer)
	local _, bs = C:Neighbours(els, { split = true })
	local way = side:upper()
	for _, e in ipairs(els) do
		if C:AtRowEdge(els, e, side) then
			ends = ends + 1
			local to = N.move(ps, e.b, side)
			local across = bs[e.b] and bs[e.b][way]
			if (across and to == across) or (not across and isD[to]) then endsIn = endsIn + 1 else wrong[#wrong + 1] = nm(e.b) end
		end
	end
	check(ends > 0 and endsIn == ends, ("%s: in Split View, every row's end toward the drawer goes in, or across to the section beside it (%d of %d; %s)"):format(pos, endsIn, ends, table.concat(wrong, ", ")))
	local across = side == "right" and N.move(ps, byName["Food 2"], "right") or N.move(ps, byName["Cloth 1"], "left")
	check(across == (side == "right" and byName["Cloth 1"] or byName["Food 2"]), pos .. ": the column away from it still across, not into it (" .. nm(across) .. ")")
	check((n.errors or 0) == 0, pos .. ": the drawer in Split View: no errors")
end

-- the mirror: a tall Consumables beside a short Trade Goods (the left column the taller), so Right goes across too; and
-- across, the nearest line by the middles (then the nearer, then the list's order), in both shapes
local function bootWith(food, cloth)
	local prof = { skin = "modern", splitView = true, tabPosition = "bottom", fixW = 700, fixH = 640 }
	local all = {}
	for i = 1, food do all[#all + 1] = item(100 + i, "Food " .. i, 0, 5, "Consumable", "Food & Drink") end
	for i = 1, cloth do all[#all + 1] = item(200 + i, "Cloth " .. i, 7, 5, "Trade Goods", "Cloth") end
	for i = 1, 3 do all[#all + 1] = item(300 + i, "Recipe " .. i, 9, 1, "Recipe", "Leatherworking") end
	for i = 1, 3 do all[#all + 1] = item(400 + i, "Quest " .. i, 12, 0, "Quest", "Quest") end
	local B0, B1 = {}, {}   -- (the backpack's 16 slots, then the next bag)
	for i, it in ipairs(all) do if i <= 16 then B0[#B0 + 1] = it else B1[#B1 + 1] = it end end
	local n, M, pad, N = S.boot(prof, B0)
	for i, it in ipairs(B1) do M.put(1, i, it) end
	M.fire("BAG_UPDATE", 1); M.fire("BAG_UPDATE_DELAYED"); settle(M, 4)
	local V, C = n.Window.main, n.Controller
	n:RefreshViews(true); settle(M, 8); C:Link(V, true); settle(M, 3)
	return n, M, pad, N, V, C
end
for _, shape in ipairs({ { "the tester's", 2, 24, "LEFT" }, { "the mirror", 16, 2, "RIGHT" } }) do
	local label, food, cloth, way = shape[1], shape[2], shape[3], shape[4]
	local n, M, pad, N, V, C = bootWith(food, cloth)
	check(V.twoColumn, label .. ": (setup) Split View")
	local els = C:Elements(V)
	local items = 0
	for _, e in ipairs(els) do if e.item then items = items + 1 end end
	check(items == food + cloth + 6, ("%s: (setup) every item shown (%d)"):format(label, items))
	local want = C:Neighbours(els, { split = true })
	local half = V.frame:GetLeft() + V.frame:GetWidth() / 2
	local isItem, isEl = {}, {}
	for _, e in ipairs(els) do isItem[e.b] = e.item and true or false; isEl[e.b] = true end
	local function col(b) return (mid(b)) < half end
	-- (by design since 2.5.0-beta27) the section beside it first: its name level with the other's
	local nameY = {}
	for _, e in ipairs(els) do if not e.item and e.b.laneId ~= nil then local _, y = mid(e.b); nameY[e.b.laneId] = y end end
	local function rowOf(b) return nameY[b.inLane ~= nil and b.inLane or b.laneId] end
	local function sameRow(a, b) local ya, yb = rowOf(a), rowOf(b); return ya and yb and math.abs(ya - yb) <= 1 end
	local count, bad = { RIGHT = 0, LEFT = 0 }, {}
	for _, e in ipairs(els) do
		for _, d in ipairs({ "RIGHT", "LEFT" }) do
			local t = want[e.b] and want[e.b][d]
			if t and isEl[t] and col(t) ~= col(e.b) and not onLine(e.b, t) then
				count[d] = count[d] + 1
				local ex, ey = mid(e.b)
				local tx, ty = mid(t)
				local besideIt = false
				for _, o in ipairs(els) do
					local ox = mid(o.b)
					if o.b ~= e.b and col(o.b) == col(t) and isItem[o.b] == isItem[e.b] and ((d == "RIGHT" and ox > ex + 1) or (d == "LEFT" and ox < ex - 1)) and sameRow(o.b, e.b) then besideIt = true end
				end
				local function pool(o, ox) return o.b ~= e.b and col(o.b) == col(t) and isItem[o.b] == isItem[e.b] and ((d == "RIGHT" and ox > ex + 1) or (d == "LEFT" and ox < ex - 1)) and (not besideIt or sameRow(o.b, e.b)) end
				local minDy
				for _, o in ipairs(els) do
					local ox, oy = mid(o.b)
					if pool(o, ox) then
						local dy = math.abs(oy - ey)
						if not minDy or dy < minDy then minDy = dy end
					end
				end
				local minDx
				for _, o in ipairs(els) do
					local ox, oy = mid(o.b)
					if pool(o, ox) and math.abs(math.abs(oy - ey) - minDy) <= 0.5 then
						local dx = math.abs(ox - ex)
						if not minDx or dx < minDx then minDx = dx end
					end
				end
				if math.abs(math.abs(ty - ey) - minDy) > 0.5 or math.abs(math.abs(tx - ex) - minDx) > 0.5 then bad[#bad + 1] = nm(e.b) .. " " .. d .. " to " .. nm(t) end
			end
		end
	end
	-- (the taller column's rows below the shorter one go across: Left in the tester's, Right in the mirror)
	check(count[way] > 0, ("%s: %s goes across to another line (%d times)"):format(label, way == "LEFT" and "Left" or "Right", count[way]))
	check(#bad == 0, label .. ": across, the section beside it first (since beta27), then the nearest line by the middles, then the nearer (" .. table.concat(bad, "; ") .. ")")
	if label == "the mirror" then
		-- a left row's end below the short right section, Right: across to the right column, as the game would press it
		local ps = N.stops(V.frame)
		local byName = {}
		for _, e in ipairs(els) do byName[nm(e.b)] = e.b end
		local from
		for _, e in ipairs(els) do
			if e.item and col(e.b) and not (want[e.b] and want[e.b].RIGHT and col(want[e.b].RIGHT)) then
				local t = want[e.b] and want[e.b].RIGHT
				if t and not onLine(e.b, t) then from = e.b; break end
			end
		end
		local got = from and N.move(ps, from, "right")
		check(from and got and got ~= "stay" and isEl[got] and not col(got) and isItem[got], "the mirror: " .. nm(from) .. " Right across to the right column (" .. nm(got) .. ")")
		-- the last Food row (two rows below Trade Goods' only row, just above Quest's): Right to Trade Goods, the section
		-- beside it, though Quest's line below is nearer (by design since 2.5.0-beta27: beta26 took Quest's)
		local last
		for _, e in ipairs(els) do if e.item and col(e.b) and nm(e.b):find("^Food") and (not last or e.y > last.y or (e.y == last.y and e.x > last.x)) then last = e end end
		local lt = last and want[last.b] and want[last.b].RIGHT
		check(lt and nm(lt):find("^Cloth"), "the mirror: the last Food row's end Right to Trade Goods, the section beside it, not Quest's line below (" .. nm(lt) .. ")")
	end
	check((n.errors or 0) == 0, label .. ": no errors")
end

-- the line rule's pick at a row's end, kept to one kind (a section's name level with an item: never in the shapes
-- above, Split View pairs its sections; a name of another height could be)
do
	local n, M, pad, N, V, C = boot({})
	local byName = {}
	for _, e in ipairs(C:Elements(V)) do byName[nm(e.b)] = e.b end
	local fromItem, toName = byName["Cloth 15"], byName["[Quest]"]
	local fromName, toItem = byName["[TradeGoods]"], byName["Cloth 1"]
	local real, asked = C.LineFrom, {}
	C.LineFrom = function(self, view, b, d)
		if d == "RIGHT" and b == fromItem then asked.item = true; return toName end
		if d == "RIGHT" and b == fromName then asked.name = true; return toItem end
		return real(self, view, b, d)
	end
	C:Link(V, true); settle(M, 3)
	C.LineFrom = real
	check(asked.item and asked.name, "(setup) the line rule asked at both row ends")
	local a, b = pad.links[fromItem] and pad.links[fromItem].right, pad.links[fromName] and pad.links[fromName].right
	check(a ~= toName, "from an item, the line rule's section name not taken")
	check(b ~= toItem, "from a section's name, the line rule's item not taken")
	C:Link(V, true); settle(M, 3)
end

-- the skips themselves: on the line by half the taller's height; from an item no name, from a name no item
do
	local n, M, pad, N, V, C = boot({})
	local function itemStop(x, y) return { b = { inLane = "A", rec = {} }, x = x, y = y, w = 37, h = 37 } end
	local function nameStop(x, y) return { b = { laneId = "B" }, x = x, y = y, w = 200, h = 20 } end
	local s = itemStop(300, 100)
	check(not C.SKIP_NAMES(itemStop(10, 110), s) and not C.SKIP_ITEMS(nameStop(0, 112), nameStop(300, 112)), "an item from an item, a name from a name, on the line: kept")
	check(C.SKIP_NAMES(nameStop(0, 105), s), "from an item, a name on its line: left out")
	check(C.SKIP_ITEMS(itemStop(10, 100), nameStop(300, 108)), "from a name, an item on its line: left out")
	check(not C.SKIP_NAMES(itemStop(10, 115), s) and C.SKIP_NAMES(itemStop(10, 120), s), "on the line: within half the taller's height (17 off kept, 20 off left out)")
	-- the far end of the line, and what's that way, both with the skip
	check(C:WrapTarget(s, "RIGHT", { s, itemStop(10, 100), nameStop(-200, 105) }, C.SKIP_NAMES) ~= nil and C:WrapTarget(s, "RIGHT", { s, itemStop(10, 100), nameStop(-200, 105) }, C.SKIP_NAMES).inLane == "A", "round from an item: the far item, not a name further along the line")
	check(not C.ConeHas(s, "RIGHT", { s, nameStop(400, 105) }, C.SKIP_NAMES) and C.ConeHas(s, "RIGHT", { s, itemStop(400, 100) }, C.SKIP_NAMES), "that way: a name doesn't count from an item, an item does")
	-- a way round made again with another skip is a new one (Split View turned on or off, the same far end)
	local from, to = V.btnCurrency, V.btnGlobal
	local f1 = C:WrapLink(from, "RIGHT", to, V.frame, nil)
	local f2 = C:WrapLink(from, "RIGHT", to, V.frame, C.SKIP_NAMES)
	check(f1 ~= f2 and C:WrapLink(from, "RIGHT", to, V.frame, C.SKIP_NAMES) == f2, "a way round kept while its skip is the same, made again when it changes")
end

------------------------------------------------------------------------
-- The notes and the version
------------------------------------------------------------------------
do
	local log = io.open("BagSmith/CHANGELOG.md"):read("*a")
	local sec = ("\n" .. log):match("\n## 2%.5%.0\n(.-)\n## ")
	local flat = sec:gsub("\n%s*", " ")
	check(RELEASED_25 or flat:find("In Split View, Left and Right keep to the line you're on, across both columns, never up or down a row.", 1, true) ~= nil, "the notes: Split View's Left and Right")   -- (by design since 2.5.0: RELEASED_25)
	local toc = io.open("BagSmith/BagSmith.toc"):read("*a")
	check(RELEASED_25 or (tonumber(toc:match("## Version: 2%.5%.0%-beta(%d+)")) or 0) >= 26, "the version: 2.5.0-beta26 (or a later beta)")   -- (by design since 2.5.0-beta27: on to the next beta)   -- (by design since 2.5.0: RELEASED_25)
end
