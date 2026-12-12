-- ======== 2.5.0-beta26: Split View, Left and Right along the line ========
-- Shweep after beta25 (12 Dec): "there is some oddity to how it decides where to move you to when in icons view > split
-- view where you don't always end up where you next expect to when going in any direction", then "option A": in Split
-- View, Left and Right go along the line across both columns, never up or down a row inside a column; a row's end with
-- nothing level beside it to the other column's nearest line; at the window's edge round within the list's own line
-- (or the tabs or drawer beside it); a section's name never a sideways stop from an item, nor an item from a name.
-- Up and Down as before; one column as before (reading order). Core/Controller.lua: C:Neighbours(els, { split }),
-- C:Link (the line rule's pick, the way round), C.IsName, C.SKIP_NAMES, C.SKIP_ITEMS, C.ConeHas.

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

------------------------------------------------------------------------
-- The notes and the version
------------------------------------------------------------------------
do
	local log = io.open("BagSmith/CHANGELOG.md"):read("*a")
	local sec = ("\n" .. log):match("\n## 2%.5%.0\n(.-)\n## ")
	local flat = sec:gsub("\n%s*", " ")
	check(flat:find("In Split View, Left and Right keep to the line you're on, across both columns, never up or down a row.", 1, true) ~= nil, "the notes: Split View's Left and Right")
	local toc = io.open("BagSmith/BagSmith.toc"):read("*a")
	check(toc:find("## Version: 2.5.0-beta26", 1, true) ~= nil, "the version: 2.5.0-beta26")
end
