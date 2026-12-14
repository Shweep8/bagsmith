-- ======== 2.5.0-beta15: bag slot swaps, and what only the mouse could do ========
-- Shweep on beta14: "is changing bag slot bags all good from a bag in your bags and it's dropdown", then "anything else
-- we may have missed?", then "add it to beta15" (both) and "build". Core/SwapHint.lua: the swap menu beside the bag with
-- a controller (Hint:OfferSlots' anchor, C:MenuAnchorFor), Hint:CanOfferFor and Hint:OfferFor for the bag's own menu
-- (Frames/SectionsUI.lua, "Swap In For..."). Core/Controller.lua: the strip's words on a bag slot while holding (Put Here,
-- Swap, Put in Bag), Y on a bag slot (C:BagSlotMenu: Take Out, Open Its Window), Clean Up and Bag Sorting... in the
-- window menu, Y in a bag's own window (its item menu), the right stick in every window (C:WindowScroll).
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local S = dofile("tests/navsweep.lua")
local settle = S.settle
local LINEN, WOOL, SILK, MAGE, RUNE = 4238, 4240, 4245, 4241, 14046
local NAMES = { [LINEN] = "Linen Bag", [WOOL] = "Wool Bag", [SILK] = "Silk Bag", [MAGE] = "Mageweave Bag", [RUNE] = "Runecloth Bag" }
local function bagItem(id) return { id = id, name = NAMES[id], q = 1, count = 1, stack = 1, class = 1, subclass = 0, type = "Container", sub = "Bag", equip = "INVTYPE_BAG", price = 10 } end
-- the bags full of worn bags (or one slot empty), a Runecloth Bag in the backpack, the bag strip shown
local function boot(o)
	o = o or {}
	local items = { bagItem(RUNE) }
	for _, it in ipairs(S.ITEMS) do items[#items + 1] = it end
	local equipped = o.equipped or { [20] = SILK, [21] = LINEN, [22] = MAGE, [23] = WOOL }
	local n, M, pad, N = S.boot({ skin = o.skin or "modern", bagBar = true, view = o.view }, items)
	_G.GetInventoryItemID = function(_, inv) return equipped[inv] end
	for b = 1, 4 do M.sizes[b] = 6 end
	local realInfo = C_Item.GetItemInfo
	C_Item.GetItemInfo = function(id) local num = tonumber(tostring(id):match("item:(%d+)")) or id; if NAMES[num] then return NAMES[num] end return realInfo(id) end
	n:RefreshViews(true); settle(M)
	return n, M, pad, N, equipped
end
local function rowOf(C, V, id)
	for _, e in ipairs(C:Elements(V)) do if e.b.rec and e.b.rec.itemID == id then return e.b end end
end
local function menuTexts(n)
	local t = {}
	for _, r in ipairs(n.menuFrame and n.menuFrame.rows or {}) do if r:IsShown() and r.text then t[#t + 1] = r.text:GetText() end end
	return t
end
local function has(list, s) for _, x in ipairs(list) do if x == s then return true end end return false end
local function rowNamed(n, s) for _, r in ipairs(n.menuFrame.rows or {}) do if r:IsShown() and r.text and r.text:GetText() == s then return r end end end

------------------------------------------------------------------------
-- 1. Swap In For... in a bag's menu, the swap menu beside the bag
------------------------------------------------------------------------
do
	local n, M, pad, N = boot()
	local V, C = n.Window.main, n.Controller
	C:Link(V, true); settle(M, 3)
	local bag = rowOf(C, V, RUNE)
	check(bag ~= nil, "the Runecloth Bag is in the bags")
	pad.select(V.frame, bag); C:MoreActions(); settle(M)
	local texts = menuTexts(n)
	check(has(texts, "Swap In For..."), "Y on a bag, every bag slot full: Swap In For... in its menu (" .. table.concat(texts, " | ") .. ")")
	local entry = rowNamed(n, "Swap In For...")
	entry:GetScript("OnClick")(entry); settle(M)
	local m = n.menuFrame
	texts = menuTexts(n)
	check(m:IsShown() and (texts[1] or ""):find("Swap in Runecloth Bag for:", 1, true) and #texts >= 5, "it opens the swap list: which worn bag to swap it in for (" .. table.concat(texts, " | ") .. ")")
	check(m.owner == bag and C.popups[m] == true, "beside the bag, and handed to the controller")
	m:Hide(); settle(M)
	-- the right-click's offer, with the controller: beside the bag too (it opened at the hidden pointer)
	local H = n.SwapHint
	pad.select(V.frame, bag)
	H:OfferFor(bag.rec.bag, bag.rec.slot, RUNE)
	settle(M)
	check(n.menuFrame:IsShown() and n.menuFrame.owner == bag, "the swap list from a refused Use: beside the bag with a controller")
	n.menuFrame:Hide(); settle(M)
	-- the choice somewhere else (a menu, another item): still beside the bag, found in the list
	pad.select(V.frame, rowOf(C, V, 2589))
	H:OfferFor(bag.rec.bag, bag.rec.slot, RUNE); settle(M)
	check(n.menuFrame:IsShown() and n.menuFrame.owner == bag, "with the choice elsewhere: beside the bag all the same")
	n.menuFrame:Hide(); settle(M)
	-- without the controller in BagSmith: at the pointer, as before (no owner)
	pad.switch(false); settle(M)
	H:OfferFor(bag.rec.bag, bag.rec.slot, RUNE); settle(M)
	check(n.menuFrame:IsShown() and n.menuFrame.owner == nil, "with the mouse: at the pointer, as before")
	n.menuFrame:Hide(); settle(M)
	-- not on other items; not with a bag slot empty
	pad.switch(true); settle(M)
	C:Link(V, true); settle(M, 2)
	local linen = rowOf(C, V, 2589)
	pad.select(V.frame, linen); C:MoreActions(); settle(M)
	check(not has(menuTexts(n), "Swap In For..."), "not on an item that isn't a bag")
	n.menuFrame:Hide(); settle(M)
end
do
	local n, M, pad, N = boot({ equipped = { [20] = SILK, [21] = LINEN, [22] = MAGE } })
	local V, C = n.Window.main, n.Controller
	C:Link(V, true); settle(M, 3)
	pad.select(V.frame, rowOf(C, V, RUNE)); C:MoreActions(); settle(M)
	check(not has(menuTexts(n), "Swap In For..."), "a bag slot empty: no Swap In For... (Use equips it)")
	n.menuFrame:Hide(); settle(M)
end

------------------------------------------------------------------------
-- 2. The bag strip with a controller: the words while holding, Y's menu
------------------------------------------------------------------------
do
	local n, M, pad, N, equipped = boot()
	local V, C = n.Window.main, n.Controller
	C:Link(V, true); settle(M, 3)
	local slots, back = {}, nil
	for _, s in ipairs(C:StopsIn(V.frame)) do if s.b.bsBagSlot then if s.b.bag == 0 then back = s.b elseif s.b.inv then slots[#slots + 1] = s.b end end end
	table.sort(slots, function(a, b) return a.inv < b.inv end)   -- (the four bag slots first, by slot: the reagent bag's last)
	check(#slots >= 4 and back ~= nil, "the bag strip's slots are stops (" .. #slots .. " and the backpack)")
	M.cursorItem = RUNE
	pad.select(V.frame, slots[1])
	check(C.SelectLabel() == "Swap", "holding a bag over a worn bag's slot: A says Swap (it said Select)")
	equipped[slots[1].inv] = nil
	pad.select(V.frame, slots[1])
	check(C.SelectLabel() == "Put Here", "over an empty bag slot: Put Here")
	equipped[slots[1].inv] = SILK
	M.cursorItem = 2589
	pad.select(V.frame, slots[2])
	check(C.SelectLabel() == "Put in Bag", "holding anything else over a worn bag: Put in Bag")
	pad.select(V.frame, back)
	check(C.SelectLabel() == "Put in Bag", "and over the backpack")
	M.cursorItem = nil
	-- Y on a worn bag's slot
	pad.select(V.frame, slots[1])
	check(C:MoreKind(V, slots[1]) == "bagslot", "Y on a bag slot has a menu")
	local picked
	_G.PickupBagFromSlot = function(inv) picked = inv end
	C:MoreActions(); settle(M)
	local texts = menuTexts(n)
	check(has(texts, "Take Out") and (has(texts, "Open Its Window") or has(texts, "Close Its Window")) and n.menuFrame.owner == slots[1],
		"its menu: Take Out and its window, beside the slot (" .. table.concat(texts, " | ") .. ")")
	local take = rowNamed(n, "Take Out")
	check(take.tipText == nil, "an empty bag: Take Out says nothing more")
	take:GetScript("OnClick")(take); settle(M)
	check(picked == slots[1].inv, "Take Out picks the bag up from its slot (only a drag did it)")
	-- a bag with things in it: Take Out says what can be done with it
	M.put(slots[2].bag, 1, { id = 2770, name = "Copper Ore", q = 1, count = 3, class = 7, subclass = 7, price = 1 })
	n:RefreshViews(true); settle(M)
	pad.select(V.frame, slots[2]); C:MoreActions(); settle(M)
	take = rowNamed(n, "Take Out")
	check(take and take.tipText and take.tipText:find("has to be empty", 1, true), "a bag with things in it: Take Out says it can only go in another bag slot")
	n.menuFrame:Hide(); settle(M)
	-- the backpack: no Take Out
	pad.select(V.frame, back); C:MoreActions(); settle(M)
	check(not has(menuTexts(n), "Take Out"), "the backpack: no Take Out")
	n.menuFrame:Hide(); settle(M)
	-- Open Its Window opens the bag's own window
	pad.select(V.frame, slots[1]); C:MoreActions(); settle(M)
	local open = rowNamed(n, "Open Its Window")
	if open then open:GetScript("OnClick")(open); settle(M) end
	local v = rawget(n.Window.bagViews, slots[1].bag)
	check(v and v.frame:IsShown(), "Open Its Window opens that bag's own window")
end

------------------------------------------------------------------------
-- 3. The window menu: Clean Up and Bag Sorting...
------------------------------------------------------------------------
do
	local n, M, pad, N = boot()
	local V, C = n.Window.main, n.Controller
	n:Set("hideCleanBtn", true); n:RefreshViews(true); settle(M)
	C:Link(V, true); settle(M, 3)
	local cleaned = 0
	local real = V.CleanUp
	V.CleanUp = function(self) cleaned = cleaned + 1 end
	pad.select(V.frame, V.btnFilter); C:MoreActions(); settle(M)
	local texts = menuTexts(n)
	check(has(texts, "Clean Up Bags"), "the toolbar's Y menu: Clean Up Bags, with the broom hidden too (" .. table.concat(texts, " | ") .. ")")
	local cu = rowNamed(n, "Clean Up Bags")
	cu:GetScript("OnClick")(cu); settle(M)
	check(cleaned == 1, "and it cleans up")
	V.CleanUp = real
	local BS = n.BagSorting
	local sortingOK = BS and BS.Available and BS:Available() and #BS:Bags() > 0
	pad.select(V.frame, V.btnFilter); C:MoreActions(); settle(M)
	texts = menuTexts(n)
	check(has(texts, "Bag Sorting...") == (sortingOK and true or false), "Bag Sorting... there whenever the broom's right-click has choices (" .. tostring(sortingOK) .. ")")
	if sortingOK then
		local bs = rowNamed(n, "Bag Sorting...")
		bs:GetScript("OnClick")(bs); settle(M)
		check(n.menuFrame:IsShown() and n.menuFrame.owner == V.btnFilter and C.popups[n.menuFrame], "it opens the game's sorting choices, beside the button, handed over")
	end
	if n.menuFrame:IsShown() then n.menuFrame:Hide(); settle(M) end
	-- Global Inventory: no Clean Up (nothing of yours to clean there)
	V.btnGlobal:GetScript("OnClick")(V.btnGlobal); settle(M)
	C:Link(V, true); settle(M, 2)
	pad.select(V.frame, V.btnFilter); C:MoreActions(); settle(M)
	check(not has(menuTexts(n), "Clean Up Bags"), "Global Inventory: no Clean Up Bags")
	n.menuFrame:Hide(); settle(M)
end

------------------------------------------------------------------------
-- 4. A bag's own window: Y opens the item menu
------------------------------------------------------------------------
do
	local n, M, pad, N = S.boot({ skin = "modern" })
	n.ui.bagWindows = true; n:RefreshViews(true); settle(M)
	local C = n.Controller
	local v = C.boundView   -- (the bag window the controller is on: the last one opened)
	check(v and v.kind == "bag", "a bag's own window has the controller")
	local bag = v.opts.bags[1]
	M.sizes[bag] = math.max(M.sizes[bag] or 0, 4)
	M.put(bag, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 10 })
	n:Scan(); n:RefreshViews(true); settle(M)
	C:Link(v, true); settle(M)
	local item
	for _, e in ipairs(C:Elements(v)) do if e.b.rec and e.b.rec.itemID then item = e.b; break end end
	pad.select(v.frame, item); settle(M)
	check(pad.bindings["PAD4"] ~= nil and pad.bindings["PAD3"] == nil, "a bag's own window: Y is bound, X isn't (Use stays the main window's)")
	check(table.concat(pad.prompts(v.ctlPrompts), " | "):find("More Actions", 1, true) ~= nil, "its strip says More Actions")
	pad.press("PAD4"); settle(M)
	check(n.menuFrame:IsShown() and (menuTexts(n)[1] or "") == item.rec.name and C.popups[n.menuFrame], "Y opens the item's menu there, handed over")
	n.menuFrame:Hide(); settle(M)
	local empty
	for _, e in ipairs(C:Elements(v)) do if not (e.b.rec and e.b.rec.itemID) then empty = e.b; break end end
	check(empty ~= nil and C:MoreKind(v, empty) == nil, "an empty cell there: no menu")
end

------------------------------------------------------------------------
-- 5. The right stick in every window
------------------------------------------------------------------------
do
	local n, M, pad, N = S.boot({ skin = "modern" })
	local P = n.SettingsPanel
	P:Open("window")
	check(pad.scrollFor[P.frame] == P.scroll, "Settings: the right stick scrolls its page, told the moment it's handed over")
	settle(M)
	P:Hide(); settle(M)
	n.WhatsNew:ShowLatest(); settle(M)
	local f = _G.BagSmithWhatsNew or n.WhatsNew.frame
	check(pad.scrollFor[f] == f.body, "What's New: the right stick scrolls its card (text with nothing to stop on)")
	f:Hide(); settle(M)
	check(pad.scrollFor[n.Window.main.frame] ~= nil, "the bags, as before")
	-- a window with two scroll areas: the larger is the one the stick scrolls (the section editor: its rules and its preview)
	n.SectionEditor:Open(nil); settle(M)
	local e = _G.BagSmithSectionEditor
	local function area(x) local _, _, w, h = x:GetRect(); return (w or 0) * (h or 0) end
	local big = (area(e.rules) >= area(e.shown)) and e.rules or e.shown
	check(area(e.rules) ~= area(e.shown) and pad.scrollFor[e] == big, "two scroll areas: the larger one (" .. area(e.rules) .. " and " .. area(e.shown) .. ")")
end

------------------------------------------------------------------------
-- 6. The sweep: the bags with the bag strip, the new menus
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, pad, N = boot({ skin = skin })
	local V, C = n.Window.main, n.Controller
	C:Link(V, true); settle(M, 3)
	S.check("the bags with the bag strip (" .. skin .. ")", N, V.frame, C:FirstItem(V), V)
	local slot
	for _, s in ipairs(C:StopsIn(V.frame)) do if s.b.bsBagSlot and s.b.inv == 20 then slot = s.b end end
	pad.select(V.frame, slot); C:MoreActions(); settle(M)
	S.check("a bag slot's menu (" .. skin .. ")", N, n.menuFrame, pad.current)
	n.menuFrame:Hide(); settle(M)
	pad.select(V.frame, rowOf(C, V, RUNE)); n.SwapHint:OfferFor(rowOf(C, V, RUNE).rec.bag, rowOf(C, V, RUNE).rec.slot, RUNE); settle(M)
	S.check("the swap list (" .. skin .. ")", N, n.menuFrame, pad.current)
	n.menuFrame:Hide(); settle(M)
	pad.select(V.frame, V.btnFilter); C:MoreActions(); settle(M)
	S.check("the window menu (" .. skin .. ")", N, n.menuFrame, pad.current)
	n.menuFrame:Hide(); settle(M)
end

------------------------------------------------------------------------
-- 7. Settings' Controller card and the changelog
------------------------------------------------------------------------
do
	local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
	local toc = slurp("BagSmith/BagSmith.toc")
	check((tonumber(toc:match("## Version: 2%.5%.0%-beta(%d+)\n") or 0) >= 15) or toc:find("## Version: 2%.5%.%d+\n") or toc:find("## Version: 2%.[6-9]") or toc:find("## Version: [3-9]%."), "the version: 2.5.0-beta15 or later")   -- (by design since 2.6.0-beta1: a later release too)   -- (by design since 2.5.0-beta20: any later beta, beta20 and on too)
	local P = BagSmith and BagSmith.SettingsPanel
	local cl = (slurp("BagSmith/CHANGELOG.md"):match("## 2%.5%.0\n(.-)\n## 2%.4%.1") or ""):gsub("\n  ", " ")
	check(RELEASED_25 or cl:find("Swap In For...", 1, true) and cl:find("can take a bag out", 1, true) and cl:find("Clean Up and Bag Sorting", 1, true) and cl:find("right stick scrolls", 1, true),   -- (by design since 2.5.0: RELEASED_25)
		"the changelog: Swap In For..., taking a bag out, Clean Up and Bag Sorting in the window's menu, the right stick in every window")
	local src = slurp("BagSmith/Frames/SettingsPanel.lua")
	check(src:find("take the bag out or open its window", 1, true) ~= nil and src:find("the window's own menu: clean up, sort each bag", 1, true) ~= nil, "Settings' Controller card: More Actions on a bag slot and on the toolbar says so")
end
