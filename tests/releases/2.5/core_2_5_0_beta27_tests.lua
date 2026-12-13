-- ======== 2.5.0-beta27: Split View, the section beside it before the tabs ========
-- Shweep on beta26 (12 Dec, a screenshot: Split View, tabs on the left folded to their handle, the choice on the first
-- item of Consumables: Other's second row, Bandages beside it with one item): "going from the item selected or one below
-- it goes all the way to the handle, in this situation it would feel better if it went to the bandage in the section
-- beside it, can we do that and still not break anything else?" Since beta23 a row's end toward the tabs (or the
-- drawer) went out to them, the far column's too, past the column between. Now, in Split View, a row's end with the
-- section beside it that way (the other column's section in the same row of sections) goes across to it; the column
-- nearest the tabs, and a section with none beside it, still go out. And across, the section beside it comes before a
-- nearer line in the next row of sections. Core/Controller.lua: C:Neighbours (across, its second answer), C:Link.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local S = dofile("tests/navsweep.lua")
local settle = S.settle
local function item(id, name, class, subclass, typ, sub) return { id = id, name = name, q = 1, count = 1, stack = 20, class = class, subclass = subclass, type = typ, sub = sub, price = 1 } end
local function shape(food, cloth, misc)
	local all = {}
	for i = 1, food do all[#all + 1] = item(100 + i, "Food " .. i, 0, 5, "Consumable", "Food & Drink") end
	for i = 1, cloth do all[#all + 1] = item(200 + i, "Cloth " .. i, 7, 5, "Trade Goods", "Cloth") end
	for i = 1, 3 do all[#all + 1] = item(300 + i, "Recipe " .. i, 9, 1, "Recipe", "Leatherworking") end
	for i = 1, 3 do all[#all + 1] = item(400 + i, "Quest " .. i, 12, 0, "Quest", "Quest") end
	for i = 1, misc or 0 do all[#all + 1] = item(500 + i, "Misc " .. i, 15, 0, "Miscellaneous", "Junk") end
	local B0, B1 = {}, {}   -- (the backpack's 16 slots, then the next bag's)
	for i, it in ipairs(all) do if i <= 16 then B0[#B0 + 1] = it else B1[#B1 + 1] = it end end
	return B0, B1
end
local function boot(food, cloth, misc, p)
	local prof = { skin = "modern", splitView = true, tabPosition = "left", fixW = 700, fixH = 640 }
	for k, v in pairs(p or {}) do prof[k] = v end
	local B0, B1 = shape(food, cloth, misc)
	local n, M, pad, N = S.boot(prof, B0)
	for i, it in ipairs(B1) do M.put(1, i, it) end
	M.fire("BAG_UPDATE", 1); M.fire("BAG_UPDATE_DELAYED"); settle(M, 4)
	local V, C = n.Window.main, n.Controller
	n:RefreshViews(true); settle(M, 8); C:Link(V, true); settle(M, 3)
	local byName = {}
	for _, e in ipairs(C:Elements(V)) do byName[e.b.rec and e.b.rec.name or ("[" .. tostring(e.b.laneId) .. "]")] = e.b end
	return n, M, pad, N, V, C, byName
end
local function nm(b)
	if b == nil then return "-" end
	if b == true then return "held" end
	if type(b) == "function" then return "a way round" end
	if type(b) ~= "table" then return tostring(b) end
	if b.rec then return tostring(b.rec.name) end
	if b.laneId then return "[" .. tostring(b.laneId) .. "]" end
	local name = b.GetName and b:GetName()
	return type(name) == "string" and name or "a button"
end
local function mid(b) local l, bt, w, h = b:GetRect(); return l + w / 2, bt + h / 2, w, h end
local function isList(b) return type(b) == "table" and (b.rec ~= nil or b.laneId ~= nil) end
-- each row's first item (or last), in a section by its items' names
local function rowEnds(C, V, prefix, side)
	local els = C:Elements(V)
	local out = {}
	for _, e in ipairs(els) do
		if e.item and e.b.rec.name:find("^" .. prefix) and C:AtRowEdge(els, e, side) then out[#out + 1] = e.b end
	end
	table.sort(out, function(a, b) local _, ay = mid(a); local _, by = mid(b); return ay > by end)
	return out
end
local function isOut(V, b)
	if b == V.tabHandle then return true end
	for _, t in ipairs(V.tabButtons or {}) do if t == b then return true end end
	return false
end

------------------------------------------------------------------------
-- 1. The tester's case: a one-item section beside a three-row one, the next row of sections close below; tabs on the
-- left (open, then folded to the handle)
------------------------------------------------------------------------
for _, fold in ipairs({ false, true }) do
	local label = fold and "tabs folded to the handle" or "tabs on the left"
	local n, M, pad, N, V, C, byName = boot(1, 15, 0, fold and { tabsCollapsible = true } or nil)   -- (folding needs Collapsible Tabs on: beta28's set found the fold never happened)
	if fold then V:ToggleTabsFold(); settle(M, 4); C:Link(V, true); settle(M, 2) end
	if fold then local _, h = C:EdgePieces(V); check(h ~= nil, label .. ": (setup) folded, the handle there") end
	check(V.twoColumn, label .. ": (setup) Split View")
	local food, recipe = byName["Food 1"], byName["Recipe 1"]
	local starts = rowEnds(C, V, "Cloth", "left")
	check(#starts >= 2, ("%s: (setup) Trade Goods' rows below the first start with nothing left of them (%d)"):format(label, #starts - 1))
	-- the last row's start: Recipes' line below is nearer than Consumables' above; the section beside it still wins
	local last = starts[#starts]
	local _, ly = mid(last)
	local _, fy = mid(food)
	local _, ry = mid(recipe)
	check(math.abs(ry - ly) < math.abs(fy - ly), ("%s: (setup) Recipes' line nearer the last row (%d) than Consumables' (%d)"):format(label, math.abs(ry - ly), math.abs(fy - ly)))
	local ps = N.stops(V.frame)
	local bad = {}
	for i = 2, #starts do
		local to = N.move(ps, starts[i], "left")
		if to ~= food then bad[#bad + 1] = nm(starts[i]) .. " to " .. nm(to) end
	end
	check(#bad == 0, label .. ": Trade Goods' rows go Left to Consumables, the section beside them, not out to the " .. (fold and "handle" or "tabs") .. " (" .. table.concat(bad, "; ") .. ")")
	check(pad.go(starts[#starts], "left") == food, label .. ": the same link the game is given (" .. nm(pad.go(starts[#starts], "left")) .. ")")
	-- the column nearest the tabs still goes out to them
	check(isOut(V, N.move(ps, food, "left")) and isOut(V, N.move(ps, recipe, "left")), label .. ": the left column's rows still go Left out to the " .. (fold and "handle" or "tabs") .. " (" .. nm(N.move(ps, food, "left")) .. ", " .. nm(N.move(ps, recipe, "left")) .. ")")
	check(N.move(ps, food, "right") == byName["Cloth 1"], label .. ": and Right from Consumables across to Trade Goods' first row, as before")
	S.check("Split View, " .. label, N, V.frame, C:FirstItem(V), V)
	check((n.errors or 0) == 0, label .. ": no errors")
end

------------------------------------------------------------------------
-- 2. Tabs on the right: the mirror (the left column the taller), so Right goes across to the section beside it
------------------------------------------------------------------------
do
	local n, M, pad, N, V, C, byName = boot(16, 2, 0, { tabPosition = "right" })
	check(V.twoColumn, "tabs on the right: (setup) Split View")
	local ends = rowEnds(C, V, "Food", "right")
	check(#ends >= 2, ("tabs on the right: (setup) Consumables' rows below the first end with nothing right of them (%d)"):format(#ends - 1))
	local ps = N.stops(V.frame)
	local bad = {}
	for i = 2, #ends do
		local to = N.move(ps, ends[i], "right")
		if not (isList(to) and to.rec and to.rec.name:find("^Cloth")) then bad[#bad + 1] = nm(ends[i]) .. " to " .. nm(to) end
	end
	check(#bad == 0, "tabs on the right: Consumables' rows go Right to Trade Goods, the section beside them, not out to the tabs (" .. table.concat(bad, "; ") .. ")")
	local clothEnd = rowEnds(C, V, "Cloth", "right")[1]
	check(clothEnd and isOut(V, N.move(ps, clothEnd, "right")), "tabs on the right: the right column's row end still goes out to the tabs (" .. nm(clothEnd and N.move(ps, clothEnd, "right")) .. ")")
	S.check("Split View, tabs on the right", N, V.frame, C:FirstItem(V), V)
	check((n.errors or 0) == 0, "tabs on the right: no errors")
end

------------------------------------------------------------------------
-- 3. A section with none beside it (the last, alone in its row of sections): still out to the tabs at its side, never
-- up to an earlier row of sections
------------------------------------------------------------------------
for _, pos in ipairs({ "left", "right" }) do
	local n, M, pad, N, V, C, byName = boot(2, 6, 9, { tabPosition = pos })
	local lone = byName["[Other]"]
	local _, oy = mid(lone)
	local alone = true
	for _, e in ipairs(C:Elements(V)) do if not e.item and e.b ~= lone then local _, y = mid(e.b); if math.abs(y - oy) <= 1 then alone = false end end end
	check(lone and alone, pos .. ": (setup) a fifth section, alone in its row")
	local ps = N.stops(V.frame)
	local ends = rowEnds(C, V, "Misc", pos)
	local bad = {}
	for _, b in ipairs(ends) do local to = N.move(ps, b, pos); if not isOut(V, to) then bad[#bad + 1] = nm(b) .. " to " .. nm(to) end end
	check(#ends >= 2 and #bad == 0, ("%s: its rows' ends go out to the tabs (%d rows; %s)"):format(pos, #ends, table.concat(bad, "; ")))
	check((n.errors or 0) == 0, pos .. ": the lone section: no errors")
end

------------------------------------------------------------------------
-- 4. The Currency Drawer beside it: the same (the far column across, not past it into the drawer)
------------------------------------------------------------------------
do
	local n, M, pad, N, V, C, byName = boot(1, 15, 0, { tabPosition = "bottom" })
	pad.select(V.frame, V.btnCurrency); pad.click(V.btnCurrency); settle(M, 6)
	local D = n.Drawer.frame
	check(D:IsShown(), "the drawer: (setup) the wallet opens it")
	local side = n.Drawer.side
	local isD = {}
	for _, st in ipairs(C:StopsIn(D)) do isD[st.b] = true end
	local ps = N.stops(V.frame, { D })
	if side == "left" then
		local starts = rowEnds(C, V, "Cloth", "left")
		local to = N.move(ps, starts[#starts], "left")
		check(to == byName["Food 1"], "the drawer on the left: Trade Goods' last row goes Left to Consumables, not into the drawer (" .. nm(to) .. ")")
		check(isD[N.move(ps, byName["Food 1"], "left")], "and Consumables' row into the drawer, as before")
	else
		local ends = rowEnds(C, V, "Cloth", "right")
		check(isD[N.move(ps, ends[1], "right")], "the drawer on the right: Trade Goods' row ends into the drawer, as before")
	end
	check((n.errors or 0) == 0, "the drawer: no errors")
end

------------------------------------------------------------------------
-- 5. Across, the section beside it before a nearer line elsewhere (C:Neighbours alone)
------------------------------------------------------------------------
do
	local n, M, pad, N, V, C, byName = boot(1, 15, 0, { tabPosition = "bottom" })
	local els = C:Elements(V)
	local want, beside = C:Neighbours(els, { split = true })
	local last = rowEnds(C, V, "Cloth", "left")
	last = last[#last]
	check(want[last].LEFT == byName["Food 1"], "across: the section beside it (Consumables), not Recipes' nearer line (" .. nm(want[last].LEFT) .. ")")
	check(beside[last] and beside[last].LEFT == byName["Food 1"], "across: told apart as the section beside it")
	check(not (beside[byName["Food 1"]] and beside[byName["Food 1"]].LEFT), "nothing across from the left column's Left")
	-- one column: no such answer
	local _, none = C:Neighbours(els, { split = false })
	check(next(none) == nil, "one column: nothing across")
end

------------------------------------------------------------------------
-- The notes and the version
------------------------------------------------------------------------
do
	local log = io.open("BagSmith/CHANGELOG.md"):read("*a")
	local sec = ("\n" .. log):match("\n## 2%.5%.0\n(.-)\n## ")
	local flat = sec:gsub("\n%s*", " ")
	check(RELEASED_25 or flat:find("At the end of a row they go to the section beside it first, before your tabs or the Currency Drawer.", 1, true) ~= nil, "the notes: the section beside it first")   -- (by design since 2.5.0: RELEASED_25)
	local toc = io.open("BagSmith/BagSmith.toc"):read("*a")
	check(RELEASED_25 or (tonumber(toc:match("## Version: 2%.5%.0%-beta(%d+)")) or 0) >= 27, "the version: 2.5.0-beta27 (or a later beta)")   -- (by design since 2.5.0-beta28: on to the next beta)   -- (by design since 2.5.0: RELEASED_25)
end
