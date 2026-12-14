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

------------------------------------------------------------------------
-- 4. The character list with a controller: handed over as a pop-up, the controller in it, not on the items behind
------------------------------------------------------------------------
-- (Shweep: "after opening the alt dropdown and trying to move into it, there is no way to get into it w/ a controller -
-- you are selecting item behind it in the bag")
do
	local S = dofile("tests/navsweep.lua")
	local n, M, pad, N = S.boot({ skin = "modern" })
	local V, C = n.Window.main, n.Controller
	n:SaveCache()
	local mine = BagSmithDB.cache[n:CharKey()]
	for i = 1, 3 do
		local a = {}
		for k, v in pairs(mine) do a[k] = v end
		a.name, a.guid = "Alt" .. i, "Player-1-ALT0000" .. i
		BagSmithDB.cache["Alt" .. i .. " - " .. mine.realm] = a
	end
	S.settle(M, 4)
	check(pad.focused == V.frame, "(setup) the bags have the controller")
	local btn = V.charBtn
	pad.current = btn
	btn:GetScript("OnClick")(btn); S.settle(M, 6)
	local f = n.Popups.chars
	local rows = {}
	for _, r in ipairs(f.rows) do if r:IsShown() then rows[#rows + 1] = r end end
	check(f:IsShown() and #rows >= 4, "(setup) A on the picker: the list, with you and three others")
	check(pad.focused == f, "the list has the controller, not the bags")
	check(pad.current == rows[1], "on the first character")
	local down = pad.go(rows[1], "down")
	check(down == rows[2], "down: the next character (" .. tostring(down and N.name(down)) .. ")")
	local up = pad.go(rows[1], "up")
	check(up == f.search or up == nil or up == C.STAY, "up from the first: its search box, never an item behind (" .. tostring(up and type(up) ~= "function" and N.name(up)) .. ")")
	local leaks = 0
	for _, r in ipairs(rows) do
		for _, d in ipairs({ "up", "down", "left", "right" }) do
			local t = pad.go(r, d)
			if type(t) == "table" and t.rec then leaks = leaks + 1 end
		end
	end
	check(leaks == 0, "no press from a character leads to an item behind the list (" .. leaks .. ")")
	-- and nothing of the bags leads into it while it's open (the triggers can take you back to the bags meanwhile)
	local function inList(b) local p = b; for _ = 1, 8 do if p == f then return true end p = p and p.GetParent and p:GetParent() end return false end
	local into = 0
	for _, st in ipairs(N.stops(V.frame)) do
		if not inList(st.b) then
			for _, d in ipairs({ "up", "down", "left", "right" }) do
				local t = pad.go(st.b, d)
				if type(t) == "table" and inList(t) then into = into + 1 end
			end
		end
	end
	check(into == 0, "no press from the bags leads into the open list (" .. into .. ")")
	check(f.search.OnSmartNavClick ~= nil, "A on its search box opens BagSmith's keyboard")
	-- A on a character: picked, the list closes, the bags have the controller again
	rows[2]:GetScript("OnClick")(rows[2]); S.settle(M, 6)
	check(not f:IsShown() and n.ui.owner ~= nil and pad.focused == V.frame, "A on a character: picked, the list closes, back to the bags")
	-- B closes it too
	V:SetOwner(nil); S.settle(M, 4)
	btn:GetScript("OnClick")(btn); S.settle(M, 6)
	check(f:IsShown() and pad.focused == f, "(setup) open again")
	f.SmartNavigationCloseHandler(); S.settle(M, 6)
	check(not f:IsShown() and pad.focused == V.frame, "B: closed, back to the bags")
	check((n.errors or 0) == 0, "no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end
