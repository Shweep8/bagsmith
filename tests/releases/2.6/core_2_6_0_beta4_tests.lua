-- ======== 2.6.0-beta4: What's New takes the gamepad as it opens, on Got It ========
-- Shweep: "for 2.6, can we make sure that when What's New opens, we have focus on that window and the 'Got It' button so
-- a player can close it easily". What's New was handed to the gamepad as a window (2.5.0-beta5) with no first stop, so
-- the game started wherever it chose; and opened with the bags after an update, the bags took the gamepad a frame later
-- (they're announced one frame after they show), leaving What's New behind them.
-- (1) Frames/WhatsNew.lua: the card's first stop is Got It (f.ctlFirst); as it opens, it takes the gamepad back the
-- game's own secure way (C:TakeFocus, as the Loot Helper does), a frame later and once more a moment after.

local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	local pad = dofile("tests/controller.lua")(M, { on = o.pad ~= false })
	M.sizes[0] = 16
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = o.skin or "modern", view = "icons", grp = "type" } }, whatsNewSeen = o.seen or "2.4.0", quickOffered = true }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	n.version = "2.6.0"   -- (the mock's own is 0.1.0, older than every card)
	return n, M, pad
end
local function settle(M) for _ = 1, 8 do M.runTimers() end end

------------------------------------------------------------------------
-- 1. The first bag open after an update: What's New has the gamepad, on Got It
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, pad = boot({ skin = skin })
	local FCM = GamepadMode.FrameControlsManager
	FCM.isUIFocused = true   -- (the player on the game's windows with the gamepad)
	ToggleAllBags(); settle(M)
	local card = n.WhatsNew.Card()
	check(n.Window:IsShown() and card and card:IsShown(), skin .. ": (setup) the bags and What's New open together after an update")
	check(pad.focused == card, skin .. ": What's New has the gamepad, not the bags (" .. tostring(pad.focused and pad.focused.GetName and pad.focused:GetName()) .. ")")
	check(pad.target == card.gotIt and pad.current == card.gotIt, skin .. ": on Got It")
	-- A on Got It closes it, and the bags have the gamepad again
	card.gotIt:GetScript("OnClick")(card.gotIt); settle(M)
	check(not card:IsShown() and pad.focused == n.Window.main.frame, skin .. ": Got It closes it; the bags have the gamepad back")
	check((n.errors or 0) == 0, skin .. ": no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end

------------------------------------------------------------------------
-- 2. Opened by hand (/bs new): on Got It too
------------------------------------------------------------------------
do
	local n, M, pad = boot({ seen = "9.9.9" })
	GamepadMode.FrameControlsManager.isUIFocused = true
	ToggleAllBags(); settle(M)
	check(pad.focused == n.Window.main.frame, "(setup) nothing new: the bags have the gamepad")
	n.WhatsNew:ShowLatest(); settle(M)
	local card = n.WhatsNew.Card()
	check(card:IsShown() and pad.focused == card and pad.current == card.gotIt, "/bs new: What's New has the gamepad, on Got It")
	check((n.errors or 0) == 0, "no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end

------------------------------------------------------------------------
-- 3. Not taken when the gamepad isn't on the game's windows, and nothing without the Controller UI
------------------------------------------------------------------------
do
	local n, M, pad = boot()
	local FCM = GamepadMode.FrameControlsManager
	FCM.isUIFocused = true
	n.WhatsNew:ShowLatest()
	-- the player back to playing before the card's second try (the game off its windows)
	pad.focused, pad.active, pad.current = nil, nil, nil
	FCM.isUIFocused = false
	settle(M)
	check(pad.focused == nil and not FCM.isUIFocused, "back to playing: What's New doesn't take the gamepad from you")
	local n2, M2 = boot({ pad = false })
	ToggleAllBags(); settle(M2)
	local card = n2.WhatsNew.Card()
	check(card and card:IsShown(), "no Controller UI: What's New opens as always")
	check((n.errors or 0) + (n2.errors or 0) == 0, "no errors")
end
