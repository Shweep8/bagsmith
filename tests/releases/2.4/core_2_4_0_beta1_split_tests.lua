-- ======== 2.4.0-beta1: splitting a stack with Merge Stacks on ========
-- A player's report (Discord): "When trying to split stacks in your back with merge mode on, it doesn't work because it
-- immediately stacks the item again. It would be helpful there were some kind of one-time allowance when splitting a
-- stack that bypassed the merge feature." The split worked, but the stack you put down was drawn merged straight back
-- into its row, so it couldn't be picked up on its own. Shweep: "next cleanup/window load would visually remerge the
-- stacks". ns:NoteSplit (Core/Scanner.lua) remembers the slots that held the item when you split it; the first scan
-- that finds the item in another slot has found the stack you split off, and it keeps its own row until the bags close
-- or Clean Up runs.

package.loaded.mock = nil
local M = require("mock")
local function linen(count) return { id = 2589, name = "Linen Cloth", q = 1, count = count, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 13 } end
M.put(0, 1, linen(20)); M.put(0, 2, linen(7))
M.put(0, 3, { id = 2592, name = "Wool Cloth", q = 1, count = 4, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 33 })
-- the game's split: the split-off part goes onto the cursor (set before loading, as the game's own function is there
-- when BagSmith loads and watches it, 2.4.0-beta2)
C_Container.SplitContainerItem = function(bag, slot, count)
	local it = M.bags[bag][slot]; it.count = it.count - count
	M.cursorItem = it.id; M.cursorCount = count
end
_G.BagSmithCharDB = { version = 1, firstSeen = {} }
_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", mergeStacks = true } }, whatsNewSeen = "2.4.0" }
local n = M.loadAddon("BagSmith")
M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
local V = n.Window.main
check(V and V:Pref("mergeStacks"), "(setup) Merge Stacks on")

_G.StackSplitFrame = { OpenStackSplitFrame = function(_, max, parent) parent:SplitStack(5) end }
local mods = {}
_G.IsModifiedClick = function(k) return mods[k] == true end
_G.ChatEdit_InsertLink = function() return false end
local host = CreateFrame("Frame", nil, UIParent)
local function rows()
	local out = {}
	for _, r in ipairs((V:Filtered())) do if r.itemID == 2589 then out[#out + 1] = r end end
	table.sort(out, function(a, b) return (a.count or 0) > (b.count or 0) end)
	return out
end
local function linenButton()
	local merged
	for _, r in ipairs((V:Filtered())) do if r.itemID == 2589 and r.merged then merged = r end end
	local b = n.Buttons:GetMirror(host, 1); b:SetID(merged.slot); b.bag = merged.bag
	n.Buttons:Fill(b, merged)
	return b
end
local function split()
	mods = { SPLITSTACK = true, CHATLINK = true }
	local b = linenButton()
	b:GetScript("OnClick")(b, "LeftButton")
	mods = {}
	n:Scan()
end
local function putDown(slot)
	M.put(0, slot, linen(M.cursorCount)); M.cursorItem, M.cursorCount = nil, nil
	n:Scan()
end

local r = rows()
check(#r == 1 and r[1].merged and r[1].count == 27, "Linen Cloth shows once, 27 in all (" .. #r .. " rows)")

------------------------------------------------------------------------
-- Split 5 off and put them down: they keep their own row
------------------------------------------------------------------------
split()
r = rows()
check(n.splitPending and #r == 1 and r[1].count == 22, "while you hold the 5, the row counts what's left in your bags")
putDown(5)
r = rows()
check(n.splitApart["0:5"] == 2589 and not n.splitPending, "the stack you put down is the one you split off")
check(#r == 2 and r[1].merged and r[1].count == 22 and not r[2].merged and r[2].count == 5 and r[2].slot == 5,
	"so it has a row of its own, apart from the merged 22, to pick up on its own (" .. #r .. " rows)")
local wool = 0
for _, x in ipairs((V:Filtered())) do if x.itemID == 2592 then wool = wool + 1 end end
check(wool == 1, "other items are as they were")

------------------------------------------------------------------------
-- Clean Up merges it again
------------------------------------------------------------------------
C_Container.SortBags = function() end
V:CleanUp()
r = rows()
check(next(n.splitApart) == nil and #r == 1 and r[1].count == 27, "Clean Up: it merges into the row again")

------------------------------------------------------------------------
-- Closing the bags merges it again
------------------------------------------------------------------------
M.bags[0][5] = nil; M.bags[0][1].count = 20; n:Scan()
split(); putDown(6)
check(#rows() == 2, "(setup) split off again")
V.frame:Show(); V.frame:Hide()
r = rows()
check(next(n.splitApart) == nil and #r == 1, "closing the bags: next time they open it's merged again")

------------------------------------------------------------------------
-- Put back where it came from: nothing to keep apart
------------------------------------------------------------------------
M.bags[0][6] = nil; M.bags[0][1].count = 20; n:Scan()
split()
M.bags[0][1].count = 20; M.cursorItem, M.cursorCount = nil, nil; n:Scan()
check(not n.splitPending and next(n.splitApart) == nil and #rows() == 1, "putting the 5 back on their stack: nothing is kept apart")

------------------------------------------------------------------------
-- (2.4.0-beta2, the tester on beta1: "still doesn't seem to work") The bags window's slots are the game's own item
-- buttons: their Shift+click splits through the game's code, never BagSmith's. Watched where it happens, it works too.
------------------------------------------------------------------------
check(n.splitsWatched == true, "BagSmith watches the game's own split")
M.bags[0][1].count = 20; n:Scan()
check(#rows() == 1 and next(n.splitApart) == nil, "(setup) one merged row")
C_Container.SplitContainerItem(0, 1, 5)   -- the game's own Shift+click on the bags window's button
n:Scan()
check(n.splitPending and n.splitPending.itemID == 2589, "a split made by the game is noticed")
putDown(8)
r = rows()
check(n.splitApart["0:8"] == 2589 and #r == 2 and not r[2].merged and r[2].count == 5, "and the stack put down keeps its own row (" .. #r .. " rows)")
V:CleanUp()
check(#rows() == 1, "Clean Up merges it again")
M.bags[0][8] = nil; M.bags[0][1].count = 20; n:Scan()

------------------------------------------------------------------------
-- (2.4.0-beta2, the tester: "I split it, drop it in an open area, and it just immediately stacks again") Dropped on the
-- window's open space, the split goes to an empty slot, never back onto a stack of its own kind, even before the game
-- has marked the stack it came from as in use.
------------------------------------------------------------------------
C_Container.SplitContainerItem(0, 1, 5)
check(n.splitPending and n.splitPending.bag == 0, "(setup) the split is noticed, with the bag it came from")
M.pickups = {}
local placed = n.Drop:Place(V)
local to = M.pickups[#M.pickups]
check(placed and to and to ~= "0:1" and to ~= "0:2", "dropped on open space, it goes to an empty slot, not back onto the Linen Cloth (" .. tostring(to) .. ")")
putDown(tonumber(to:match(":(%d+)$")))
r = rows()
check(#r == 2 and not r[2].merged and r[2].count == 5, "and keeps its own row (" .. #r .. " rows)")
V:CleanUp()
M.bags[0][tonumber(to:match(":(%d+)$"))] = nil; M.bags[0][1].count = 20; n:Scan()
check(#rows() == 1, "(reset) one merged row")

------------------------------------------------------------------------
-- A split-off stack that's used up, or replaced, is forgotten
------------------------------------------------------------------------
split(); putDown(7)
check(n.splitApart["0:7"] == 2589, "(setup) split off into slot 7")
M.bags[0][7] = nil; n:Scan()
check(n.splitApart["0:7"] == nil, "used up: forgotten")
M.put(0, 7, linen(3)); n:Scan()
check(#rows() == 1, "a later stack in that slot merges as usual")
check((n.errors or 0) == 0, "no errors")
