-- ======== 2.5.0-beta2: controller support, the tabs and their collapse handle ========
-- Shweep on beta1, 8 Dec: "also noticed when testing first 2.5 beta that moving to the collapsed tab handle wasn't
-- easy". The handle sits on the window's edge, partly outside it; the tabs outside the window beyond it. The list's own
-- links never left the list (a row's first button wrapped to the row above) and the game's own guess passed the small
-- handle by. Now (Core/Controller.lua, Controller:EdgePieces, LinkEdges): the list's edge leads to the handle (or the
-- current tab, with no handle), the handle on to the current tab when the tabs are out, both back to the list's button
-- selected last; with the tabs below, the footer's buttons lead down to them.

local function boot(prof)
	package.loaded.mock = nil
	local M = require("mock")
	local pad = dofile("tests/controller.lua")(M, { on = true })
	M.sizes[0] = 16
	for i = 1, 9 do M.put(0, i, { id = 3000 + i, name = "Cloth" .. i, q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 10 }) end
	M.put(0, 10, { id = 117, name = "Tough Jerky", q = 1, count = 4, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 5 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local p = { skin = "modern", view = "icons" }
	for k, v in pairs(prof or {}) do p[k] = v end
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.4.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	n.Window:Show(); for _ = 1, 4 do M.runTimers() end
	return n, M, pad
end
local function settle(M) for _ = 1, 4 do M.runTimers() end end
local function rowStarts(n, side)
	local C, V = n.Controller, n.Window.main
	local els, out = C:Elements(V), {}
	for _, e in ipairs(els) do if C:AtRowEdge(els, e, side) then out[#out + 1] = e.b end end
	return out, els
end
local function currentTab(V) for _, b in ipairs(V.tabButtons) do if b:IsShown() and b.sheet == V.st.sheet then return b end end end

------------------------------------------------------------------------
-- 1. Tabs on the left, folded to the handle
------------------------------------------------------------------------
do
	local n, M, pad = boot({ tabStyle = "icons", tabPosition = "left", tabsCollapsible = true, tabsFolded = true })
	local C, V = n.Controller, n.Window.main
	local h = V.tabHandle
	check(h and h:IsShown() and V.tabsHandleAt == "left" and V.tabsAway == "fold", "(setup) tabs on the left, folded to the handle")
	local starts, els = rowStarts(n, "left")
	local allToHandle = #starts > 0
	for _, b in ipairs(starts) do if pad.go(b, "left") ~= h then allToHandle = false end end
	check(allToHandle, "each row's first button: left goes to the handle (" .. #starts .. " rows)")
	-- worked out here from the layout, not by the code's own test: the first row with two items or more, its leftmost
	-- item and the one right of it
	local rows = {}
	for _, e in ipairs(els) do if e.item then local k = math.floor(e.y + 0.5); rows[k] = rows[k] or {}; table.insert(rows[k], e) end end
	local lead, nextTo, best
	for y, r in pairs(rows) do
		if #r >= 2 and (not best or y < best) then
			table.sort(r, function(a, b) return a.x < b.x end)
			best, lead, nextTo = y, r[1].b, r[2].b
		end
	end
	check(lead and pad.go(lead, "left") == h and pad.go(nextTo, "left") == lead, "a row's first item: left to the handle; the item right of it: left to that first item")
	local inner = 0
	for _, e in ipairs(els) do if not C:AtRowEdge(els, e, "left") and pad.go(e.b, "left") == h then inner = inner + 1 end end
	check(inner == 0, "a button with another to its left goes to that one, not the handle")
	check(pad.go(h, "right") == C:FirstItem(V), "the handle: right leads back to the list (the first item, nothing chosen yet)")
	-- a button chosen in the list: the handle leads back to it
	local pick
	for _, b in ipairs(starts) do if b.rec and b ~= C:FirstItem(V) then pick = b end end
	pick = pick or starts[#starts]
	pad.select(V.frame, pick)
	check(pad.go(h, "right") == pick, "after choosing a button in the list, the handle leads back to it")
	check(pad.go(h, "left") == nil, "folded: nothing beyond the handle")
	-- unfold: the handle leads on to the current tab, the tabs back to the handle
	n:Set("tabsFolded", false); settle(M)
	local tab = currentTab(V)
	check(tab and pad.go(h, "left") == tab, "unfolded: the handle's left goes to the current tab")
	local tabsBack = true
	for _, b in ipairs(V.tabButtons) do if b:IsShown() and pad.go(b, "right") ~= h then tabsBack = false end end
	check(tabsBack, "and every tab's right comes back to the handle")
	-- another tab chosen: the handle leads to that one
	local second
	for _, b in ipairs(V.tabButtons) do if b:IsShown() and b ~= tab and b.sheet ~= nil then second = b; break end end
	V:SetSheet(second.sheet); settle(M)
	check(V.st.sheet == second.sheet and pad.go(h, "left") == second, "another tab chosen: the handle's left goes to that tab, the current one")
	-- fold again: the tabs lose their links
	n:Set("tabsFolded", true); settle(M)
	local stale = false
	for _, b in ipairs(V.tabButtons) do if pad.links[b] and pad.links[b].right then stale = true end end
	check(not stale and pad.go(h, "left") == nil, "folded again: the tabs' links are cleared")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. Tabs on the left with no handle (Collapsible Tabs off)
------------------------------------------------------------------------
do
	local n, M, pad = boot({ tabStyle = "icons", tabPosition = "left", tabsCollapsible = false })
	local C, V = n.Controller, n.Window.main
	local tab = currentTab(V)
	check(not (V.tabHandle and V.tabHandle:IsShown()) and tab, "(setup) tabs on the left, no handle")
	local starts = rowStarts(n, "left")
	local ok = #starts > 0
	for _, b in ipairs(starts) do if pad.go(b, "left") ~= tab then ok = false end end
	check(ok, "each row's first button: left goes to the current tab")
	local back = true
	for _, b in ipairs(V.tabButtons) do if b:IsShown() and pad.go(b, "right") ~= C:FirstItem(V) then back = false end end
	check(back, "the tabs' right leads back to the list")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. Tabs on the right
------------------------------------------------------------------------
do
	local n, M, pad = boot({ tabStyle = "text", tabPosition = "right", tabsCollapsible = true, tabsFolded = false })
	local C, V = n.Controller, n.Window.main
	local h = V.tabHandle
	local ends = rowStarts(n, "right")
	local ok = #ends > 0
	for _, b in ipairs(ends) do if pad.go(b, "right") ~= h then ok = false end end
	check(h and h:IsShown() and ok, "tabs on the right: each row's last button's right goes to the handle")
	local first = C:FirstItem(V)
	local starts = rowStarts(n, "left")
	local leftStays = true
	for _, b in ipairs(starts) do if pad.go(b, "left") == h then leftStays = false end end
	check(leftStays, "and the left edge keeps the list's own links")
	check(pad.go(h, "left") == first and pad.go(h, "right") == currentTab(V), "the handle: left back to the list, right on to the current tab")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. Tabs below the window
------------------------------------------------------------------------
do
	local n, M, pad = boot({ tabStyle = "text", tabPosition = "bottom", tabBottom = "below", tabsCollapsible = true, tabsFolded = false })
	local C, V = n.Controller, n.Window.main
	local h = V.tabHandle
	check(h and h:IsShown() and V.tabsHandleAt == "bottom", "(setup) tabs below the window, with the handle")
	local footer, ok = 0, true
	for _, c in ipairs({ V.footer:GetChildren() }) do
		if c:IsShown() and c:GetObjectType() == "Button" then footer = footer + 1; if pad.go(c, "down") ~= h then ok = false end end
	end
	check(footer > 0 and ok, "the footer's buttons: down goes to the handle (" .. footer .. ")")
	check(pad.go(h, "up") == C:FirstItem(V) and pad.go(h, "down") == currentTab(V), "the handle: up back to the list, down on to the current tab")
	local tabsUp = true
	for _, b in ipairs(V.tabButtons) do if b:IsShown() and pad.go(b, "up") ~= h then tabsUp = false end end
	check(tabsUp, "every tab's up comes back to the handle")
	-- the list's own left edge keeps its links (no tabs at the side)
	local starts = rowStarts(n, "left")
	local own = true
	for _, b in ipairs(starts) do if pad.go(b, "left") == h then own = false end end
	check(own, "the list's left edge keeps its own links")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. Tabs inside the window: nothing to add
------------------------------------------------------------------------
do
	local n, M, pad = boot({ tabStyle = "text", tabPosition = "bottom", tabBottom = "inside" })
	local C, V = n.Controller, n.Window.main
	-- (by design since 2.5.0-beta14, a tester on beta13: "Can't navigate to tabs section if they inside bag window": the
	-- game's guess never reached them past the list's own links; they're linked as the outside ones now)
	local side, _, tab, _, inside = C:EdgePieces(V)
	check(side == "bottom" and inside == true and tab ~= nil, "tabs inside the window: edge pieces too, inside (2.5.0-beta14)")
	check((n.errors or 0) == 0, "no errors")
end
