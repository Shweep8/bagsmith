-- ======== 2.5.0-beta23: tabs by their lines, a campfire put down with the mouse, "Gamepad Testing" ========
-- 1. legendiguess on beta22 (Discord, "[BETA][Controller] Navigation with dpad skips some item sections", two GIFs of
--    Split View with the tabs on the left; "maybe some of this is intentional scenario"); Shweep: "so basically moving
--    from tabs into sections is a little odd, it's not a true left to right feeling", "yes build beta23". Every tab led
--    into the list to the item chosen last (or the handle), passing over the sections beside it; a row's first item
--    led out to the current tab. Now tabs at a side go by their lines (Core/Controller.lua, C:SideLines, C:LinkEdges,
--    C:Link): a tab (or the handle) to the list's stop on its line nearest the tabs, shown in the list; a row's end to
--    the piece on its line (the handle first); the nearest line where nothing is on it; read again as the list
--    scrolls. Tabs along the bottom as before.
-- 2. Shweep on beta22's campfire: "now no way to drop it onto the ground to use"; his chat tests ("/use [@cursor]"
--    nothing, "/stopspelltarget" "yes goes away", "/use [@player]" "nope") and players' reports of the same since a
--    game update. Use is no longer kept for it; Back stays on the game's stop; the prompt says the mouse puts it down.
-- 3. Special Thanks: "legendiguess - Gamepad Testing" (Shweep: "Gamepad with a lowercase p next time").
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local S = dofile("tests/navsweep.lua")
local settle = S.settle

local function item(id, name, class, sub, typ, subName)
	return { id = id, name = name, q = 1, count = 1, stack = 20, class = class, subclass = sub, type = typ, sub = subName, price = 1 }
end
-- the tester's bags, near enough: a short section on the left (Consumables), a tall one beside it (Trade Goods), then
-- Recipes and Quest side by side
local BAG0, BAG1 = {}, {}
for i = 1, 2 do BAG0[#BAG0 + 1] = item(100 + i, "Food " .. i, 0, 5, "Consumable", "Food & Drink") end
for i = 1, 14 do BAG0[#BAG0 + 1] = item(200 + i, "Cloth " .. i, 7, 5, "Trade Goods", "Cloth") end
for i = 15, 24 do BAG1[#BAG1 + 1] = item(200 + i, "Cloth " .. i, 7, 5, "Trade Goods", "Cloth") end
for i = 1, 3 do BAG1[#BAG1 + 1] = item(300 + i, "Recipe " .. i, 9, 1, "Recipe", "Leatherworking") end
for i = 1, 3 do BAG1[#BAG1 + 1] = item(400 + i, "Quest " .. i, 12, 0, "Quest", "Quest") end

local function bootSplit(side, extra)
	local p = { skin = "modern", splitView = true, tabPosition = side, tabBottom = "below", fixW = 700, fixH = 360 }
	for k, v in pairs(extra or {}) do p[k] = v end
	local n, M, pad, N = S.boot(p, BAG0)
	for i, it in ipairs(BAG1) do M.put(1, i, it) end
	M.fire("BAG_UPDATE", 1); M.fire("BAG_UPDATE_DELAYED"); settle(M, 4)
	local V, C = n.Window.main, n.Controller
	n:RefreshViews(true); settle(M, 8)
	C:Link(V, true); settle(M, 3)
	return n, M, pad, N, V, C
end
local function nm(b)
	if b == nil then return "-" end
	if b == true then return "held" end
	if b.rec then return tostring(b.rec.name) end
	if b.laneId then return "header " .. tostring(b.laneId) end
	return (b.GetName and b:GetName()) or "a button"
end
-- the screen, read on its own: a rectangle's middle height; the list's stops shown in its scroll area
local function rect(b)
	local l, bt, w, h = b:GetRect()
	if not l then return nil end
	return { b = b, x = l, w = w, h = h, my = bt + h / 2 }
end
local function shownStops(V, C)
	local L, B, W, H = V.scroll:GetRect()
	local out = {}
	for _, e in ipairs(C:Elements(V)) do
		local r = rect(e.b)
		if r and r.my > B and r.my < B + H then out[#out + 1] = r end
	end
	return out
end
local function onLine(a, b) return math.abs(a.my - b.my) <= math.max(a.h, b.h) / 2 end
-- what's beside r on its line among cands, nearest across (key), then nearest line; else the nearest line's
local function besideOf(r, cands, key)
	local best, bk, bd, near, nd, nk
	for _, c in ipairs(cands) do
		local d, k = math.abs(c.my - r.my), key(c)
		if onLine(c, r) and (not bk or k < bk - 1 or (math.abs(k - bk) <= 1 and d < bd)) then best, bk, bd = c, k, d end
		if not nd or d < nd - 1 or (math.abs(d - nd) <= 1 and k < nk) then near, nd, nk = c, d, k end
	end
	return (best or near) and (best or near).b or nil, best ~= nil
end
local function find(V, name) for _, b in ipairs(V.used) do if b:IsShown() and b.rec and b.rec.name == name then return b end end end
-- (by design since 2.5.0-beta27, Shweep on beta26: "it would feel better if it went to the bandage in the section beside
-- it") in Split View, a row's end with the section beside it that way goes across to it (C:Neighbours' second answer),
-- not out to the tabs; only the column nearest the tabs (or a section with none beside it) goes out
local function besideWay(C, V, b, d)
	local _, bs = C:Neighbours(C:Elements(V), { split = V.twoColumn })
	return bs and bs[b] and bs[b][d] or nil
end

------------------------------------------------------------------------
-- 1. Tabs on the left, Split View: the tester's bags
------------------------------------------------------------------------
do
	local n, M, pad, N, V, C = bootSplit("left")
	local side, h, cur, tabs = C:EdgePieces(V)
	check(V.twoColumn and side == "left" and h == nil and #tabs >= 5, "(setup) Split View, tabs on the left (" .. tostring(side) .. ", " .. #tabs .. " tabs)")
	local food, cloth1 = find(V, "Food 1"), find(V, "Cloth 1")
	check(food and cloth1 and rect(food).x < rect(cloth1).x - 100, "(setup) Consumables on the left, Trade Goods beside it")
	-- the tester's case: last on Trade Goods, then out to the tabs and back in beside Consumables
	pad.select(V.frame, cloth1); settle(M)
	local foodTab
	for _, t in ipairs(tabs) do if onLine(rect(t), rect(food)) then foodTab = t end end
	check(foodTab ~= nil, "(setup) a tab sits beside Consumables' row")
	check(pad.go(foodTab, "right") == food, "Right from the tab beside Consumables goes to Consumables, not back to Trade Goods where you were (" .. nm(pad.go(foodTab, "right")) .. ")")
	-- every tab: what's beside it, read from the screen
	local shown = shownStops(V, C)
	local function inKey(c) return c.x end
	local bad = {}
	for i, t in ipairs(tabs) do
		local want = besideOf(rect(t), shown, inKey)
		if pad.go(t, "right") ~= want then bad[#bad + 1] = ("tab %d: %s, not %s"):format(i, nm(pad.go(t, "right")), nm(want)) end
	end
	check(#bad == 0, "every tab's Right goes to what's beside it on its line (else the nearest line)" .. (#bad > 0 and (": " .. table.concat(bad, "; ")) or ""))
	-- a row whose left has nothing in the list (Trade Goods' second row, the left column empty there): out to the tab
	-- on its line, not the current tab
	local row2
	for _, e in ipairs(C:Elements(V)) do
		if e.item and e.b.rec.name:find("^Cloth") and C:AtRowEdge(C:Elements(V), e, "left") and e.b ~= cloth1 then
			local r = rect(e.b)
			if not row2 or r.my > rect(row2).my then row2 = e.b end
		end
	end
	local function outKey(c) return -(c.x + c.w) end
	local tabR = {}
	for _, t in ipairs(tabs) do tabR[#tabR + 1] = rect(t) end
	local wantOut, onIt = besideOf(rect(row2), tabR, outKey)
	local across = row2 and besideWay(C, V, row2, "LEFT")
	check(row2 and onIt and across and across.rec and across.rec.name:find("^Food") and pad.go(row2, "left") == across, "Left from Trade Goods' next row (nothing left of it on its line) goes across to Consumables, the section beside it, not out to the tab on its line (" .. nm(pad.go(row2, "left")) .. ")")   -- (by design since 2.5.0-beta27: across, not out)
	check(pad.go(wantOut, "right") == row2, "and Right from that tab comes straight back")
	-- every row's first stop: out to the tab on its line
	bad = {}
	local els = C:Elements(V)
	local outs = 0
	for _, e in ipairs(els) do
		if C:AtRowEdge(els, e, "left") then
			local r = rect(e.b)
			local want = besideWay(C, V, e.b, "LEFT") or (r and besideOf(r, tabR, outKey))   -- (by design since 2.5.0-beta27)
			if not besideWay(C, V, e.b, "LEFT") then outs = outs + 1 end
			if r and pad.go(e.b, "left") ~= want then bad[#bad + 1] = ("%s: %s, not %s"):format(nm(e.b), nm(pad.go(e.b, "left")), nm(want)) end
		end
	end
	check(#bad == 0 and outs > 0, "every row's first stop goes Left to the tab on its line, or (since beta27) across to the section beside it" .. (#bad > 0 and (": " .. table.concat(bad, "; ")) or ""))
	-- inside a row, Left stays in the list (Trade Goods' first item, Consumables beside it)
	check(pad.go(cloth1, "left") ~= nil and pad.go(cloth1, "left").rec ~= nil, "a row with Consumables to its left: Left stays in the list, as before (" .. nm(pad.go(cloth1, "left")) .. ")")
	-- the list scrolled: the tabs follow what's shown beside them
	local last = find(V, "Quest 3")
	pad.select(V.frame, last); settle(M)
	local scrolled = (V.scroll:GetVerticalScroll() or 0) > 0
	check(scrolled, "(setup) choosing Quest scrolls the list down")
	shown = shownStops(V, C)
	bad = {}
	for i, t in ipairs(tabs) do
		local want = besideOf(rect(t), shown, inKey)
		if pad.go(t, "right") ~= want then bad[#bad + 1] = ("tab %d: %s, not %s"):format(i, nm(pad.go(t, "right")), nm(want)) end
	end
	check(#bad == 0, "scrolled: every tab's Right goes to what's beside it now" .. (#bad > 0 and (": " .. table.concat(bad, "; ")) or ""))
	local tabsAt = {}
	for _, t in ipairs(tabs) do tabsAt[t] = true end
	local into = true
	for _, t in ipairs(tabs) do
		local to = pad.go(t, "right")
		local r = to and rect(to)
		local L, B, W, H = V.scroll:GetRect()
		if not (r and r.my > B and r.my < B + H) then into = false end
	end
	check(into, "never to a stop scrolled out of sight")
	-- and the rows' way out, read again as the list scrolled: each row's first stop in sight, the tab on its line now
	bad = {}
	els = C:Elements(V)
	local L, B, W, H = V.scroll:GetRect()
	for _, e in ipairs(els) do
		if C:AtRowEdge(els, e, "left") then
			local r = rect(e.b)
			if r and r.my > B and r.my < B + H then
				local want = besideWay(C, V, e.b, "LEFT") or besideOf(r, tabR, outKey)   -- (by design since 2.5.0-beta27)
				if pad.go(e.b, "left") ~= want then bad[#bad + 1] = ("%s: %s, not %s"):format(nm(e.b), nm(pad.go(e.b, "left")), nm(want)) end
			end
		end
	end
	check(#bad == 0, "scrolled: every row's first stop in sight goes Left to the tab on its line now, or (since beta27) across to the section beside it" .. (#bad > 0 and (": " .. table.concat(bad, "; ")) or ""))
	-- the links settle: linked, then linked again with nothing changed, the second sets nothing (no churn for the
	-- game's navigation, which looks for the window's buttons again whenever a link changes)
	C:Link(V); settle(M, 2)
	local calls = pad.setCalls
	C:Link(V); settle(M, 2)
	check(pad.setCalls == calls, "linked again, nothing changed: nothing set again (" .. (pad.setCalls - calls) .. " set)")
	check((n.errors or 0) == 0, "tabs on the left: no errors")
end

-- the sweep (a window tall enough for the whole list: the sweep's model of the game follows a link only to a stop in
-- view): every stop reached, every press along its row or column, the tabs' ways in and out by design
for _, side in ipairs({ "left", "right" }) do
	local n, M, pad, N, V, C = bootSplit(side, { fixH = 640 })
	check((V:ScrollRange() or 0) == 0, "(setup) " .. side .. ": the whole list shows")
	S.check("Split View, tabs on the " .. side, N, V.frame, C:FirstItem(V), V)
end

-- the pick on a line, alone: equally near across, the nearer line wins; nothing on the line, the nearest line
do
	local n, M, pad, N, V, C = bootSplit("left")
	local LB = C.LineBest
	local key = function(c) return c.x end
	local header, row = { b = "header", x = 0, w = 300, h = 26, my = 92 }, { b = "row", x = 0, w = 37, h = 37, my = 84 }
	check(LB({ header, row }, 80, 40, key).b == "row", "two on the line, as near across: the nearer line (the row, not the header above it)")
	local far = { b = "far", x = 0, w = 37, h = 37, my = 300 }
	local near2 = { b = "near", x = 50, w = 37, h = 37, my = 150 }
	check(LB({ far, near2 }, 80, 40, key).b == "near", "none on the line: the nearest line, though further across")
end

------------------------------------------------------------------------
-- 2. Tabs on the right, inside the window, and with the handle
------------------------------------------------------------------------
do
	local n, M, pad, N, V, C = bootSplit("right")
	local side, _, _, tabs = C:EdgePieces(V)
	check(side == "right" and #tabs >= 5, "(setup) tabs on the right")
	local shown = shownStops(V, C)
	local bad = {}
	for i, t in ipairs(tabs) do
		local want = besideOf(rect(t), shown, function(c) return -(c.x + c.w) end)
		if pad.go(t, "left") ~= want then bad[#bad + 1] = ("tab %d: %s, not %s"):format(i, nm(pad.go(t, "left")), nm(want)) end
	end
	check(#bad == 0, "tabs on the right: every tab's Left goes to what's beside it" .. (#bad > 0 and (": " .. table.concat(bad, "; ")) or ""))
	local tabR = {}
	for _, t in ipairs(tabs) do tabR[#tabR + 1] = rect(t) end
	local els = C:Elements(V)
	bad = {}
	for _, e in ipairs(els) do
		if C:AtRowEdge(els, e, "right") then
			local r = rect(e.b)
			local want = r and besideOf(r, tabR, function(c) return c.x end)
			-- (a section header's own buttons sit right of its name: the last of them leads out)
			local from = e.b
			local row = C:HeaderRow(e.b)
			if #row > 0 then from = row[#row] end
			if r and pad.go(from, "right") ~= want then bad[#bad + 1] = ("%s: %s, not %s"):format(nm(e.b), nm(pad.go(from, "right")), nm(want)) end
		end
	end
	check(#bad == 0, "and every row's last stop goes Right to the tab on its line" .. (#bad > 0 and (": " .. table.concat(bad, "; ")) or ""))
end
-- a section header with its own button (Clear Recent) at a row's right end, tabs on the right: the last of its own
-- buttons leads out, to the tab on the header's line, read again as the list scrolls
do
	local n, M, pad, N, V, C = bootSplit("right", { recentSection = true, splitViewRecentWide = true })
	n.RecentRecords = function() return { n.items[1] } end
	n:Set("recentSection", false); settle(M); n:Set("recentSection", true); settle(M, 6)
	C:Link(V, true); settle(M, 3)
	local recent
	for _, b in ipairs(V.used) do if b:IsShown() and b.laneId == "~recent" and not b.rec then recent = b end end
	local row = recent and C:HeaderRow(recent) or {}
	check(recent and #row > 0 and row[#row] == recent.clearRecent, "(setup) Recent across the top, its Clear Recent right of its name")
	local _, _, _, tabs = C:EdgePieces(V)
	local tabR = {}
	for _, t in ipairs(tabs) do tabR[#tabR + 1] = rect(t) end
	local key = function(c) return c.x end
	check(recent and pad.go(recent, "right") == recent.clearRecent and pad.go(recent.clearRecent, "right") == besideOf(rect(recent), tabR, key), "Right along the header to Clear Recent, then out to the tab on the header's line")
	local last
	for _, e in ipairs(C:Elements(V)) do if e.item and (not last or e.y > last.y) then last = e end end
	pad.select(V.frame, last.b); settle(M)
	check((V.scroll:GetVerticalScroll() or 0) > 0, "(setup) the list scrolled down")
	local want = besideOf(rect(recent), tabR, key)
	check(pad.go(recent.clearRecent, "right") == want and pad.go(recent, "right") == recent.clearRecent, "scrolled: still Clear Recent, then the tab on the header's line now")
end

for _, side in ipairs({ "left", "right" }) do
	local n, M, pad, N, V, C = bootSplit(side, { tabBottom = "inside" })
	local sideK, _, _, tabs, inside = C:EdgePieces(V)
	local toList = side == "left" and "right" or "left"
	local shown = shownStops(V, C)
	local key = side == "left" and function(c) return c.x end or function(c) return -(c.x + c.w) end
	local bad = {}
	for i, t in ipairs(tabs) do
		local want = besideOf(rect(t), shown, key)
		if pad.go(t, toList) ~= want then bad[#bad + 1] = ("tab %d: %s, not %s"):format(i, nm(pad.go(t, toList)), nm(want)) end
	end
	check(sideK == side and inside and #bad == 0, "tabs inside on the " .. side .. ": by their lines too" .. (#bad > 0 and (": " .. table.concat(bad, "; ")) or ""))
end
for _, side in ipairs({ "left", "right" }) do
	local n, M, pad, N, V, C = bootSplit(side, { tabsCollapsible = true })
	local sideK, h, _, tabs = C:EdgePieces(V)
	check(h ~= nil and #tabs > 0, "(setup) " .. side .. ": the handle, the tabs out")
	local toList, away = side == "left" and "right" or "left", side == "left" and "left" or "right"
	local hr = rect(h)
	local onH = {}
	for _, t in ipairs(tabs) do if onLine(rect(t), hr) then onH[#onH + 1] = t end end
	local ok = #onH > 0
	for _, t in ipairs(onH) do if pad.go(t, toList) ~= h then ok = false end end
	check(ok, side .. ": a tab on the handle's line goes to the handle (it sits between)")
	local key = side == "left" and function(c) return c.x end or function(c) return -(c.x + c.w) end
	local want = besideOf(hr, shownStops(V, C), key)
	check(pad.go(h, toList) == want, side .. ": the handle goes into the list beside it (" .. nm(pad.go(h, toList)) .. ")")
	local tabR = {}
	for _, t in ipairs(tabs) do tabR[#tabR + 1] = rect(t) end
	local tw = besideOf(hr, tabR, side == "left" and function(c) return -(c.x + c.w) end or function(c) return c.x end)
	check(pad.go(h, away) == tw, side .. ": and out to the tab on its line")
	-- the tabs folded: only the handle, every row's end leads to it
	V:ToggleTabsFold(); settle(M, 4); C:Link(V, true); settle(M, 2)
	local s2, h2, _, tabs2 = C:EdgePieces(V)
	local els = C:Elements(V)
	local all = h2 ~= nil and #tabs2 == 0
	for _, e in ipairs(els) do
		if C:AtRowEdge(els, e, side) then
			local from = e.b
			local row = side == "right" and C:HeaderRow(e.b) or {}
			if #row > 0 then from = row[#row] end
			local across = besideWay(C, V, e.b, away:upper())   -- (by design since 2.5.0-beta27: across to the section beside)
			if pad.go(from, away) ~= (across or h2) then all = false end
		end
	end
	check(all, side .. ": the tabs folded away: every row's end leads to the handle (since beta27, in Split View, across where the section beside it is that way)")
end

------------------------------------------------------------------------
-- 3. Tabs along the bottom: as before (back to the item chosen last)
------------------------------------------------------------------------
do
	local n, M, pad, N, V, C = bootSplit("bottom")
	local side, h, cur, tabs = C:EdgePieces(V)
	check(side == "bottom" and #tabs > 0, "(setup) tabs along the bottom")
	local b = find(V, "Cloth 3")
	pad.select(V.frame, b); settle(M)
	local ok = true
	for _, t in ipairs(tabs) do if pad.go(t, "up") ~= (h or b) then ok = false end end
	check(ok, "the tabs along the bottom still lead back to the item chosen last")
	check(C:SideLines(V) == nil, "(no lines read for them)")
end

------------------------------------------------------------------------
-- 4. A campfire with a controller: the mouse puts it down, Back cancels
------------------------------------------------------------------------
do
	package.loaded.mock = nil
	local M = require("mock")
	local pad = dofile("tests/controller.lua")(M, { on = true })
	M.sizes[0] = 16
	M.put(0, 3, { id = 45001, name = "Cozy Sleeping Bag", q = 1, count = 1, stack = 1, class = 15, subclass = 0, type = "Miscellaneous", sub = "Junk", price = 0 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons" } }, whatsNewSeen = "2.4.0", quickOffered = true }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	n.Window:Show(); for _ = 1, 6 do M.runTimers() end
	local C, V = n.Controller, n.Window.main
	local function bound(key) local b = pad.bindings[key]; return b and (b.name or b.cmd) or nil end
	local bag
	for _, b in ipairs(V.used) do if b:IsShown() and b.rec and b.rec.itemID == 45001 then bag = b end end
	pad.select(V.frame, bag); settle(M, 4)
	pad.press("PAD3")
	pad.targeting, pad.place = true, true
	M.fire("CURRENT_SPELL_CAST_CHANGED")
	ToggleAllBags(); settle(M, 4)
	check(not V.frame:IsShown() and bound("PAD3") == nil, "it waits, the bags closed: Use is the game's own (nothing of BagSmith's on it)")
	check(bound("PAD2") == C.STOP_BUTTON, "Back is the game's stop: it cancels it")
	local note = C.placeNote
	check(note and note:IsShown() and note:GetText() == "Click the ground with your mouse to put it down.", "a line near the bottom of the screen: \"" .. tostring(note and note:GetText()) .. "\"")
	local p = note and note.points and note.points[1]
	check(p and p[1] == "BOTTOM" and p[2] == C.placeHolder and p[#p] > 0, "above Back's prompt, on the same spot near the bottom")
	check(not tostring(C.PLACE_NOTE):find("\226\128\148"), "(no long dash in it)")
	pad.targeting, pad.place = nil, nil; M.fire("CURRENT_SPELL_CAST_CHANGED"); settle(M, 4)
	check(not note:IsShown() and bound("PAD2") == nil, "put down with the mouse (or cancelled): the line goes, Back is the game's again")
	check(C.PLACE_BUTTON == nil and C.PLACE_MACRO == nil and _G.BagSmithControllerPlace == nil, "no place button or macro left in BagSmith")
	check((n.errors or 0) == 0, "the campfire: no errors")
end

------------------------------------------------------------------------
-- 5. Special Thanks, the notes and the version
------------------------------------------------------------------------
do
	package.loaded.mock = nil
	local M = require("mock")
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = "2.4.0", quickOffered = true }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers()
	local T = n.SettingsPanel.SPECIAL_THANKS
	check(T and T[1] and T[1][1] == "legendiguess" and T[1][2] == "Gamepad Testing", "Special Thanks: legendiguess - Gamepad Testing, a lowercase p (" .. tostring(T and T[1] and T[1][2]) .. ")")
	local src = io.open("BagSmith/Frames/SettingsPanel.lua"):read("*a")
	local said = false
	for line in src:gmatch("[^\n]+") do
		if not line:match("^%s*%-%-") and line:find("GamePad", 1, true) then said = true end
	end
	check(not said, "\"GamePad\" nowhere a player reads it in Settings")
	local log = io.open("BagSmith/CHANGELOG.md"):read("*a")
	local sec = ("\n" .. log):match("\n## 2%.5%.0\n(.-)\n## ")
	local flat = sec:gsub("\n%s*", " ")
	check(RELEASED_25 or flat:find("From a tab at the side, you go straight across to what's beside it in your bags, and back.", 1, true) ~= nil, "the notes: a tab at the side, straight across")   -- (by design since 2.5.0: RELEASED_25)
	check(RELEASED_25 or flat:find("for now the game only lets your mouse put it down, and a note at the bottom of your screen says so. Back cancels it, even once your bags close.", 1, true) ~= nil, "the notes: the campfire, put down with the mouse")   -- (by design since 2.5.0: RELEASED_25)
	check(flat:find("at your feet", 1, true) == nil, "and no longer \"at your feet\"")
	local toc = io.open("BagSmith/BagSmith.toc"):read("*a")
	check(RELEASED_25 or (tonumber(toc:match("## Version: 2%.5%.0%-beta(%d+)")) or 0) >= 23, "the version: 2.5.0-beta23 (or a later beta)")   -- (by design since 2.5.0-beta24: on to the next beta)   -- (by design since 2.5.0: RELEASED_25)
end
