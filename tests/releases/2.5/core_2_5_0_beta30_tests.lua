-- ======== 2.5.0-beta30: Your Tabs goes round to the tab on your line; the Disenchant Helper's Disenchant button ========
-- Shweep on beta29 (12 Dec): "wrap around to tabs goes to handle if set to collapse (regardless if open or not) and not
-- all the way to tabs when shown"; "and when tabs are inside, wrap around to tabs, seems to want to go to the top tab
-- instead of one across"; asked about the near side: "should still go to handle if going toward the tabs directly and
-- handle is between your current postion and them"; "when moving up on line items in DE helper it brings you to Hold
-- Back first and not Disenchant"; "we are now retaining focus after each Disenchant but not staying on the Disenchant
-- button if it is still available for next item"; then "build".
-- Core/Controller.lua: C:SideLines' wrapTo (every list button's tab on its own line, the tabs only), C:Link's way round
-- with Your Tabs, C:ReturnFocus(f, prefer). Core/Disenchant.lua: DE:GamepadStop, the Helper's f.ctlLinks (Up from the
-- list into its buttons), DE:OnLootClosed's hand-back onto it.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local S = dofile("tests/navsweep.lua")
local settle = S.settle
local function item(id, name, class, subclass, typ, sub) return { id = id, name = name, q = 1, count = 1, stack = 20, class = class, subclass = subclass, type = typ, sub = sub, price = 1 } end
local function boot(p)
	local all = {}
	for i = 1, 8 do all[#all + 1] = item(100 + i, "Food " .. i, 0, 5, "Consumable", "Food & Drink") end
	for i = 1, 15 do all[#all + 1] = item(200 + i, "Cloth " .. i, 7, 5, "Trade Goods", "Cloth") end
	for i = 1, 3 do all[#all + 1] = item(300 + i, "Recipe " .. i, 9, 1, "Recipe", "Leatherworking") end
	local B0 = {}
	for i = 1, 16 do B0[i] = all[i] end
	local prof = { skin = "modern", tabPosition = "left", fixW = 700, fixH = 640, ctlWrapTo = "tabs", splitView = true }
	for k, v in pairs(p or {}) do prof[k] = v end
	local n, M, pad, N = S.boot(prof, B0)
	for i = 17, #all do M.put(1, i - 16, all[i]) end
	M.fire("BAG_UPDATE", 1); M.fire("BAG_UPDATE_DELAYED"); settle(M, 4)
	local V, C = n.Window.main, n.Controller
	n:RefreshViews(true); settle(M, 8); C:Link(V, true); settle(M, 3)
	return n, M, pad, N, V, C
end
local function midY(b) local _, bt, _, h = b:GetRect(); return bt + h / 2 end
local function nm(V, C, b)
	if b == nil then return "-" end
	local _, h, cur, tabs = C:EdgePieces(V)
	if b == h then return "the handle" end
	for i, t in ipairs(tabs or {}) do if t == b then return "tab " .. i .. (t == cur and " (current)" or "") end end
	if type(b) == "table" and b.rec then return tostring(b.rec.name) end
	if type(b) == "table" and b.laneId then return "[" .. tostring(b.laneId) .. "]" end
	return "a button"
end
-- every row end that goes round (a way round on it, that way): its button and where it lands
local function roundEnds(pad, V, C, away)
	local out = {}
	for _, e in ipairs(C:Elements(V)) do
		local l = pad.links[e.b]
		if l and pad.isWrap(l[away]) then out[#out + 1] = { b = e.b, to = pad.go(e.b, away) } end
	end
	return out
end
-- the tab whose middle is nearest a button's middle (the tab on its line), found from where things are
local function tabOnLine(V, C, b)
	local _, _, _, tabs = C:EdgePieces(V)
	local y, best, bestD = midY(b), nil, nil
	for _, t in ipairs(tabs or {}) do
		local d = math.abs(midY(t) - y)
		if not bestD or d < bestD - 0.5 then best, bestD = t, d end
	end
	return best
end

------------------------------------------------------------------------
-- 1. Your Tabs, the tabs showing: round to the tab on the row's own line, never the handle, never just the current tab
------------------------------------------------------------------------
local LAYOUTS = {
	{ "tabs on the left, outside", {} },
	{ "tabs on the right, outside", { tabPosition = "right" } },
	{ "tabs on the left, Collapsible Tabs on, open", { tabsCollapsible = true } },
	{ "tabs on the right, Collapsible Tabs on, open", { tabsCollapsible = true, tabPosition = "right" } },
	{ "tabs on the left, inside", { tabBottom = "inside" } },
	{ "tabs on the right, inside", { tabBottom = "inside", tabPosition = "right" } },
}
for _, L in ipairs(LAYOUTS) do
	local label, prof = L[1], L[2]
	local n, M, pad, N, V, C = boot(prof)
	local side, h, cur, tabs = C:EdgePieces(V)
	local away = side == "left" and "right" or "left"
	check((side == "left" or side == "right") and #(tabs or {}) > 1, label .. ": (setup) tabs at a side (" .. tostring(side) .. ", " .. #(tabs or {}) .. ")")
	if prof.tabsCollapsible then check(h ~= nil, label .. ": (setup) the handle shows, the tabs open") end
	local ends = roundEnds(pad, V, C, away)
	local bad, notCurrent = {}, 0
	for _, x in ipairs(ends) do
		local want = tabOnLine(V, C, x.b)
		if x.to ~= want then bad[#bad + 1] = nm(V, C, x.b) .. " to " .. nm(V, C, x.to) .. ", not " .. nm(V, C, want) end
		if x.to ~= cur then notCurrent = notCurrent + 1 end
	end
	check(#ends >= 3 and #bad == 0, ("%s: every row end going round lands on the tab on its own line (%d; %s)"):format(label, #ends, table.concat(bad, "; ")))
	check(notCurrent > 0, label .. ": and not just the current tab (" .. notCurrent .. " elsewhere)")
	local toHandle = 0
	for _, x in ipairs(ends) do if h and x.to == h then toHandle = toHandle + 1 end end
	check(toHandle == 0, label .. ": never the handle while the tabs show (" .. toHandle .. ")")
	check((n.errors or 0) == 0, label .. ": no errors")
end

do
	-- a row end level with the handle, going round: the tab nearest its line, not the handle between
	local n, M, pad, N, V, C = boot({ tabsCollapsible = true })
	local _, h = C:EdgePieces(V)
	local hy, lvl = midY(h), nil
	for _, x in ipairs(roundEnds(pad, V, C, "right")) do
		local _, _, _, bh = x.b:GetRect()
		if math.abs(midY(x.b) - hy) <= bh / 2 then lvl = x end
	end
	if lvl then
		check(lvl.to ~= h and lvl.to == tabOnLine(V, C, lvl.b), "a row end level with the handle: round to the tab nearest its line (" .. nm(V, C, lvl.to) .. ")")
	else
		check(true, "(no row end going round level with the handle in this layout)")
	end
	-- the near side (Shweep: "should still go to handle if going toward the tabs directly and handle is between"): a row
	-- end toward the tabs level with the handle goes to the handle, as since beta23
	-- (by design since 2.7.2-beta1: sections take less room, and at this window's height no row stood level with the
	-- handle any more; the height is tried until one does, found rather than assumed)
	local near
	for _, fixH in ipairs({ 640, 616, 628, 604, 592, 652, 664 }) do
		if fixH ~= 640 then
			_G.BagSmithDB = nil
			n, M, pad, N, V, C = boot({ tabsCollapsible = true, fixH = fixH })
			_, h = C:EdgePieces(V)
			hy = midY(h)
		end
		local els = C:Elements(V)
		for _, e in ipairs(els) do
			if e.item and C:AtRowEdge(els, e, "left") then
				local _, _, _, bh = e.b:GetRect()
				if math.abs(midY(e.b) - hy) <= bh / 2 then near = e.b end
			end
		end
		if near then break end
	end
	check(near ~= nil and pad.go(near, "left") == h, "toward the tabs from a row level with the handle: the handle, as before (" .. nm(V, C, near and pad.go(near, "left")) .. ")")
end

do
	-- folded: round to the handle (the only thing out there)
	for _, pos in ipairs({ "left", "right" }) do
		local n, M, pad, N, V, C = boot({ tabsCollapsible = true, tabPosition = pos })
		V:ToggleTabsFold(); settle(M, 4); C:Link(V, true); settle(M, 2)
		local side, h, _, tabs = C:EdgePieces(V)
		check(h ~= nil and #(tabs or {}) == 0, pos .. ", folded: (setup) only the handle shows")
		local ends = roundEnds(pad, V, C, pos == "left" and "right" or "left")
		local all = #ends > 0
		for _, x in ipairs(ends) do if x.to ~= h then all = false end end
		check(all, pos .. ", folded: every row end going round lands on the handle (" .. #ends .. ")")
		check(C:SideLines(V, C:Elements(V)) == nil or next(C:SideLines(V, C:Elements(V)).wrapTo) == nil, pos .. ", folded: no tab to go round to")
	end
end

do
	-- on a tab other than All: still the tab on each row's line, not the one you're on
	local n, M, pad, N, V, C = boot({ tabBottom = "inside" })
	local _, _, _, tabs = C:EdgePieces(V)
	local other
	for _, t in ipairs(tabs) do if t.sheet ~= nil and t ~= select(3, C:EdgePieces(V)) and not other then other = t end end
	if other then
		V:SetSheet(other.sheet); settle(M, 6); C:Link(V, true); settle(M, 2)
		local _, _, cur = C:EdgePieces(V)
		local bad, n2 = {}, 0
		for _, x in ipairs(roundEnds(pad, V, C, "right")) do
			n2 = n2 + 1
			if x.to ~= tabOnLine(V, C, x.b) then bad[#bad + 1] = nm(V, C, x.b) .. " to " .. nm(V, C, x.to) end
		end
		check(#bad == 0, "on another tab (" .. tostring(other.sheet) .. "): each row end round to the tab on its line (" .. n2 .. "; " .. table.concat(bad, "; ") .. ")")
	else
		check(false, "(setup) another tab to go to")
	end
end

do
	-- Your Bags and off: never a tab (unchanged)
	local n, M, pad, N, V, C = boot({ ctlWrapTo = "bags", tabsCollapsible = true })
	local _, h, _, tabs = C:EdgePieces(V)
	local isOut = {}
	if h then isOut[h] = true end
	for _, t in ipairs(tabs or {}) do isOut[t] = true end
	local out = 0
	for _, x in ipairs(roundEnds(pad, V, C, "right")) do if isOut[x.to] then out = out + 1 end end
	check(out == 0, "Your Bags: round within your bags, never a tab or the handle (" .. out .. ")")
	n.db.ctlWrap = false; n:Fire("SETTINGS_CHANGED", "ctlWrap"); settle(M, 4)
	check(#roundEnds(pad, V, C, "right") == 0, "Wrap Around at the Edges off: no way round")
end

------------------------------------------------------------------------
-- 2. The Disenchant Helper: Up from the list to the Disenchant button; back on it after a disenchant
------------------------------------------------------------------------
local function bootDE(count)
	_G.IsSpellKnown = function(id) return id == 13262 end
	_G.GetNumSkillLines = function() return 2 end
	_G.GetSkillLineInfo = function(i) if i == 1 then return "Professions", true end return "Enchanting", false, nil, 150 end
	_G.RegisterStateDriver = _G.RegisterStateDriver or function() end
	_G.UnregisterStateDriver = _G.UnregisterStateDriver or function() end
	local items = {}
	for i = 1, count or 4 do items[i] = { id = 7000 + i, name = "Fine Sword " .. i, q = 2, count = 1, class = 2, subclass = 7, price = 900, ilvl = 20 + i, equip = "INVTYPE_WEAPON" } end
	local n, M, pad, N = S.boot({ skin = "modern", deEnabled = true }, items)
	local DE, C = n.Disenchant, n.Controller
	DE:Show(); settle(M, 6)
	local f = DE.frame
	local rows = {}
	for _, r in ipairs(f.rows or {}) do if r:IsShown() and r.entry then rows[#rows + 1] = r end end
	return n, M, pad, N, C, DE, f, rows
end
do
	local n, M, pad, N, C, DE, f, rows = bootDE(4)
	local b = DE:Button()
	check(f.cur:IsShown() and b:IsShown() and #rows >= 2, "(setup) the Helper with a piece in the panel and a list (" .. #rows .. " rows)")
	check(DE:GamepadStop() == b, "DE:GamepadStop: the Disenchant button while a piece is in the panel")
	C:LinkLines(f); settle(M, 2)
	-- Up from the list's top row: Disenchant, whatever button sits over the row's middle
	check(pad.go(rows[1], "up") == b, "Up from the list's top row: the Disenchant button (it was the button over the row's middle)")
	check(pad.go(rows[2], "up") == rows[1], "Up from the second row: the row above, as before")
	check(pad.go(b, "down") == rows[1] and pad.go(f.skip, "down") == rows[1], "Down from the buttons: the top row, as before")
	-- a piece you offered: Hold Back where Exclude was; still Disenchant
	f.never:Hide(); f.unoffer:Show(); C:LinkLines(f); settle(M, 2)
	check(pad.go(rows[1], "up") == b, "with Hold Back showing: Up still to Disenchant, not Hold Back")
	f.unoffer:Hide(); f.never:Show()
	-- a held-back piece: Disenchant Anyway over the greyed button
	b:Disable(); f.offer:Show(); C:LinkLines(f); settle(M, 2)
	check(DE:GamepadStop() == f.offer, "DE:GamepadStop: Disenchant Anyway where it lies over the button")
	check(pad.go(rows[1], "up") == f.offer, "with Disenchant Anyway showing: Up to it")
	f.offer:Hide(); b:Enable(); C:LinkLines(f)
	-- nothing in the panel: no stop of its own, and the rows' Up left to the line rule
	f.cur:Hide(); settle(M, 2)
	check(DE:GamepadStop() == nil, "DE:GamepadStop: none with nothing in the panel")
	C:LinkLines(f)
	check(pad.go(rows[1], "up") ~= b, "with nothing in the panel: Up doesn't go to the hidden button")
	f.cur:Show(); C:LinkLines(f)
	check((n.errors or 0) == 0, "the Helper: no errors")
end
do
	-- a long list, scrolled: the top row in view goes up to Disenchant
	local n, M, pad, N, C, DE, f, rows = bootDE(14)
	local b = DE:Button()
	local sf = f.scroll
	sf:SetVerticalScroll(22 * 3); settle(M, 2); C:LinkLines(f); settle(M, 2)
	local stops = C:StopsIn(f)
	local top, topY
	for _, s in ipairs(stops) do
		if s.inView and s.b.entry then local y = s.y + s.h / 2; if not topY or y > topY then top, topY = s.b, y end end
	end
	check(top ~= nil and top ~= rows[1], "(setup) scrolled: another row at the top of the list's view")
	-- (by design since 2.7.3-beta2, Shweep: "Yes fix them for the rare cases": Up and Down keep to the list's rows while
	-- it has any that way, in view or not, C:PagePick; Up leaves the list for Disenchant from its first row)
	local at = 0
	for i, r in ipairs(rows) do if r == top then at = i end end
	check(top and at > 1 and pad.go(top, "up") == rows[at - 1], "scrolled: Up from the top row in view goes to the row above it, out of view")
	sf:SetVerticalScroll(0); settle(M, 2); C:LinkLines(f); settle(M, 2)
	check(pad.go(rows[1], "up") == b, "and from the list's first row, to Disenchant")
end

-- the loot window a disenchant opens (as the beta29 set's): it takes the gamepad and gives it to the player on closing
-- after(): once the Helper has drawn itself again as the loot window closes (DE:OnLootClosed's DE:Refresh), what it then
-- shows (a held-back piece, nothing left)
local function disenchant(M, pad, DE, after)
	local b = DE:Button()
	local FCM = GamepadMode.FrameControlsManager
	local real = DE.LiveCheck
	DE.LiveCheck = function() return true end
	b:GetScript("PreClick")(b, "LeftButton", true)
	DE.LiveCheck = real
	local LF = _G.LootFrame or CreateFrame("Frame", "LootFrame", UIParent); LF.returnToPlayerControl = true
	LF:Show(); FCM:FrameShown(LF); M.fire("LOOT_OPENED"); settle(M, 2)
	LF:Hide(); FCM:FrameHidden(LF)
	local realRefresh = DE.Refresh
	if after then DE.Refresh = function(self, ...) local r = realRefresh(self, ...); after(); return r end end
	M.fire("LOOT_CLOSED"); settle(M, 4)
	DE.Refresh = realRefresh
end
do
	local n, M, pad, N, C, DE, f, rows = bootDE(4)
	local b = DE:Button()
	pad.select(f, b)
	check(pad.focused == f and C:WindowHasGamepad(f), "(setup) the gamepad on the Helper, on Disenchant")
	disenchant(M, pad, DE)
	check(pad.focused == f and pad.current == b, "after a disenchant, the next piece in the panel: back on Disenchant (" .. tostring(pad.current == rows[1]) .. ")")
	-- the next is held back: Disenchant Anyway in its place
	disenchant(M, pad, DE, function() b:Disable(); f.offer:Show() end)
	check(pad.focused == f and pad.current == f.offer, "the next held back: on Disenchant Anyway in its place")
	f.offer:Hide(); b:Enable()
	-- nothing left in the panel: the Helper's first stop, as before
	disenchant(M, pad, DE, function() f.cur:Hide() end)
	check(pad.focused == f and pad.current ~= b and pad.current ~= f.offer, "nothing left in the panel: the Helper's first stop, as before")
	f.cur:Show()
	check((n.errors or 0) == 0, "the hand-back: no errors")
end
do
	-- C:ReturnFocus(f, prefer) alone: a preferred stop that isn't shown falls back to the first
	local n, M, pad, N, C, DE, f, rows = bootDE(4)
	local FCM = GamepadMode.FrameControlsManager
	local hidden = CreateFrame("Button", nil, f); hidden:Hide()
	FCM.isUIFocused = false
	C:ReturnFocus(f, function() return hidden end)
	check(pad.focused == f and pad.current ~= hidden, "C:ReturnFocus: a stop not shown is passed by, the first stop instead")
	FCM.isUIFocused = false
	C:ReturnFocus(f, function() return f.skip end)
	check(pad.current == f.skip, "C:ReturnFocus: the stop asked for, when shown")
end

------------------------------------------------------------------------
-- The notes and the version
------------------------------------------------------------------------
do
	local log = io.open("BagSmith/CHANGELOG.md"):read("*a")
	local sec = ("\n" .. log):match("\n## 2%.5%.0\n(.-)\n## ")
	local flat = sec:gsub("\n%s*", " ")
	check(RELEASED_25 or flat:find("Sent to your tabs, you land on the tab across from you, or on the handle when they're folded.", 1, true) ~= nil, "the notes: Your Tabs, the tab across")   -- (by design since 2.5.0: RELEASED_25)
	check(RELEASED_25 or flat:find("Up from its list goes to Disenchant", 1, true) ~= nil, "the notes: the Helper's Up")   -- (by design since 2.5.0: RELEASED_25)
	check(RELEASED_25 or flat:find("right on Disenchant for the next item", 1, true) ~= nil, "the notes: back on Disenchant")   -- (by design since 2.5.0: RELEASED_25)
	local toc = io.open("BagSmith/BagSmith.toc"):read("*a")
	check(RELEASED_25 or (tonumber(toc:match("## Version: 2%.5%.0%-beta(%d+)")) or 0) >= 30, "the version: 2.5.0-beta30 (or a later beta)")   -- (by design since 2.5.0-beta31: on to the next beta)   -- (by design since 2.5.0: RELEASED_25)
end
