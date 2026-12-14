-- ======== 2.5.0-beta4: controller support, every menu, the section list, the new entries ========
-- Shweep on beta3 (9 Dec): "how do you use scroll arrows in dropdowns?", "Share in Chat needs a Chat bubble icon",
-- "when you open alt dropdown it doesn't keep focus there to select things, it wants to select items under it - check
-- for similar elsewhere"; then "build" on the plan put to him: every BagSmith menu handed to the controller, the
-- section list scrolling as you move past its ends, a speech-bubble icon, and the menu's Split Stack, Disenchant,
-- Feed Pet and Destroy (Core/Controller.lua: MenuShown, LinkMenuList, MenuChosen; Frames/SectionsUI.lua:
-- ControllerActions, OpenSplit, DestroyFromMenu, the two-press row).

local function boot(opts)
	opts = opts or {}
	package.loaded.mock = nil
	local M = require("mock")
	local pad = dofile("tests/controller.lua")(M, { on = true })
	M.sizes[0] = 16
	M.put(0, 1, { id = 3001, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 10 })
	M.put(0, 2, { id = 2589, name = "Linen Bandage", q = 1, count = 1, stack = 20, class = 0, subclass = 8, type = "Consumable", sub = "Bandage", price = 5 })
	M.put(0, 3, { id = 2575, name = "Green Shirt", q = 2, count = 1, class = 4, subclass = 1, type = "Armor", sub = "Cloth", price = 50, equipLoc = "INVTYPE_BODY" })
	M.put(0, 5, { id = 2576, name = "White Shirt", q = 1, count = 1, class = 4, subclass = 1, type = "Armor", sub = "Cloth", price = 5, equipLoc = "INVTYPE_BODY" })
	M.put(0, 4, { id = 117, name = "Tough Jerky", q = 1, count = 4, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 5 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local p = { skin = "modern", view = "icons", grp = "type" }
	for k, v in pairs(opts.prof or {}) do p[k] = v end
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.4.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	n.Window:Show(); for _ = 1, 4 do M.runTimers() end
	return n, M, pad
end
local function settle(M) for _ = 1, 4 do M.runTimers() end end
local function rowText(r) return ((r.text and r.text:GetText()) or ""):gsub("^%s+", "") end
local function row(m, s) for _, r in ipairs(m.rows) do if r:IsShown() and rowText(r) == s then return r end end end
local function texts(m) local t = {}; for _, r in ipairs(m.rows) do if r:IsShown() then t[#t + 1] = rowText(r) end end; return t end
local function has(list, s) for _, t in ipairs(list) do if t == s then return true end end return false end
local function click(r) r:GetScript("OnClick")(r, "LeftButton") end
local function shownIn(pad, f) for _, x in ipairs(pad.shown) do if x == f then return true end end return false end
local function find(V, id) for _, b in ipairs(V.used) do if b:IsShown() and b.rec and b.rec.itemID == id then return b end end end

------------------------------------------------------------------------
-- 1. Every menu, however it's opened, is the controller's while the bags have it
------------------------------------------------------------------------
local n, M, pad = boot()
local C, V, S = n.Controller, n.Window.main, n.Sections
local cloth = find(V, 3001)
pad.select(V.frame, cloth)
-- the Alt+click menu (the mouse's way in)
local m = S:ItemMenu(cloth.rec, cloth)
check(m and m.ctlOpen and pad.focused == m, "the Alt+click menu: handed to the controller")
check(m.points[1] and m.points[1][2] == cloth, "it opens beside the item, as Y's does")
pad.back(m)
check(pad.focused == V.frame and pad.current == cloth, "B: back to the bags, on the item")
-- the Sections menu (a narrow window's toolbar button) and the bag bar's sorting
V.btnGrpMenu:GetScript("OnClick")(V.btnGrpMenu, "LeftButton")
check(n.menuFrame:IsShown() and n.menuFrame.ctlOpen and pad.focused == n.menuFrame, "the Sections button's menu: handed to the controller")
pad.back(n.menuFrame)
if n.BagSorting and n.BagSorting.ListMenu then
	n.BagSorting:ListMenu(V.btnClean)
	check(not n.menuFrame:IsShown() or n.menuFrame.ctlOpen, "the broom's sorting menu: handed to the controller when it opens")
	if n.menuFrame:IsShown() then pad.back(n.menuFrame) end
end
-- a menu opened while the controller is elsewhere (not in BagSmith): left alone
C:UnbindKeys(); C.boundView = nil
local m2 = S:ItemMenu(cloth.rec, cloth)
check(m2 and not m2.ctlOpen and pad.focused ~= m2, "the controller elsewhere: a menu is left to the mouse")
m2:Hide()
C:BindKeys(V)

------------------------------------------------------------------------
-- 2. The section list: as long as the screen allows; scrolls as you move past its ends
------------------------------------------------------------------------
for i = 1, 40 do S:Create("Shelf " .. i) end
settle(M)
UIParent.h = 700   -- a screen too short for them all
cloth = find(V, 3001)
pad.select(V.frame, cloth)
pad.press("PAD4")
m = n.menuFrame
-- (by design since 2.5.0-beta17, a tester on beta15: the sections are in Move to Section's list beside the menu; A on
-- the row opens it; the list is drawn, scrolled and linked as the menu's own list was)
click(row(m, "Move to Section"))
local L = m.sub
local listRows = {}
for _, r in ipairs(L and L.rows or {}) do if r:IsShown() and r.listRow then listRows[#listRows + 1] = r end end
check(#listRows > 12, "with a controller the list shows more than the mouse's twelve rows (" .. #listRows .. ")")
check(L.listMax and L.listMax > 0, "(setup) and still scrolls: more sections than the screen has room for")
local arrowsLive = false
for _, r in ipairs(L.rows) do if r:IsShown() and r.arrowDir and not pad.ignored[r] then arrowsLive = true end end
check(not arrowsLive, "its arrows are passed over (they're for the mouse)")
local first, last = listRows[1], listRows[#listRows]
local down = pad.go(last, "down")
check(type(down) == "function", "down from the list's last row asks BagSmith where to go")
local lastText = rowText(last)
check(down() == true and L.listOffset == 1, "down there: the list moves by one, and the choice stays on that row")
check(rowText(last) ~= lastText and m:IsShown() and L:IsShown(), "the row now shows the next section")
local up = pad.go(first, "up")
check(type(up) == "function" and up() == true and L.listOffset == 0, "up from the first row shown: back by one")
check(pad.go(first, "up")() == nil, "at the top of the list: the move goes on as usual")
L.listOffset = L.listMax; L:Redraw()
for _, r in ipairs(L.rows) do if r:IsShown() and r.listRow then last = r end end
check(pad.go(last, "down")() == nil, "at the bottom of the list: the move goes on as usual")
pad.back(m)   -- out of the list
pad.back(m)
UIParent.h = 1080
for _, sec in ipairs(S:Targets()) do if tostring(S:Label(sec)):find("^Shelf") then S:Delete(sec) end end
settle(M)

------------------------------------------------------------------------
-- 3. Share in Chat's speech bubble; the mouse's menu keeps its own entries
------------------------------------------------------------------------
cloth = find(V, 3001)
pad.select(V.frame, cloth)
pad.press("PAD4")
local share = row(n.menuFrame, "Share in Chat")
check(share and share.icon:IsShown() and tostring(share.icon.texture):find("ui%-chat%.tga$"), "Share in Chat wears the speech bubble")
pad.back(n.menuFrame)
C:UnbindKeys(); C.boundView = nil
local mouse = texts(S:ItemMenu(cloth.rec, cloth))
check(not has(mouse, "Split Stack") and not has(mouse, "Destroy") and not has(mouse, "Share in Chat"), "the mouse's menu has none of the controller's entries")
n.menuFrame:Hide()
C:BindKeys(V)

------------------------------------------------------------------------
-- 4. Split Stack (by design since 2.5.0-beta6: never the game's own split box, which the game refused once anything
-- had moved; the amount is chosen on the row and BagSmith splits it: core_2_5_0_beta6_controller_tests.lua)
------------------------------------------------------------------------
local opened, splitCall
_G.StackSplitFrame = { OpenStackSplitFrame = function(self, count, owner, a, b) opened = { count = count, owner = owner } end }
_G.C_Container.SplitContainerItem = function(bag, slot, n) splitCall = { bag = bag, slot = slot, n = n } end
cloth = find(V, 3001)
pad.select(V.frame, cloth)
pad.press("PAD4")
local list = texts(n.menuFrame)
check(list[2] == "Split Stack", "a stack: Split Stack comes first, under the name (" .. tostring(list[2]) .. ")")
click(row(n.menuFrame, "Split Stack"))
check(not opened and splitCall and splitCall.n == 1 and not n.menuFrame:IsShown(), "it splits one off itself, never through the game's split box; the menu closes")
_G.C_Container.SplitContainerItem = nil
local bandage = find(V, 2589)
pad.select(V.frame, bandage)
pad.press("PAD4")
check(not row(n.menuFrame, "Split Stack"), "one item alone: no Split Stack")
pad.back(n.menuFrame)
_G.StackSplitFrame = nil

------------------------------------------------------------------------
-- 5. Disenchant and Feed Pet: the game's own spells, through BagSmith's secure button
------------------------------------------------------------------------
_G.IsSpellKnown = function(id) return id == 13262 end
local shirt = find(V, 3075 - 500)
pad.select(V.frame, shirt)
pad.press("PAD4")
local de = row(n.menuFrame, "Disenchant")
check(de and de.macro == "/cast Disenchant\n/use 0 3", "an enchanter, a green shirt: Disenchant, as the game's spell on that slot (" .. tostring(de and de.macro) .. ")")
pad.select(n.menuFrame, de)
check(pad.bindings.PAD1 and pad.bindings.PAD1.name == C.MENU_ACTION, "Disenchant chosen: A clicks BagSmith's secure button")
local sb = _G[C.MENU_ACTION]
check(sb and sb:GetAttribute("type") == "macro" and sb:GetAttribute("macrotext") == de.macro, "the secure button holds the spell and the item")
pad.select(n.menuFrame, row(n.menuFrame, "Favorite"))
check(pad.bindings.PAD1 == nil, "another entry chosen: A is the game's own again")
pad.select(n.menuFrame, de)
sb:GetScript("OnClick")(sb, "LeftButton", true)
sb:GetScript("OnClick")(sb, "LeftButton", false)
M.runTimers()
check(not n.menuFrame:IsShown() and pad.bindings.PAD1 == nil and pad.focused == V.frame, "pressed: the menu closes after the game's spell, A let go, back on the bags")
-- the game closing the menu without taking the controller off it first: A let go all the same
pad.select(V.frame, shirt)
pad.press("PAD4")
pad.select(n.menuFrame, row(n.menuFrame, "Disenchant"))
check(pad.bindings.PAD1 ~= nil, "(setup) Disenchant chosen again")
pad.skipEndFocus = true
n.menuFrame:Hide()
pad.skipEndFocus = nil
check(pad.bindings.PAD1 == nil, "the menu hidden by the game without unfocusing it: A let go all the same")
pad.select(V.frame, find(V, 3001))
pad.press("PAD4")
check(not row(n.menuFrame, "Disenchant"), "white cloth: no Disenchant")
pad.back(n.menuFrame)
pad.select(V.frame, find(V, 2576))
pad.press("PAD4")
check(not row(n.menuFrame, "Disenchant"), "a white shirt: no Disenchant (green or better only)")
pad.back(n.menuFrame)
_G.IsSpellKnown = nil
pad.select(V.frame, find(V, 2575))
pad.press("PAD4")
check(not row(n.menuFrame, "Disenchant"), "not an enchanter: no Disenchant")
pad.back(n.menuFrame)
local realClass, realExists, realDead = _G.UnitClass, _G.UnitExists, _G.UnitIsDead
_G.UnitClass = function() return "Hunter", "HUNTER" end
_G.UnitExists = function(u) return u == "pet" end
_G.UnitIsDead = function() return false end
pad.select(V.frame, find(V, 117))
pad.press("PAD4")
local feed = row(n.menuFrame, "Feed Pet")
check(feed and feed.macro == "/cast Feed Pet\n/use 0 4", "a hunter with a pet, some jerky: Feed Pet on it")
pad.back(n.menuFrame)
_G.UnitExists = function() return false end
pad.select(V.frame, find(V, 117))
pad.press("PAD4")
check(not row(n.menuFrame, "Feed Pet"), "no pet out: no Feed Pet")
pad.back(n.menuFrame)
_G.UnitClass, _G.UnitExists, _G.UnitIsDead = realClass, realExists, realDead
-- if the game kept A for itself, the row's own click says so
local printed = {}
local realPrint = n.Print
n.Print = function(self, fmt, ...) printed[#printed + 1] = select("#", ...) > 0 and fmt:format(...) or fmt end
_G.IsSpellKnown = function(id) return id == 13262 end
pad.select(V.frame, find(V, 2575))
pad.press("PAD4")
click(row(n.menuFrame, "Disenchant"))
check(printed[1] and printed[1]:find("didn't let BagSmith's menu do that", 1, true), "if the game kept A: a plain word in chat, nothing else happens")
_G.IsSpellKnown = nil
n.Print = realPrint

------------------------------------------------------------------------
-- 6. Destroy: last, red, and a second press to do it
------------------------------------------------------------------------
local deleted
_G.DeleteCursorItem = function() deleted = M.cursorItem; M.cursorItem = nil end
local realPick = C_Container.PickupContainerItem
C_Container.PickupContainerItem = function(bag, slot) local it = M.bags[bag] and M.bags[bag][slot]; M.cursorItem = it and it.id or nil end
local now = 100
local realTime = _G.GetTime
_G.GetTime = function() return now end
pad.select(V.frame, find(V, 2589))
pad.press("PAD4")
m = n.menuFrame
local rows = texts(m)
local d = row(m, "Destroy")
check(rows[#rows] == "Destroy" and d and d.text.textColor[1] == 1, "Destroy: the last entry, in red")
click(d)
check(m:IsShown() and rowText(d) == "Press again to destroy it" and not deleted, "the first press asks, on the row itself")
now = now + 6
click(d)
check(m:IsShown() and not deleted, "too long after: it asks again instead")
now = now + 1
click(d)
check(deleted == 2589 and not m:IsShown() and not M.cursorItem, "the second press: the bandage is destroyed, the menu closes")
-- refused by the game: back in its slot, and chat says so
_G.DeleteCursorItem = function() error("ADDON_ACTION_BLOCKED") end
printed = {}
n.Print = function(self, fmt, ...) printed[#printed + 1] = select("#", ...) > 0 and fmt:format(...) or fmt end
pad.select(V.frame, find(V, 117))
pad.press("PAD4")
d = row(n.menuFrame, "Destroy")
click(d); click(d)
check(not M.cursorItem and printed[1] == S.DESTROY_BLOCKED, "the game refuses: the item goes back, and chat says so")
n.Print = realPrint
_G.DeleteCursorItem, C_Container.PickupContainerItem, _G.GetTime = nil, realPick, realTime
check((n.errors or 0) == 0, "no errors")
