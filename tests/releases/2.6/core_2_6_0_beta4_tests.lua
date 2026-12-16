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

------------------------------------------------------------------------
-- 5. The bank window's link button: following your bags (the default), or picking on its own
------------------------------------------------------------------------
-- (Shweep: "a toggle beside the alt dropdown in bank to have it follow main bag or toggle independently would be a nice
-- QOL, by default it should always follow ... an icon button could work like a link icon that is together or broken")
local function deep(t) if type(t) ~= "table" then return t end local o = {}; for k, v in pairs(t) do o[k] = deep(v) end return o end
for _, skin in ipairs({ "modern", "classic" }) do
	package.loaded.mock = nil
	local M = require("mock")
	for b, size in pairs({ [0] = 16, [1] = 6, [6] = 10, [7] = 12 }) do M.sizes[b] = size end
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 })
	M.put(6, 1, { id = 2592, name = "Wool Cloth", q = 1, count = 4, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 33 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin, view = "icons", grp = "type", bagBar = true, replaceBank = true } }, whatsNewSeen = "9.9.9" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	n.Window:Show(); M.runTimers()
	M.fire("BANKFRAME_OPENED"); for _ = 1, 6 do M.runTimers() end
	local V, B = n.Window.main, n.Window.bank
	n:SaveCache()
	local mine = BagSmithDB.cache[n:CharKey()]
	local keys = {}
	for i = 1, 2 do
		local a = deep(mine)
		a.name, a.guid = "Alt" .. i, "Player-1-ALT0000" .. i
		a.gold = 12340000 * i
		a.bank = { { bag = 6, slot = 1, itemID = 4306, name = "Silk Cloth", count = 7, quality = 1, classID = 7, subclassID = 5 } }
		a.bankBags = { ["6"] = { size = 10, free = 9, name = "Runecloth Bag", id = 14046 } }
		keys[i] = "Alt" .. i .. " - " .. mine.realm
		BagSmithDB.cache[keys[i]] = a
	end
	local settle = function() for _ = 1, 6 do M.runTimers() end end
	local L = B.charLink
	local function icon() return tostring(L and L.tex and (L.tex.texture or L.tex.tex) or "") end
	check(L and L:IsShown() and n:BankFollowsBags() and L.tip == n.View.LINK_ON and icon():find("ui%-link%.tga"), skin .. ": the bank window's link button, linked by default (" .. icon() .. ")")
	check(n.View.LINK_ON == "Linked - Follows Bags" and n.View.LINK_OFF == "Unlinked - Doesn't Follow Bags", skin .. ": its words, Shweep's")
	check(not V.charLink, skin .. ": the bags window has none")
	-- linked: one choice, as before
	V:SetOwner(keys[1]); settle()
	check(B:Owner() == keys[1] and B.charBtn.fullName == "Alt1", skin .. ": linked: picking in your bags shows them in the bank too")
	-- unlinked: it keeps whoever it shows, and each picker chooses for its own window
	L:GetScript("OnClick")(L); settle()
	check(not n:BankFollowsBags() and n.db.bankFollowsBags == false and L.tip == n.View.LINK_OFF and icon():find("ui%-link%-off%.tga"), skin .. ": a click: picks on its own, the broken link")
	check(B:Owner() == keys[1], skin .. ": it keeps showing Alt1")
	V:SetOwner(nil); settle()
	check(V:Owner() == nil and B:Owner() == keys[1] and B.charBtn.fullName == "Alt1", skin .. ": your bags back to you: the bank stays on Alt1")
	check(not V:IsCached() and B:IsCached(), skin .. ": your bags live, the bank as saved")
	local recs = B:Records()
	check(#recs == 1 and recs[1].itemID == 4306, skin .. ": the bank window lists Alt1's bank (" .. #recs .. ")")
	check(B.bankBar and B.bankBar.altKey == keys[1], skin .. ": its bag strip: Alt1's bank bags")
	check(tostring(B.moneyText.text or B.moneyText:GetText()) == tostring(GetMoneyString(12340000, true)) and tostring(V.moneyText:GetText()) ~= tostring(B.moneyText:GetText()),
		skin .. ": its gold: Alt1's, your bags' your own (" .. tostring(B.moneyText:GetText()) .. ", " .. tostring(V.moneyText:GetText()) .. ")")
	-- its own picker and X: the bank window only
	n.Popups:ToggleCharacters(B); settle()
	local row
	for _, r in ipairs(n.Popups.chars.rows) do if r:IsShown() and r.key == keys[2] then row = r end end
	row:GetScript("OnClick")(row); settle()
	check(B:Owner() == keys[2] and V:Owner() == nil, skin .. ": the bank's picker: Alt2 in the bank, your bags still yours")
	B.charReset:GetScript("OnClick")(B.charReset); settle()
	check(B:Owner() == nil and not B:IsCached(), skin .. ": the bank's X: back to your own bank, live")
	V:SetOwner(keys[2]); settle()
	check(V:Owner() == keys[2] and B:Owner() == nil, skin .. ": the bags' picker: Alt2 in your bags, the bank still yours")
	-- linked again: the bank follows your bags
	L:GetScript("OnClick")(L); settle()
	check(n:BankFollowsBags() and B:Owner() == keys[2], skin .. ": linked again: the bank shows your bags' choice (Alt2)")
	-- the choice to follow is kept; the bank's own pick lasts while it's open
	L:GetScript("OnClick")(L); settle()
	n.Popups:ToggleCharacters(B); settle()
	for _, r in ipairs(n.Popups.chars.rows) do if r:IsShown() and r.key == keys[1] then row = r end end
	row:GetScript("OnClick")(row); settle()
	check(B:Owner() == keys[1], skin .. ": (setup) the bank on Alt1, unlinked")
	M.fire("BANKFRAME_CLOSED"); settle()
	M.fire("BANKFRAME_OPENED"); settle()
	check(not n:BankFollowsBags() and n.Window.bank:Owner() == nil, skin .. ": the bank closed and opened: still unlinked, back to your own bank")
	check((n.errors or 0) == 0, skin .. ": no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end

------------------------------------------------------------------------
-- 6. The build
------------------------------------------------------------------------
do
	local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
	local toc = slurp("BagSmith/BagSmith.toc")
	check(toc:find("\n## Version: 2%.6%.0%-beta4\n") or toc:find("\n## Version: 2%.6%.0%-beta[5-9]") or toc:find("\n## Version: 2%.6%.0%-beta%d%d") or toc:find("\n## Version: 2%.6%.%d+\n") or toc:find("\n## Version: 2%.6%.[1-9]%d*%-beta%d+\n") or toc:find("## Version: 2%.[7-9]") or toc:find("## Version: [3-9]%."), "the version: 2.6.0-beta4 or later")   -- (by design since 2.6.1-beta1: a patch's own betas (2.6.1-beta1) are later too)
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = log:match("## 2%.6%.0\n(.-)\n## 2%.5%.2\n") or ""
	check(sec:find("What's New takes the gamepad", 1, true) and sec:find("link button", 1, true), "the changelog tells of What's New with a gamepad and the bank's link button")
	check(log:find("\n## 2%.5%.2\n") and log:find("\n## 2%.5%.1\n"), "the hotfixes' sections, merged in")
	local long = 0
	for line in (sec .. "\n"):gmatch("(.-)\n") do if #line > 116 then long = long + 1 end end
	check(long == 0 and not sec:find("\226\128\148", 1, true), "no line longer than 116, no dashes")
end
