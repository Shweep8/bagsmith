-- ======== 2.5.0-beta3: controller support, More Actions ========
-- Shweep ("build", 8 Dec), item 2 of the plan for beta3: Y opens More Actions using BagSmith's own item menu (the game's
-- own More Actions menu suspends the window with a call the game refuses from an addon). Y is bound the same safe way
-- as X; the controller moves through the menu, A picks an entry, B closes it. Its entries: Move to Section, Favorite,
-- Mark as Junk, Track as Currency, Reset to Its Original Section, Share in Chat (Core/Controller.lua, MoreActions;
-- Frames/SectionsUI.lua, ItemMenu with opts.controller).

local function boot(opts)
	opts = opts or {}
	package.loaded.mock = nil
	local M = require("mock")
	local pad = dofile("tests/controller.lua")(M, { on = true })
	M.sizes[0] = 16
	local NAMES = { "Linen Cloth", "Wool Cloth", "Silk Cloth", "Mageweave Cloth", "Runecloth" }
	for i, name in ipairs(NAMES) do M.put(0, i, { id = 3000 + i, name = name, q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 10 }) end
	M.put(0, 6, { id = 117, name = "Tough Jerky", q = 1, count = 4, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 5 })
	M.put(0, 7, { id = 2589, name = "Linen Bandage", q = 1, count = 3, stack = 20, class = 0, subclass = 8, type = "Consumable", sub = "Bandage", price = 5 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local p = { skin = "modern", view = "icons", grp = opts.grp or "type" }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.4.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, pad
end
local function settle(M) for _ = 1, 4 do M.runTimers() end end
local function blocked(pad) for _, c in ipairs(pad.calls) do if c:find("^BLOCKED") then return c end end end
local function texts(m)
	local out = {}
	for _, r in ipairs(m.rows) do if r:IsShown() then out[#out + 1] = (r.text and r.text:GetText() or ""):gsub("^%s+", "") end end
	return out
end
local function has(list, s) for _, t in ipairs(list) do if t == s then return true end end return false end
local function row(m, s)
	for _, r in ipairs(m.rows) do if r:IsShown() and r.text and (r.text:GetText() or ""):gsub("^%s+", "") == s then return r end end
end
local function click(r) r:GetScript("OnClick")(r, "LeftButton") end
local function shownIn(pad, f) for _, x in ipairs(pad.shown) do if x == f then return true end end return false end

------------------------------------------------------------------------
-- 1. Y follows the choice, as X does
------------------------------------------------------------------------
local n, M, pad = boot()
local C, V, S = n.Controller, n.Window.main, n.Sections
n.Window:Show(); settle(M)
local first = C:FirstItem(V)
check(pad.current == first and first.rec and not first.rec.empty, "(setup) the bags focused, an item chosen")
check(pad.bindings.PAD4 and pad.bindings.PAD4.name == C.MORE_BUTTON, "on an item: Y is bound to More Actions")
local head
for _, b in ipairs(V.used) do if b:IsShown() and not b.rec and b.laneId ~= nil then head = b; break end end
pad.select(V.frame, head)
-- (by design since 2.5.0-beta5: Y on a section header opens that section's own menu, as its right-click; that set:
-- core_2_5_0_beta5_controller_tests.lua)
check(pad.bindings.PAD4 ~= nil, "on a section's header: Y is bound (its section's menu)")
local secMenu = C:MoreActions()
check(secMenu and secMenu:IsShown() and secMenu.ctlOpen, "More Actions on a header: the section's menu, handed to the controller")
pad.back(secMenu)
pad.select(V.frame, first)
check(pad.bindings.PAD4 ~= nil, "back on the item: bound again")

------------------------------------------------------------------------
-- 2. Y opens BagSmith's item menu, handed to the game as a pop-up
------------------------------------------------------------------------
pad.calls = {}
pad.press("PAD4")
local m = n.menuFrame
check(m and m:IsShown() and m.ctlOpen, "Y: BagSmith's item menu opens")
local popup = false
for _, c in ipairs(pad.calls) do if c == "shown BagSmithMenu popup" then popup = true end end
check(popup and pad.focused == m, "the game is told it's a pop-up, and it has the controller's focus")
check(pad.bindings.PAD4 == nil and pad.bindings.PAD3 == nil and pad.bindings.PADLSHOULDER == nil, "while it's open, the bags' keys are let go (Y, Use, the shoulders)")
local p1 = m.points[1]
check(p1 and p1[2] == first, "it opens beside the chosen item")
local list = texts(m)
check(list[1] == first.rec.name, "its title: the item's name (" .. tostring(list[1]) .. ")")
-- (by design since 2.5.0-beta17, a tester on beta15: Move to Section is one row, its sections in a list beside the menu)
for _, want in ipairs({ "Move to Section", "Favorite", "Mark as Junk", "Track as Currency", "Share in Chat" }) do
	check(has(list, want), "an entry: " .. want)
end
-- the first entry chosen; titles and greyed rows passed over
local firstLive
for _, r in ipairs(m.rows) do if r:IsShown() and r.fn then firstLive = r; break end end
check(pad.current == firstLive and firstLive ~= nil, "the controller starts on its first entry (" .. tostring(firstLive and firstLive.text:GetText()) .. ")")
local titleRow = row(m, first.rec.name)
check(pad.ignored[titleRow] == true and not pad.ignored[row(m, "Move to Section")], "the title row is passed over (Move to Section, a row now, is not)")
check(not pad.ignored[row(m, "Favorite")] and not pad.ignored[firstLive], "the entries are not")
-- A on a row with nothing to do: nothing happens (the menu stays open)
click(titleRow)
check(m:IsShown(), "A on a title: nothing happens, the menu stays")
-- (by design since 2.5.0-beta10, "build + typing": the controller types a name with BagSmith's keyboard; since
-- 2.5.0-beta17 these are at the end of Move to Section's list: A opens it, B comes back)
click(row(m, "Move to Section"))
local sl = texts(m.sub)
check(m.sub and m.sub:IsShown() and has(sl, "New Section...") and has(sl, "New Section From This Item..."), "the entries that need typing are back (a new section's name), in Move to Section's list")
check(pad.back(m) == true and not m.sub:IsShown() and m:IsShown(), "B in the list: back to the menu, which stays")

------------------------------------------------------------------------
-- 3. B closes it; the selection goes back to the item
------------------------------------------------------------------------
-- (another window shown before the bags, as the first in the game's list: the menu goes back to the bags all the same)
local other = CreateFrame("Frame", "OtherWindow", UIParent)
other:Show()
table.insert(pad.shown, 1, other)
local closed = pad.panelsClosed or 0
check(pad.back(m) == true, "B is taken by the menu")
check(not m:IsShown() and not shownIn(pad, m), "B: the menu closes and the game is told")
check(pad.focused == V.frame and pad.current == first, "the controller is back on the bags, on the same item")
check((pad.panelsClosed or 0) > closed, "the game forgets the menu's place (a fresh start next time)")
for i, f in ipairs(pad.shown) do if f == other then table.remove(pad.shown, i) end end
check(pad.bindings.PAD4 and pad.bindings.PAD3 and pad.bindings.PAD3.name == first:GetName() and pad.bindings.PADRSHOULDER, "the bags' keys are bound again")

------------------------------------------------------------------------
-- 4. Its entries do what the mouse's do
------------------------------------------------------------------------
local id = first.rec.itemID
pad.press("PAD4")
click(row(m, "Favorite"))
check(n.Marks:IsFavorite(id) and not m:IsShown(), "Favorite: the item is starred and the menu closes")
check(pad.focused == V.frame and not shownIn(pad, m), "the controller back on the bags")
settle(M)
-- (the item may have moved: choose it where it is now)
local function find(itemID) for _, b in ipairs(V.used) do if b:IsShown() and b.rec and b.rec.itemID == itemID then return b end end end
local it = find(id)
pad.select(V.frame, it)
pad.press("PAD4")
check(n.menuFrame:IsShown() and row(m, "Remove from Favorites") ~= nil, "opened again: Remove from Favorites")
click(row(m, "Remove from Favorites")); settle(M)
check(not n.Marks:IsFavorite(id), "and it takes the star off")
-- a section from the list
local bandage = find(2589)
pad.select(V.frame, bandage)
pad.press("PAD4")
local own = S:OwnCategory(bandage.rec)
local targetId
for _, sec in ipairs(S:Targets()) do if sec ~= own and not targetId then targetId = sec end end
local target = S:Label(targetId)
click(row(m, "Move to Section"))   -- (by design since 2.5.0-beta17: its list beside the menu)
local r = row(m.sub, target)
check(r ~= nil and r.radio, "the sections are there to pick (" .. target .. ")")
if r then click(r) end
settle(M)
check(S:MovedTo(2589) == targetId, "picking one moves the item there")
bandage = find(2589)
pad.select(V.frame, bandage)
pad.press("PAD4")
local reset
for _, rr in ipairs(m.rows) do if rr:IsShown() and (rr.text:GetText() or ""):find("^Reset to Its Original Section") then reset = rr end end
-- (by design since 2.5.0-beta4: what the game's own bags offer comes first, Split Stack here; Reset follows it)
local firstEntry
for _, rr in ipairs(m.rows) do if rr:IsShown() and rr.fn then firstEntry = rr; break end end
check(reset ~= nil and pad.current == firstEntry, "a moved item: Reset to Its Original Section is offered, and the first entry is chosen first")
if reset then click(reset) end
settle(M)
check(S:MovedTo(2589) == nil, "and it puts the item back")
-- Share in Chat: into the chat box being typed in, else a new one
-- (by design since 2.5.0-beta16, a tester on beta15: "Linking item in chat cause action block") with the Controller UI
-- on BagSmith never opens chat or focuses a chat box (the game's open, run from an addon, left the game's controller bars
-- blocked): into a chat box being typed in, else the link is held until the player opens chat (the beta16 set has the rest)
local inserted, opened, focused, got
local box = { HasFocus = function() return true end, Insert = function(_, l) got = l end, SetFocus = function() focused = true end }
local active
_G.ChatFrameUtil = { InsertLink = function(l) inserted = l; return false end, OpenChat = function(l) opened = l end,
	GetActiveWindow = function() return active end }
local jerky = find(117)
pad.select(V.frame, jerky)
pad.press("PAD4")
click(row(m, "Share in Chat"))
check(not inserted and not opened and S.heldLink and S.heldLink:find("Tough Jerky", 1, true), "Share in Chat, no chat box open: never opened by BagSmith; the link is held for the player's own open")
S.heldLink = nil
active = box
pad.select(V.frame, jerky)
pad.press("PAD4")
click(row(m, "Share in Chat"))
check(got and got:find("Tough Jerky", 1, true) and not focused and not opened and not inserted, "a chat box being typed in: the link goes straight into it")
active = nil
_G.ChatFrameUtil = nil
-- the mouse's menu is as it was
S:ItemMenu(jerky.rec, jerky)
local mouse = texts(n.menuFrame)
-- (by design since 2.5.0-beta4, Shweep on beta3: "when you open alt dropdown it doesn't keep focus there"): the mouse's
-- menu keeps its own entries, and is handed to the controller too while the bags have it
check(has(mouse, "Move to Section") and not has(mouse, "Share in Chat") and n.menuFrame.ctlOpen, "the mouse's menu (Alt+click) keeps its entries, and the controller is handed it too")   -- (by design since 2.5.0-beta17: Move to Section's row)
n.menuFrame:Hide()
check((n.errors or 0) == 0, "no errors")

------------------------------------------------------------------------
-- 5. A long list of sections
------------------------------------------------------------------------
-- (by design since 2.5.0-beta4, Shweep on beta3: "how do you use scroll arrows in dropdowns?") with a controller the
-- list shows as many sections as the screen has room for, and scrolls as you move past its ends (that set:
-- core_2_5_0_beta4_controller_menus_tests.lua); its arrows are for the mouse
do
	for i = 1, 14 do S:Create("Shelf " .. i) end
	settle(M)
	local j = find(117)
	pad.select(V.frame, j)
	pad.press("PAD4")
	-- (by design since 2.5.0-beta17, a tester on beta15: the sections in Move to Section's list beside the menu, A opens it)
	click(row(m, "Move to Section"))
	local arrows, shelves = 0, 0
	for _, rr in ipairs(m.sub and m.sub.rows or {}) do
		if rr:IsShown() and rr.arrowDir then arrows = arrows + 1 end
		if rr:IsShown() and rr.listRow then shelves = shelves + 1 end
	end
	check(arrows == 0 and shelves >= 22, "with room on the screen, every section shows at once: no arrows (" .. shelves .. " rows)")
	pad.back(m)   -- out of the list
	pad.back(m)
	check(pad.focused == V.frame, "B: back to the bags")
end

------------------------------------------------------------------------
-- 6. A fight, the Controller UI off, closed window
------------------------------------------------------------------------
pad.select(V.frame, find(117))
pad.press("PAD4")
check(m:IsShown(), "(setup) the menu open")
pad.calls = {}
pad.fight(true); settle(M)
check(not m:IsShown() and not shownIn(pad, m) and not blocked(pad), "a fight starts: the menu closes before the game's lock, nothing refused (" .. tostring(blocked(pad) or "none") .. ")")
pad.fight(false); settle(M)
check(next(C.pending) == nil, "nothing left over for after the fight")
-- closed while the game's lock is on all the same (a fight already under way): the game is told once it's over
n.Window:Show(); settle(M)
pad.select(V.frame, find(117))
pad.press("PAD4")
pad.calls = {}
M.combat = true
m:Hide()
-- (by design since 2.5.0-beta4: every pop-up waits in C.pending, the menu among them)
check(not blocked(pad) and C.pending[m] and shownIn(pad, m), "closed in a fight: the game is not asked then (it would refuse)")
pad.fight(false); settle(M)
check(not C.pending[m] and not shownIn(pad, m), "the fight over: the game is told")
-- asked in a fight: nothing
n.Window:Show(); settle(M)
pad.select(V.frame, find(117))
M.combat = true
check(C:MoreActions() == nil and not m:IsShown(), "in a fight, More Actions does nothing")
M.combat = false
pad.press("PAD4")
check(m:IsShown(), "(open again)")
pad.switch(false); settle(M)
check(not m.ctlOpen, "the Controller UI switched off: the menu is no longer the controller's")
m:Hide()
pad.switch(true); settle(M)
n.Window:Show(); settle(M)
pad.select(V.frame, find(117))
pad.press("PAD4")
n.Window:Hide()
if m:GetScript("OnUpdate") then m:GetScript("OnUpdate")(m, 0) end   -- (the menu's own watch, each frame)
check(not m:IsShown() and not shownIn(pad, m), "the bags closed under it: the menu goes too, and the game is told")
check((n.errors or 0) == 0, "no errors")

------------------------------------------------------------------------
-- 7. No controller system: nothing
------------------------------------------------------------------------
do
	package.loaded.mock = nil
	local M3 = require("mock")
	dofile("tests/controller.lua")(M3, { uninstall = true })
	M3.sizes[0] = 16
	M3.put(0, 1, { id = 117, name = "Tough Jerky", q = 1, count = 4, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 5 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = "2.4.0" }
	local n3 = M3.loadAddon("BagSmith")
	M3.fire("ADDON_LOADED", "BagSmith"); M3.fire("PLAYER_ENTERING_WORLD"); M3.runTimers(); M3.runTimers()
	n3.Window:Show(); for _ = 1, 4 do M3.runTimers() end
	check(n3.Controller:MoreActions() == nil and (n3.errors or 0) == 0, "no controller system: More Actions does nothing, no errors")
end
