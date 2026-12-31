-- ======== 2.7.2-beta2: with no room beside its name, a section's values get a line of their own under it ========
-- Shweep on 2.7.2-beta1: "looks great, but showing section values does nothing now other than show the coin, can it
-- increase the section header height when turned on if not set to compact for icon view? ... also the info tooltip prob
-- needs to help players understand they only get a coin in compact view (icons view)", then "build the values line
-- under the name, help text is good".
-- Frames/ViewList.lua: the "under" format of writeHeaderValues, View.LANE_LINE, View.LaneHeight's three heights,
-- View.LaneRowUp, View:Layout's first row, View:Refresh's second pass (self.laneMode), View:RefreshHeaderValues.
-- Core/Fonts.lua: Fonts:LaneLineNeed. Frames/SettingsPanel.lua: the help of 'Show Section Values'.
--   1. The numbers.
--   2. Each view at the widths players use, both looks.
--   3. The four formats, every change between them, and the header's height for each.
--   4. The header's first row over that line: the arrow, the icon, the name, a note.
--   5. Text Size.
--   6. A refill in place: values that come to need the line, and values that no longer do.
--   7. The help of 'Show Section Values'.
--   8. The build.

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
-- what a header shows of its values, every piece told: "one" (beside the name), "under" (a line of their own under it),
-- "stacked", "coin", "none"; two of them at once is "mixed"
local function shows(h)
	local words = h.sub:IsShown() and (h.sub.text or ""):find("^V: ") ~= nil
	local low = words and h.sub:GetPoint(1) == "BOTTOMLEFT"
	local st = h.vAmt:IsShown() or h.vLabel:IsShown() or h.aAmt:IsShown() or h.aLabel:IsShown()
	local coin = h.valCoin ~= nil and h.valCoin:IsShown()
	local k = (words and 1 or 0) + (st and 1 or 0) + (coin and 1 or 0)
	if k > 1 then return "mixed" end
	return (low and "under") or (words and "one") or (st and "stacked") or (coin and "coin") or "none"
end
local function allShow(n, V, kind)
	local hs, got = heads(n, V), {}
	for _, h in ipairs(hs) do if shows(h) ~= kind then got[#got + 1] = h.laneId .. "=" .. shows(h) end end
	return #hs >= 4 and #got == 0, table.concat(got, ", ")
end
local function allTall(n, V, want)
	local hs, got = heads(n, V), {}
	for _, h in ipairs(hs) do if h:GetHeight() ~= want then got[#got + 1] = h.laneId .. "=" .. tostring(h:GetHeight()) end end
	return #hs >= 4 and #got == 0, table.concat(got, ", ")
end
local function cellsOf(V, id) local t = {} for _, b in ipairs(V.used or {}) do if b.rec and b.inLane == id and b:IsShown() then t[#t + 1] = b end end return t end
local function head(n, V, id) for _, h in ipairs(heads(n, V)) do if h.laneId == id then return h end end end
-- (mock text is 6 wide a letter: one name's width stands in for a column with less room beside the name, and one
-- values line's width for a column too narrow for even that line)
local function widths(n, M, V, id, title, line, quiet)
	local h = head(n, V, id)
	h.realW = h.realW or h.text.GetStringWidth
	h.realSub = h.realSub or h.sub.GetStringWidth
	h.text.GetStringWidth = title and function() return title end or h.realW
	h.sub.GetStringWidth = line and function() return line end or h.realSub
	if not quiet then n:RefreshViews(true); M.runTimers() end
end
-- where a region was put (the mock answers what SetPoint was given)
local function pt(r) local a, b, c = r:GetPoint(1); return tostring(a) .. "," .. tostring(b) .. "," .. tostring(c) end
local function rowsOfHeads(n, V) local rows, k = {}, 0 for _, h in ipairs(heads(n, V)) do if not rows[h.lastY] then rows[h.lastY] = true; k = k + 1 end end return k end
local TALL = { one = 20, stacked = 26, under = 34, coin = 20, none = 20 }
local MODE = { stacked = "stacked", under = "under" }

------------------------------------------------------------------------
-- 1. The numbers
------------------------------------------------------------------------
do
	local n = boot({ ah = false })
	local View, Fonts = n.View, n.Fonts
	check(View.LANE_LINE == 14 and View.LANE_SHORT == 20 and View.C.LANE_H == 26, "a line of values under the name is 14, on a header of 20; V over AH is 26")
	check(View.LaneHeight(nil) == 20 and View.LaneHeight("stacked") == 26 and View.LaneHeight("under") == 34, ("View.LaneHeight: 20, 26 stacked, 34 with the line under the name (%s, %s, %s)"):format(tostring(View.LaneHeight(nil)), tostring(View.LaneHeight("stacked")), tostring(View.LaneHeight("under"))))
	check(View.LaneHeight(false) == 20 and View.LaneHeight(true) == 26 and View.LaneHeight("short") == 20, "(and as it was asked in beta1: false 20, true 26; any other word, 20)")
	check(View.LaneRowUp("under") == 7 and View.LaneRowUp(nil) == 0 and View.LaneRowUp("stacked") == 0 and View.LaneRowUp(true) == 0, "the first row stands 7 over the middle of a header with that line, and in the middle of any other")
	check(Fonts:LaneLineNeed() == 14, "Fonts:LaneLineNeed: the small text's size and 4 (" .. tostring(Fonts:LaneLineNeed()) .. ")")
	local realLine, realNeed = Fonts.LaneLineNeed, Fonts.LaneNeed
	Fonts.LaneLineNeed = function() return 5 end
	check(View.LaneHeight("under") == 34 and View.LaneRowUp("under") == 7, "the line is never under 14, whatever the text needs")
	Fonts.LaneLineNeed = function() return 30 end
	check(View.LaneHeight("under") == 50 and View.LaneRowUp("under") == 15, "and as tall as larger text needs (20 + 30, the first row 15 up)")
	Fonts.LaneLineNeed = realLine
	Fonts.LaneNeed = function() return 40 end
	check(View.LaneHeight("under") == 40 and View.LaneHeight(nil) == 26 and View.LaneRowUp("under") == 7, "the line is added to what the name's row is: 26 at most, and 14")
	Fonts.LaneNeed = realNeed
	Fonts.LaneLineNeed = nil
	check(View.LaneHeight("under") == 34, "(without the Fonts helper: 14)")
	Fonts.LaneLineNeed = realLine
	check((n.errors or 0) == 0, "no errors")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 2. Each view at the widths players use
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	for _, c in ipairs({
		{ tag = "Icons view, 460 wide", o = { layout = "full", w = 460 }, show = "one" },
		{ tag = "List view, 460 wide", o = { layout = "list", w = 460 }, show = "one" },
		{ tag = "Split View, 720 wide", o = { layout = "split", w = 720 }, show = "one" },
		{ tag = "Split View, 520 wide", o = { layout = "split", w = 520 }, show = "stacked" },
		{ tag = "Split View, 460 wide", o = { layout = "split", w = 460 }, show = "under" },
		{ tag = "Split View at its narrowest", o = { layout = "split", w = 440 }, show = "under" },
		{ tag = "Split View, 460 wide, no price addon", o = { layout = "split", w = 460, ah = false }, show = "under", noAH = true },
		{ tag = "Split View, 460 wide, Show Section Values off", o = { layout = "split", w = 460, prof = { sectionValues = false } }, show = "none" },
		{ tag = "Compact View, 460 wide", o = { layout = "compact", w = 460 }, show = "coin" },
		{ tag = "Compact View, 720 wide", o = { layout = "compact", w = 720 }, show = "coin" },
	}) do
		local T = skin .. ", " .. c.tag .. ": "
		c.o.skin = skin
		c.o.prof = c.o.prof or {}
		c.o.prof.splitGear = true
		local n, M, V = boot(c.o)
		local H = heads(n, V)
		local tall = TALL[c.show]
		local ok, bad = allShow(n, V, c.show)
		check(ok, T .. "every header shows its values as " .. c.show .. (bad ~= "" and (" (" .. bad .. ")") or ""))
		ok, bad = allTall(n, V, tall)
		check(ok, T .. "and is " .. tall .. " tall" .. (bad ~= "" and (" (" .. bad .. ")") or ""))
		check(V.laneMode == MODE[c.show] and V.laneWant == MODE[c.show], T .. ("the window knows its headers' height (%s, %s)"):format(tostring(V.laneMode), tostring(V.laneWant)))
		local cell, gap = n.db.iconSize, n.View.C.GAP
		if c.show == "under" then
			check(V.laneFormat == "under", T .. "the format is named: under")
			for _, h in ipairs(H) do
				local want = "V: " .. h.sub.text:match("^V: ([^,]*)") .. (c.noAH and "" or (", AH: " .. (h.sub.text:match(", AH: (.*)$") or "?")))
				check(h.sub.text == want and (c.noAH and not h.sub.text:find("AH", 1, true) or h.sub.text:find("^V: .+, AH: .+$") ~= nil), T .. h.laneId .. ": the same words as on one line (" .. h.sub.text .. ")")
				check(pt(h.sub) == "BOTTOMLEFT,20,3", T .. h.laneId .. ": hung 3 over the header's bottom, from where the name begins (" .. pt(h.sub) .. ")")
				check(pt(h.text) == "LEFT,20,7" and pt(h.arrow) == "LEFT,8,7", T .. h.laneId .. (": the name and its arrow stand 7 over the middle (%s; %s)"):format(pt(h.text), pt(h.arrow)))
				check(20 + h.sub:GetStringWidth() + 4 <= h:GetWidth(), T .. h.laneId .. ": the line fits its header")
			end
			check(V.twoColumn == true and H[1].lastY == H[2].lastY and H[3].lastY - H[1].lastY == 34 + 4 + (cell + gap), T .. ("a pair of sections is 34 of header, 4, and its icons (%s)"):format(tostring(H[3].lastY - H[1].lastY)))
		elseif c.show == "one" then
			for _, h in ipairs(H) do
				check(pt(h.sub) == "RIGHT,-4,0" and pt(h.text) == "LEFT,20,0" and pt(h.arrow) == "LEFT,8,0", T .. h.laneId .. (": the values at the header's right, everything in its middle (%s; %s; %s)"):format(pt(h.sub), pt(h.text), pt(h.arrow)))
			end
		elseif c.show == "coin" then
			for _, h in ipairs(H) do
				check(pt(h.valCoin) == "RIGHT,-4,0" and pt(h.text) == "LEFT,20,0", T .. h.laneId .. ": the coin at the header's right, in its middle (" .. pt(h.valCoin) .. ")")
			end
		end
		check((n.errors or 0) == 0, T .. "no errors")
		_G.BagSmithDB = nil
	end
end

------------------------------------------------------------------------
-- 3. The four formats, every change between them
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local T = skin .. ": "
	local n, M, V, layouts = boot({ skin = skin, layout = "split", prof = { splitGear = true } })
	local ok, bad = allShow(n, V, "one")
	check(ok and allTall(n, V, 20), T .. "(setup) Split View with room: one line, 20 " .. bad)
	local target = heads(n, V)[1].laneId
	local rows, shortContent = rowsOfHeads(n, V), V.contentHeight
	-- the name's width where each format begins, found rather than assumed
	local at = {}
	for w = 100, 400, 5 do
		widths(n, M, V, target, w)
		if not at.stacked and allShow(n, V, "stacked") then at.stacked = w end
		if at.stacked and not at.under and allShow(n, V, "under") then at.under = w end
	end
	check(at.stacked and at.under and at.under > at.stacked, T .. ("(setup) a name's width where V sits over AH, and a longer one where the values go under the name (%s, %s)"):format(tostring(at.stacked), tostring(at.under)))
	-- a longer name alone never brings the coin now: the line under the name does not need the room beside it
	local coins = false
	for w = at.under, 1200, 50 do
		widths(n, M, V, target, w)
		if not allShow(n, V, "under") then coins = true end
	end
	check(not coins, T .. "however long a section's name, the values stay on their line under it: no coin")
	local function go(kind)
		if kind == "one" then widths(n, M, V, target, nil)
		elseif kind == "stacked" then widths(n, M, V, target, at.stacked)
		elseif kind == "under" then widths(n, M, V, target, at.under)
		else widths(n, M, V, target, at.under, 900) end   -- (a line too long for its header: a column too narrow for it)
	end
	local kinds = { "one", "stacked", "under", "coin" }
	for _, from in ipairs(kinds) do
		for _, to in ipairs(kinds) do
			go(from)
			local before = layouts()
			go(to)
			local passes = layouts() - before
			local okS, badS = allShow(n, V, to)
			local okT, badT = allTall(n, V, TALL[to])
			check(okS, T .. from .. " then " .. to .. ": every header shows " .. to .. " only" .. (badS ~= "" and (" (" .. badS .. ")") or ""))
			check(okT and V.laneMode == MODE[to], T .. from .. " then " .. to .. ": and is " .. TALL[to] .. " tall" .. (badT ~= "" and (" (" .. badT .. ")") or ""))
			check(V.contentHeight == shortContent + (TALL[to] - 20) * rows, T .. from .. " then " .. to .. (": the list is %d taller for each of its %d rows of headers (%s, from %s)"):format(TALL[to] - 20, rows, tostring(V.contentHeight), tostring(shortContent)))
			check(passes == ((MODE[from] == MODE[to]) and 1 or 2), T .. from .. " then " .. to .. (": laid out %s (%d)"):format((MODE[from] == MODE[to]) and "once, the headers' height being the same" or "twice, the second time at the new height", passes))
			local fine = true
			for _, h in ipairs(heads(n, V)) do
				local up = to == "under" and 7 or 0
				if pt(h.text) ~= "LEFT,20," .. up or pt(h.arrow) ~= "LEFT,8," .. up then fine = false end
				if to == "one" and pt(h.sub) ~= "RIGHT,-4,0" then fine = false end
				if to == "under" and pt(h.sub) ~= "BOTTOMLEFT,20,3" then fine = false end
				if to == "coin" and pt(h.valCoin) ~= "RIGHT,-4,0" then fine = false end
			end
			check(fine, T .. from .. " then " .. to .. ": each piece where that format puts it")
		end
	end
	-- a long run, then the same once more
	for _, k in ipairs({ "coin", "under", "stacked", "one", "under", "coin", "stacked", "under", "one", "coin", "under" }) do go(k) end
	ok, bad = allShow(n, V, "under")
	check(ok and allTall(n, V, 34), T .. "after a long run of changes: under only, 34 " .. bad)
	local before = layouts()
	n:RefreshViews(true); M.runTimers()
	check(layouts() == before + 1 and allShow(n, V, "under") and allTall(n, V, 34), T .. "laid out again with nothing changed: one pass, the same")
	-- Show Section Values off while under: short at once, and back
	n:Set("sectionValues", false); M.runTimers()
	ok, bad = allShow(n, V, "none")
	check(ok and allTall(n, V, 20) and V.laneMode == nil, T .. "Show Section Values turned off while under: nothing shown, 20 " .. bad)
	local fine = true
	for _, h in ipairs(heads(n, V)) do if pt(h.text) ~= "LEFT,20,0" or pt(h.arrow) ~= "LEFT,8,0" then fine = false end end
	check(fine, T .. "and every name back in the middle of its header")
	n:Set("sectionValues", true); M.runTimers()
	check(allShow(n, V, "under") and allTall(n, V, 34), T .. "on again: under, 34")
	-- Compact View from there: the coin and 20, whatever the names' widths
	n:Set("compactCategories", true); M.runTimers()
	ok, bad = allShow(n, V, "coin")
	check(ok and allTall(n, V, 20) and V.laneMode == nil and V.laneWant == nil, T .. "Compact View turned on while under: the coin, 20 " .. bad)
	fine = true
	for _, h in ipairs(heads(n, V)) do if pt(h.text) ~= "LEFT,20,0" or pt(h.valCoin) ~= "RIGHT,-4,0" then fine = false end end
	check(fine, T .. "the name and the coin in the middle of the header")
	n:Set("compactCategories", false); M.runTimers()
	check(allShow(n, V, "under") and allTall(n, V, 34), T .. "and off again: under, 34")
	-- List view: the same rule (a header as wide as the list has room for one line at any window width; a long name)
	n:Set("view", "list"); M.runTimers()
	local H = heads(n, V)
	check(#H >= 3, T .. "(setup) List view's sections")
	local id = H[1].laneId
	local fits = true
	for _, h in ipairs(H) do if shows(h) ~= "one" or h:GetHeight() ~= 20 then fits = false end end
	widths(n, M, V, id, nil)
	check(fits or shows(head(n, V, id)) == "one", T .. "List view with room: one line, 20")
	widths(n, M, V, id, 2000)
	local allUnder, tall34 = true, true
	for _, h in ipairs(heads(n, V)) do if shows(h) ~= "under" then allUnder = false end if h:GetHeight() ~= 34 then tall34 = false end end
	check(allUnder and tall34 and V.laneMode == "under", T .. "List view, a name too long for anything beside it: the line under the name, 34")
	local rowH = math.max(n.db.rowHeight, n.Fonts:RowNeed())
	H = heads(n, V)
	check(H[2].lastY - H[1].lastY == 34 + #cellsOf(V, H[1].laneId) * rowH, T .. ("a List section is its 34 of header and its rows (%s)"):format(tostring(H[2].lastY - H[1].lastY)))
	widths(n, M, V, id, nil)
	check((n.errors or 0) == 0, T .. "no errors")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 4. The header's first row over that line
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local T = skin .. ": "
	-- By Bag: the backpack's header has its picture before the name
	local n, M, V = boot({ skin = skin, layout = "split", w = 460, prof = { grp = "bag" } })
	local h = head(n, V, "bag:0")
	check(h and h.setIcon and h.setIcon:IsShown() and shows(h) == "under" and h:GetHeight() == 34, T .. "(setup) By Bag in a narrow Split View: the backpack's header with its picture, the values under the name")
	check(pt(h.setIcon) == "LEFT,22,7" and pt(h.text) == "LEFT,42,7" and pt(h.arrow) == "LEFT,8,7", T .. ("the arrow, the picture and the name on one row, 7 over the middle (%s; %s; %s)"):format(pt(h.arrow), pt(h.setIcon), pt(h.text)))
	check(pt(h.sub) == "BOTTOMLEFT,42,3", T .. "the values begin under the name, past the picture (" .. pt(h.sub) .. ")")
	check(42 + h.sub:GetStringWidth() + 4 <= h:GetWidth(), T .. "and fit")
	check(h.count.points and h.count.points[1] and h.count.points[1][2] == h.text, T .. "the count hangs on the name, so it follows")
	-- wide again: all back in the middle
	n:Set("fixW", 900); M.runTimers()
	h = head(n, V, "bag:0")
	check(shows(h) == "one" and h:GetHeight() == 20 and pt(h.setIcon) == "LEFT,22,0" and pt(h.text) == "LEFT,42,0" and pt(h.arrow) == "LEFT,8,0" and pt(h.sub) == "RIGHT,-4,0",
		T .. ("a wide window again: one line, 20, the row back in the middle (%s, %s; %s; %s; %s; %s)"):format(shows(h), tostring(h:GetHeight()), pt(h.arrow), pt(h.setIcon), pt(h.text), pt(h.sub)))
	check((n.errors or 0) == 0, T .. "no errors")
	_G.BagSmithDB = nil
	-- Recent Items and an empty section of the player's own: their notes stay on the name's row
	n, M, V = boot({ skin = skin, layout = "split", w = 460, prof = { splitGear = true, recentSection = true } })
	n.cdb.recentSince = M.now - 100
	n.cdb.firstSeen[M.bags[0][3].guid] = M.now - 10
	local cid = n.Sections:Create("My Things")
	n:Scan(); n:RefreshViews(true); M.runTimers()
	local r, e = head(n, V, "~recent"), head(n, V, cid)
	check(r and e and V.laneMode == "under" and r:GetHeight() == 34 and e:GetHeight() == 34, T .. "(setup) Recent Items and an empty section among headers with the values under the name")
	check(shows(r) == "none" and shows(e) == "none", T .. "neither shows values")
	check(pt(r.text) == "LEFT,20,7" and pt(e.text) == "LEFT,20,7" and pt(e.sub) == "RIGHT,-4,7" and pt(r.sub) == "RIGHT,-4,7", T .. ("their names, and what is written at their right, on the first row (%s; %s)"):format(pt(e.text), pt(e.sub)))
	check(e.sub.text == "Empty. Drag an item onto this title.", T .. "the empty section's hint, as before")
	check((n.errors or 0) == 0, T .. "no errors")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 5. Text Size
------------------------------------------------------------------------
for _, c in ipairs({ { 0.8, 34, 7 }, { 1.0, 34, 7 }, { 1.1, 36, 7.5 }, { 1.25, 40, 8.5 }, { 1.5, 45, 9.5 } }) do
	local scale, want, up = c[1], c[2], c[3]
	local n, M, V = boot({ layout = "split", w = 460, prof = { splitGear = true, textScale = scale } })
	local T = ("Text Size %d%%: "):format(scale * 100 + 0.5)
	local line = math.max(14, math.floor(10 * scale + 0.5) + 4)
	check(n.Fonts:LaneLineNeed() == math.floor(10 * scale + 0.5) + 4, T .. "a line of values needs the small text's size and 4 (" .. tostring(n.Fonts:LaneLineNeed()) .. ")")
	check(n.View.LaneHeight("under") == want and n.View.LaneHeight(nil) + line == want, T .. "a header with the line is " .. want .. " (" .. tostring(n.View.LaneHeight("under")) .. ")")
	check(n.View.LaneRowUp("under") == up, T .. "its first row " .. up .. " over the middle (" .. tostring(n.View.LaneRowUp("under")) .. ")")
	if V.laneMode == "under" then
		local ok, bad = allTall(n, V, want)
		check(ok, T .. "and so they are drawn " .. bad)
		local fine = true
		for _, h in ipairs(heads(n, V)) do if pt(h.text) ~= "LEFT,20," .. tostring(up) then fine = false end end
		check(fine, T .. "the names " .. up .. " up")
	else
		check(scale < 1 and V.laneMode ~= "under", T .. "(smaller text leaves room for another format here: " .. tostring(V.laneFormat) .. ")")
	end
	_G.BagSmithDB = nil
end

do
	-- the sizes are the game's own fonts' where it has them (the mock has none: 10 and 12 stood in above). With a small
	-- font of 11 and a title font of 13: a line needs 15, the name's row 21.
	local made = {}
	local function fontObj(name, path, size, flags)
		local f = { name = name }
		function f:SetFont(p, sz, fl) self.path, self.size, self.flags = p, sz, fl end
		function f:GetFont() return self.path, self.size, self.flags end
		if path then f:SetFont(path, size, flags) end
		_G[name] = f; made[#made + 1] = name
		return f
	end
	local realCreate = _G.CreateFont
	_G.CreateFont = function(name) return fontObj(name) end
	fontObj("GameFontHighlightSmall", "Fonts\\FRIZQT__.TTF", 11, ""); fontObj("GameFontNormal", "Fonts\\FRIZQT__.TTF", 13, "")
	local n, M, V = boot({ layout = "split", w = 460, prof = { splitGear = true } })
	n.Fonts:Name("GameFontHighlightSmall"); n.Fonts:Name("GameFontNormal")
	check(n.Fonts:LaneLineNeed() == 15 and n.Fonts:LaneNeed() == 21, ("with the game's fonts at 11 and 13: a line of values needs 15, the name's row 21 (%s, %s)"):format(tostring(n.Fonts:LaneLineNeed()), tostring(n.Fonts:LaneNeed())))
	check(n.View.LaneHeight("under") == 36 and n.View.LaneRowUp("under") == 7.5, "a header with the line is 36 then, its first row 7.5 up (" .. tostring(n.View.LaneHeight("under")) .. ")")
	if V.laneMode == "under" then
		local ok, bad = allTall(n, V, 36)
		check(ok, "and so they are drawn " .. bad)
	end
	check((n.errors or 0) == 0, "no errors")
	_G.CreateFont = realCreate
	for _, name in ipairs(made) do _G[name] = nil end
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 6. A refill in place
------------------------------------------------------------------------
do
	local n, M, V, layouts = boot({ layout = "split", prof = { splitGear = true } })
	local function setCount(bag, slot, count) M.bags[bag][slot].count = count end
	check(allShow(n, V, "one") and allTall(n, V, 20) and V.layoutSig ~= nil, "(setup) one line, 20, a layout remembered")
	local id = heads(n, V)[1].laneId
	local at = {}
	for w = 100, 400, 5 do
		widths(n, M, V, id, w)
		if not at.stacked and allShow(n, V, "stacked") then at.stacked = w end
		if at.stacked and not at.under and allShow(n, V, "under") then at.under = w end
	end
	widths(n, M, V, id, nil)
	check(at.stacked and at.under and allShow(n, V, "one") and allTall(n, V, 20), "(setup) the widths are known, and the window is back on one line")
	-- short headers, values that come to need the line under the name: laid out in full
	widths(n, M, V, id, at.under, nil, true)
	local before, refills = layouts(), V.inPlaceRefills or 0
	setCount(0, 3, 2); n:Scan(); M.runTimers()
	check((V.inPlaceRefills or 0) == refills and layouts() >= before + 1, ("values that need a line of their own: not refilled in place, laid out in full (%d passes)"):format(layouts() - before))
	check(V.refillWhy == "headers", "and /bs perf can say why (" .. tostring(V.refillWhy) .. ")")
	check(allShow(n, V, "under") and allTall(n, V, 34), "the line under the name, in headers 34 tall")
	-- under, and still under: an ordinary refill
	before, refills = layouts(), V.inPlaceRefills or 0
	setCount(0, 3, 3); n:Scan(); M.runTimers()
	check(layouts() == before and (V.inPlaceRefills or 0) == refills + 1, "a count changes while under: refilled in place, no layout")
	check(allShow(n, V, "under") and allTall(n, V, 34), "still under, still 34")
	local fine = true
	for _, h in ipairs(heads(n, V)) do if pt(h.sub) ~= "BOTTOMLEFT,20,3" or pt(h.text) ~= "LEFT,20,7" then fine = false end end
	check(fine, "each line still under its name")
	-- under, and the values fit beside the name again: no header is left with an empty line, laid out in full
	widths(n, M, V, id, nil, nil, true)
	before, refills = layouts(), V.inPlaceRefills or 0
	setCount(0, 3, 2); n:Scan(); M.runTimers()
	check((V.inPlaceRefills or 0) == refills and layouts() >= before + 1 and V.refillWhy == "headers", ("values that fit beside the name again: laid out in full, not left over an empty line (%d passes, %s)"):format(layouts() - before, tostring(V.refillWhy)))
	check(allShow(n, V, "one") and allTall(n, V, 20) and V.laneMode == nil, "one line, 20")
	-- under, and V over AH would do: laid out in full, 26
	widths(n, M, V, id, at.under)
	check(allShow(n, V, "under") and allTall(n, V, 34), "(setup) under again")
	widths(n, M, V, id, at.stacked, nil, true)
	before, refills = layouts(), V.inPlaceRefills or 0
	setCount(0, 3, 3); n:Scan(); M.runTimers()
	check((V.inPlaceRefills or 0) == refills and layouts() >= before + 1, "values that fit as V over AH again: laid out in full")
	check(allShow(n, V, "stacked") and allTall(n, V, 26) and V.laneMode == "stacked", "V over AH, 26")
	-- V over AH, and the values come to need the line: laid out in full, 34
	widths(n, M, V, id, at.under, nil, true)
	before, refills = layouts(), V.inPlaceRefills or 0
	setCount(0, 3, 2); n:Scan(); M.runTimers()
	check((V.inPlaceRefills or 0) == refills and layouts() >= before + 1, "stacked headers whose values come to need the line: laid out in full")
	check(allShow(n, V, "under") and allTall(n, V, 34), "under, 34")
	-- straight at the function, for each height the headers can have
	local shown = V:Filtered()
	-- under-sized, the values need under: nothing to do
	check(V.laneMode == "under" and V:RefreshHeaderValues(shown) == false and allShow(n, V, "under"), "View:RefreshHeaderValues: headers with the line whose values need it: false, written under the name")
	-- under-sized, V over AH would do: the coin on the first row meanwhile, and true
	widths(n, M, V, id, at.stacked, nil, true)
	check(V:RefreshHeaderValues(shown) == true and allShow(n, V, "coin"), "headers with the line whose values would stack: true, the coin meanwhile (never V over AH in a header shaped for the line)")
	fine = true
	for _, h in ipairs(heads(n, V)) do if pt(h.valCoin) ~= "RIGHT,-4,7" then fine = false end end
	check(fine, "that coin on the name's row")
	-- under-sized, one line fits: written beside the name on its row meanwhile, and true
	widths(n, M, V, id, nil, nil, true)
	check(V:RefreshHeaderValues(shown) == true and allShow(n, V, "one"), "headers with the line whose values fit beside the name: true, written there meanwhile")
	fine = true
	for _, h in ipairs(heads(n, V)) do if pt(h.sub) ~= "RIGHT,-4,7" then fine = false end end
	check(fine, "beside the name, on its row")
	n:RefreshViews(true); M.runTimers()
	check(allShow(n, V, "one") and allTall(n, V, 20), "(the next layout: one line, 20)")
	-- short, the values need the line: the coin meanwhile, and true; never a second line in 20
	widths(n, M, V, id, at.under, nil, true)
	check(V.laneMode == nil and V:RefreshHeaderValues(shown) == true and allShow(n, V, "coin"), "short headers whose values need the line: true, the coin meanwhile")
	local two = false
	for _, h in ipairs(heads(n, V)) do if h:GetHeight() == 20 and (shows(h) == "under" or shows(h) == "stacked") then two = true end end
	check(not two, "never two lines in a header 20 tall")
	-- stacked-sized, one line fits: a taller header holds one line, as beta1 left it
	widths(n, M, V, id, at.stacked)
	check(V.laneMode == "stacked" and allShow(n, V, "stacked"), "(setup) stacked")
	widths(n, M, V, id, nil, nil, true)
	check(V:RefreshHeaderValues(shown) == false and allShow(n, V, "one") and allTall(n, V, 26), "stacked headers whose values fit one line: false, one line in 26 until the next layout (as beta1 left it)")
	-- stacked-sized, the values need the line: the coin meanwhile, and true
	widths(n, M, V, id, at.under, nil, true)
	check(V:RefreshHeaderValues(shown) == true and allShow(n, V, "coin"), "stacked headers whose values need the line: true, the coin meanwhile")
	widths(n, M, V, id, nil)
	check(n.View.REFILL_WHY.headers == "the section values need a second line now", "(the words of /bs perf, unchanged)")
	check((n.errors or 0) == 0, "no errors")
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 7. The help of 'Show Section Values'
------------------------------------------------------------------------
do
	local HELP = "Each section's header shows what its items are worth: V for vendor, and AH when you have a price addon like Auctionator. In 'Compact View' the header shows a coin |TInterface\\MoneyFrame\\UI-GoldIcon:0|t instead: hover or click it for the values. Turn it off for cleaner headers. You can still hover a section's name to see the values."
	for _, skin in ipairs({ "modern", "classic" }) do
		local n, M = boot({ skin = skin })
		local P = n.SettingsPanel
		P:Open("sections"); M.runTimers()
		local c
		for _, w in ipairs(P.pools.check) do if w:IsShown() and w.key == "sectionValues" then c = w end end
		check(c and c.text.text == "Show Section Values" and c.box:GetChecked() == true, skin .. ": Settings > Sections: Show Section Values, on as it starts")
		local help = c and c.info and c.info:IsShown() and #c.info.lines == 1 and c.info.lines[1] or nil
		check(help == HELP, skin .. ": its help, behind its (i), word for word: " .. tostring(help))
		check(c and c.info.title == "Show Section Values" and not c.help:IsShown(), skin .. ": under the row's own name, no line under the row")
		check(help and select(2, help:gsub("|T", "")) == 1 and help:find("a coin |TInterface\\MoneyFrame\\UI-GoldIcon:0|t instead", 1, true), skin .. ": the coin drawn in it once, where it is named")
		check((n.errors or 0) == 0, skin .. ": no errors")
		_G.BagSmithDB = nil
	end
	check(HELP:find("In 'Compact View' the header shows a coin", 1, true) and not HELP:find("At smaller widths", 1, true), "it says where the coin is: 'Compact View', no longer \"at smaller widths\"")
	check(HELP:find("hover or click it for the values", 1, true) ~= nil, "and how to read it")
	check(not HELP:find("\226\128\148") and not HELP:find("\226\128\147") and not HELP:find("add%-on") and not HELP:find('"', 1, true), "plain words: no dashes, addon, single quotes for the view's name")
	local src = dofile("tests/plainwords.lua")(slurp("BagSmith/Frames/SettingsPanel.lua"))
	check(select(2, src:gsub('self:Check%("sectionValues"', "")) == 1 and src:find('self:Check("sectionValues", "Show Section Values", ("Each section\'s header shows', 1, true) and src:find(', { info = true })', 1, true), "one row for it in the source, its help behind an (i)")
	local rowLine = src:match('\n(%s*self:Check%("sectionValues"[^\n]*)') or ""
	check(rowLine ~= "" and not rowLine:find("At smaller widths", 1, true) and rowLine:find("In 'Compact View' the header shows a coin", 1, true), "the old sentence about smaller widths is gone from the row")
	-- what the help says is so: the coin in Compact View tells the values on a hover and on a click
	local n, M, V = boot({ layout = "compact", w = 460 })
	local h = heads(n, V)[1]
	check(shows(h) == "coin", "(setup) Compact View: the coin")
	GameTooltip:Hide(); GameTooltip.lines = {}
	h.valCoin:GetScript("OnEnter")(h.valCoin)
	local tip = table.concat(GameTooltip.lines or {}, " ")
	check(tip:find("V: ", 1, true) ~= nil, "hovering the coin shows the values (" .. tip .. ")")
	h.valCoin:GetScript("OnLeave")(h.valCoin)
	GameTooltip:Hide(); GameTooltip.lines = {}
	h.valCoin:GetScript("OnClick")(h.valCoin, "LeftButton")
	tip = table.concat(GameTooltip.lines or {}, " ")
	check(tip:find("V: ", 1, true) ~= nil, "and so does clicking it (" .. tip .. ")")
	GameTooltip:Hide()
	_G.BagSmithDB = nil
end

------------------------------------------------------------------------
-- 8. The build
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("\n## Version: ([^\n\r]+)") or ""
	local major, minor, patch, beta = ver:match("^(%d+)%.(%d+)%.(%d+)%-?b?e?t?a?(%d*)$")
	major, minor, patch, beta = tonumber(major), tonumber(minor), tonumber(patch), tonumber(beta)
	local later = major and (major > 2 or (major == 2 and (minor > 7 or (minor == 7 and (patch > 2 or (patch == 2 and (beta == nil or beta >= 2)))))))
	check(later, "the version: 2.7.2-beta2 or later (" .. ver .. ")")
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = ("\n" .. log):match("\n## 2%.7%.2\n(.-)\n## 2%.7%.1\n") or ""
	check(sec ~= "", "the changelog has a 2.7.2 section, right above 2.7.1")
	local flat = sec:gsub("\n  ", " ")
	check(flat:find("a section's values now get a line of their own under its name", 1, true) and flat:find("instead of shrinking to a coin", 1, true), "it tells of the line under the name")
	check(flat:find("Headers are a little taller while they show that line", 1, true) ~= nil, "and that a header is taller for it")
	check(flat:find("The coin is now for 'Compact View', and for columns too narrow for even that line", 1, true) ~= nil, "and where the coin is left")
	check(flat:find("With 'Show Section Values' on", 1, true) and flat:find("The help for 'Show Section Values' in Settings says so too", 1, true), "the setting named as players see it, in single quotes")
	check(select(2, flat:gsub("\n%- ", "")) + (flat:find("^%- ") and 1 or 0) >= 2 and flat:find("Changed:", 1, true) ~= nil, "two entries under Changed")   -- (by design since 2.7.2-beta3: and a Fixed heading after them, for Blizzard's bags at the bank)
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
	-- nothing new in Settings: no NEW tag owed
	local settings = dofile("tests/plainwords.lua")(slurp("BagSmith/Frames/SettingsPanel.lua"))
	check(not settings:find("LANE_LINE", 1, true) and not settings:find('["2.7.2"]', 1, true), "no setting for it, and nothing added to Settings in 2.7.2")
	local view = slurp("BagSmith/Frames/ViewList.lua")
	check(view:find('formats[#formats + 1] = under; names[#names + 1] = "under"', 1, true) and view:find('names[#names + 1] = "coin"', 1, true)
		and view:find('names[#names + 1] = "under"', 1, true) < view:find('names[#names + 1] = "coin"', 1, true) and view:find('names[#names + 1] = "stacked"', 1, true) < view:find('names[#names + 1] = "under"', 1, true),
		"the formats in order: one line, V over AH, the line under the name, the coin")
	check(not view:find("laneTall", 1, true), "the window's header height is a mode now (laneMode), no longer tall or not")
end
