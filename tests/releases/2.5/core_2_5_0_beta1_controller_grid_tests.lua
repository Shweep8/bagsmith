-- ======== 2.5.0-beta1: controller support, the grid (which button is next to which) ========
-- Controller support, built in (Shweep: "Baganator works perfectly as it is written with a gamepad. So we need to do
-- what they did including any edge cases they specifically handled for"; the plan: docs/gamepad in the private repo).
-- The game's own navigation can't reach a button scrolled out of view in an addon's list, and its nearest-button guess
-- trips over sections, short last rows and sections side by side; so BagSmith links each button of its list to its
-- neighbours from its own layout (Core/Controller.lua, Controller:Neighbours and Controller:Link), and the game follows
-- the links. This set checks the rules on a laid-out example, then on the real layout.

package.loaded.mock = nil
local M = require("mock")
local pad = dofile("tests/controller.lua")(M, { on = true })
M.sizes[0] = 16
for b = 1, 5 do M.sizes[b] = 0 end
local function cloth(id, name, slot, count) M.put(0, slot, { id = id, name = name, q = 1, count = count or 5, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 10 }) end
local function food(id, name, slot) M.put(0, slot, { id = id, name = name, q = 1, count = 4, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 5 }) end
local CLOTH = { "Linen Cloth", "Wool Cloth", "Silk Cloth", "Mageweave Cloth", "Runecloth", "Felcloth", "Mooncloth", "Netherweave Cloth", "Heavy Leather", "Thick Leather", "Rugged Leather", "Light Leather" }
for i, name in ipairs(CLOTH) do cloth(3000 + i, name, i) end
food(117, "Tough Jerky", 13); food(4536, "Shiny Red Apple", 14)
_G.BagSmithCharDB = { version = 1, firstSeen = {} }
_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = "2.4.0" }
local n = M.loadAddon("BagSmith")
M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
local C = n.Controller

------------------------------------------------------------------------
-- The rules, on a laid-out example
------------------------------------------------------------------------
-- Section A in the left column: its header, a row of four, a short last row of one; section B under it: its header and
-- two items; section C beside A: its header and one item.
local function el(name, x, y, w, h, item, lane)
	local b = { name = name }
	if item then b.inLane = lane else b.laneId = lane end
	return { b = b, x = x, y = y, w = w, h = h, item = item }
end
local A = el("A", 0, 0, 300, 20, false, "A")
local a1, a2, a3, a4 = el("a1", 8, 24, 30, 30, true, "A"), el("a2", 40, 24, 30, 30, true, "A"), el("a3", 72, 24, 30, 30, true, "A"), el("a4", 104, 24, 30, 30, true, "A")
local a5 = el("a5", 8, 58, 30, 30, true, "A")
local B = el("B", 0, 92, 300, 20, false, "B")
local b1, b2 = el("b1", 8, 116, 30, 30, true, "B"), el("b2", 40, 116, 30, 30, true, "B")
local Cc = el("C", 320, 0, 300, 20, false, "C")
local c1 = el("c1", 328, 24, 30, 30, true, "C")
local N = C:Neighbours({ A, a1, a2, a3, a4, a5, B, b1, b2, Cc, c1 })
local function go(e, d) local t = N[e.b][d]; return t and t.name or "-" end
check(go(A, "DOWN") == "a1", "a section header goes down to its first item (" .. go(A, "DOWN") .. ")")
check(go(a1, "UP") == "A" and go(a3, "UP") == "A", "the top row goes up to its header")
check(go(a3, "DOWN") == "a5" and go(a4, "DOWN") == "a5", "from any column of a row, down reaches the short last row (" .. go(a3, "DOWN") .. ", " .. go(a4, "DOWN") .. ")")
check(go(a5, "UP") == "a1", "and up from it, the item above it")
check(go(a5, "DOWN") == "B" and go(B, "UP") == "a5", "the last row goes down to the next section's header, and back up")
check(go(B, "DOWN") == "b1", "that header goes down to its first item")
check(go(a1, "RIGHT") == "a2" and go(a2, "LEFT") == "a1", "right and left along a row")
check(go(a4, "RIGHT") == "c1" and go(c1, "LEFT") == "a4", "the end of a row goes right into the section beside it, and back")
check(go(A, "RIGHT") == "C" and go(Cc, "LEFT") == "A", "headers side by side, right and left")
check(go(a5, "RIGHT") == "B", "a row with nothing to its right: on to the next row's first, in its own column (" .. go(a5, "RIGHT") .. ")")
check(go(a5, "LEFT") == "a4", "and left at a row's start: the last of the row above, in its own column, not the section beside it (" .. go(a5, "LEFT") .. ")")
check(go(c1, "DOWN") == "a5", "nothing below in its own column: the nearest row below beside it (" .. go(c1, "DOWN") .. ")")
check(go(A, "UP") == "-" and go(Cc, "UP") == "-" and go(b2, "DOWN") == "-", "the list's top and bottom edges: no link, the game's own navigation takes over (the toolbar, the footer)")
check(go(b2, "RIGHT") == "-" and go(b1, "LEFT") == "B", "the last item: nothing to its right; a section's first item: left to the row above, its own header (" .. go(b1, "LEFT") .. ")")
-- sections side by side whose rows don't line up (a taller header on one side): down stays in its own column, even
-- with a row of the section beside it a little nearer
do
	local P, p1, p2 = el("P", 0, 0, 300, 20, false, "P"), el("p1", 8, 24, 30, 30, true, "P"), el("p2", 8, 58, 30, 30, true, "P")
	local Q, q1, q2 = el("Q", 320, 0, 300, 18, false, "Q"), el("q1", 328, 21, 30, 30, true, "Q"), el("q2", 328, 55, 30, 30, true, "Q")
	local N2 = C:Neighbours({ P, p1, p2, Q, q1, q2 })
	local function go2(e, d) local t = N2[e.b][d]; return t and t.name or "-" end
	check(go2(p1, "DOWN") == "p2" and go2(q1, "DOWN") == "q2", "rows that don't line up beside it: down stays in its own section's column (" .. go2(p1, "DOWN") .. ", " .. go2(q1, "DOWN") .. ")")
	check(go2(p2, "UP") == "p1" and go2(q2, "UP") == "q1", "and up (" .. go2(p2, "UP") .. ", " .. go2(q2, "UP") .. ")")
end

------------------------------------------------------------------------
-- The real layout: By Section in Icons view
------------------------------------------------------------------------
local V = n.Window.main
V:SetPref("view", "icons"); V:SetPref("grp", "type"); n:RefreshViews(true); M.runTimers()
n.Window:Show(); for _ = 1, 4 do M.runTimers() end
check(V.frame:IsShown() and n.Controller.registered[V], "(setup) the bags open, announced to the game")
local heads, items = {}, {}
for _, b in ipairs(V.used or {}) do
	if b:IsShown() then
		if b.laneId ~= nil and not b.rec then heads[b.laneId] = b elseif b.rec then items[#items + 1] = b end
	end
end
check(#items == 14 and next(heads) ~= nil, "(setup) 14 items under their section headers (" .. #items .. ")")
local linked = 0
for _, b in ipairs(items) do if pad.links[b] then linked = linked + 1 end end
check(linked == #items, "every item has its links (" .. linked .. " of " .. #items .. ")")
-- each header goes down to the first item of its own section
local okHeads, firstOf = true, {}
for _, b in ipairs(items) do
	local x, y = C.Place(b)
	local f = firstOf[b.inLane]
	if not f or y < f.y - 0.5 or (math.abs(y - f.y) <= 0.5 and x < f.x) then firstOf[b.inLane] = { b = b, x = x, y = y } end
end
for id, h in pairs(heads) do
	if firstOf[id] and pad.go(h, "down") ~= firstOf[id].b then okHeads = false end
	if firstOf[id] and pad.go(firstOf[id].b, "up") ~= h then okHeads = false end
end
check(okHeads, "each section header goes down to its first item, and that item back up to it")
-- across a row, right then left comes back
local okRow = true
for _, b in ipairs(items) do
	local r = pad.go(b, "right")
	if r and r.rec and r.inLane == b.inLane and pad.go(r, "left") ~= b then okRow = false end
end
check(okRow, "right then left along a row comes back to the same item")
-- the first item in reading order, found here from the layout itself: the top row's leftmost
local topLeft
for _, b in ipairs(items) do
	local x, y = C.Place(b)
	if not topLeft or y < topLeft.y - 0.5 or (math.abs(y - topLeft.y) <= 0.5 and x < topLeft.x) then topLeft = { b = b, x = x, y = y } end
end
check(pad.target == C:FirstItem(V) and topLeft and pad.target == topLeft.b, "the selection starts on the first item: the top row's leftmost")
-- a redraw that changes nothing sets nothing again
local before = pad.setCalls
C:Link(V)
check(pad.setCalls == before, "a redraw that moves nothing changes no link (" .. (pad.setCalls - before) .. " calls)")
check((n.errors or 0) == 0, "no errors")
