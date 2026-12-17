-- ======== 2.7.2-beta1: sections take less room: shorter headers unless V sits over AH, and less padding ========
-- Shweep (17 Dec): "small patch, when vendor and ah prices are not shown in section headers, (turned off, or the coin is
-- shown due to space) can we reduce overall section height? how much could we give a player back?", then, with a
-- screenshot of his bags in Compact View at Icon Size 24 (a row of sections 70 tall for 24 of icons): "also can we
-- slightly reduce padding between sections?". Of what was put to him: "1. your suggestions 2. all views 3. whenever
-- values aren't stacked, no setting", and of the side gap, "go from 16 to 14".
-- Frames/ViewList.lua: View.LANE_SHORT, View.LaneHeight, View.SECTION_PAD, writeHeaderValues' answer, View:Layout's
-- laneH, View:Refresh's second pass, View:RefreshHeaderValues. Core/Fonts.lua: Fonts:LaneNeed.
--   1. The numbers.
--   2. A header is 20 unless the window's values are stacked, in every view and both looks.
--   3. The padding: under the icons, between Compact View's rows, side by side.
--   4. V over AH keeps 26, and the window follows when the format changes.
--   5. Text Size.
--   6. A refill in place whose values outgrow one line.
--   7. The build.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function deep(t) if type(t) ~= "table" then return t end local c = {}; for k, v in pairs(t) do c[k] = deep(v) end; return c end
local function idOf(link) return tonumber(tostring(link):match("item:(%d+)")) end
local PRICES = { [2589] = 25, [2592] = 60, [858] = 40, [4306] = 150, [7001] = 9000, [9401] = 10000, [9402] = 5000 }
local BAGS = {
	{ 0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 10, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 13 } },
	{ 0, 2, { id = 2592, name = "Wool Cloth", q = 1, count = 5, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 33 } },
	{ 0, 3, { id = 858, name = "Lesser Healing Potion", q = 1, count = 3, class = 0, subclass = 1, price = 5 } },
	{ 0, 4, { id = 5000, name = "Quest Thing", q = 1, count = 1, class = 12, subclass = 0, price = 0, quest = true } },
	{ 0, 5, { id = 7001, name = "Sturdy Boots", q = 2, count = 1, class = 4, subclass = 2, type = "Armor", sub = "Leather", price = 452, ilvl = 23, equip = "INVTYPE_FEET", bound = true } },
	{ 0, 6, { id = 9401, name = "Sword", q = 2, class = 2, subclass = 7, price = 500, equip = "INVTYPE_WEAPON", bind = 1, bound = true } },
	{ 0, 7, { id = 9402, name = "Axe", q = 2, class = 2, subclass = 0, price = 300, equip = "INVTYPE_WEAPON", bind = 2 } },
}
-- o: skin, layout ("list", "full", "split", "compact"), ah (false: no price addon), prof (more settings), w (width)
local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	package.loaded.layout = nil
	local M = require("mock")
	dofile("tests/layout.lua").install(M)   -- where frames stand (the mock alone has no layout)
	M.sizes[0] = 16
	for _, b in ipairs(BAGS) do M.put(b[1], b[2], deep(b[3])) end
	_G.BlackthornesTS_API, _G.TSM_API = nil, nil
	if o.ah == false then
		_G.Auctionator = nil
	else
		_G.Auctionator = { API = { v1 = {
			GetAuctionPriceByItemLink = function(_, link) return PRICES[idOf(link)] end,
			GetAuctionPriceByItemID = function(_, id) return PRICES[id] end,
			GetAuctionAgeByItemLink = function() return 1 end, GetAuctionAgeByItemID = function() return 1 end } } }
	end
	local layout = o.layout or "full"
	local p = { skin = o.skin or "modern", sizeMode = "fixed", fixW = o.w or 720, recentSection = false, mergeStacks = false, bankMerge = false, grp = "type" }
	p.view = layout == "list" and "list" or "icons"
	p.splitView = layout == "split"
	p.compactCategories = layout == "compact"
	for k, v in pairs(o.prof or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "9.9.9" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	n.Window:Show(); M.runTimers(); M.runTimers()
	local V = n.Window.main
	V.frame.IsMouseOver = function() return false end
	local layouts = 0
	local real = n.View.Layout
	n.View.Layout = function(self, ...) if self == V then layouts = layouts + 1 end return real(self, ...) end
	return n, M, V, function() return layouts end
end
-- the window's section headers, top to bottom then left to right
local function heads(n, V)
	local l = {}
	for _, h in pairs(n.Buttons.lanes[V.child] or {}) do if h:IsShown() and h.laneId then l[#l + 1] = h end end
	table.sort(l, function(a, b) if a.lastY ~= b.lastY then return a.lastY < b.lastY end return (a:GetLeft() or 0) < (b:GetLeft() or 0) end)
	return l
end
-- what a header shows of its values: "one", "stacked", "coin" or "none"
-- (by design since 2.7.2-beta2, Shweep: "build the values line under the name": and "under", the same words on a line
-- of their own under the name, hung from the header's bottom left)
local function shows(h)
	local one = h.sub:IsShown() and (h.sub.text or ""):find("^V: ") ~= nil
	local st = h.vAmt:IsShown() or h.vLabel:IsShown() or h.aAmt:IsShown() or h.aLabel:IsShown()
	local coin = h.valCoin ~= nil and h.valCoin:IsShown()
	if one and not st and h.sub:GetPoint(1) == "BOTTOMLEFT" then return "under" end
	return (st and "stacked") or (one and "one") or (coin and "coin") or "none"
end
local function allShow(n, V, kind) for _, h in ipairs(heads(n, V)) do if shows(h) ~= kind then return false, h.laneId .. "=" .. shows(h) end end return true end
local function allTall(n, V, want) for _, h in ipairs(heads(n, V)) do if h:GetHeight() ~= want then return false, h.laneId .. "=" .. tostring(h:GetHeight()) end end return #heads(n, V) > 0 end
-- the icons of a section, and how many rows of them
local function cellsOf(V, id) local t = {} for _, b in ipairs(V.used or {}) do if b.rec and b.inLane == id and b:IsShown() then t[#t + 1] = b end end return t end
-- (mock text is 6 wide a letter: one title's width stands in for a column with less room, as the 1.7.0-beta13 set does)
local function titleWidth(n, M, V, id, w)
	for _, h in ipairs(heads(n, V)) do
		if h.laneId == id then
			h.realW = h.realW or h.text.GetStringWidth
			h.text.GetStringWidth = w and function() return w end or h.realW
		end
	end
	n:RefreshViews(true); M.runTimers()
end

------------------------------------------------------------------------
-- 1. The numbers
------------------------------------------------------------------------
do
	local n = boot({ ah = false })
	local View = n.View
	check(View.C.LANE_H == 26 and View.LANE_SHORT == 20, "a header is 26 with V over AH, 20 without")
	check(View.LaneHeight(true) == 26 and View.LaneHeight(false) == 20 and View.LaneHeight(nil) == 20, "View.LaneHeight: 26 tall, 20 short, at 100% Text Size")
	-- whatever one line needs (a larger typeface than the game's 12, a Text Size past today's 150%): between 20 and 26
	local realNeed = n.Fonts.LaneNeed
	n.Fonts.LaneNeed = function() return 40 end
	check(View.LaneHeight(false) == 26, "a short header is never taller than a stacked one, whatever its text needs (" .. tostring(View.LaneHeight(false)) .. ")")
	n.Fonts.LaneNeed = function() return 5 end
	check(View.LaneHeight(false) == 20, "nor shorter than 20 (the Equip and Clear buttons are 18)")
	n.Fonts.LaneNeed = realNeed
	local P = View.SECTION_PAD
	check(P.air == 4 and P.under == 0 and P.rows == 4 and P.side == 14, ("the room around a section: 4 under its header, nothing more under its icons, 4 between Compact View's rows, 14 side by side (%s, %s, %s, %s)"):format(tostring(P.air), tostring(P.under), tostring(P.rows), tostring(P.side)))
	check(View.C.GAP == 6, "(the icons' own gap is 6, as it was: what is left under a section's last row)")
	local src = slurp("BagSmith/Frames/ViewList.lua")
	check(not src:find("LANE_H + 4 + 2 + 8", 1, true) and not src:find("COL_GAP, MIN_HALF_ICONS = 16, 4", 1, true) and not src:find("(cell + GAP) + 2\n", 1, true), "the old numbers are gone from the layout (26 + 4 + 2 + 8, 16, + 2)")
	check(src:find("h:SetSize(colW, laneH)", 1, true) and not src:find("h:SetSize(colW, LANE_H)", 1, true), "a header is set to the window's height, not to 26")
	check((n.errors or 0) == 0, "no errors")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 2. A header is 20 unless the window's values are stacked    3. The padding
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	for _, c in ipairs({
		{ tag = "Icons view, no price addon", o = { layout = "full", ah = false }, show = "one" },
		{ tag = "Icons view, a price addon, V and AH on one line", o = { layout = "full" }, show = "one" },
		{ tag = "Icons view, Show Section Values off", o = { layout = "full", prof = { sectionValues = false } }, show = "none" },
		{ tag = "Split View", o = { layout = "split" }, show = "one" },
		{ tag = "Compact View (the coin)", o = { layout = "compact", w = 440 }, show = "coin" },
		{ tag = "List view", o = { layout = "list" }, show = "one" },
		{ tag = "List view, values off", o = { layout = "list", prof = { sectionValues = false } }, show = "none" },
	}) do
		local T = skin .. ", " .. c.tag .. ": "
		c.o.skin = skin
		local n, M, V = boot(c.o)
		local H = heads(n, V)
		check(#H >= 4, T .. "(setup) sections showing (" .. #H .. ")")
		local ok, bad = allTall(n, V, 20)
		check(ok, T .. "every header is 20 tall" .. (bad and (" (" .. tostring(bad) .. ")") or ""))
		local okS, badS = allShow(n, V, c.show)
		check(okS, T .. "each shows its values as " .. c.show .. (badS and (" (" .. tostring(badS) .. ")") or ""))
		check(V.laneMode == nil and V.laneWant == nil, T .. "the window knows it: not tall, and nothing asks for it")   -- (by design since 2.7.2-beta2: a header's height is one of three, by name)
		local cell, gap, P = n.db.iconSize, n.View.C.GAP, n.View.SECTION_PAD
		local icons = c.o.layout ~= "list"
		if c.o.layout == "full" then
			-- one section under another: header, 4 of air, its rows of icons each with the gap, and nothing more
			for k = 1, #H - 1 do
				local cells = cellsOf(V, H[k].laneId)
				local across = math.max(1, math.floor((H[k]:GetWidth() + gap) / (cell + gap)))
				local rows = math.ceil(#cells / across)
				check(H[k + 1].lastY - H[k].lastY == 20 + 4 + rows * (cell + gap), T .. ("section %d is 20 + 4 + %d row(s) of icons with their gap, and the next begins (%d)"):format(k, rows, H[k + 1].lastY - H[k].lastY))
			end
			local last = H[#H]
			local rows = math.ceil(#cellsOf(V, last.laneId) / math.max(1, math.floor((last:GetWidth() + gap) / (cell + gap))))
			check(V.contentHeight == last.lastY + 20 + 4 + rows * (cell + gap), T .. "the list ends 6 under its last icons (it was 8)")
			-- the first row of icons sits 4 under its header
			local first = cellsOf(V, H[1].laneId)[1]
			check(first and math.abs((H[1]:GetBottom() - first:GetTop()) - 4) < 0.01, T .. "icons begin 4 under their header, as before")
		elseif c.o.layout == "split" then
			check(V.twoColumn == true and H[1].lastY == H[2].lastY, T .. "(setup) two sections side by side")
			check(math.abs((H[2]:GetLeft() - H[1]:GetRight()) - 14) < 0.01, T .. ("14 between the two columns (%s)"):format(tostring(H[2]:GetLeft() - H[1]:GetRight())))
			check(H[1]:GetWidth() == math.floor((V.planWidth - 14) / 2), T .. "each half is half the width less the 14")
			check(H[3].lastY - H[1].lastY == 20 + 4 + (cell + gap), T .. ("the second pair begins 6 under the first pair's icons (%d)"):format(H[3].lastY - H[1].lastY))
		elseif c.o.layout == "compact" then
			local row1 = {}
			for _, h in ipairs(H) do if h.lastY == H[1].lastY then row1[#row1 + 1] = h end end
			check(#row1 >= 2, T .. "(setup) sections sharing the first row (" .. #row1 .. ")")
			for k = 1, #row1 - 1 do
				check(math.abs((row1[k + 1]:GetLeft() - row1[k]:GetRight()) - 14) < 0.01, T .. ("14 between sections %d and %d of a row (%s)"):format(k, k + 1, tostring(row1[k + 1]:GetLeft() - row1[k]:GetRight())))
			end
			local nextRow
			for _, h in ipairs(H) do if h.lastY > H[1].lastY then nextRow = h; break end end
			check(nextRow ~= nil, T .. "(setup) a second row of sections")
			check(nextRow and nextRow.lastY - H[1].lastY == 20 + 4 + (cell + gap) + 4, T .. ("a row of sections with one row of icons is 20 + 4 + icons + 6, and 4 before the next (%s; it was 26 + 4 + icons + 8 + 8)"):format(tostring(nextRow and nextRow.lastY - H[1].lastY)))
		else
			-- List view: a header, then its rows, nothing between sections
			local rowH = math.max(n.db.rowHeight, n.Fonts:RowNeed())
			for k = 1, #H - 1 do
				local rows = #cellsOf(V, H[k].laneId)
				check(H[k + 1].lastY - H[k].lastY == 20 + rows * rowH, T .. ("section %d is 20 and its %d row(s) (%d)"):format(k, rows, H[k + 1].lastY - H[k].lastY))
			end
		end
		-- a collapsed section is its header alone
		local id = H[1].laneId
		V:ToggleLane(id); M.runTimers()
		local H2 = heads(n, V)
		local second
		for _, h in ipairs(H2) do if h.laneId ~= id and h.lastY > 0 then second = h; break end end
		if c.o.layout == "full" or c.o.layout == "list" then
			check(second and second.lastY == 20 + (icons and 4 or 0), T .. ("collapsed, a section is its 20 of header%s (%s)"):format(icons and " and the 4 under it" or "", tostring(second and second.lastY)))
		end
		check((n.errors or 0) == 0, T .. "no errors")
		_G.BagSmithDB = nil
	end
end

------------------------------------------------------------------------
-- 4. V over AH keeps 26, and the window follows when the format changes
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local T = skin .. ": "
	local n, M, V, layouts = boot({ skin = skin, layout = "split", prof = { splitGear = true } })
	check(allShow(n, V, "one") and allTall(n, V, 20), T .. "(setup) Split View with a price addon: one line, 20 tall")
	local H = heads(n, V)
	local target = H[1].laneId
	local pairsTall = function() local rows = {} for _, h in ipairs(heads(n, V)) do rows[h.lastY] = true end local k = 0 for _ in pairs(rows) do k = k + 1 end return k end
	local rowsOfHeaders = pairsTall()
	local shortContent = V.contentHeight
	-- a width of title where every header stacks, found rather than assumed
	-- (by design since 2.7.2-beta2, Shweep: "build the values line under the name": past the width that stacks, the
	-- values go on a line of their own under the name, in a header 34 tall; it was the coin, in 20. The coin's own
	-- checks are the 2.7.2-beta2 set's.)
	local stackedAt
	local underAt
	for w = 100, 400, 5 do
		titleWidth(n, M, V, target, w)
		if not stackedAt and allShow(n, V, "stacked") then stackedAt = w end
		if stackedAt and not underAt and allShow(n, V, "under") then underAt = w end
	end
	titleWidth(n, M, V, target, stackedAt)
	check(stackedAt ~= nil and underAt ~= nil and underAt > stackedAt, T .. ("(setup) a width where every header stacks V over AH, and a wider one where the values go under the name (%s, %s)"):format(tostring(stackedAt), tostring(underAt)))
	local ok, bad = allTall(n, V, 26)
	check(ok, T .. "stacked: every header is 26 tall" .. (bad and (" (" .. tostring(bad) .. ")") or ""))
	check(V.laneMode == "stacked" and V.laneWant == "stacked" and V.laneFormat == "stacked", T .. "the window knows: tall, for V over AH")
	check(V.contentHeight == shortContent + 6 * rowsOfHeaders, T .. ("the list is 6 taller for each row of headers (%d rows: %s, from %s)"):format(rowsOfHeaders, tostring(V.contentHeight), tostring(shortContent)))
	for _, h in ipairs(heads(n, V)) do
		-- two small lines inside the header: V hung 3 under its top, AH standing 3 over its bottom, 20 between for the two
		local vp, _, vy = h.vAmt:GetPoint(1)   -- (the mock answers what SetPoint was given: the point, x, y)
		local ap, _, ay = h.aAmt:GetPoint(1)
		check(vp == "TOPRIGHT" and vy == -3 and (not h.aAmt:IsShown() or (ap == "BOTTOMRIGHT" and ay == 3)) and h:GetHeight() - 6 >= 20,
			T .. "V hangs 3 under the header's top and AH stands 3 over its bottom, with room for both (" .. tostring(h.laneId) .. ")")
	end
	-- a layout that keeps its format is one pass; one that changes it is two, the second at the right height
	local before = layouts()
	n:RefreshViews(true); M.runTimers()
	check(layouts() == before + 1, T .. "laid out again with nothing changed: one pass (" .. (layouts() - before) .. ")")
	before = layouts()
	titleWidth(n, M, V, target, nil)
	check(allShow(n, V, "one") and allTall(n, V, 20) and V.laneMode == nil, T .. "room again: one line, and every header back to 20")
	check(layouts() == before + 2, T .. "that layout took two passes: the values' format is only known once the headers are placed (" .. (layouts() - before) .. ")")
	check(V.contentHeight == shortContent, T .. "and the list is as short as before (" .. tostring(V.contentHeight) .. ")")
	before = layouts()
	titleWidth(n, M, V, target, stackedAt)
	check(allShow(n, V, "stacked") and allTall(n, V, 26) and layouts() == before + 2, T .. "narrow again: stacked and 26, two passes")
	-- narrower still: the line under the name, and its own height (by design since 2.7.2-beta2; it was the coin, 20)
	titleWidth(n, M, V, target, underAt)
	check(allShow(n, V, "under") and allTall(n, V, 34) and V.laneMode == "under", T .. "narrower still, the values under the name: 34")
	-- never V over AH in a short header, whatever the order
	for _, w in ipairs({ stackedAt, false, underAt, stackedAt, underAt, false, stackedAt }) do
		titleWidth(n, M, V, target, w or nil)
		local fine = true
		for _, h in ipairs(heads(n, V)) do if shows(h) == "stacked" and h:GetHeight() ~= 26 then fine = false end end
		check(fine, T .. "after each change, a header showing V over AH is 26 tall")
	end
	-- Show Section Values off while stacked: short at once
	titleWidth(n, M, V, target, stackedAt)
	n:Set("sectionValues", false); M.runTimers()
	check(allShow(n, V, "none") and allTall(n, V, 20), T .. "Show Section Values turned off while stacked: nothing shown, 20")
	n:Set("sectionValues", true); M.runTimers()
	check(allShow(n, V, "stacked") and allTall(n, V, 26), T .. "and on again: stacked, 26")
	check((n.errors or 0) == 0, T .. "no errors")
	_G.BagSmithDB = nil
end
do
	-- Compact View never stacks: the coin, 20, even where the same window would stack without it
	local n, M, V = boot({ layout = "compact", w = 440 })
	titleWidth(n, M, V, heads(n, V)[1].laneId, 150)
	check(allShow(n, V, "coin") and allTall(n, V, 20) and V.laneWant == nil, "Compact View: the coin and 20, at any width")
	_G.BagSmithDB = nil
	-- the answer of the values' pass, straight
	local src = slurp("BagSmith/Frames/ViewList.lua")
	check(src:find('local names = { "single" }', 1, true) and src:find('names[#names + 1] = "stacked"', 1, true) and src:find('names[#names + 1] = "coin"', 1, true), "the values' pass names the format it chose")
	check(src:find("if cannot then chosen, name = formats[#formats], names[#names] end", 1, true), "with one line's room, V over AH gives way to the coin")   -- (by design since 2.7.2-beta2: the same rule, for either taller format)
end

------------------------------------------------------------------------
-- 5. Text Size
------------------------------------------------------------------------
for _, c in ipairs({ { 0.8, 20 }, { 1.0, 20 }, { 1.1, 21 }, { 1.25, 23 }, { 1.5, 26 } }) do
	local scale, want = c[1], c[2]
	local n, M, V = boot({ layout = "full", ah = false, prof = { textScale = scale } })
	local T = ("Text Size %d%%: "):format(scale * 100 + 0.5)
	check(n.Fonts:LaneNeed() == math.floor(12 * scale + 0.5) + 8, T .. "one line needs the title's size and 8 (" .. tostring(n.Fonts:LaneNeed()) .. ")")
	check(n.View.LaneHeight(false) == want, T .. "a short header is " .. want .. " (" .. tostring(n.View.LaneHeight(false)) .. ")")
	check(n.View.LaneHeight(true) == 26, T .. "a stacked one is 26, as every header was")
	local ok, bad = allTall(n, V, want)
	check(ok, T .. "and so they are drawn" .. (bad and (" (" .. tostring(bad) .. ")") or ""))
	check(want <= 26, T .. "never taller than before")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 6. A refill in place whose values outgrow one line
------------------------------------------------------------------------
do
	local n, M, V, layouts = boot({ layout = "split", prof = { splitGear = true } })
	local function setCount(bag, slot, count) M.bags[bag][slot].count = count end
	check(allShow(n, V, "one") and allTall(n, V, 20) and V.layoutSig ~= nil, "(setup) one line, 20, a layout remembered")
	-- an ordinary refill: a stack's count changes, nothing moves, the format stays
	local before, refills = layouts(), V.inPlaceRefills or 0
	setCount(0, 3, 2); n:Scan(); M.runTimers()
	check(layouts() == before and (V.inPlaceRefills or 0) == refills + 1, "a potion drunk: refilled in place as before, no layout")
	check(allShow(n, V, "one") and allTall(n, V, 20), "still one line, still 20")
	-- now the values outgrow one line (a title's width standing in for it, set without a layout)
	local id = heads(n, V)[1].laneId
	local function head() for _, h in ipairs(heads(n, V)) do if h.laneId == id then return h end end end
	local realW = head().text.GetStringWidth
	local function width(w) head().text.GetStringWidth = w and function() return w end or realW end
	local stackedAt
	for w = 100, 400, 5 do
		width(w); n:RefreshViews(true); M.runTimers()
		if allShow(n, V, "stacked") then stackedAt = w; break end
	end
	width(nil); n:RefreshViews(true); M.runTimers()
	check(stackedAt ~= nil and allShow(n, V, "one") and allTall(n, V, 20), "(setup) the width that stacks is known, and the window is back on one line (" .. tostring(stackedAt) .. ")")
	width(stackedAt)
	before, refills = layouts(), V.inPlaceRefills or 0
	setCount(0, 3, 1); n:Scan(); M.runTimers()
	check((V.inPlaceRefills or 0) == refills and layouts() >= before + 1, ("values that need a second line: not refilled in place, laid out in full (%d layout passes)"):format(layouts() - before))
	check(V.refillWhy == "headers" and n.View.REFILL_WHY.headers == "the section values need a second line now", "and /bs perf can say why (" .. tostring(V.refillWhy) .. ")")
	check(allShow(n, V, "stacked") and allTall(n, V, 26), "V over AH, in headers 26 tall")
	-- the other way: the values fit on one line again while the headers are tall: refilled in place, the headers wait
	width(nil)
	before, refills = layouts(), V.inPlaceRefills or 0
	setCount(0, 3, 3); n:Scan(); M.runTimers()
	check(layouts() == before and (V.inPlaceRefills or 0) == refills + 1, "values that fit one line again: refilled in place (a taller header holds one line)")
	check(allShow(n, V, "one") and allTall(n, V, 26), "one line, the headers still 26 until the next layout")
	n:RefreshViews(true); M.runTimers()
	check(allShow(n, V, "one") and allTall(n, V, 20), "the next layout: 20 again")
	-- straight at the function: with short headers it never writes V over AH, and says so
	width(stackedAt)
	local shown = V:Filtered()
	check(V.laneMode == nil and V:RefreshHeaderValues(shown) == true, "View:RefreshHeaderValues answers true when short headers need the second line")
	check(allShow(n, V, "coin"), "and leaves the coin on them meanwhile, never two lines in 20")
	width(nil)
	check((n.errors or 0) == 0, "no errors")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 7. The build
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("\n## Version: ([^\n\r]+)") or ""
	local major, minor, patch, beta = ver:match("^(%d+)%.(%d+)%.(%d+)%-?b?e?t?a?(%d*)$")
	major, minor, patch, beta = tonumber(major), tonumber(minor), tonumber(patch), tonumber(beta)
	local later = major and (major > 2 or (major == 2 and (minor > 7 or (minor == 7 and (patch > 2 or (patch == 2 and (beta == nil or beta >= 1)))))))
	check(later, "the version: 2.7.2-beta1 or later (" .. ver .. ")")
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = ("\n" .. log):match("\n## 2%.7%.2\n(.-)\n## 2%.7%.1\n") or ""
	check(sec ~= "", "the changelog has a 2.7.2 section, right above 2.7.1")
	local flat = sec:gsub("\n  ", " ")
	check(flat:find("Sections take up less room", 1, true) and flat:find("'Compact View'", 1, true), "it tells of the sections' room")
	check(flat:find("only while V sits above AH", 1, true) ~= nil, "and when a header keeps its height")
	local long, dash = false, false
	for line in (sec .. "\n"):gmatch("(.-)\n") do
		if #line > 116 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	check(not long and not dash, "no line over 116 characters, no dashes")
	check(not flat:find("'Settings", 1, true) and not flat:find("in a fight", 1, true) and not flat:find("add%-on") and not flat:find("pixel", 1, true), "the words players know, and no talk of pixels")
	-- (by design since 2.7.2-beta3, Shweep: "let's have a card now for this in what's new w/ everything in this patch":
	-- the patch has its card; none had been asked for until then)
	check(select(2, slurp("BagSmith/Frames/WhatsNew.lua"):gsub('v = "2%.7%.2"', "")) == 1, "one What's New entry for the patch")
	local settings = slurp("BagSmith/Frames/SettingsPanel.lua")
	check(not settings:find("LANE_SHORT", 1, true) and not settings:find("SECTION_PAD", 1, true), "no setting for it (Shweep: \"no setting\")")
end
