-- ======== 2.4.0-beta4: splitting, as it plays in the game; the bag info in soft brown ========
-- Shweep on beta3, in the game: "when in 'icons view' using 'By Section' that if merge is on, that after splitting they
-- are remerging again. and if in 'by bag' no way to do it unless I scroll down to a visually empty slot - no overlay,
-- same in 'combined' - also finding many of same issues in list view"; "can we just always allow it to work and be less
-- restrictive other than having no space". Three causes the earlier sets never met, since they read the item list
-- straight after a scan, never what's drawn with the pointer over the window, nor the game's order of events:
-- (1) with the pointer over the bags the window refills its items in place, and a merged item's total there counted
--     the split-off stack too, so it read as merged back until the pointer left (Frames/ViewList.lua RefreshInPlace);
-- (2) a split was forgotten whenever a scan found the cursor empty, and the game empties the cursor a moment before the
--     stack put down shows in its slot (Core/Scanner.lua SettleSplits): now it's forgotten when put back (its stack has
--     its count again and is let go), or after the cursor has been empty for ns.SPLIT_GRACE seconds with nowhere new;
-- (3) the drop area for a split left views with empty slots alone (By Bag, All): now a split is taken in every view,
--     and over an empty slot it goes exactly there (Frames/Drop.lua). A whole stack picked up is as before.
-- And (Shweep: "a nice soft brown font for the bag info in tooltip when you mouse over bag bar bags"; "#D4B48C is fine")
-- a bag's free slots and what it holds, in its tooltip, in #D4B48C.

package.loaded.mock = nil
local M = require("mock")
M.sizes[0] = 12
for b = 1, 5 do M.sizes[b] = 0 end
-- bag 1, a herb pouch: herbs only (its empty slots can't take Linen Cloth)
M.sizes[1] = 4; M.bagNames[1] = "Herb Pouch"
local realInstant = C_Item.GetItemInfoInstant
C_Item.GetItemInfoInstant = function(item)
	local name = type(item) == "string" and item:match("%[(.-)%]")
	if name == "Herb Pouch" then return 1, "Container", "", "INVTYPE_BAG", 1, 1, 2 end
	return realInstant(item)
end
-- and, as the game does, its bag family: herbs (32)
local realFree = C_Container.GetContainerNumFreeSlots
C_Container.GetContainerNumFreeSlots = function(bag)
	local free, family = realFree(bag)
	if bag == 1 then family = 32 end
	return free, family
end
local function linen(c) return { id = 2589, name = "Linen Cloth", q = 1, count = c, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 13 } end
M.put(0, 1, linen(20)); M.put(0, 2, linen(7))
M.put(0, 3, { id = 2592, name = "Wool Cloth", q = 1, count = 4, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 33 })
-- the game's split: part of the stack on the cursor, the stack it came from locked
C_Container.SplitContainerItem = function(bag, slot, count)
	local it = M.bags[bag][slot]; it.count = it.count - count; it.locked = true
	M.cursorItem = it.id; M.cursorCount = count
end
_G.BagSmithCharDB = { version = 1, firstSeen = {} }
_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", mergeStacks = true, emptySlots = true } }, whatsNewSeen = "2.4.0" }
local n = M.loadAddon("BagSmith")
M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
n.Window:Show(); M.runTimers(); M.runTimers()
local V = n.Window.main

local function settle() for _ = 1, 3 do M.runTimers(); for _ = 1, 5 do M.tick() end end end
local function drawn()
	local out = {}
	for _, b in ipairs(V.used or {}) do
		if b:IsShown() and b.rec and not b.rec.empty and b.rec.itemID == 2589 then out[#out + 1] = (b.rec.merged and "merged " or "") .. tostring(b.rec.count) .. "@" .. b.rec.bag .. ":" .. b.rec.slot end
	end
	table.sort(out); return table.concat(out, ", ")
end
local function reset(view, grp)
	V.frame.IsMouseOver = function() return false end
	V:SetPref("view", view); V:SetPref("grp", grp)
	M.bags[0][1].count = 20; M.bags[0][1].locked = nil; for s = 4, 12 do M.bags[0][s] = nil end
	M.cursorItem, M.cursorCount = nil, nil; n:ClearSplitApart(); n:Scan(); n:RefreshViews(true); settle()
end
local function split()
	C_Container.SplitContainerItem(0, 1, 5); M.fire("ITEM_LOCK_CHANGED", 0, 1); settle()
end
-- the game puts the split down: the cursor empties, the stack shows in its slot, the stack it came from is let go
local function landAt(slot)
	M.cursorItem, M.cursorCount = nil, nil
	M.put(0, slot, linen(5)); M.bags[0][1].locked = nil
	M.fire("ITEM_LOCK_CHANGED", 0, 1); M.fire("BAG_UPDATE", 0); M.fire("BAG_UPDATE_DELAYED")
	M.runTimers(); for _ = 1, 2 do M.tick() end
end

------------------------------------------------------------------------
-- (1) With the pointer over the bags: the merged total leaves out the split
------------------------------------------------------------------------
for _, mode in ipairs({ { "icons", "bag", "By Bag" }, { "icons", "none", "All" } }) do
	reset(mode[1], mode[2])
	check(drawn() == "merged 27@0:1", "(setup) " .. mode[3] .. ": Linen Cloth merged, 27 (" .. drawn() .. ")")
	V.frame.IsMouseOver = function() return true end
	split(); landAt(6)
	check(V.held == true, "(setup) " .. mode[3] .. ": the pointer is over the bags, so the window refills in place")
	check(drawn() == "5@0:6, merged 22@0:1", mode[3] .. ": the 5 show on their own and the merged Linen reads 22, not 27, with the pointer still there (" .. drawn() .. ")")
	V.frame.IsMouseOver = function() return false end; settle()
	check(drawn() == "5@0:6, merged 22@0:1", mode[3] .. ": and the same once the pointer leaves")
end
for _, mode in ipairs({ { "icons", "type", "By Section" }, { "list", "type", "List view" } }) do
	reset(mode[1], mode[2])
	V.frame.IsMouseOver = function() return true end
	split(); landAt(6); settle()
	check(drawn() == "5@0:6, merged 22@0:1", mode[3] .. ": the split shows on its own a moment after it's put down (" .. drawn() .. ")")
end

------------------------------------------------------------------------
-- (2) The game's order: the cursor empties before the stack shows in its slot
------------------------------------------------------------------------
reset("icons", "type")
split()
M.cursorItem, M.cursorCount = nil, nil
n:Scan()
check(n.splitPending ~= nil, "a scan between the cursor emptying and the stack showing in its slot keeps the split")
M.put(0, 6, linen(5)); M.bags[0][1].locked = nil; n:Scan(); n:RefreshViews(true); settle()
check(n.splitApart["0:6"] == 2589 and drawn() == "5@0:6, merged 22@0:1", "so when it shows, it keeps its own place (" .. drawn() .. ")")

-- held on the cursor a while (scans meanwhile, from loot, say): the few seconds start only when the cursor empties
reset("icons", "type")
split()
n:Scan()
M.gameTime = M.gameTime + n.SPLIT_GRACE + 1
n:Scan()
check(n.splitPending ~= nil, "held on the cursor longer than " .. n.SPLIT_GRACE .. " seconds, it's still remembered")
landAt(6); n:RefreshViews(true); settle()
check(n.splitApart["0:6"] == 2589, "and kept apart when it's put down")

-- put back: forgotten once its stack has its count again and the game lets go of it
reset("icons", "type")
split()
M.cursorItem, M.cursorCount = nil, nil; M.bags[0][1].count = 20
n:Scan()
check(n.splitPending ~= nil, "put back, but its stack still held by the game: not yet forgotten")
M.bags[0][1].locked = nil; n:Scan()
check(n.splitPending == nil and next(n.splitApart) == nil, "let go with its count again: forgotten, nothing kept apart")

-- put down nowhere new: forgotten after a few seconds with the cursor empty
reset("icons", "type")
split()
M.cursorItem, M.cursorCount = nil, nil
n:Scan()
check(n.splitPending ~= nil, "(setup) the cursor just emptied")
M.gameTime = M.gameTime + n.SPLIT_GRACE + 1
n:Scan()
check(n.splitPending == nil, "after " .. n.SPLIT_GRACE .. " seconds with nowhere new for it, it's forgotten")
M.put(0, 9, linen(3)); n:Scan()
check(n.splitApart["0:9"] == nil, "so Linen Cloth looted later merges as usual")

------------------------------------------------------------------------
-- (3) The drop area takes a split in every view
------------------------------------------------------------------------
local function buttonOf(id)
	for _, b in ipairs(V.used or {}) do if b:IsShown() and b.rec and not b.rec.empty and b.rec.itemID == id then return b end end
end
local function emptyCell(slot)
	for _, b in ipairs(V.used or {}) do if b:IsShown() and b.rec and b.rec.empty and b.rec.bag == 0 and b.rec.slot == slot then return b end end
end
local function hover(target)
	for _, b in ipairs(V.used or {}) do b.IsMouseOver = function() return b == target end end
end
V.scroll.IsMouseOver = function() return true end
reset("icons", "bag")
check(V.emptyShown == true and emptyCell(8) ~= nil, "(setup) By Bag shows its empty slots")
split()
hover(buttonOf(2592)); settle()
local o = V.dropOverlay
check(o and o:IsShown() and o.want == 1 and o.label.text == "Drop to put it in a free slot", "By Bag: a split over another item gets the drop area (it had none)")
hover(emptyCell(8)); settle()
check(o:IsShown() and o.want == 1 and o.label.text == "Drop to put it here", "over an empty slot: \"Drop to put it here\"")
local before = #M.pickups
o:GetScript("OnMouseUp")(o)
check(M.pickups[before + 1] == "0:8", "and it goes exactly there (" .. tostring(M.pickups[before + 1]) .. ")")
check(n.bagInfo[1] and n.bagInfo[1].kind == "herb", "(setup) bag 1 is a herb pouch")
local function emptyIn(bag) for _, b in ipairs(V.used or {}) do if b:IsShown() and b.rec and b.rec.empty and b.rec.bag == bag then return b end end end
hover(emptyIn(1)); settle()
check(o:IsShown() and o.label.text == "Drop to put it in a free slot", "over an empty herb pouch slot, which can't take Linen Cloth: a free slot elsewhere")
before = #M.pickups
o:GetScript("OnMouseUp")(o)
local to = M.pickups[before + 1]
check(to and to:find("^0:") ~= nil, "so it goes to a slot in a bag that can hold it (" .. tostring(to) .. ")")
hover(buttonOf(2589)); settle()
check(not o:IsShown(), "over its own stack it steps aside, so a click puts it back")
reset("icons", "none")
split()
hover(buttonOf(2592)); settle()
check(o:IsShown() and o.want == 1, "All (empty slots showing): the same")
-- a whole stack picked up in By Bag: the game's own swap, as before
reset("icons", "bag")
M.cursorItem = 2589; M.bags[0][1].locked = true; M.fire("ITEM_LOCK_CHANGED", 0, 1); n:Scan(); settle()
check(n.splitPending == nil, "(setup) a whole stack held, no split")
hover(buttonOf(2592)); settle()
check(not (o:IsShown() and o.want == 1), "a whole stack in By Bag: no drop area, so you can still swap it with another item")
M.cursorItem = nil; M.bags[0][1].locked = nil
check((n.errors or 0) == 0, "no errors")

------------------------------------------------------------------------
-- The bag info in its tooltip, in soft brown (#D4B48C)
------------------------------------------------------------------------
do
	package.loaded.mock = nil
	local M2 = require("mock")
	M2.sizes[0] = 16; M2.sizes[1] = 6; M2.sizes[2] = 6; M2.sizes[3] = 6; M2.sizes[4] = 4; M2.sizes[5] = 0; M2.sizes[6] = 10
	M2.names = M2.names or {}
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", bagBar = true, replaceBank = true } }, whatsNewSeen = "2.4.0" }
	local n2 = M2.loadAddon("BagSmith")
	M2.fire("ADDON_LOADED", "BagSmith"); M2.fire("PLAYER_ENTERING_WORLD"); M2.runTimers(); M2.runTimers()
	local V2 = n2.Window.main
	V2.frame:Show(); n2:RefreshViews(true); M2.runTimers()
	local colors = {}
	local add = GameTooltip.AddLine
	GameTooltip.AddLine = function(self, text, r, g, b, ...) colors[#colors + 1] = { text = tostring(text), r = r, g = g, b = b }; return add(self, text, r, g, b, ...) end
	local function colorOf(pat) for _, c in ipairs(colors) do if c.text:find(pat) then return c end end end
	local function brown(c) return c and math.abs(c.r - 212 / 255) < 0.002 and math.abs(c.g - 180 / 255) < 0.002 and math.abs(c.b - 140 / 255) < 0.002 end
	local slot
	for _, b in ipairs(V2.bagBar.slots or {}) do if b:IsShown() and b.bag == 1 then slot = b end end
	slot:GetScript("OnEnter")(slot)
	check(brown(colorOf("slots free")), "a bag bar bag's free slots, in soft brown")
	local hint = colorOf("Click to open or close")
	check(hint and hint.r == 0.6 and hint.g == 0.6, "its click hint stays grey")
	check(brown({ r = n2.BagBar.INFO[1], g = n2.BagBar.INFO[2], b = n2.BagBar.INFO[3] }), "the color is #D4B48C")
	-- what a special bag holds: the same color
	colors = {}
	n2.bagInfo[1].kind = "quiver"
	n2.BagBar:HoldsLine(1)
	check(brown(colorOf("Holds arrows only")), "what a special bag holds, in soft brown too")
	-- a bank bag's, in the bank window's strip
	colors = {}
	M2.fire("BANKFRAME_OPENED"); M2.runTimers(); M2.runTimers()
	local bk = n2.Window.bank and n2.Window.bank.bankBar
	local bs = bk and bk.slots and bk.slots[1]
	if bs then bs:GetScript("OnEnter")(bs) end
	check(bs and brown(colorOf("10 of 10 slots free")), "a bank bag's free slots, in soft brown")
	GameTooltip.AddLine = add
	check((n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- The beta's notes, card and version
------------------------------------------------------------------------
do
	local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
	local top = ((("\n" .. slurp("BagSmith/CHANGELOG.md")):match("\n## 2%.4%.0\n(.-)\n## 2%.3%.2\n")) or ""):gsub("\n  ", " ")
	check(top:find("\n- You can drop a stack you split anywhere in your bags and it goes to a free slot, or exactly where you drop it on an empty slot. Click its own stack to put it back.", 1, true)
		and not top:find("In List view, or wherever", 1, true), "2.4.0's entry: a split dropped anywhere, in every view")
	local wn = slurp("BagSmith/Frames/WhatsNew.lua")
	check(wn:find("so you can pick it up on its own. Drop it anywhere in your bags and it goes to a free slot.", 1, true) ~= nil, "the 2.4 card's split bullet: anywhere in your bags")
	local ver = slurp("BagSmith/BagSmith.toc"):match("\n## Version: ([^\n]+)\n") or ""
	check(ver == "2.4.0-beta4" or (ver:find("^2%.4%.0%-beta%d+$") and tonumber(ver:match("beta(%d+)$")) > 4) or ver:find("^2%.4%.%d+$") or ver:find("^2%.4%.[1-9]%d*%-beta%d+$") or ver:find("^2%.[5-9]"),   -- (by design since 2.4.1-beta1: a patch's beta comes after 2.4.0)
		"the TOC's version is 2.4.0-beta4 or later: " .. ver)
end
