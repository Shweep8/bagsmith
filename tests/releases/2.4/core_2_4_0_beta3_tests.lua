-- ======== 2.4.0-beta3: a split held from the window takes the whole list ========
-- A player on Discord (Wim): "how do I split stacks in the list view? When splitting there is a tiny, probably 1 or 2
-- pixel, space where I can click on right under the item im trying to split, but surely that can't be the intended
-- way". The free-slot drop (1.4.0-beta2) stepped aside over every row, icon and section title, so in a view with no
-- empty slot (List view, By Section) only the gaps between them took the split. Shweep: "do we notice the mouse over
-- post-split and create a hover zone like moving from bag to bank?"; and "should we add consistency and do same then
-- for icons view?" Now a split held from this window (ns.splitPending, 2.4.0-beta2) is taken anywhere in the list but
-- on a stack of the same item, where the game's own click puts it back. Icons or List alike, wherever no empty slot
-- shows; where empty slots show you still drop into the one you want. Picking up a whole stack is as before. While the
-- drop area fades out it lets clicks through.

package.loaded.mock = nil
local M = require("mock")
M.sizes[0] = 8
for b = 1, 5 do M.sizes[b] = 0 end
local function linen(count) return { id = 2589, name = "Linen Cloth", q = 1, count = count, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 13 } end
M.put(0, 1, linen(20)); M.put(0, 2, linen(7))
M.put(0, 3, { id = 2592, name = "Wool Cloth", q = 1, count = 4, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 33 })
M.put(0, 4, { id = 117, name = "Tough Jerky", q = 1, count = 5, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 1 })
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

local function settle() for _ = 1, 12 do M.tick() end end
local function buttonOf(id)
	for _, b in ipairs(V.used or {}) do if b:IsShown() and b.rec and not b.rec.empty and b.rec.itemID == id then return b end end
end
local function hover(target)
	for _, b in ipairs(V.used or {}) do b.IsMouseOver = function() return b == target end end
	for _, h in pairs(n.Buttons.lanes[V.child] or {}) do if type(h) == "table" and h.IsShown then h.IsMouseOver = function() return h == target end end end
end
local function header()
	for _, h in pairs(n.Buttons.lanes[V.child] or {}) do if type(h) == "table" and h.IsShown and h:IsShown() and h.laneId then return h end end
end
local function show(view, grp)
	V:SetPref("view", view); V:SetPref("grp", grp); n:RefreshViews(true); M.runTimers(); M.runTimers()
end
local function split()
	M.bags[0][1].count = 20; M.bags[0][1].locked = nil; M.cursorItem, M.cursorCount = nil, nil
	n.splitPending = nil; n:Scan(); M.runTimers()
	C_Container.SplitContainerItem(0, 1, 5)
	M.fire("ITEM_LOCK_CHANGED", 0, 1)
	n:Scan(); M.runTimers()
end
V.scroll.IsMouseOver = function() return true end

------------------------------------------------------------------------
-- List view, By Section: the whole list takes the split
------------------------------------------------------------------------
show("list", "type")
check(V.emptyShown == false, "(List view shows no empty slots)")
split()
check(n.splitPending and n.splitPending.itemID == 2589, "(setup) a split is held")
local o
hover(buttonOf(2592)); settle(); o = V.dropOverlay
check(o and o:IsShown() and o.want == 1, "over another item's row, the drop area shows (it stepped aside before, leaving only the gaps)")
check(o and o.label.text == "Drop to put it in a free slot" and o.sub.text == "Or click its stack to put it back", "it says where the split goes, and how to put it back")
check(o and o.takesClicks == true, "and takes the click")
local h = header()
if h then
	hover(h); settle()
	check(o:IsShown() and o.want == 1, "over a section title too")
else
	check(false, "(setup) List view By Section has a section title")
end
hover(nil); settle()
check(o:IsShown() and o.want == 1, "and over the gaps, as before")

-- its own stack: the game's own click puts it back
hover(buttonOf(2589)); M.tick()
check(o.want == 0 and o.takesClicks == false, "over the Linen Cloth row it steps aside, and lets clicks through at once, while it fades")
settle()
check(not o:IsShown(), "then it's gone, so the click puts the split back on its stack")

-- the drop: an empty slot, never back onto Linen Cloth
hover(buttonOf(2592)); settle()
local before = #M.pickups
o:GetScript("OnMouseUp")(o)
local to = M.pickups[before + 1]
check(to and to ~= "0:1" and to ~= "0:2" and to ~= "0:3" and to ~= "0:4", "clicked over the Wool Cloth row, the split goes to an empty slot (" .. tostring(to) .. ")")

------------------------------------------------------------------------
-- Icons view with no empty slot showing (By Section): the same
------------------------------------------------------------------------
show("icons", "type")
check(V.emptyShown == false, "(By Section in Icons shows no empty slots)")
split()
hover(buttonOf(2592)); settle()
check(o:IsShown() and o.want == 1 and o.sub.text == "Or click its stack to put it back", "Icons, By Section: over another item's icon, the drop area shows too")
hover(buttonOf(117)); settle()
check(o:IsShown() and o.want == 1, "over any other icon")
hover(buttonOf(2589)); settle()
check(not o:IsShown(), "over the Linen Cloth icon it steps aside")

------------------------------------------------------------------------
-- Empty slots showing: a split is taken there too (by design since 2.4.0-beta4)
------------------------------------------------------------------------
show("icons", "none")
check(V.emptyShown == true, "(All in Icons shows empty slots)")
split()
hover(buttonOf(2592)); settle()
-- (by design since 2.4.0-beta4, Shweep on beta3: "can we just always allow it to work and be less restrictive other than
-- having no space") a split is taken in every view now; over an empty slot it goes exactly there (the beta4 set)
check(o:IsShown() and o.want == 1, "with empty slots showing too, a split over another item gets the drop area")

------------------------------------------------------------------------
-- A whole stack picked up (no split): as before
------------------------------------------------------------------------
show("list", "type")
M.bags[0][1].count = 20; n.splitPending = nil; M.cursorItem = 2589
M.bags[0][1].locked = true; M.fire("ITEM_LOCK_CHANGED", 0, 1); n:Scan(); M.runTimers()
check(not n.splitPending, "(setup) a whole stack held, no split")
hover(buttonOf(2592)); settle()
check(not o:IsShown(), "a whole stack: over another row it still steps aside, for the game's own swap")
hover(nil); settle()
check(o:IsShown() and o.sub.text == "It goes to an empty slot, not back onto its stack", "and the gaps still take it, with the words as before")

------------------------------------------------------------------------
-- In combat: nothing
------------------------------------------------------------------------
split()
_G.InCombatLockdown = function() return true end
hover(buttonOf(2592)); settle()
check(not o:IsShown(), "in combat the drop area never shows")
_G.InCombatLockdown = function() return false end
check((n.errors or 0) == 0, "no errors")

------------------------------------------------------------------------
-- The beta's notes, card and version
------------------------------------------------------------------------
do
	local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
	local top = ((("\n" .. slurp("BagSmith/CHANGELOG.md")):match("\n## 2%.4%.0\n(.-)\n## 2%.3%.2\n")) or ""):gsub("\n  ", " ")
	local nw, fx = top:find("\nNew:\n", 1, true), top:find("\nFixed:\n", 1, true)
	-- (by design since 2.4.0-beta4: every view, so the entry no longer names List view)
	local at = top:find("\n- You can drop a stack you split anywhere in your bags and it goes to a free slot", 1, true)
	check(nw and fx and at and nw < at and at < fx, "2.4.0's New list says a split can be dropped anywhere")
	local entry; for _, e in ipairs(n.WhatsNew.ENTRIES) do if e.v == "2.4.0" then entry = e end end
	local card = table.concat((entry or {}).items or {}, "\n")
	check(card:find("Split Stacks With Merge Stacks On:|r", 1, true) and card:find("Drop it anywhere in your bags and it goes to a free slot.", 1, true), "the 2.4 card's split bullet says it too")
	local ver = slurp("BagSmith/BagSmith.toc"):match("\n## Version: ([^\n]+)\n") or ""
	check(ver == "2.4.0-beta3" or (ver:find("^2%.4%.0%-beta%d+$") and tonumber(ver:match("beta(%d+)$")) > 3) or ver:find("^2%.4%.%d+$") or ver:find("^2%.4%.[1-9]%d*%-beta%d+$") or ver:find("^2%.[5-9]"),   -- (by design since 2.4.1-beta1: a patch's beta comes after 2.4.0)
		"the TOC's version is 2.4.0-beta3 or later: " .. ver)
end
