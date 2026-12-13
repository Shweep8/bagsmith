-- ======== 2.5.0-beta29: the choice's section kept in view; the Disenchant Helper keeps your gamepad ========
-- Shweep on beta28 (12 Dec): "when you move in bag by sections, it doesn't scroll enough for items in the most bottom
-- ones to fully be revealed", then "I meant when you travel the bags by section once it gets to the last section header
-- you don't actually see what is in it"; "if something is in recent when bags load first item in that section is
-- selected but you don't see the recent header above it"; and "after a disenchant you lose focus of the DE helper".
-- Then "yes build".
-- Core/Controller.lua C:ScrollIntoView(view, btn, how): how "top" for a jump by section (C:JumpSection), its name at the
-- top of the list as far as the list scrolls; down onto a name its first row too (C.FirstRowBottom); up onto an item in
-- its section's first row its name too (C.SectionName). C:WindowHasGamepad and C:ReturnFocus, with Core/Disenchant.lua:
-- the Disenchant button's PreClick notes the gamepad was on the Helper (DE.ctlReturn), DE:OnLootClosed hands it back,
-- DE:OnCastFailed forgets it. tests/controller.lua: the loot window marked to return to player control, as the game's.
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local S = dofile("tests/navsweep.lua")
local settle = S.settle
local function item(id, name, class, subclass, typ, sub) return { id = id, name = name, q = 1, count = 1, stack = 20, class = class, subclass = subclass, type = typ, sub = sub, price = 1 } end
-- four sections in a window much shorter than its list: Consumables (two rows), Trade Goods, Recipes and Quest (one each)
local KINDS = {
	{ 0, 5, "Consumable", "Food & Drink", "Food" }, { 7, 5, "Trade Goods", "Cloth", "Cloth" }, { 9, 1, "Recipe", "Leatherworking", "Recipe" },
	{ 12, 0, "Quest", "Quest", "Quest" }, { 0, 7, "Consumable", "Bandage", "Bandage" }, { 0, 1, "Consumable", "Potion", "Potion" },
}
local function boot(p, recent, extra)
	local all = {}
	for k, kd in ipairs(KINDS) do for i = 1, 5 do all[#all + 1] = item(k * 100 + i, kd[5] .. " " .. i, kd[1], kd[2], kd[3], kd[4]) end end
	local B0 = {}
	for i = 1, 16 do B0[i] = all[i] end
	local prof = { skin = "modern", fixW = 400, fixH = 300 }
	for k, v in pairs(p or {}) do prof[k] = v end
	local n, M, pad, N = S.boot(prof, B0)
	for i = 17, #all do M.put(1, i - 16, all[i]) end
	for i, it in ipairs(extra or {}) do M.put(1, #all - 16 + i, it) end
	M.fire("BAG_UPDATE", 1); M.fire("BAG_UPDATE_DELAYED"); settle(M, 4)
	if recent then
		local rec
		for _, r in ipairs(n.items or {}) do if r.name == recent then rec = r end end
		n.RecentRecords = function() return { rec } end
	end
	local V, C = n.Window.main, n.Controller
	n:RefreshViews(true); settle(M, 8)
	return n, M, pad, N, V, C
end
local function head(C, V, id) for _, h in ipairs(C:SectionHeads(V)) do if h.b.laneId == id then return h.b end end end
local function itemsOf(V, name)
	local out = {}
	for _, b in ipairs(V.used or {}) do if b:IsShown() and b.rec and b.inLane == name.laneId then out[#out + 1] = b end end
	table.sort(out, function(a, b)
		local _, ay = a:GetRect(); local _, by = b:GetRect()
		local ax, bx = a:GetRect(), b:GetRect()
		if math.abs(ay - by) > 0.5 then return ay > by end
		return ax < bx
	end)
	return out
end
local function scroll(V) return V.scroll:GetVerticalScroll() or 0 end
local function visible(V) return V.scroll:GetHeight() or 0 end
-- wholly in the list's view, as scrolled now
local function inView(C, V, b)
	local _, t, _, h = C.Place(b)
	return t ~= nil and t >= scroll(V) - 0.5 and t + h <= scroll(V) + visible(V) + 0.5
end
local function topOf(C, b) local _, t = C.Place(b); return t end
local function nm(b)
	if b == nil then return "-" end
	if b.rec then return tostring(b.rec.name) end
	if b.laneId then return "[" .. tostring(b.laneId) .. "]" end
	return "a button"
end
local function blocked(pad) for _, c in ipairs(pad.calls or {}) do if c:find("^BLOCKED") then return c end end end

------------------------------------------------------------------------
-- 1. A jump by section (the shoulder buttons): its name at the top, its items under it, as far as the list scrolls
------------------------------------------------------------------------
do
	local n, M, pad, N, V, C = boot({})
	local heads = C:SectionHeads(V)
	check(#heads == 4 and visible(V) > 0 and V:ScrollRange() > visible(V), "(setup) four sections in a list taller than its window (" .. #heads .. ", " .. visible(V) .. " shown of " .. (V:ScrollRange() + visible(V)) .. ")")
	local cons, trade, recipes, quest = head(C, V, "Consumables"), head(C, V, "TradeGoods"), head(C, V, "Recipes"), head(C, V, "Quest")
	check(cons and trade and recipes and quest, "(setup) their names")
	local food1
	for _, b in ipairs(itemsOf(V, cons)) do if b.rec.name == "Food 1" then food1 = b end end
	pad.select(V.frame, food1)
	V:SetScrollTagged(0)
	pad.press(C.KEY_NEXT); settle(M, 2)
	check(pad.target == trade, "(setup) Right shoulder: on to Trade Goods (" .. nm(pad.target) .. ")")
	check(math.abs(topOf(C, trade) - scroll(V) - 4) <= 0.5, "Trade Goods' name at the top of the list (" .. topOf(C, trade) - scroll(V) .. " from it)")
	local tradeItems = itemsOf(V, trade)
	local all = #tradeItems > 0
	for _, b in ipairs(tradeItems) do if not inView(C, V, b) then all = false end end
	check(all, "and its items under it, all in view (it used to stop with the name at the bottom, none of them showing)")
	pad.press(C.KEY_NEXT); settle(M, 2)
	check(pad.target == recipes and math.abs(topOf(C, recipes) - scroll(V) - 4) <= 0.5, "on to Recipes: its name at the top (" .. nm(pad.target) .. ", " .. topOf(C, recipes) - scroll(V) .. ")")
	-- the last section (Shweep: "once it gets to the last section header you don't actually see what is in it")
	pad.press(C.KEY_NEXT); settle(M, 2)
	check(pad.target == quest, "(setup) on to Quest, the last section")
	check(math.abs(scroll(V) - V:ScrollRange()) <= 0.5, "the last: the list as far down as it goes (" .. scroll(V) .. " of " .. V:ScrollRange() .. ")")
	all = inView(C, V, quest)
	for _, b in ipairs(itemsOf(V, quest)) do if not inView(C, V, b) then all = false end end
	check(all, "its name and every item in it in view")
	pad.press(C.KEY_NEXT); settle(M, 2)
	check(pad.target == cons and scroll(V) == 0 and inView(C, V, cons), "round to the first section: the list back at the top (" .. nm(pad.target) .. ", " .. scroll(V) .. ")")
	pad.press(C.KEY_PREV); settle(M, 2)
	check(pad.target == quest and math.abs(scroll(V) - V:ScrollRange()) <= 0.5, "Left shoulder from the first: round to the last, as far down as the list goes")
	pad.press(C.KEY_PREV); settle(M, 2)
	check(pad.target == recipes and math.abs(topOf(C, recipes) - scroll(V) - 4) <= 0.5, "and back up a section: Recipes' name at the top again (" .. topOf(C, recipes) - scroll(V) .. ")")
	check(not blocked(pad), "nothing blocked")
end

------------------------------------------------------------------------
-- 2. Moving down onto a section's name: its first row comes into view too
------------------------------------------------------------------------
do
	local n, M, pad, N, V, C = boot({})
	local trade, recipes = head(C, V, "TradeGoods"), head(C, V, "Recipes")
	V:SetScrollTagged(0)
	check(not inView(C, V, trade), "(setup) Trade Goods' name below the list's view")
	pad.select(V.frame, trade)
	local row = itemsOf(V, trade)
	check(inView(C, V, trade) and row[1] and inView(C, V, row[1]), "down onto Trade Goods' name: the name and its first row in view (it used to stop at the name)")
	local _, rt, _, rh = C.Place(row[1])
	check(math.abs(scroll(V) + visible(V) - (rt + rh + 4)) <= 0.5, "just far enough: the row's bottom at the list's bottom")
	check(C.FirstRowBottom(V, trade) == rt + rh, "C.FirstRowBottom: the bottom of the section's first row")
	-- a name already in view: nothing moves
	local before = scroll(V)
	pad.select(V.frame, trade)
	check(scroll(V) == before, "already in view: the list stays put")
	-- a window too short for a name and its row: the name kept in view, at the top
	local realGH, realRange = V.scroll.GetHeight, V.ScrollRange
	V.scroll.GetHeight = function() return 40 end
	V.ScrollRange = function() return 1000 end
	V:SetScrollTagged(0)
	pad.select(V.frame, recipes)
	check(inView(C, V, recipes) and math.abs(topOf(C, recipes) - scroll(V) - 4) <= 0.5, "too short for both: the name in view, at the top (" .. topOf(C, recipes) - scroll(V) .. ")")
	V.ScrollRange, V.scroll.GetHeight = realRange, realGH
	-- a name already in view at the list's bottom edge, its first row cut off below it: the row comes in, just far enough
	V:SetScrollTagged(topOf(C, trade) + select(4, C.Place(trade)) + 4 - visible(V))
	check(inView(C, V, trade) and not inView(C, V, row[1]), "(setup) Trade Goods' name at the bottom edge, its first row below")
	pad.select(V.frame, trade)
	check(inView(C, V, trade) and inView(C, V, row[1]) and math.abs(scroll(V) + visible(V) - (rt + rh + 4)) <= 0.5, "a name in view, its row cut off: the row comes in, just far enough")
	-- moving onto an item: as before, just the item
	V:SetScrollTagged(0)
	local qrow = itemsOf(V, head(C, V, "Quest"))
	pad.select(V.frame, qrow[1])
	local _, qt, _, qh = C.Place(qrow[1])
	check(math.abs(scroll(V) + visible(V) - (qt + qh + 4)) <= 0.5, "down onto an item: just far enough for it, as before")
end

do
	-- a section of two rows below another: just its first row, not its last
	local n, M, pad, N, V, C = boot({ recentSection = true }, "Cloth 3")
	local cons = head(C, V, "Consumables")
	local rows = itemsOf(V, cons)
	local _, ft, _, fh = C.Place(rows[1])
	local _, lt = C.Place(rows[#rows])
	check(lt > ft + 0.5, "(setup) Consumables has two rows, below Recent")
	V:SetScrollTagged(0)
	check(inView(C, V, cons) and not inView(C, V, rows[1]), "(setup) its name in view, its first row cut off")
	pad.select(V.frame, cons)
	check(math.abs(scroll(V) + visible(V) - (ft + fh + 4)) <= 0.5 and inView(C, V, cons), "down onto it: its first row's bottom at the list's bottom, not its last row's (" .. scroll(V) .. ")")
end
do
	-- a section of one item, its name at the list's bottom edge: the item itself, its whole height
	local n, M, pad, N, V, C = boot({}, nil, { { id = 902, name = "Broken Fang", q = 0, count = 1, stack = 1, class = 15, subclass = 0, type = "Miscellaneous", sub = "Junk", price = 3 } })
	local fang
	for _, b in ipairs(V.used or {}) do if b:IsShown() and b.rec and b.rec.name == "Broken Fang" then fang = b end end
	local name = fang and C.SectionName(V, fang)
	check(name and #itemsOf(V, name) == 1, "(setup) a section holding one item (" .. nm(name) .. ")")
	V:SetScrollTagged(topOf(C, name) + select(4, C.Place(name)) + 4 - visible(V))
	check(scroll(V) > 0 and inView(C, V, name) and not inView(C, V, fang), "(setup) its name at the bottom edge, the item below (" .. scroll(V) .. ")")
	pad.select(V.frame, name)
	check(inView(C, V, name) and inView(C, V, fang), "down onto its name: the one item in view, its whole height")
end

------------------------------------------------------------------------
-- 3. Moving up onto an item in its section's first row: its name comes into view too
------------------------------------------------------------------------
do
	local n, M, pad, N, V, C = boot({})
	local cons, trade = head(C, V, "Consumables"), head(C, V, "TradeGoods")
	V:SetScrollTagged(V:ScrollRange())
	local row = itemsOf(V, trade)
	check(not inView(C, V, row[1]), "(setup) Trade Goods' first row above the list's view")
	check(C.SectionName(V, row[1]) == trade, "C.SectionName: an item's section name")
	pad.select(V.frame, row[1])
	check(inView(C, V, row[1]) and inView(C, V, trade), "up onto Trade Goods' first row: the item and its section's name in view (it used to stop at the item)")
	check(math.abs(topOf(C, trade) - scroll(V) - 4) <= 0.5, "the name at the top")
	-- an item in a later row of its section: just the item, as before
	local crow = itemsOf(V, cons)
	local second
	local _, firstTop = C.Place(crow[1])
	for _, b in ipairs(crow) do local _, t = C.Place(b); if not second and t > firstTop + 0.5 then second = b end end
	check(second ~= nil, "(setup) Consumables has a second row")
	V:SetScrollTagged(V:ScrollRange())
	pad.select(V.frame, second)
	check(math.abs(scroll(V) - (topOf(C, second) - 4)) <= 0.5 and not inView(C, V, cons), "up onto its second row: just the item, its name left above")
	-- a window too short for the name and the row: just the item
	local realGH, realRange = V.scroll.GetHeight, V.ScrollRange
	V.scroll.GetHeight = function() return 40 end
	V.ScrollRange = function() return 1000 end
	V:SetScrollTagged(300)
	pad.select(V.frame, row[1])
	check(math.abs(scroll(V) - (topOf(C, row[1]) - 4)) <= 0.5, "too short for both: the item itself in view")
	V.ScrollRange, V.scroll.GetHeight = realRange, realGH
end

------------------------------------------------------------------------
-- 4. Opening your bags on Recent's first item: Recent's name shows above it
------------------------------------------------------------------------
do
	local n, M, pad, N, V, C = boot({ recentSection = true }, "Cloth 3")
	local recent = head(C, V, "~recent")
	check(recent and C:SectionHeads(V)[1].b == recent, "(setup) Recent at the top of the list")
	V:SetScrollTagged(150)
	n.Window:Hide(); settle(M, 4)
	check(scroll(V) == 150, "(setup) closed scrolled down")
	n.Window:Show(); settle(M, 8)
	check(pad.focused == V.frame and pad.current and pad.current.rec and pad.current.rec.name == "Cloth 3", "(setup) opened on Recent's item (" .. nm(pad.current) .. ")")
	check(scroll(V) == 0 and inView(C, V, recent) and inView(C, V, pad.current), "Recent's name in view above it, the list at its top (" .. scroll(V) .. "; it used to open at 26, the name just out of view)")
end

------------------------------------------------------------------------
-- 5. The Disenchant Helper keeps your gamepad after a disenchant
------------------------------------------------------------------------
local function bootDE()
	local n, M, pad, N = S.boot({ skin = "modern" })
	local C = n.Controller
	n.db.deEnabled = true; _G.IsSpellKnown = function(id) return id == 13262 end
	local DE = n.Disenchant
	pcall(function() DE:Show() end)
	settle(M, 4)
	_G.IsSpellKnown = nil
	local b = DE:Button()
	DE.LiveCheck = function() return true end
	DE.current = DE.current or { itemID = 7001 }
	local LF = CreateFrame("Frame", "LootFrame", UIParent); LF.returnToPlayerControl = true
	return n, M, pad, N, C, DE, b, LF
end
local FCMOf = function() return GamepadMode.FrameControlsManager end
-- the loot window a disenchant opens: it takes the gamepad, and on closing hands it to the player (the game's own)
local function loot(M, LF, after)
	local FCM = FCMOf()
	LF:Show(); FCM:FrameShown(LF); M.fire("LOOT_OPENED"); settle(M, 2)
	if after then after() end
	LF:Hide(); FCM:FrameHidden(LF)
	M.fire("LOOT_CLOSED"); settle(M, 4)
end
do
	local n, M, pad, N, C, DE, b, LF = bootDE()
	local f, FCM = DE.frame, FCMOf()
	check(f:IsShown() and f.ctlOpen and pad.focused == f and FCM.isUIFocused, "(setup) the Helper open with your gamepad")
	check(C:WindowHasGamepad(f), "C:WindowHasGamepad: yes")
	b:GetScript("PreClick")(b, "LeftButton", true)
	check(DE.ctlReturn == true, "Disenchant pressed with the gamepad on the Helper: noted")
	-- the loot window alone: the game hands the gamepad to the player as it closes (the mock, as the game)
	local FCM2 = FCMOf()
	LF:Show(); FCM2:FrameShown(LF); M.fire("LOOT_OPENED"); settle(M, 2)
	check(pad.focused == LF, "(setup) the loot window takes the gamepad")
	LF:Hide(); FCM2:FrameHidden(LF)
	check(not FCM2.isUIFocused and pad.returnedToPlayer, "(setup) and on closing gives it to the player, not the Helper (the report)")
	local idle = FCM2.focusedFrame
	check(idle ~= nil and not C:WindowHasGamepad(idle), "C:WindowHasGamepad: no for the window the game keeps as its first while off its windows (" .. tostring(idle ~= nil) .. ")")
	pad.calls = {}
	M.fire("LOOT_CLOSED"); settle(M, 4)
	check(pad.focused == f and FCM2.isUIFocused, "the loot window closed: the Helper has your gamepad again")
	check(DE.ctlReturn == nil, "and the note is spent")
	check(not blocked(pad), "nothing blocked")
	-- the next disenchant: again
	b:GetScript("PreClick")(b, "LeftButton", true)
	loot(M, LF)
	check(pad.focused == f and FCMOf().isUIFocused, "the next one too")
	-- a loot window with no disenchant before it: the Helper doesn't take anything
	loot(M, LF)
	check(pad.focused ~= f and not FCMOf().isUIFocused, "a loot window of another kind: the gamepad left with the player")
end
do
	-- the gamepad not on the Helper when Disenchant was pressed (the mouse, or another window): nothing taken
	local n, M, pad, N, C, DE, b, LF = bootDE()
	local f, V = DE.frame, n.Window.main
	FCMOf():FrameHidden(V.frame); FCMOf():FrameShown(V.frame)
	check(pad.focused == V.frame, "(setup) the gamepad on another window")
	b:GetScript("PreClick")(b, "LeftButton", true)
	check(DE.ctlReturn == nil, "Disenchant pressed with the gamepad elsewhere: nothing noted")
	loot(M, LF)
	check(pad.focused ~= f, "and nothing taken after the loot")
end
do
	-- the cast failing: no loot window coming, the note forgotten
	local n, M, pad, N, C, DE, b, LF = bootDE()
	b:GetScript("PreClick")(b, "LeftButton", true)
	check(DE.ctlReturn == true, "(setup) noted")
	M.fire("UNIT_SPELLCAST_FAILED", "player", "cast", 13262); settle(M, 2)
	check(DE.ctlReturn == nil, "the cast failed: forgotten")
	-- another spell failing: kept
	b:GetScript("PreClick")(b, "LeftButton", true)
	M.fire("UNIT_SPELLCAST_FAILED", "player", "cast", 133); settle(M, 2)
	check(DE.ctlReturn == true, "another spell failing: still noted")
end
do
	-- the player went to another window while the loot window was open: that window keeps the gamepad
	local n, M, pad, N, C, DE, b, LF = bootDE()
	local f, V = DE.frame, n.Window.main
	b:GetScript("PreClick")(b, "LeftButton", true)
	LF:Show(); FCMOf():FrameShown(LF); M.fire("LOOT_OPENED"); settle(M, 2)
	FCMOf():FrameHidden(V.frame); FCMOf():FrameShown(V.frame)
	check(pad.focused == V.frame, "(setup) moved to the bags with the loot window open")
	LF:Hide(); FCMOf():FrameHidden(LF)
	M.fire("LOOT_CLOSED"); settle(M, 4)
	check(pad.focused == V.frame and FCMOf().isUIFocused, "the bags keep it: nothing taken (" .. tostring(pad.focused == f) .. ")")
end
do
	-- the Helper closed before the loot window closes: nothing taken, nothing shown again
	local n, M, pad, N, C, DE, b, LF = bootDE()
	local f = DE.frame
	b:GetScript("PreClick")(b, "LeftButton", true)
	loot(M, LF, function() f:Hide(); settle(M, 2) end)
	check(not f:IsShown() and pad.focused ~= f, "the Helper closed meanwhile: left closed, nothing taken")
end
do
	-- in a fight: nothing handed over (the game's calls are blocked then), and nothing blocked
	local n, M, pad, N, C, DE, b, LF = bootDE()
	local f = DE.frame
	b:GetScript("PreClick")(b, "LeftButton", true)
	local FCM = FCMOf()
	LF:Show(); FCM:FrameShown(LF); M.fire("LOOT_OPENED"); settle(M, 2)
	LF:Hide(); FCM:FrameHidden(LF)
	pad.calls = {}
	M.combat = true
	M.fire("LOOT_CLOSED"); settle(M, 4)
	check(pad.focused ~= f and not blocked(pad), "in a fight: nothing taken, nothing blocked (" .. tostring(blocked(pad) or "none") .. ")")
	M.combat = false
end
do
	-- C:ReturnFocus itself: only a window that is shown, handed to the gamepad, with the game off its windows
	local n, M, pad, N, C, DE, b, LF = bootDE()
	local f = DE.frame
	local FCM = FCMOf()
	pad.calls = {}
	C:ReturnFocus(f)
	check(pad.focused == f and #pad.calls == 0, "the game still on the Helper: nothing done")
	local plain = CreateFrame("Frame", nil, UIParent); plain:Show()
	FCM.isUIFocused = false
	C:ReturnFocus(plain)
	check(pad.focused ~= plain, "a window never handed to the gamepad: nothing done")
	C:ReturnFocus(f)
	check(pad.focused == f and FCM.isUIFocused, "the Helper, the game off its windows: handed back")
	check(not C:WindowHasGamepad(plain), "C:WindowHasGamepad: no for a window without it")
	C.enabled = false
	check(not C:WindowHasGamepad(f), "C:WindowHasGamepad: no while BagSmith's gamepad support is off")
	C.enabled = true
	-- a window hidden, even one still marked as handed over (its hide not yet heard): nothing shown again
	f:Hide(); f.ctlOpen = true
	FCM.isUIFocused = false
	pad.calls = {}
	C:ReturnFocus(f)
	local back = false
	for _, x in ipairs(pad.shown) do if x == f then back = true end end
	check(not f:IsShown() and not back and pad.focused ~= f, "a hidden window: nothing handed back")
	f.ctlOpen = nil
	pad.switch(false)
	check(not C:WindowHasGamepad(f), "C:WindowHasGamepad: no with the Controller UI off")
end

------------------------------------------------------------------------
-- The notes and the version
------------------------------------------------------------------------
do
	local log = io.open("BagSmith/CHANGELOG.md"):read("*a")
	local sec = ("\n" .. log):match("\n## 2%.5%.0\n(.-)\n## ")
	local flat = sec:gsub("\n%s*", " ")
	check(RELEASED_25 or flat:find("Jump to a section and it starts at the top of your bags, with its items under it", 1, true) ~= nil, "the notes: a jump by section")   -- (by design since 2.5.0: RELEASED_25)
	check(RELEASED_25 or flat:find("so Recent's name is there as your bags open", 1, true) ~= nil, "the notes: Recent's name")   -- (by design since 2.5.0: RELEASED_25)
	check(RELEASED_25 or flat:find("gets your gamepad back as each disenchant's loot window closes", 1, true) ~= nil, "the notes: the Disenchant Helper")   -- (by design since 2.5.0: RELEASED_25)
	local toc = io.open("BagSmith/BagSmith.toc"):read("*a")
	check(RELEASED_25 or (tonumber(toc:match("## Version: 2%.5%.0%-beta(%d+)")) or 0) >= 29, "the version: 2.5.0-beta29 (or a later beta)")   -- (by design since 2.5.0-beta30: on to the next beta)   -- (by design since 2.5.0: RELEASED_25)
end
