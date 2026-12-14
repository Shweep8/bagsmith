-- ======== 2.5.0-beta6: a tester's controller reports on beta5 ========
-- Shweep (10 Dec): "go with your picks, build", on three reports from a tester on Discord: Split Stack from the menu
-- left the game refusing the D-pad ("game blocked action") once anything had moved, until a /reload, and By Section
-- had nowhere to put a split; the Sections and Sort buttons ignored A at times and right from By Section went down to a
-- section's coin; the buttons at the top right were "very hard" to reach. (Frames/SectionsUI.lua: ControllerActions,
-- SplitFromMenu, ShowMenu's row values; Core/Controller.lua: the split row's shoulders, Holding, PutDown, the prompt
-- words, PassArt, TopRows, LinkTop, WatchBlocks; Frames/Drop.lua: PutDown; Frames/View.lua and Classic.lua: bsArt.)

local G
local function boot(prof, layout)
	package.loaded.mock = nil
	local M = require("mock")
	if layout then G = dofile("tests/layout.lua"); G.install(M) end
	local pad = dofile("tests/controller.lua")(M, { on = true })
	_G.DisplayInterfaceActionBlockedMessage = function() M.blockedShown = (M.blockedShown or 0) + 1 end
	M.sizes[0] = 16
	for i = 1, 5 do M.put(0, i, { id = 3000 + i, name = "Cloth" .. i, q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 10 }) end
	M.put(0, 6, { id = 117, name = "Tough Jerky", q = 1, count = 4, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 5 })
	M.put(0, 7, { id = 2589, name = "Linen Bandage", q = 1, count = 1, stack = 20, class = 0, subclass = 8, type = "Consumable", sub = "Bandage", price = 5 })
	M.put(0, 8, { id = 2836, name = "Coarse Stone", q = 1, count = 200, stack = 200, class = 7, subclass = 7, type = "Tradeskill", sub = "Metal & Stone", price = 2 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local p = { skin = "modern", view = "icons", grp = "type" }
	for k, v in pairs(prof or {}) do p[k] = v end
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.4.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	n.Window:Show(); for _ = 1, 6 do M.runTimers() end
	return n, M, pad
end
local function settle(M) for _ = 1, 4 do M.runTimers() end end
local function find(V, id) for _, b in ipairs(V.used) do if b:IsShown() and b.rec and b.rec.itemID == id then return b end end end
local function rowText(r) return ((r.text and r.text:GetText()) or ""):gsub("^%s+", "") end
local function row(m, s) for _, r in ipairs(m.rows) do if r:IsShown() and rowText(r) == s then return r end end end
local function tap(pad, key) pad.press(key); pad.release(key) end
local function lastLog(M) return M.log[#M.log] or "" end

------------------------------------------------------------------------
-- 1. Split Stack: the amount on the row, the shoulders step it, BagSmith splits it itself
------------------------------------------------------------------------
local n, M, pad = boot()
local C, V, S = n.Controller, n.Window.main, n.Sections
local opened
_G.StackSplitFrame = { OpenStackSplitFrame = function() opened = true end }
local splits = {}
_G.C_Container.SplitContainerItem = function(bag, slot, k) splits[#splits + 1] = { bag = bag, slot = slot, n = k } end
local cloth = find(V, 3001)
pad.select(V.frame, cloth)
pad.press("PAD4")
local m = n.menuFrame
local r = row(m, "Split Stack")
check(r and r.value and r.value:IsShown() and r.value:GetText() == "LB  1 of 5  RB", "the row: its amount on its right, from 1 (" .. tostring(r and r.value and r.value:GetText()) .. ")")
check(not (pad.bindings.PADLSHOULDER and pad.bindings.PADLSHOULDER.name == C.SPLIT_LESS), "not chosen yet: the shoulders aren't the row's")
pad.select(m, r)
check(pad.bindings.PADLSHOULDER and pad.bindings.PADLSHOULDER.name == C.SPLIT_LESS and pad.bindings.PADRSHOULDER and pad.bindings.PADRSHOULDER.name == C.SPLIT_MORE,
	"chosen: LB and RB are the row's (BagSmith's own buttons)")
check(pad.bindings.PADDLEFT == nil and pad.bindings.PADDRIGHT == nil and pad.go(r, "left") == nil and pad.go(r, "right") == nil, "the D-pad and the game's navigation are left alone")
tap(pad, "PADRSHOULDER")
check(r.value:GetText() == "LB  2 of 5  RB", "RB: one more")
for _ = 1, 6 do tap(pad, "PADRSHOULDER") end
check(r.value:GetText() == "LB  4 of 5  RB", "never more than one less than the stack")
for _ = 1, 6 do tap(pad, "PADLSHOULDER") end
check(r.value:GetText() == "LB  1 of 5  RB", "LB: one less, never below 1")
tap(pad, "PADRSHOULDER")
local other
for _, x in ipairs(m.rows) do if x:IsShown() and x.fn and x ~= r and not x.macro then other = x; break end end
pad.select(m, other)
check(not (pad.bindings.PADLSHOULDER and pad.bindings.PADLSHOULDER.name == C.SPLIT_LESS) and not (pad.bindings.PADRSHOULDER and pad.bindings.PADRSHOULDER.name == C.SPLIT_MORE), "another entry chosen: the shoulders let go")
pad.select(m, r)
check(pad.bindings.PADRSHOULDER and pad.bindings.PADRSHOULDER.name == C.SPLIT_MORE and r.value:GetText() == "LB  2 of 5  RB", "back on the row: the shoulders again, the amount kept")
r:GetScript("OnClick")(r)
check(#splits == 1 and splits[1].n == 2 and splits[1].bag == cloth.rec.bag and splits[1].slot == cloth.rec.slot, "A: two split off the stack, by BagSmith itself")
check(not opened, "never the game's own split box")
check(not m:IsShown() and n.splitPending and n.splitPending.itemID == 3001, "the menu closes; the split is remembered (its own row with Merge Stacks on)")
check(not (pad.bindings.PADLSHOULDER and pad.bindings.PADLSHOULDER.name == C.SPLIT_LESS), "the menu closed: the shoulders are let go")
-- holding a shoulder speeds up: 1 at a time, then 5, then 10
check(C:SplitHeldSize(0.5) == 1 and C:SplitHeldSize(1.5) == 5 and C:SplitHeldSize(3) == 10, "the steps grow the longer it's held")
local stone = find(V, 2836)
pad.select(V.frame, stone)
pad.press("PAD4")
r = row(m, "Split Stack")
pad.select(m, r)
pad.press("PADRSHOULDER")
local tick = C.splitTicker and C.splitTicker:GetScript("OnUpdate")
check(tick ~= nil, "held: it keeps stepping")
for _ = 1, 30 do if tick then tick() end end
local held = C.menuSplit and C.menuSplit.amount or 0
check(held >= 100 and held <= 199 and r.value:GetText() == ("LB  %d of 200  RB"):format(held), "three seconds held: well past a hundred (" .. held .. ")")
pad.release("PADRSHOULDER")
check(C.splitTicker:GetScript("OnUpdate") == nil, "let go: it stops")
for _ = 1, 80 do tap(pad, "PADRSHOULDER") end
check(C.menuSplit.amount == 199, "never past one less than the stack (" .. tostring(C.menuSplit.amount) .. ")")
pad.back(m)
check(not m:IsShown() and C.menuSplit == nil and C.splitTicker:GetScript("OnUpdate") == nil, "B closes the menu; nothing left running")
pad.select(V.frame, find(V, 2589))
pad.press("PAD4")
check(not row(m, "Split Stack"), "one item alone: no Split Stack")
pad.back(m)
-- the split checks the stack is still there
local before = #splits
check(S:SplitFromMenu({ bag = 0, slot = 1, itemID = 9999 }, 1) == false and #splits == before and lastLog(M):find(S.SPLIT_MOVED, 1, true), "a stack that moved: nothing split, and chat says so")
check(S:SplitFromMenu({ bag = 0, slot = 6, itemID = 117 }, 50) == true and splits[#splits].n == 3, "more than it holds: one less than the stack")
M.combat = true
check(S:SplitFromMenu({ bag = 0, slot = 6, itemID = 117 }, 1) == false, "not in a fight")
M.combat = false
-- a fight while the row is chosen: the shoulders let go before the lock
pad.select(V.frame, find(V, 3002))
pad.press("PAD4")
r = row(m, "Split Stack")
pad.select(m, r)
pad.press("PADRSHOULDER")
pad.fight(true)
check(not m:IsShown() and C.menuSplit == nil and not (pad.bindings.PADRSHOULDER and pad.bindings.PADRSHOULDER.name == C.SPLIT_MORE) and C.splitTicker:GetScript("OnUpdate") == nil, "a fight: the menu closes and the shoulders are let go")
pad.fight(false); settle(M)
_G.StackSplitFrame = nil
_G.C_Container.SplitContainerItem = nil

------------------------------------------------------------------------
-- 2. Holding an item: X puts it down, the prompts say so
------------------------------------------------------------------------
n, M, pad = boot()
C, V, S = n.Controller, n.Window.main, n.Sections
_G.C_Container.SplitContainerItem = function() end
local ft = V.ctlPrompts
local function says(key) for _, s in ipairs(pad.prompts(ft)) do if s:find("^" .. key .. " ") then return s:sub(#key + 2) end end end
cloth = find(V, 3001)
pad.select(V.frame, cloth)
check(pad.bindings.PAD3 and pad.bindings.PAD3.name == cloth:GetName() and says("PAD3") ~= "Put Down", "(empty hand) X: Use on the item")
S:SplitFromMenu(cloth.rec, 2)
M.cursorItem = 3001
M.fire("CURSOR_CHANGED")
check(pad.bindings.PAD3 and pad.bindings.PAD3.name == C.PUT_DOWN_BUTTON, "holding an item: X is Put Down, at once")
check(pad.bindings.PAD4 == nil and says("PAD4") == nil, "More Actions waits until your hand is empty")
-- (by design since 2.5.0-beta9: a split you just made says Place Split on X; anything else in hand, Put Down)
check(says("PAD1") == "Put Here" and says("PAD3") == "Place Split" and says("PAD2") == "Put Back", "the prompts: Put Here on the same item, Place Split, Put Back (" .. table.concat(pad.prompts(ft), " | ") .. ")")
pad.select(V.frame, find(V, 117))
check(says("PAD1") == "Swap" and pad.bindings.PAD3.name == C.PUT_DOWN_BUTTON, "on another item: Swap; X still Put Down")
local head
for _, b in ipairs(V.used) do if b:IsShown() and not b.rec and b.laneId ~= nil then head = b; break end end
pad.select(V.frame, head)
check(pad.bindings.PAD3 and pad.bindings.PAD3.name == C.PUT_DOWN_BUTTON, "on a section's name: X still puts it down")
before = #M.pickups
pad.press("PAD3")
local spot = M.pickups[#M.pickups]
local bag, slot = (spot or ""):match("^(%d+):(%d+)$")
check(#M.pickups == before + 1 and bag and C_Container.GetContainerItemInfo(tonumber(bag), tonumber(slot)) == nil, "X: into a free slot, never back onto its own stack (" .. tostring(spot) .. ")")
local realTarget = n.Drop.Target
n.Drop.Target = function() return nil end
before = #M.pickups
pad.press("PAD3")
check(#M.pickups == before and lastLog(M):find(n.Drop.NO_ROOM_BAGS, 1, true), "no room: nothing moves, chat says so, it stays in your hand")
n.Drop.Target = realTarget
check(pad.back(V.frame) and M.cursorItem == nil and V.frame:IsShown(), "B: puts it back, the bags stay open")
M.fire("CURSOR_CHANGED")
pad.select(V.frame, cloth)
check(pad.bindings.PAD3 and pad.bindings.PAD3.name == cloth:GetName() and pad.bindings.PAD4 and pad.bindings.PAD4.name == C.MORE_BUTTON and says("PAD1") == "Select", "hand empty again: Use, More Actions and Select are back")
M.cursorItem = 117
M.combat = true
local reached = 0
local realPut = n.Drop.PutDown
n.Drop.PutDown = function(...) reached = reached + 1; return realPut(...) end
check(C:PutDown() == false and reached == 0, "not in a fight: the controller doesn't ask")
n.Drop.PutDown = realPut
before = #M.pickups
check(n.Drop:PutDown(V) == false and #M.pickups == before, "nor does the drop code put anything down in one")
M.combat = false
M.cursorItem = nil
_G.C_Container.SplitContainerItem = nil

------------------------------------------------------------------------
-- 3. The buttons above the list, in rows (Classic); the art laid over each passed over
------------------------------------------------------------------------
n, M, pad = boot({ skin = "classic" }, true)
C, V = n.Controller, n.Window.main
local rows = C:TopRows(V)
local segs = V.grpSegBtns
local low = rows[#rows]
local inRow = {}
for i, rw in ipairs(rows) do for _, e in ipairs(rw) do inRow[e.b] = i end end
check(#rows >= 3 and segs and inRow[segs[1]] == #rows and inRow[segs[2]] == #rows and inRow[segs[3]] == #rows and inRow[V.btnSort] == #rows, "the Sections buttons and Sort are the lowest row")
check(pad.go(segs[2], "right") == segs[3] and pad.go(segs[3], "right") == V.btnSort, "right from By Section: By Bag, then Sort (" .. tostring(pad.go(segs[2], "right")) .. ")")
-- (by design since 2.5.0-beta24, Shweep: wraparound "would apply everywere": at its ends, round to the other end, where
-- nothing lies that way; held where something does)
local function endOk(b, dir, other) local t = pad.go(b, dir); return t == other or t == true end
check(pad.go(segs[3], "left") == segs[2] and endOk(low[1].b, "left", low[#low].b) and endOk(low[#low].b, "right", low[1].b), "left back along it; at its ends, round to the other end (or held)")
local rightEnd = low[#low].b
check(inRow[rightEnd] == #rows and rightEnd ~= V.btnSort, "Sort leads on to the icons at the row's right end")
local function within(b, i) return b ~= nil and b ~= true and inRow[b] == i end
-- (by design since 2.5.0-beta14: Up goes to the button in the same column first, the line rule; the nearest in the row
-- above when none is on it)
local function above(b, i) return b ~= nil and b ~= true and inRow[b] ~= nil and inRow[b] < i end
check(above(pad.go(segs[2], "up"), #rows) and above(pad.go(V.btnFilter, "up"), inRow[V.btnFilter]), "up: a row above (its column first), then above that")
-- (by design since 2.5.0-beta24: round to the bottom of its column, where nothing lies that way)
local topUp = pad.go(rows[1][1].b, "up")
check(topUp == true or (topUp and topUp ~= true and inRow[topUp] == nil), "the top row: up goes round to the bottom of its column (or is held)")
local down = pad.go(segs[2], "down")
local inList = false
for _, b in ipairs(V.used) do if b == down then inList = true end end
check(inList, "down from the lowest row: into your items")
local firstEl
for _, e in ipairs(C:Elements(V)) do if not firstEl or e.y < firstEl.y then firstEl = e end end
check(within(pad.go(firstEl.b, "up"), #rows), "up from the list's first row: back to the lowest row")
local passed, missed = 0, 0
for _, b in ipairs(V.segButtons or {}) do if b.classicArt then if pad.ignored[b.classicArt] then passed = passed + 1 else missed = missed + 1 end end end
for _, b in ipairs({ V.btnSort, V.btnFilter }) do if b.classic then if pad.ignored[b.classic] then passed = passed + 1 else missed = missed + 1 end end end
if V.classicDropdown then if pad.ignored[V.classicDropdown] then passed = passed + 1 else missed = missed + 1 end end
check(passed >= 5 and missed == 0, "the art laid over each button is passed over (" .. passed .. ", " .. missed .. " missed)")
local artInRow = false
for b in pairs(inRow) do if b.bsArt then artInRow = true end end
check(not artInRow, "and is never a stop in the rows")
-- a button that goes away loses its links
V.btnSort:Hide()
C:Link(V, true)
check(pad.links[V.btnSort] == nil and pad.go(segs[3], "right") ~= V.btnSort, "a button hidden: its links go, the row closes up")
V.btnSort:Show(); C:Link(V, true)
-- the Modern look: the same rows
n, M, pad = boot({ skin = "modern" }, true)
C, V = n.Controller, n.Window.main
segs = V.grpSegBtns
check(pad.go(segs[2], "right") == segs[3] and pad.go(segs[3], "right") == V.btnSort, "Modern: right from By Section to By Bag, then Sort")
local rowsM = C:TopRows(V)
local topUpM = pad.go(rowsM[1][1].b, "up")   -- (by design since 2.5.0-beta24: round, as above)
check(#rowsM >= 2 and (topUpM == true or (topUpM and topUpM ~= true)), "Modern: the rows from the title down")

------------------------------------------------------------------------
-- 4. /bs debug: where a refusal came from
------------------------------------------------------------------------
n, M, pad = boot()
C = n.Controller
local places = C.StackPlaces('[string "@Interface/AddOns/Blizzard_GamepadSmartNavigation/SmartNavigation.lua"]:661: in function `SelectButton\'\nInterface/AddOns/Blizzard_GamepadSmartNavigation/SmartNavigation.lua:1529: in function <x>')
check(places[1] == "SmartNavigation.lua:661" and places[2] == "SmartNavigation.lua:1529", "the game's files and lines, nearest first (" .. tostring(places[1]) .. ")")
n.db.debug = false
before = #M.log
DisplayInterfaceActionBlockedMessage()
check(#M.log == before and M.blockedShown == 1, "debug off: the game's message only")
n.db.debug = true
C.lastBlockAt = nil
DisplayInterfaceActionBlockedMessage()
check(#M.log == before + 1 and lastLog(M):find("Blocked: ", 1, true) and lastLog(M):find("%.lua:%d+") and M.blockedShown == 2, "debug on: chat says where it came from (" .. lastLog(M) .. ")")
DisplayInterfaceActionBlockedMessage()
check(#M.log == before + 1, "one report a second at most")
C.lastBlockAt = nil
M.fire("ADDON_ACTION_BLOCKED", "BagSmith", "PickupContainerItem")
check(lastLog(M):find("BagSmith tried PickupContainerItem.", 1, true) ~= nil, "a blocked function: named (" .. lastLog(M) .. ")")
n.db.debug = false
