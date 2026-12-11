-- ======== 2.5.0-beta1: controller support, the windows ========
-- With the game's Controller UI on, BagSmith's bags and bank tell the game when they open and close (the game's frame
-- manager), start the selection on the first item, keep it where it was through a redraw, keep it in view, and answer B
-- (put back what you're holding, else close). Bags the game opened for one of its windows (a vendor, the bank) don't
-- take the controller's focus. In a fight, with a controller, the bags and bank close and don't open (Shweep: "yes
-- close and update our callout - slightly - to explain that we must do this per the client"); the game is told what a
-- fight interrupted when it ends, and nothing is asked of it during one. Controller mode is followed live. Without a
-- controller, nothing changes (mouse play, bags usable in a fight). Core/Controller.lua.

local function boot(opts)
	opts = opts or {}
	package.loaded.mock = nil
	local M = require("mock")
	-- an older client: none of the game's controller pieces (and none left from an earlier boot in this set)
	if opts.noController then dofile("tests/controller.lua")(M, { uninstall = true }) end
	local pad
	if not opts.noController then pad = dofile("tests/controller.lua")(M, { on = opts.on ~= false }) end
	M.sizes[0] = 16
	for b = 1, 5 do M.sizes[b] = 0 end
	local NAMES = { "Linen Cloth", "Wool Cloth", "Silk Cloth", "Mageweave Cloth", "Runecloth", "Felcloth", "Heavy Leather", "Light Leather" }
	for i, name in ipairs(NAMES) do M.put(0, i, { id = 3000 + i, name = name, q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Tradeskill", sub = "Cloth", price = 10 }) end
	M.put(0, 9, { id = 117, name = "Tough Jerky", q = 1, count = 4, stack = 20, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 5 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	if not (opts.keepDB and _G.BagSmithDB) then
		_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = "2.4.0" }
	end
	if opts.companion then
		_G.C_AddOns = _G.C_AddOns or {}
		local real = _G.C_AddOns.IsAddOnLoaded
		_G.C_AddOns.IsAddOnLoaded = function(name) if name == "BagSmith_Gamepad" then return true end return real and real(name) end
	end
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, pad
end
local function settle(M) for _ = 1, 4 do M.runTimers() end end
local function listed(pad, frame) for _, f in ipairs(pad.shown) do if f == frame then return true end end return false end
local function blocked(pad) for _, c in ipairs(pad.calls) do if c:find("^BLOCKED") then return c end end end
local function said(M, text) for _, l in ipairs(M.log) do if l:find(text, 1, true) then return true end end return false end
local function count(M, text) local c = 0; for _, l in ipairs(M.log) do if l:find(text, 1, true) then c = c + 1 end end return c end

------------------------------------------------------------------------
-- Opening and closing the bags with a controller
------------------------------------------------------------------------
local n, M, pad = boot()
local C, V = n.Controller, n.Window.main
check(C.enabled == true, "controller mode on at login: BagSmith follows it")
n.Window:Show(); settle(M)
check(listed(pad, V.frame) and pad.focused == V.frame, "the bags open: the game is told, and the bags take the controller's focus")
check(pad.refreshes >= 1, "the game finds the window's buttons once they're laid out")
local first = C:FirstItem(V)
check(first and first.rec and pad.target == first and pad.current == first, "the selection starts on the first item")
check(V.ctlGlow and V.ctlGlow:IsShown(), "the focused window glows (the game's own glow)")
-- (by design since 2.5.0-beta10: the search box is a stop, A on it opens BagSmith's keyboard; the grip still isn't)
check(not pad.ignored[V.search] and V.search.OnSmartNavClick ~= nil and pad.ignored[V.grip], "the resize grip isn't a stop for the controller; the search box is (typing, beta10)")

-- B: put back what you're holding, else close
M.cursorItem = 3001
check(pad.back(V.frame) == true and M.cursorItem == nil and V.frame:IsShown(), "B while holding an item: it goes back, the bags stay open")
check(pad.back(V.frame) == true and not V.frame:IsShown(), "B with nothing held: the bags close")
settle(M)
check(not listed(pad, V.frame) and not V.ctlGlow:IsShown(), "the game is told they closed, and the glow goes")

-- A redraw keeps the selection: its button gone, the nearest one where it was
n.Window:Show(); settle(M)
local victim
for _, b in ipairs(V.used) do if b:IsShown() and b.rec and b.rec.itemID == 3005 then victim = b end end
local vx, vy = C.Place(victim)
pad.current, pad.target = victim, nil
M.bags[0][5] = nil; n:Scan(); n:RefreshViews(true); settle(M)
local tx, ty
if pad.target then tx, ty = C.Place(pad.target) end
check(pad.target and pad.target ~= victim and pad.target:IsShown() and pad.target.rec and tx == vx and ty == vy and pad.target ~= C:FirstItem(V),
	"an item used up under the selection: it moves to the item now in its place, not lost, not back to the start")
check(pad.links[victim] == nil or not victim:IsShown(), "the gone button's links are cleared")

-- Kept in view: a selection below the visible part of the list scrolls into view
V.scroll.h = 60
V.ScrollRange = function() return 1000 end
local low
for _, b in ipairs(V.used) do
	if b:IsShown() and b.rec then local _, y = C.Place(b); if y and y > 60 then low = b end end
end
if low then
	V.scroll:SetVerticalScroll(0)
	pad.select(V.frame, low)
	local _, y, _, h = C.Place(low)
	check(V.scroll:GetVerticalScroll() > 0 and y + h <= V.scroll:GetVerticalScroll() + 60, "a selection below the visible part scrolls into view")
	pad.select(V.frame, first)
	local _, fy = C.Place(first)
	check(V.scroll:GetVerticalScroll() <= fy, "and back up for one above it")
else
	check(false, "(setup) an item below the visible part")
end
V.ScrollRange = nil

------------------------------------------------------------------------
-- Opened for one of the game's windows: no focus taken
------------------------------------------------------------------------
n.Window:Hide(); settle(M)
pad.calls = {}
pad.fcm.isUIFocused = true   -- the player is at a vendor, the vendor's window focused
M.fire("MERCHANT_SHOW"); settle(M)
local nofocus = false
for _, c in ipairs(pad.calls) do if c:find("^shown") and c:find("nofocus") then nofocus = true end end
check(V.frame:IsShown() and listed(pad, V.frame) and nofocus, "opened for a vendor: the game is told, without taking the vendor's focus")
M.fire("MERCHANT_CLOSED"); settle(M)
n.Window:Hide(); settle(M)
pad.calls = {}
n.Window:Show(); settle(M)
nofocus = false
for _, c in ipairs(pad.calls) do if c:find("^shown") and c:find("nofocus") then nofocus = true end end
check(listed(pad, V.frame) and not nofocus and pad.focused == V.frame, "opened by the player, even with a game window focused before: the bags take the focus")
n.Window:Hide(); settle(M)
pad.fcm.isUIFocused = false

------------------------------------------------------------------------
-- Combat, with a controller
------------------------------------------------------------------------
n.Window:Show(); settle(M)
pad.calls = {}
pad.fight(true); settle(M)
check(not V.frame:IsShown() and not listed(pad, V.frame), "a fight starts: the bags close, and the game is told before the fight locks it")
check(said(M, C.COMBAT_NOTE), "the first time, a chat line says why")
check(not blocked(pad), "nothing asked of the game during the fight (" .. tostring(blocked(pad) or "none") .. ")")
n.Window:Show(); settle(M)
check(not V.frame:IsShown() and UIErrorsFrame.messages[#UIErrorsFrame.messages] == C.COMBAT_ERROR, "opening them during the fight: they stay shut, with the error line")
check(not blocked(pad), "and still nothing asked of the game")
pad.fight(false); settle(M)
n.Window:Show(); settle(M)
check(V.frame:IsShown() and listed(pad, V.frame), "the fight over: they open as usual")
pad.fight(true); settle(M); pad.fight(false); settle(M)
check(count(M, C.COMBAT_NOTE) == 1, "the chat line only the first time")
check(BagSmithDB.controllerCombatNoted == true, "that it was said is saved (the next login: at the end of this set)")
-- hidden while the game is locked (a fight already on): told once it ends
n.Window:Show(); settle(M)
M.combat = true
pad.calls = {}
n.Window:Hide()
check(listed(pad, V.frame) and C.pendingHide[V] and not blocked(pad), "hidden in a fight: the game isn't asked then")
M.combat = false; M.fire("PLAYER_REGEN_ENABLED"); settle(M)
check(not listed(pad, V.frame) and not C.pendingHide[V], "and is told once the fight ends")

------------------------------------------------------------------------
-- Controller mode switched off and on while playing
------------------------------------------------------------------------
pad.switch(false)
check(C.enabled == false, "Controller UI off: BagSmith follows it at once")
pad.calls = {}
n.Window:Show(); settle(M)
check(#pad.calls == 0, "the bags open without a word to the game")
pad.fight(true); settle(M)
check(V.frame:IsShown(), "and stay open in a fight, as without a controller")
n.Window:Hide(); settle(M)
n.Window:Show(); settle(M)
check(V.frame:IsShown(), "and open in a fight, as without a controller")
pad.fight(false); settle(M)
pad.switch(true); settle(M)
check(C.enabled and listed(pad, V.frame), "Controller UI on again with the bags open: they're announced at once")
n.Window:Hide(); settle(M)

------------------------------------------------------------------------
-- The game locked between the bags opening and their being announced (a fight's lock before its event)
------------------------------------------------------------------------
pad.calls = {}
n.Window:Show()
M.combat = true; settle(M)
check(V.frame:IsShown() and not listed(pad, V.frame) and not blocked(pad), "locked before the bags were announced: nothing asked of the game (" .. tostring(blocked(pad) or "none") .. ")")
M.combat = false; M.fire("PLAYER_REGEN_ENABLED"); settle(M)
check(listed(pad, V.frame) and not blocked(pad), "and they're announced once the fight is over")
n.Window:Hide(); settle(M)

------------------------------------------------------------------------
-- The bank
------------------------------------------------------------------------
local BV = n.Window.bank
pad.shown[#pad.shown + 1] = BankFrame   -- the game's own bank frame, listed when the game showed it
M.fire("BANKFRAME_OPENED"); settle(M)
if BV and BV.frame:IsShown() then
	check(listed(pad, BV.frame), "the bank window is announced")
	check(not listed(pad, BankFrame) or not (n.Bank and n.Bank:Replacing()), "the game's own bank frame, kept out of sight, no longer holds the focus")
else
	check(false, "(setup) the bank window opens at the banker")
end
M.fire("BANKFRAME_CLOSED"); settle(M)
check((n.errors or 0) == 0, "no errors")

------------------------------------------------------------------------
-- The next login: the combat line isn't said again
------------------------------------------------------------------------
do
	local n5, M5, pad5 = boot({ keepDB = true })
	n5.Window:Show(); settle(M5)
	pad5.fight(true); settle(M5); pad5.fight(false); settle(M5)
	check(not n5.Window.main.frame:IsShown() and count(M5, n5.Controller.COMBAT_NOTE) == 0, "after a login, a fight closes the bags without the chat line again")
	check((n5.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- Without a controller system (an older client), and the retired companion
------------------------------------------------------------------------
do
	local n2, M2 = boot({ noController = true })
	n2.Window:Show(); settle(M2)
	M2.fire("PLAYER_REGEN_DISABLED"); M2.combat = true; settle(M2)
	check(n2.Controller.enabled ~= true and n2.Window.main.frame:IsShown(), "no Controller UI in the client: nothing changes, the bags stay usable in a fight")
	M2.combat = false
	check((n2.errors or 0) == 0, "no errors")
end
do
	-- the retired Gamepad companion still turned on: it keeps the controller (its own bindings and highlight), BagSmith
	-- stays out of its way rather than both answering the same buttons, and the player is told once how to switch
	local n3, M3, pad3 = boot({ companion = true })
	check(count(M3, n3.Controller.COMPANION_NOTE) == 1, "the retired Gamepad companion still on: a chat line says how to use the built-in support")
	pad3.calls = {}
	n3.Window:Show(); settle(M3)
	check(n3.Controller.standingAside and not n3.Controller.enabled and #pad3.calls == 0, "and BagSmith leaves the controller to it: nothing told to the game")
	pad3.fight(true); settle(M3)
	check(n3.Window.main.frame:IsShown(), "the bags stay open in a fight, as with the companion before")
	pad3.fight(false)
	check((n3.errors or 0) == 0, "no errors")
	-- the next login: not said again
	check(BagSmithDB.companionRetiredNoted == true, "the note is remembered")
	local _, M4 = boot({ companion = true, keepDB = true })
	check(count(M4, n3.Controller.COMPANION_NOTE) == 0, "and isn't said at the next login")
end
