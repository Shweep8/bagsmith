-- ======== 2.5.0-beta3: controller support, button prompts ========
-- Shweep ("build", 8 Dec), item 3 of the plan for beta3: button prompts under the window, showing only, with the game's
-- own pictures of the controller's buttons: Select, Use, More Actions, Back or Close, and the shoulder buttons for the
-- sections. With the tabs hanging below the window, the prompts sit under the tabs (his earlier decision: a custom
-- anchor). Nothing in the strip binds a key, so it can never take the game's own A and B (Core/Controller.lua,
-- MakePrompts, PlacePrompts).

local function boot(prof, opts)
	opts = opts or {}
	package.loaded.mock = nil
	local M = require("mock")
	local pad = dofile("tests/controller.lua")(M, { on = true })
	if opts.noStrip then _G.GamepadSharedUtility = nil end
	M.sizes[0] = 16
	for i = 1, 5 do M.put(0, i, { id = 3000 + i, name = "Cloth" .. i, q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 10 }) end
	M.put(0, 6, { id = 117, name = "Tough Jerky", q = 1, count = 4, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 5 })
	M.put(0, 7, { id = 2589, name = "Linen Bandage", q = 1, count = 3, stack = 20, class = 0, subclass = 8, type = "Consumable", sub = "Bandage", price = 5 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local p = { skin = "modern", view = "icons", grp = "type" }
	for k, v in pairs(prof or {}) do p[k] = v end
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.4.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, pad
end
local function settle(M) for _ = 1, 4 do M.runTimers() end end
local function blocked(pad) for _, c in ipairs(pad.calls) do if c:find("^BLOCKED") then return c end end end
local function joined(pad, ft) return table.concat(pad.prompts(ft), " | ") end

------------------------------------------------------------------------
-- 1. The strip: the game's own, showing only
------------------------------------------------------------------------
local n, M, pad = boot()
local C, V = n.Controller, n.Window.main
n.Window:Show(); settle(M)
local ft = V.ctlPrompts
check(ft and ft.parent == V.frame and ft.finalized, "the bags have the game's prompt strip, under their own window")
check(ft and ft.shown, "shown while the bags have the controller's focus")
local binds = 0
for _, p in ipairs(ft and ft.prompts or {}) do binds = binds + p.functions end
check(ft and binds == 0 and ft.functionBindings == 0 and not ft.requiresBindingGroup, "nothing in it binds a key: it can't take the game's A and B")
check(#pad.footers == 1, "one strip (" .. #pad.footers .. ")")

------------------------------------------------------------------------
-- 2. What it says, for what's chosen
------------------------------------------------------------------------
local first = C:FirstItem(V)
check(pad.current == first, "(setup) an item chosen")
check(joined(pad, ft) == "PAD1 Select | PAD3 Use | PAD4 More Actions | PADLSHOULDER/PADRSHOULDER Sections | PAD2 Close",
	"on an item: Select, Use, More Actions, the shoulders for Sections, Close (" .. joined(pad, ft) .. ")")
local head
for _, b in ipairs(V.used) do if b:IsShown() and not b.rec and b.laneId ~= nil then head = b; break end end
pad.select(V.frame, head)
-- (by design since 2.5.0-beta5: on a header, Select says what it does there, and More Actions opens the section's menu)
check(joined(pad, ft) == "PAD1 Close | PAD4 More Actions | PADLSHOULDER/PADRSHOULDER Sections | PAD2 Close", "on a section's header: no Use; Select says Close, More Actions its menu (" .. joined(pad, ft) .. ")")
pad.select(V.frame, first)
-- B says Back while you hold an item (by design since 2.5.0-beta6: Put Back, which is what B does then)
local before = ft.refreshes
M.cursorItem = 117
M.fire("CURSOR_CHANGED")
check(pad.prompts(ft)[#pad.prompts(ft)] == "PAD2 Put Back" and ft.refreshes > before, "holding an item: B says Put Back, at once")
M.cursorItem = nil
M.fire("CURSOR_CHANGED")
check(pad.prompts(ft)[#pad.prompts(ft)] == "PAD2 Close", "let go: Close again")
-- Use says what it will do
_G.MerchantFrame = { IsShown = function() return true end }
check(C.UseLabel() == "Sell", "at a vendor: Use says Sell (the press sells it)")
_G.MerchantFrame = nil
local realEq = C_Item.IsEquippableItem
C_Item.IsEquippableItem = function() return true end
check(C.UseLabel() == "Equip", "something to wear: Equip")
C_Item.IsEquippableItem = realEq
check(C.UseLabel() == "Use", "otherwise: Use")
-- the game's own words where it has them
_G.CONTEXT_ACTION_LABEL_USE = "Utiliser"
check(C.UseLabel() == "Utiliser", "the game's own word for Use, where it has one")
_G.CONTEXT_ACTION_LABEL_USE = nil

------------------------------------------------------------------------
-- 3. Shown only while the bags have the focus
------------------------------------------------------------------------
local pt = ft.legend.points[1]
check(pt and pt[1] == "TOPLEFT" and pt[2] == V.frame and pt[3] == "BOTTOMLEFT" and pt[5] == -C.PROMPT_GAP, "no tabs below: just under the window, a small gap below it")
pad.press("PAD4")
check(n.menuFrame:IsShown() and not ft.shown, "More Actions open: the bags' strip is put away")
pad.back(n.menuFrame)
check(ft.shown, "closed: back")
n.Window:Hide(); settle(M)
check(not ft.shown, "the bags closed: put away")
n.Window:Show(); settle(M)
-- (by design since 2.5.0-beta10: More Actions' menu has a strip of its own; still one for the bags)
local bagsStrips = 0
for _, x in ipairs(pad.footers) do if x.parent == V.frame then bagsStrips = bagsStrips + 1 end end
check(ft.shown and bagsStrips == 1, "opened again: the same strip, shown again")
pad.calls = {}
pad.fight(true); settle(M)
check(not ft.shown and not blocked(pad), "a fight: put away, nothing refused")
pad.fight(false); settle(M)
n.Window:Show(); settle(M)
check(ft.shown, "after the fight, opened again: shown")
C:HidePrompts(V)
M.combat = true
C:ShowPrompts(V)
check(not ft.shown, "asked to show them in a fight: not shown")
M.combat = false
C:ShowPrompts(V)
pad.switch(false); settle(M)
check(not ft.shown, "the Controller UI switched off: put away")
check((n.errors or 0) == 0, "no errors")

------------------------------------------------------------------------
-- 4. Where it sits (each in a fresh game)
------------------------------------------------------------------------
do
	local n2, M2, pad2 = boot({ tabStyle = "text", tabPosition = "bottom", tabBottom = "below", tabsCollapsible = true, tabsFolded = false })
	local V2 = n2.Window.main
	n2.Window:Show(); settle(M2)
	local f2 = V2.ctlPrompts
	local q = f2 and f2.legend.points[1]
	check(V2.tabsOut and not V2.tabsSide and V2.tabs:IsShown(), "(setup) the tabs hang below the window")
	check(q and q[1] == "TOPLEFT" and q[2] == V2.tabs and q[3] == "BOTTOMLEFT", "tabs below the window: the prompts sit under the tabs")
	-- folded to their handle: under the window (and the handle)
	V2.tabsAway = true
	n2.Controller:PlacePrompts(V2)
	q = f2.legend.points[1]
	check(q and q[2] == V2.frame and q[5] <= -n2.Controller.PROMPT_GAP, "folded away: under the window, clear of the handle")
	V2.tabsAway = false
	n2.Controller:PlacePrompts(V2)
	check(f2.legend.points[1][2] == V2.tabs, "out again: under the tabs again")
	local applied = f2.applies
	n2.Controller:PlacePrompts(V2)
	check(f2.applies == applied and f2.legend.points[1][2] == V2.tabs, "placed again where it is: left alone (not re-anchored on every redraw)")
	check((n2.errors or 0) == 0, "no errors")
end
do
	local n3, M3 = boot({ tabStyle = "text", tabPosition = "left" })
	local V3 = n3.Window.main
	n3.Window:Show(); settle(M3)
	local q = V3.ctlPrompts and V3.ctlPrompts.legend.points[1]
	check(q and q[2] == V3.frame, "tabs at the side: under the window")
	check((n3.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. A client without the game's prompt strip
------------------------------------------------------------------------
do
	local n4, M4, pad4 = boot(nil, { noStrip = true })
	n4.Window:Show(); settle(M4)
	check(n4.Window.main.ctlPrompts == false and pad4.focused == n4.Window.main.frame, "no prompt strip in the game: none, the rest as before")
	check(pad4.bindings.PAD4 ~= nil, "and More Actions still bound")
	check((n4.errors or 0) == 0, "no errors")
end
