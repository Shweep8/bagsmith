-- (2.5.0-beta14) The standing navigation sweep's shared pieces (Shweep after the fourth navigation report in a row:
-- "Can we look across the entire addon so we stop fixing this one at a time"). A set boots BagSmith with the Controller
-- UI on and the layout model, opens a window, and asks tests/smartnav.lua (the game's own navigation, modelled) where
-- every press from every stop goes:
--   local S = dofile("tests/navsweep.lua")
--   local n, M, pad, N = S.boot(profile, items, extraDB)
--   S.check(label, N, frame, start, view)   fails on a stop no press reaches, a press that goes nowhere though a stop
--                                           lies on its row (or column) that way, one that goes back, or one that
--                                           leaves its row (column) though a stop on it lies that way
-- What's by design, and passes: in a bags window, the list's own wrap (a row's end to the next row, a closed section's
-- header to the one before), the tabs' door (the list's edge to the current tab or its handle, the tabs back to the
-- item chosen last, the footer down to tabs below the window), and (2.5.0-beta17) into the list at its nearest row.
-- (2.7.1-beta2) In a window that asks for the page rule (Settings), Up and Down through its page's rows before what
-- lies outside the page on the same column.
local S = {}
S.ITEMS = {
	{ id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 10 },
	{ id = 117, name = "Tough Jerky", q = 1, count = 4, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 5 },
	{ id = 858, name = "Lesser Healing Potion", q = 1, count = 3, stack = 5, class = 0, subclass = 1, type = "Consumable", sub = "Potion", price = 5 },
	{ id = 2318, name = "Light Leather", q = 1, count = 6, stack = 20, class = 7, subclass = 6, type = "Trade Goods", sub = "Leather", price = 4 },
	{ id = 1251, name = "Linen Bandage", q = 1, count = 4, stack = 20, class = 0, subclass = 7, type = "Consumable", sub = "Bandage", price = 5 },
	{ id = 2770, name = "Copper Ore", q = 1, count = 9, stack = 20, class = 7, subclass = 7, type = "Trade Goods", sub = "Metal & Stone", price = 5 },
	{ id = 25, name = "Worn Shortsword", q = 1, count = 1, stack = 1, class = 2, subclass = 7, type = "Weapon", sub = "One-Handed Swords", price = 7, equip = "INVTYPE_WEAPON" },
	{ id = 4540, name = "Tough Hunk of Bread", q = 1, count = 10, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 1 },
}
function S.boot(profile, items, extra)
	package.loaded.mock = nil
	package.loaded.layout = nil
	local M = require("mock")
	local G = dofile("tests/layout.lua"); G.install(M)
	M.faithfulEditBox = true
	local pad = dofile("tests/controller.lua")(M, { on = true })
	M.sizes[0] = 16; M.sizes[1] = 16
	for i, it in ipairs(items or S.ITEMS) do M.put(0, i, it) end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local p = { skin = "modern", view = "icons", grp = "type" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.4.0", quickOffered = true }
	for k, v in pairs(extra or {}) do _G.BagSmithDB[k] = v end
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	n.Window:Show(); for _ = 1, 8 do M.runTimers() end
	local N = dofile("tests/smartnav.lua")(M, G, pad)
	return n, M, pad, N, G
end
function S.settle(M, k) for _ = 1, k or 6 do M.runTimers() end end
-- a bags window's pieces, for what's by design
local function isList(b) return b.rec ~= nil or b.laneId ~= nil end
local function inList(view, b)
	if isList(b) then return true end
	local p = b
	for _ = 1, 10 do
		if not p then break end
		if p == view.child or p == view.scroll then return true end
		p = p.GetParent and p:GetParent()
	end
	return false
end
local function isTab(view, b)
	if view.tabHandle == b then return true end
	for _, t in ipairs(view.tabButtons or {}) do if t == b then return true end end
	return false
end
local function inFooter(view, b)
	local p = b
	for _ = 1, 6 do
		if not p then break end
		if p == view.footer then return true end
		p = p.GetParent and p:GetParent()
	end
	return false
end
-- (2.7.1-beta2) the scroll area a stop is in (nil: none)
local function scrollOf(b)
	local p = b and b.GetParent and b:GetParent()
	for _ = 1, 20 do
		if not p then return nil end
		if (p.GetObjectType and p:GetObjectType() == "ScrollFrame") or p.kind == "ScrollFrame" then return p end
		p = p.GetParent and p:GetParent()
	end
	return nil
end
function S.byDesign(view, p, frame)
	-- (2.7.1-beta2, Shweep: "it's difficult to scroll thru a settings page without being forced right to footer buttons")
	-- a window whose page is rows from top to bottom (frame.ctlPage: Settings): Up and Down keep to the page's own rows
	-- while it has any that way, the next row's nearest stop, though something outside the page stands on the same
	-- column (the footer under it, the search box over it)
	if frame and frame.ctlPage and p.kind == "offline" and (p.dir == "up" or p.dir == "down") and type(p.to) == "table" then
		local sf = scrollOf(p.from)
		if sf and scrollOf(p.to) == sf and not (type(p.beyond) == "table" and scrollOf(p.beyond) == sf) then return true end
	end
	if not view or p.to == nil or type(p.to) ~= "table" then return false end
	if p.kind == "back" and inList(view, p.from) and inList(view, p.to) then return true end
	if p.kind == "offline" then
		if (inList(view, p.from) or inFooter(view, p.from)) and isTab(view, p.to) then return true end
		if isTab(view, p.from) and inList(view, p.to) then return true end
		-- (2.5.0-beta17, a tester on beta15: "Moving from down buttons group to up skips nearest item section") into the
		-- list from outside it (the footer up, the lowest tool row down): its nearest row in view first, then across
		if (p.dir == "up" or p.dir == "down") and not inList(view, p.from) and inList(view, p.to) then return true end
		-- and its own rows, row by row: up or down to the next row's nearest stop (a last row shorter than the rest
		-- included) before whatever lies past the list on that column
		if (p.dir == "down" or p.dir == "up") and inList(view, p.from) and inList(view, p.to) then return true end
		-- (2.5.0-beta27, Shweep on beta26: "it would feel better if it went to the bandage in the section beside it") in
		-- Split View, a row's end across to the section beside it, though the tabs (or their handle) sit on its own line
		if view.twoColumn and (p.dir == "left" or p.dir == "right") and inList(view, p.from) and inList(view, p.to)
			and p.beyond and type(p.beyond) == "table" and isTab(view, p.beyond) then return true end
	end
	return false
end
-- The sweep's verdict on one window: true when nothing is wrong; the label and what's wrong otherwise.
function S.problems(N, frame, start, view, opts)
	local r = N.audit(frame, start, opts)
	local bad = {}
	-- opts.reached: stops a set reached itself another way (a press decided when it's made: the icon picker's grid
	-- scrolling on to its end), which the audit doesn't make
	local other = {}
	for _, b in ipairs(opts and opts.reached or {}) do other[b] = true end
	for _, b in ipairs(r.missed) do if not other[b] then bad[#bad + 1] = "unreachable " .. N.name(b) end end
	for _, p in ipairs(N.problems(r)) do
		if not S.byDesign(view, p, frame) then
			bad[#bad + 1] = ("%s %s from %s to %s (that way: %s)"):format(p.kind, p.dir, N.name(p.from), p.to == "stay" and "held" or N.name(p.to), N.name(p.beyond))
		end
	end
	return bad, r
end
function S.check(label, N, frame, start, view, opts)
	if not (frame and frame:IsShown()) then check(false, label .. ": the window shows"); return end
	local bad, r = S.problems(N, frame, start, view, opts)
	local n = 0
	for _, s in ipairs(r.valid) do n = n + 1 end
	check(#bad == 0 and n > 0, ("%s: all %d stops reached, every press along its row or column%s"):format(label, n, #bad > 0 and (": " .. table.concat(bad, "; ")) or ""))
	return r
end
return S
