-- ======== 2.5.0-beta2: controller support, the shoulder buttons and Use ========
-- The plan (docs/gamepad in the private repo), item 14, agreed by Shweep: the shoulder buttons jump to the previous / next
-- section inside the window you're in; X uses the item chosen, as the game's own bags do. BagSmith binds the keys itself
-- (Core/Controller.lua, BindKeys, BindUse, JumpSection) to buttons of its own, only while one of its windows has the
-- controller's focus and never in a fight: the game's own way (its binding groups, its own click) can't be used from an
-- addon without risk to the game's own A and B (read in the client's UI code, 8 Dec).

local function boot(opts)
	opts = opts or {}
	package.loaded.mock = nil
	local M = require("mock")
	local pad = dofile("tests/controller.lua")(M, { on = true })
	M.sizes[0] = 16
	if opts.noReagent then for b = 1, 5 do M.sizes[b] = 0 end end
	local NAMES = { "Linen Cloth", "Wool Cloth", "Silk Cloth", "Mageweave Cloth", "Runecloth" }
	for i, name in ipairs(NAMES) do M.put(0, i, { id = 3000 + i, name = name, q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 10 }) end
	M.put(0, 6, { id = 117, name = "Tough Jerky", q = 1, count = 4, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 5 })
	M.put(0, 7, { id = 4536, name = "Shiny Red Apple", q = 1, count = 4, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 5 })
	M.put(0, 8, { id = 2589, name = "Linen Bandage", q = 1, count = 3, stack = 20, class = 0, subclass = 8, type = "Consumable", sub = "Bandage", price = 5 })
	M.put(0, 9, { id = 6948, name = "Hearthstone", q = 1, count = 1, class = 15, subclass = 0, type = "Miscellaneous", sub = "Junk", price = 0 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local p = { skin = "modern", view = "icons", grp = opts.grp or "type" }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.4.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, pad
end
local function settle(M) for _ = 1, 4 do M.runTimers() end end
local function blocked(pad) for _, c in ipairs(pad.calls) do if c:find("^BLOCKED") then return c end end end

------------------------------------------------------------------------
-- 1. Bound while the bags have the focus
------------------------------------------------------------------------
local n, M, pad = boot()
local C, V = n.Controller, n.Window.main
n.Window:Show(); settle(M)
local first = C:FirstItem(V)
check(pad.focused == V.frame and pad.current == first, "(setup) the bags focused, the first item chosen")
check(pad.bindings.PADLSHOULDER and pad.bindings.PADLSHOULDER.name == "BagSmithControllerPrevSection"
	and pad.bindings.PADRSHOULDER and pad.bindings.PADRSHOULDER.name == "BagSmithControllerNextSection", "the shoulder buttons are bound to the previous / next section")
check(pad.bindings.PAD3 and pad.bindings.PAD3.name == first:GetName() and pad.bindings.PAD3.mouse == "RightButton", "Use clicks the chosen item, as a right-click (the click a mouse makes to use it)")

------------------------------------------------------------------------
-- 2. Use follows the choice
------------------------------------------------------------------------
local head, item2
for _, b in ipairs(V.used) do
	if b:IsShown() and not b.rec and b.laneId ~= nil and not head then head = b end
	if b:IsShown() and b.rec and b ~= first and not item2 then item2 = b end
end
pad.select(V.frame, head)
check(pad.bindings.PAD3 == nil, "on a section's header: Use is not bound (the game's own handling)")
pad.select(V.frame, item2)
check(pad.bindings.PAD3 and pad.bindings.PAD3.name == item2:GetName(), "on another item: Use clicks that one")
local calls = pad.bindCalls
pad.select(V.frame, item2)
check(pad.bindCalls == calls, "chosen again: nothing set again")

------------------------------------------------------------------------
-- 3. The shoulders: section to section
------------------------------------------------------------------------
local heads = C:SectionHeads(V)
check(#heads >= 3, "(setup) three sections or more (" .. #heads .. ")")
pad.select(V.frame, heads[1].b)
pad.press("PADRSHOULDER")
check(pad.current == heads[2].b, "on a header, the next-section shoulder: the next section's header")
pad.press("PADRSHOULDER")
check(pad.current == heads[3].b, "and the next")
for _ = 1, #heads - 3 do pad.press("PADRSHOULDER") end
check(pad.current == heads[#heads].b, "(at the last section)")
pad.press("PADRSHOULDER")
check(pad.current == heads[1].b, "from the last section, round to the first")
pad.press("PADLSHOULDER")
check(pad.current == heads[#heads].b, "and the previous-section shoulder from the first: round to the last")
-- inside a section: back to its own header first
local inThird
for _, b in ipairs(V.used) do if b:IsShown() and b.rec and b.inLane == heads[3].b.laneId then inThird = b end end
pad.select(V.frame, inThird)
pad.press("PADLSHOULDER")
check(pad.current == heads[3].b, "on an item, the previous-section shoulder: its own section's header first")
pad.select(V.frame, inThird)
pad.press("PADRSHOULDER")
check(pad.current == (heads[4] or heads[1]).b, "and the next-section shoulder: the next section's header")
-- a header below the visible part is brought into view
V.scroll.h = 30
V.ScrollRange = function() return 1000 end
V.scroll:SetVerticalScroll(0)
pad.select(V.frame, heads[1].b)
for _ = 1, #heads - 1 do pad.press("PADRSHOULDER") end
local _, y, _, h = C.Place(heads[#heads].b)
check(V.scroll:GetVerticalScroll() > 0 and y + h <= V.scroll:GetVerticalScroll() + 30, "a section below the visible part is scrolled into view")
V.ScrollRange = nil

------------------------------------------------------------------------
-- 4. Let go: closed, a fight, the Controller UI off, another window
------------------------------------------------------------------------
n.Window:Hide(); settle(M)
check(next(pad.bindings) == nil, "the bags closed: nothing of BagSmith's stays bound")
n.Window:Show(); settle(M)
check(pad.bindings.PADRSHOULDER ~= nil, "(open again: bound again)")
pad.calls = {}
pad.fight(true); settle(M)
check(next(pad.bindings) == nil and not blocked(pad), "a fight starts: let go before the game's lock, nothing refused (" .. tostring(blocked(pad) or "none") .. ")")
pad.fight(false); settle(M)
n.Window:Show(); settle(M)
check(pad.bindings.PADRSHOULDER ~= nil, "after the fight, opened again: bound again")
pad.switch(false); settle(M)
check(next(pad.bindings) == nil, "the Controller UI switched off: let go")
pad.switch(true); settle(M)
n.Window:Hide(); settle(M)
check((n.errors or 0) == 0, "no errors")

------------------------------------------------------------------------
-- 4b. The edges of letting go and of binding
------------------------------------------------------------------------
do
	local n4, M4, pad4 = boot({ grp = "bag" })
	local C4, V4 = n4.Controller, n4.Window.main
	n4.Window:Show(); settle(M4)
	local empty
	for _, b in ipairs(V4.used) do if b:IsShown() and b.rec and b.rec.empty and b.GetName and b:GetName() then empty = b; break end end
	check(empty ~= nil, "(setup) By Bag shows an empty slot")
	if empty then pad4.select(V4.frame, empty) end
	check(pad4.bindings.PAD3 == nil, "on an empty slot: Use is not bound")
	-- the game hiding the window without unfocusing it first: let go all the same
	pad4.skipEndFocus = true
	n4.Window:Hide(); settle(M4)
	check(next(pad4.bindings) == nil, "hidden without the game unfocusing it: still let go")
	pad4.skipEndFocus = nil
	-- asked to bind in a fight (the game focusing the window then): nothing set, nothing refused
	n4.Window:Show(); settle(M4)
	C4:UnbindKeys()
	pad4.calls = {}
	M4.combat = true
	C4:BindKeys(V4)
	local refused
	for _, c in ipairs(pad4.calls) do if c:find("^BLOCKED") then refused = c end end
	check(next(pad4.bindings) == nil and not refused, "in a fight: nothing bound, nothing refused")
	M4.combat = false
	check((n4.errors or 0) == 0, "no errors")
end
do
	-- the order of the sections, worked out from where they are: top first, then left (two side by side, one under)
	local realEls = C.Elements
	local function head(id) return { b = { laneId = id }, item = false } end
	local A, B, Cc = head("A"), head("B"), head("C")
	A.x, A.y, B.x, B.y, Cc.x, Cc.y = 300, 0, 0, 100, 0, 0
	C.Elements = function() return { A, B, Cc } end
	local order = {}
	for _, e in ipairs(C:SectionHeads(V)) do order[#order + 1] = e.b.laneId end
	C.Elements = realEls
	check(table.concat(order, ",") == "C,A,B", "the sections in reading order: the top row left to right, then below (" .. table.concat(order, ",") .. ")")
end

------------------------------------------------------------------------
-- 5. By Bag and All
------------------------------------------------------------------------
do
	local n2, M2, pad2 = boot({ grp = "none", noReagent = true })
	n2.Window:Show(); settle(M2)
	check(#n2.Controller:SectionHeads(n2.Window.main) == 0, "(setup) All Items with no section at all")
	local before = pad2.current
	pad2.press("PADRSHOULDER")
	check(pad2.current == before and before ~= nil, "no sections: the shoulders leave the choice where it is")
	check((n2.errors or 0) == 0, "no errors")
end
do
	package.loaded.mock = nil
	local M3 = require("mock")
	dofile("tests/controller.lua")(M3, { uninstall = true })
	M3.sizes[0] = 16
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = "2.4.0" }
	local n3 = M3.loadAddon("BagSmith")
	M3.fire("ADDON_LOADED", "BagSmith"); M3.fire("PLAYER_ENTERING_WORLD"); M3.runTimers(); M3.runTimers()
	n3.Window:Show(); for _ = 1, 4 do M3.runTimers() end
	check((n3.errors or 0) == 0 and n3.Controller.boundView == nil, "no controller system: nothing bound, no errors")
end
