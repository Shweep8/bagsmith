-- ======== 2.5.0-beta25: Global Inventory quicker, the drawer reached as it opens, its rows walked, the Loot Helper ========
-- Shweep on beta24 (12 Dec), then "yes all and step 3 can be held back, build":
-- 1. "Can't get to Currency Panel anymore after opening it", "at least from a header item": the bags weren't linked again
--    when the drawer opened, and beta24's ways round, set while it was shut, kept a press from it. Now a piece beside the
--    bags opening, closing or changing has them linked again (C:BesideChanged), and a way round is decided when pressed
--    (C:WrapLink: nothing within 45 degrees that way, or the game's own guess takes the press).
-- 2. "in currency panl, can't travel from pin to up, down, or delete", "not obvious when you see UI elements to move to
--    and can't": the row is the pin's stop, Right goes along it to Move Up, Move Down or Stop Tracking (C:DrawerRowLinks,
--    C:DrawerButton).
-- 3. "loading Globasl Seems to take a bit longer": C:Neighbours and C:AtRowEdge compared every row with every other;
--    row by row now (C.RowIndex), the same answers; and a Loading line while it opens (View:ToggleGlobal).
-- 4. "loot helper still has wrong glow": the game hides the portrait's texture, not its container (C:GlowShape).
-- 5. "would be nice if when it opens the window is focused immediately": the Loot Helper takes the controller from the
--    loot window as it opens (C:TakeFocus), and Back gives it back.
-- 6. "'Back to Quick Setup' (tied to A) when in 'Move & Size Now' doesn't seem to work", then "Ends, no Quick Setup" and
--    "when you do it from settings it says Back to Quick Setup instread of Done": A's word Quick Setup's alone
--    (opts.doneWord); Quick Setup back once A is let go (the catcher keeps the press to its end); an error there shown.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local S = dofile("tests/navsweep.lua")
local settle = S.settle
local function nm(N, b) if b == true then return "held" elseif b == nil then return "nothing" end if type(b) == "function" then return "a function" end return N.name(b) end
local function has(list, s) for _, x in ipairs(list) do if x == s then return true end end return false end
local ITEMS = {}
for i = 1, 14 do ITEMS[#ITEMS + 1] = { id = 200 + i, name = "Cloth " .. i, q = 1, count = 1, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 1 } end
for i = 1, 2 do ITEMS[#ITEMS + 1] = { id = 100 + i, name = "Food " .. i, q = 1, count = 1, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 1 } end
-- Global Inventory with other characters (added after loading: the saved items of each)
local function addAlts(n, chars, bag, bank)
	local id = 30000
	for c = 1, chars do
		local items, stored = {}, {}
		for _ = 1, bag do id = id + 1; items[#items + 1] = { itemID = id, name = "Thing " .. id, quality = 1 + (id % 4), count = 1 + (id % 5), classID = 7, subclassID = 5 } end
		for _ = 1, bank do id = id + 1; stored[#stored + 1] = { itemID = id, name = "Stored " .. id, quality = 1 + (id % 4), count = 1, classID = 4, subclassID = 1 } end
		BagSmithDB.cache["Alt" .. c .. " - Forever"] = { guid = "Player-9-" .. c, realm = "Forever", class = "MAGE", name = "Alt" .. c, items = items, bank = stored }
	end
	n.Inventory:Invalidate(true)
end

-- beta24's own C:Neighbours and C:AtRowEdge, word for word: the reference the row-by-row ones must agree with
local TOL = 1
local function overlapsV(a, b) return a.y < b.y + b.h - TOL and b.y < a.y + a.h - TOL end
local function overlapsH(a, b) return a.x < b.x + b.w - TOL and b.x < a.x + a.w - TOL end
local function spansOverlap(a, b) return (not a) or (not b) or (a[1] < b[1] + b[2] - TOL and b[1] < a[1] + a[2] - TOL) end
local function oldNeighbours(els)
	-- each section's column: its header's span; an item takes its section header's
	local lane = {}
	for _, e in ipairs(els) do if not e.item and e.b.laneId ~= nil then lane[e.b.laneId] = { e.x, e.w } end end
	for _, e in ipairs(els) do
		if e.item then e.col = e.b.inLane ~= nil and lane[e.b.inLane] or nil
		else e.col = e.b.laneId ~= nil and lane[e.b.laneId] or nil end
	end
	local function sameCol(a, b) return spansOverlap(a.col, b.col) end
	local out = {}
	for _, e in ipairs(els) do
		local n = {}
		local r, l
		for _, o in ipairs(els) do
			if o ~= e and overlapsV(e, o) then
				if o.x > e.x + TOL and (not r or o.x < r.x) then r = o end
				if o.x < e.x - TOL and (not l or o.x > l.x) then l = o end
			end
		end
		local function vertical(sign)
			local cands, inCol = {}, {}
			for _, o in ipairs(els) do
				if o ~= e then
					local dy = sign > 0 and (o.y - (e.y + e.h)) or (e.y - (o.y + o.h))
					if dy >= -TOL then
						local c = { o = o, dy = dy }
						cands[#cands + 1] = c
						if sameCol(e, o) then inCol[#inCol + 1] = c end
					end
				end
			end
			local pool = #inCol > 0 and inCol or cands
			local minDy
			for _, c in ipairs(pool) do if not minDy or c.dy < minDy then minDy = c.dy end end
			local best, bestKey
			for _, c in ipairs(pool) do
				if c.dy <= minDy + TOL then
					local key = (overlapsH(e, c.o) and 0 or 1) * 1e6 + math.abs(c.o.x - e.x)
					if not bestKey or key < bestKey then best, bestKey = c.o, key end
				end
			end
			return best
		end
		local d, u = vertical(1), vertical(-1)
		if not r then
			local nx
			for _, o in ipairs(els) do
				if o ~= e and sameCol(e, o) and o.y > e.y + TOL and (not nx or o.y < nx.y - TOL or (math.abs(o.y - nx.y) <= TOL and o.x < nx.x)) then nx = o end
			end
			r = nx
		end
		if not l then
			local pv
			for _, o in ipairs(els) do
				if o ~= e and sameCol(e, o) and o.y < e.y - TOL and (not pv or o.y > pv.y + TOL or (math.abs(o.y - pv.y) <= TOL and o.x > pv.x)) then pv = o end
			end
			l = pv
		end
		n.RIGHT, n.LEFT, n.DOWN, n.UP = r and r.b, l and l.b, d and d.b, u and u.b
		out[e.b] = n
	end
	return out
end
local function oldAtRowEdge(els, e, side)
	for _, o in ipairs(els) do
		if o ~= e and overlapsV(e, o) then
			if side == "left" and o.x < e.x - TOL then return false end
			if side == "right" and o.x > e.x + TOL then return false end
		end
	end
	return true
end
------------------------------------------------------------------------
-- 1. Row by row: the same answers as before, in every layout
------------------------------------------------------------------------
local function sameLinks(label, C, V)
	local elsNew, elsOld = C:Elements(V), C:Elements(V)
	local new, old = C:Neighbours(elsNew), oldNeighbours(elsOld)
	local diff, total = {}, 0
	for _, e in ipairs(elsNew) do
		for _, d in ipairs({ "UP", "DOWN", "LEFT", "RIGHT" }) do
			total = total + 1
			if (new[e.b] or {})[d] ~= (old[e.b] or {})[d] then diff[#diff + 1] = d end
		end
	end
	local edgeDiff = 0
	for i, e in ipairs(elsNew) do
		for _, side in ipairs({ "left", "right" }) do
			if C:AtRowEdge(elsNew, e, side) ~= oldAtRowEdge(elsOld, elsOld[i], side) then edgeDiff = edgeDiff + 1 end
		end
	end
	check(#elsNew > 0 and #diff == 0 and edgeDiff == 0, ("%s: every link (%d) and row end as before (%d differ, %d row ends)"):format(label, total, #diff, edgeDiff))
end
do
	local n, M, pad, N = S.boot({ skin = "modern" })
	sameLinks("the bags by section", n.Controller, n.Window.main)
	n:Set("view", "list"); settle(M, 6)
	sameLinks("List view", n.Controller, n.Window.main)
end
do
	local n, M, pad, N = S.boot({ skin = "modern", grp = "none" }, ITEMS)
	sameLinks("Combined", n.Controller, n.Window.main)
end
do
	local n, M, pad, N = S.boot({ skin = "modern", splitView = true, tabPosition = "left", fixW = 700, fixH = 360 }, ITEMS)
	settle(M, 6)
	sameLinks("Split View", n.Controller, n.Window.main)
end
do
	local n, M, pad, N = S.boot({ skin = "classic", tabPosition = "right" }, ITEMS)
	sameLinks("Classic, tabs on the right", n.Controller, n.Window.main)
end
do
	local n, M, pad, N = S.boot({ skin = "modern" })
	addAlts(n, 6, 30, 30)
	local V, C = n.Window.main, n.Controller
	V:SetGlobal(true); settle(M, 6)
	sameLinks("Global Inventory", C, V)
end

-- layouts made up to be awkward: rows of uneven heights and offsets, two columns of sections, items in the same place
do
	local n = S.boot({ skin = "modern" })
	local C = n.Controller
	local seed = 25
	local function rnd(k) seed = (seed * 1103515245 + 12345) % 2147483648; return seed % k end
	local bad, links, layouts = 0, 0, 0
	for _ = 1, 40 do
		layouts = layouts + 1
		local specs = {}
		local lanes = { { x = 0, w = 200 }, { x = 220, w = 200 } }
		for li, lane in ipairs(lanes) do
			specs[#specs + 1] = { x = lane.x, y = rnd(3) * 7, w = lane.w, h = 18 + rnd(3), item = false, laneId = li }
			for _ = 1, 6 + rnd(8) do
				specs[#specs + 1] = { x = lane.x + rnd(5) * 40, y = 20 + rnd(9) * 20 + rnd(3) * 4, w = 36, h = 30 + rnd(4) * 6, item = true, inLane = li }
			end
		end
		local function make()
			local els = {}
			for i, sp in ipairs(specs) do
				els[i] = { b = sp.b or {}, x = sp.x, y = sp.y, w = sp.w, h = sp.h, item = sp.item }
				sp.b = els[i].b
				els[i].b.laneId, els[i].b.inLane = sp.laneId, sp.inLane
			end
			return els
		end
		local a, b = make(), make()
		local new, old = C:Neighbours(a), oldNeighbours(b)
		for i, e in ipairs(a) do
			for _, d in ipairs({ "UP", "DOWN", "LEFT", "RIGHT" }) do
				links = links + 1
				if (new[e.b] or {})[d] ~= (old[e.b] or {})[d] then bad = bad + 1 end
			end
			for _, side in ipairs({ "left", "right" }) do
				if C:AtRowEdge(a, e, side) ~= oldAtRowEdge(b, b[i], side) then bad = bad + 1 end
			end
		end
	end
	check(bad == 0, ("awkward made-up layouts (%d, %d links): every link and row end as before (%d differ)"):format(layouts, links, bad))
end

------------------------------------------------------------------------
-- 2. Global Inventory: quick with a controller, and a Loading line
------------------------------------------------------------------------
do
	local n, M, pad, N = S.boot({ skin = "modern" })
	addAlts(n, 8, 60, 60)
	local V, C = n.Window.main, n.Controller
	V:SetGlobal(true); settle(M, 6)
	local els = C:Elements(V)
	check(#els > 900, "(setup) Global Inventory with " .. #els .. " rows")
	local t0 = os.clock()
	oldNeighbours(C:Elements(V))
	local before = os.clock() - t0
	t0 = os.clock()
	C:Link(V, true)
	local now = os.clock() - t0
	check(now * 3 < before, ("a whole relink now takes a fraction of what beta24's neighbours alone took (%.2f s against %.2f s)"):format(now, before))
	V:SetGlobal(false); settle(M, 4)
	-- the globe: the Loading line first, the list the next frame
	local G = V.btnGlobal
	G:GetScript("OnClick")(G)
	check(not n.ui.global and V.loadingCover and V.loadingCover:IsShown() and V.loadingCover.text:GetText() == "Loading Global Inventory...", "the globe: Loading Global Inventory... over the list at once, before the list")
	check(V.loadingCover:GetFrameLevel() > V.scroll:GetFrameLevel(), "over the list")
	settle(M, 4)
	check(n.ui.global == true and not V.loadingCover:IsShown(), "then Global Inventory, and the line goes")
	G:GetScript("OnClick")(G)
	check(not n.ui.global and not V.loadingCover:IsShown(), "back to your bags at once, no line")
	V:ToggleGlobal(); V:ToggleGlobal(); settle(M, 4)
	check(n.ui.global == true and not V.loadingCover:IsShown(), "pressed twice while it loads: it opens once")
	check((n.errors or 0) == 0, "Global Inventory: no errors")
end

------------------------------------------------------------------------
-- 3. The drawer, opened with the wallet: reached at once, nothing left behind when it closes
------------------------------------------------------------------------
for _, pos in ipairs({ "left", "bottom", "right" }) do
	local n, M, pad, N = S.boot({ skin = "modern", tabPosition = pos })
	local V, C = n.Window.main, n.Controller
	C:Link(V, true); settle(M, 3)
	local wallet = V.btnCurrency
	pad.select(V.frame, wallet); pad.click(wallet); settle(M, 6)   -- (no relink by hand: the order in the game)
	local D = n.Drawer.frame
	check(D:IsShown(), pos .. ": (setup) the wallet opens the drawer")
	local isD = {}
	for _, st in ipairs(C:StopsIn(D)) do isD[st.b] = true end
	local ps = N.stops(V.frame, { D })
	local ways, ends, endsIn = 0, 0, 0
	local isEl = {}
	local els = C:Elements(V)
	for _, e in ipairs(els) do isEl[e.b] = true end
	for _, st in ipairs(ps) do
		if not isD[st.b] and N.valid(st) then
			for _, d in ipairs({ "left", "right", "up", "down" }) do if isD[N.move(ps, st.b, d)] then ways = ways + 1 end end
		end
	end
	check(ways >= 6, ("%s: the drawer reached from %d ways as soon as it opens (beta24: 1 or none)"):format(pos, ways))
	if pos ~= "left" then
		for _, e in ipairs(els) do
			if C:AtRowEdge(els, e, n.Drawer.side) then ends = ends + 1; if isD[N.move(ps, e.b, n.Drawer.side)] then endsIn = endsIn + 1 end end
		end
		check(ends > 0 and endsIn == ends, ("%s: every row's end toward it goes in (%d of %d)"):format(pos, endsIn, ends))
	end
	n.Drawer:Hide(); settle(M, 4)
	local stale = 0
	for _, st in ipairs(N.stops(V.frame)) do
		for _, d in ipairs({ "left", "right", "up", "down" }) do if isD[pad.go(st.b, d)] then stale = stale + 1 end end
	end
	check(stale == 0, pos .. ": closed again, nothing leads into it")
end

-- the Characters list beside the bags: they're linked again as it opens and closes
do
	local n, M, pad, N = S.boot({ skin = "modern" })
	local V, C = n.Window.main, n.Controller
	settle(M, 3)
	local links = 0
	local real = C.Link
	C.Link = function(self, view, ...) if view == V then links = links + 1 end return real(self, view, ...) end
	local btn = V.charBtn
	if btn then
		n.Popups:ToggleCharacters(V); settle(M, 3)
		check(n.Popups.chars and n.Popups.chars:IsShown() and links > 0, "the Characters list opens: the bags linked again")
		links = 0
		n.Popups.chars:Hide(); settle(M, 3)
		check(links > 0, "and as it closes")
	else
		check(false, "(setup) the Characters button")
	end
	C.Link = real
end

------------------------------------------------------------------------
-- 4. A way round, decided when pressed
------------------------------------------------------------------------
do
	local n, M, pad, N = S.boot({ skin = "modern", tabPosition = "bottom" })
	local V, C = n.Window.main, n.Controller
	C:Link(V, true); settle(M, 3)
	local rows = C:TopRows(V)
	local tf, tl = rows[1][1].b, rows[1][#rows[1]].b
	local raw = pad.links[tf] and pad.links[tf].left
	check(type(raw) == "function" and pad.isWrap(raw), "a way round is a function the game calls when pressed")
	check(pad.go(tf, "left") == tl, "pressed with nothing that way: round to the row's far end (" .. nm(N, pad.go(tf, "left")) .. ")")
	-- the same function from one pass to the next: nothing for the game to read again
	local calls = pad.setCalls
	C:Link(V, true); settle(M, 2)
	check(pad.links[tf].left == raw and pad.setCalls == calls, "linked again: the same function, nothing set again")
	-- something appears that way, no relink: the press goes to it (the game's own guess)
	local l, b, w, h = tf:GetRect()
	local newcomer = CreateFrame("Button", nil, V.frame)
	newcomer:SetSize(20, 20); newcomer:ClearAllPoints(); newcomer:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", l - 60, b); newcomer:Show()
	check(pad.go(tf, "left") == nil, "something appears that way: the way round answers nothing")
	local ps = N.stops(V.frame)
	check(N.move(ps, tf, "left") == newcomer, "and the game's guess takes the press to it (" .. nm(N, N.move(ps, tf, "left")) .. ")")
	newcomer:Hide()
	check(pad.go(tf, "left") == tl, "gone again: round again")
	tl:Hide()
	check(pad.go(tf, "left") == nil, "the far end hidden: nothing (the game takes no hidden stop)")
	tl:Show()
	-- something out of sight that way (scrolled away) doesn't count
	local function st(name, x, y, inView) return { b = { name = name }, x = x, y = y, w = 20, h = 20, inView = inView } end
	local a, bb, c, away = st("a", 0, 0), st("b", 40, 0), st("c", 80, 0), st("away", 120, 10, false)
	check(C:WrapTarget(c, "RIGHT", { a, bb, c, away }) ~= nil and C:WrapTarget(c, "RIGHT", { a, bb, c, away }).name == "a", "a stop out of sight that way: still round")
	-- the keyboard's suggestions too
	C:TypeIn(V.search); settle(M, 3)
	local kb = C.kb
	C:KeySet("l"); settle(M, 2); C:KeyLinks(kb)
	local chips = {}
	for _, c in ipairs(kb.chips) do if c:IsShown() and c.kbWord then chips[#chips + 1] = c end end
	check(#chips > 1 and pad.isWrap(pad.links[chips[1]].left) and pad.go(chips[1], "left") == chips[#chips], "the suggestions: round when pressed too")
	pad.back(kb); settle(M)
	S.check("bags, ways round when pressed", N, V.frame, C:FirstItem(V), V)
end

------------------------------------------------------------------------
-- 5. A currency's row, walked: the pin's row, then Move Up, Move Down or Stop Tracking
------------------------------------------------------------------------
do
	local n, M, pad, N = S.boot({ skin = "modern", tabPosition = "bottom" }, ITEMS)
	local V, C = n.Window.main, n.Controller
	n.Drawer:Show(); settle(M, 6)
	for _, r in ipairs(n.Drawer.frame.rows) do if r:IsShown() and r.key and not n.Currency:IsFavorite(r.key) then n.Currency:ToggleFavorite(r.key) end end
	n.Drawer:Refresh(); settle(M, 6)
	local rows = C:DrawerRows()
	check(#rows >= 2 and rows[1].up:IsShown() and rows[1].down:IsShown(), "(setup) two pinned currencies, their arrows showing")
	local r1, r2 = rows[1], rows[2]
	local into = n.Drawer.side == "left" and "right" or "left"
	check(pad.go(r1, "right") == r1.up and pad.go(r1.up, "right") == r1.down, "Right along the row: Move Up, then Move Down")
	check(pad.go(r1.down, "left") == r1.up and pad.go(r1.up, "left") == r1, "Left back to the row")
	check(pad.go(r1.up, "down") == r2.up and pad.go(r2.down, "up") == r1.down, "Up and Down: the same arrow on the next row")
	local out = pad.go(r1.down, into)
	check(n.Drawer.side ~= "left" or (out and out ~= true and not out.bsDrawerWord and out ~= r1), "the last button on toward the bags (" .. nm(N, out) .. ")")
	check(not pad.ignored[r1.up] and not pad.ignored[r1.down] and pad.ignored[r1.star], "its arrows are stops; its pin is the row's")
	-- the bags' row ends land on the rows, never on their buttons
	local els = C:Elements(V)
	local onBtn = false
	for _, e in ipairs(els) do
		if C:AtRowEdge(els, e, n.Drawer.side) then local t = pad.go(e.b, n.Drawer.side); if t and t ~= true and t.bsDrawerWord then onBtn = true end end
	end
	check(not onBtn, "from the bags: onto a currency's row, not its buttons")
	-- the prompt's words, and Select
	pad.select(V.frame, r1.up)
	check(C.SelectLabel() == "Move Up", "on Move Up the strip says Move Up (" .. tostring(C.SelectLabel()) .. ")")
	pad.select(V.frame, r1.down)
	check(C.SelectLabel() == "Move Down", "Move Down")
	local key1 = r1.key
	r1.down:OnSmartNavClick(); settle(M, 4)
	local after = C:DrawerRows()
	check(after[2] and after[2].key == key1, "Select on Move Down: it moves down")
	check(pad.current and pad.current:GetParent().key == key1 and pad.current.bsDrawerKind == "down", "the choice on its Move Down, where it went")
	check(C:MoreKind(V, after[2].up) == "currency", "More Actions on a button: its currency's menu")
	-- an item you track: Stop Tracking, then the next row
	n.Marks:Track(4306); n.Drawer:Refresh(); settle(M, 6)
	local tracked
	for _, r in ipairs(C:DrawerRows()) do if r.remove and r.remove:IsShown() then tracked = r end end
	check(tracked ~= nil, "(setup) an item you track, with its Stop Tracking")
	if tracked then
		check(pad.go(tracked, "right") == tracked.remove and pad.go(tracked.remove, "left") == tracked, "its row: Right to Stop Tracking, Left back")
		pad.select(V.frame, tracked.remove)
		check(C.SelectLabel() == "Stop Tracking", "the strip says Stop Tracking")
		local before = #C:DrawerRows()
		tracked.remove:OnSmartNavClick(); settle(M, 4)
		check(not n.Marks:IsTracked(4306) and #C:DrawerRows() == before - 1, "Select: it stops tracking it")
		check(pad.current and pad.current.bsDrawerRow, "and the choice is on a row still there (" .. nm(N, pad.current) .. ")")
	end
	S.check("the drawer's rows walked", N, V.frame, C:FirstItem(V), V)
	check((n.errors or 0) == 0, "the drawer: no errors")
end

------------------------------------------------------------------------
-- 6. The glow's shape, as the game hides a portrait
------------------------------------------------------------------------
do
	local n, M, pad, N = S.boot({ skin = "modern" })
	local C = n.Controller
	-- the game's own: the border changed, the texture hidden, its container left shown
	local function gameFrame()
		local f = CreateFrame("Frame", nil, UIParent)
		f.layoutType = "PortraitFrameTemplate"
		f.PortraitContainer = CreateFrame("Frame", nil, f)
		f.PortraitContainer.portrait = f.PortraitContainer:CreateTexture()
		f.GetPortrait = function(self) return self.PortraitContainer.portrait end
		return f
	end
	local f = gameFrame()
	f:GetPortrait():Hide()
	check(f.PortraitContainer:IsShown(), "(setup) the game's way: the portrait hidden, its container still shown")
	check(C:GlowShape(f) == "ButtonFrameTemplateNoPortrait", "the glow: the shape without a portrait (beta24 read the container)")
	local g = gameFrame()
	check(C:GlowShape(g) == "PortraitFrameTemplate", "a portrait showing: the portrait's shape")
	local m = gameFrame(); m.bsNoPortrait = true
	check(C:GlowShape(m) == "ButtonFrameTemplateNoPortrait", "BagSmith's own mark: without")
	-- the Loot Helper in Classic, with the game's ButtonFrameTemplate_HidePortrait
	local realCreate = _G.CreateFrame
	_G.CreateFrame = function(kind, name, parent, template)
		local fr = realCreate(kind, name, parent, template)
		if template == "PortraitFrameTemplate" then
			fr.layoutType = "PortraitFrameTemplate"
			fr.NineSlice = realCreate("Frame", nil, fr)
			fr.PortraitContainer = realCreate("Frame", nil, fr)
			fr.PortraitContainer.portrait = fr.PortraitContainer:CreateTexture()
			fr.GetPortrait = function(self) return self.PortraitContainer.portrait end
			fr.TitleContainer = realCreate("Frame", nil, fr); fr.TitleContainer.TitleText = fr.TitleContainer:CreateFontString()
		end
		return fr
	end
	_G.ButtonFrameTemplate_HidePortrait = function(self) self:GetPortrait():Hide() end
	n.db.skin = "classic"
	local ok = pcall(function() n.MakeRoom:Show() end); settle(M, 4)
	_G.CreateFrame = realCreate
	_G.ButtonFrameTemplate_HidePortrait = nil
	local h = n.MakeRoom.frame
	local chrome = h and h.classicState and h.classicState.chrome
	check(ok and chrome and chrome.PortraitContainer:IsShown() and not chrome:GetPortrait():IsShown(), "(setup) the Loot Helper in Classic, its portrait hidden the game's way")
	local face = h and h.ctlFace
	if face then C:ShowGlow(face, true) end
	local holder = face and face.ctlGlowHolders and face.ctlGlowHolders.classic
	check(holder and holder.layoutType == "ButtonFrameTemplateNoPortrait", "its glow: no portrait corner (" .. tostring(holder and holder.layoutType) .. ")")
end

------------------------------------------------------------------------
-- 7. The Loot Helper takes the controller from the loot window as it opens
------------------------------------------------------------------------
local loot = {}
_G.GetNumLootItems = function() return #loot end
_G.GetLootSlotType = function(i) return loot[i] and 1 or 0 end
_G.GetLootSlotLink = function(i) return loot[i] and ("|Hitem:" .. loot[i].id .. ":0|h[" .. loot[i].name .. "]|h") end
_G.GetLootSlotInfo = function(i) local l = loot[i]; if l then return "icon", l.name, l.qty or 1, nil, l.q or 1 end end
_G.LootSlot = function() end
do
	package.loaded.mock = nil
	local M = require("mock")
	local pad = dofile("tests/controller.lua")(M, { on = true })
	M.sizes[0] = 4; for b = 1, 5 do M.sizes[b] = 0 end
	M.put(0, 1, { id = 9701, name = "Broken Fang", q = 0, class = 15, subclass = 0, price = 3 })
	M.put(0, 2, { id = 9702, name = "Linen Belt", q = 1, class = 4, subclass = 1, price = 22, equip = "INVTYPE_WAIST" })
	M.put(0, 3, { id = 9703, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, price = 1 })
	M.put(0, 4, { id = 9703, name = "Linen Cloth", q = 1, count = 7, stack = 20, class = 7, subclass = 5, price = 1 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", makeRoom = true, makeRoomValue = "vendor" } }, whatsNewSeen = "2.4.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local realInfo = C_Item.GetItemInfo
	C_Item.GetItemInfo = function(id)
		local num = tonumber(tostring(id):match("item:(%d+)")) or id
		if num == 9710 then return "Shiny Ring", nil, 2, nil, nil, nil, nil, 1, nil, nil, 500 end
		return realInfo(id)
	end
	_G.LootFrame = CreateFrame("Frame", "LootFrame", UIParent); LootFrame.GetRight = function() return 300 end; LootFrame.GetTop = function() return 700 end
	-- the game: its loot window opens and takes the controller, and takes it again as the helper opens beside it
	local FCM = GamepadMode.FrameControlsManager
	LootFrame:Show()
	FCM:FrameShown(LootFrame)
	check(pad.focused == LootFrame, "(setup) the loot window has the controller")
	local h = n.MakeRoom:Frame()
	local retook = 0
	h:HookScript("OnShow", function() FCM:FrameHidden(LootFrame); FCM:FrameShown(LootFrame); retook = retook + 1 end)
	pad.target = nil
	loot = { { id = 9710, name = "Shiny Ring", q = 2 } }; M.fire("LOOT_OPENED")
	M.runTimers()   -- (the helper opens, a moment after the loot window)
	check(h:IsShown() and retook == 1, "(setup) the Loot Helper opens beside it, and the game's loot window took the controller back")
	for _ = 1, 4 do M.runTimers() end
	check(pad.focused == h, "the Loot Helper has the controller as it opens, not the loot window")
	local first = h.ctlFirst and h.ctlFirst(h)
	check(first and pad.target == first, "on the way to make room it chose")
	pad.back(h); M.runTimers()
	check(not h:IsShown() and pad.focused == LootFrame, "Back closes it, and the loot window has the controller again")
	-- the controller not on the windows (playing): it doesn't take it
	local C = n.Controller
	n.MakeRoom:Show(); for _ = 1, 4 do M.runTimers() end
	FCM:FrameHidden(LootFrame); FCM:FrameShown(LootFrame)
	check(h:IsShown() and h.ctlOpen and pad.focused == LootFrame, "(setup) the helper open, the loot window focused")
	FCM.isUIFocused = false
	C:TakeFocus(h)
	check(pad.focused == LootFrame, "with the controller not on the windows (playing), the helper doesn't take it")
	FCM.isUIFocused = true
	pad.target = nil
	C:TakeFocus(h)
	check(pad.focused == h and pad.target == first, "and on them, it does, on the way it chose")
	check((n.errors or 0) == 0, "the Loot Helper: no errors")
end

------------------------------------------------------------------------
-- 8. Move & Size: Back to Quick Setup once A is let go; Done from Settings
------------------------------------------------------------------------
do
	package.loaded.mock = nil; package.loaded.layout = nil
	local M = require("mock")
	local G = dofile("tests/layout.lua"); G.install(M)
	local pad = dofile("tests/controller.lua")(M, { on = true })
	M.sizes[0] = 16
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 10 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type" } }, whatsNewSeen = "2.4.0", quickOffered = true }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local C, V, P, QS = n.Controller, n.Window.main, n.SettingsPanel, n.QuickSetup
	local function settleM() for _ = 1, 8 do M.runTimers() end end
	local function moveWords() local h = V.ctlMove; return (h and h.ctlStrip) and pad.prompts(h.ctlStrip) or {} end
	QS:Open(false); settleM()
	local at
	for i, st in ipairs(QS.STEPS) do if st.key == "place" then at = i end end
	QS:Go(at); settleM()
	local go
	for _, w in ipairs(P.pools.btn or {}) do if w:IsShown() and w.label:GetText() == "Move & Size Now" then go = w end end
	go.onClick(go); settleM()
	check(C:MovingSizing(V) and has(moveWords(), "PAD1 Back to Quick Setup"), "(setup) Move & Size from Quick Setup: A says Back to Quick Setup")
	pad.press("PAD1")
	check(not C:MovingSizing() and not QS:IsOpen(), "A pressed: Move & Size ends, Quick Setup waits for A to be let go")
	check(C.catcher and C.catcher:IsShown(), "BagSmith keeps that press to its end (nothing of it reaches another window)")
	pad.release("PAD1")
	check(QS:IsOpen(), "A let go: Quick Setup back at once")
	settleM()
	check(QS:IsOpen() and P.frame:IsShown() and QS.step == at, "on Place Your Bags")
	check(pad.focused == P.frame and pad.current == QS.buttons.next, "the controller on Next")
	-- a slip in bringing it back is shown, not swallowed
	local seen
	local realEH = _G.geterrorhandler
	_G.geterrorhandler = function() return function(e) seen = e end end
	local realOpen = QS.Open
	go = nil
	for _, w in ipairs(P.pools.btn or {}) do if w:IsShown() and w.label:GetText() == "Move & Size Now" then go = w end end
	go.onClick(go); settleM()
	QS.Open = function() error("Quick Setup failed to open") end
	pad.press("PAD1"); pad.release("PAD1"); settleM()
	QS.Open = realOpen
	_G.geterrorhandler = realEH
	check(type(seen) == "string" and seen:find("Quick Setup failed to open", 1, true) ~= nil, "an error bringing Quick Setup back is shown (BugSack), not swallowed")
	QS:Open(false); settleM(); P:Hide(); settleM()
	-- held to its end, even with nothing else wanting the press
	C:MoveSizeStart(V); settleM()
	C.boundView, C.popupFocus = nil, nil
	local realBind = C.BindKeys
	C.BindKeys = function() end   -- (the bags not taking their keys back: only that press keeps it)
	pad.press("PAD1")
	check(not C:MovingSizing() and C.catcher:IsShown(), "Done pressed, nothing else wanting it: the press kept to its end")
	pad.release("PAD1")
	check(not C.catcher:IsShown(), "and let go after it")
	C.BindKeys = realBind
	settleM()
	-- from Settings: Done
	P:Show(); settleM()
	C:MoveSizeStart(V, { fromSetup = true, onEnd = function() end }); settleM()
	check(has(moveWords(), "PAD1 Done") and not has(moveWords(), "PAD1 Back to Quick Setup"), "from Settings: A says Done (" .. table.concat(moveWords(), ", ") .. ")")
	pad.press("PAD1"); pad.release("PAD1"); settleM()
	check(not C:MovingSizing(), "and ends it")
	check((n.errors or 0) == 0, "Move & Size: no errors")
end

------------------------------------------------------------------------
-- The notes and the version
------------------------------------------------------------------------
do
	local log = io.open("BagSmith/CHANGELOG.md"):read("*a")
	local sec = ("\n" .. log):match("\n## 2%.5%.0\n(.-)\n## ")
	local flat = sec:gsub("\n%s*", " ")
	for _, words in ipairs({ "straight across from every row as soon as it opens", "Right moves along it to Move Up, Move Down or Stop Tracking", "The Loot Helper takes your gamepad as soon as it opens", "Global Inventory shows a Loading line", "it opens much faster" }) do   -- (by design since 2.5.0-beta28, Shweep: "change it all to Gamepad")
		check(RELEASED_25 or flat:find(words, 1, true) ~= nil, "the notes: " .. words)   -- (by design since 2.5.0: RELEASED_25)
	end
	local toc = io.open("BagSmith/BagSmith.toc"):read("*a")
	check(RELEASED_25 or (tonumber(toc:match("## Version: 2%.5%.0%-beta(%d+)")) or 0) >= 25, "the version: 2.5.0-beta25 (or a later beta)")   -- (by design since 2.5.0-beta26: on to the next beta)   -- (by design since 2.5.0: RELEASED_25)
end
