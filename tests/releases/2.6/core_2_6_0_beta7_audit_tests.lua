-- ======== 2.6.0-beta7: what the self-audit of 2.6 found ========
-- Shweep on an audit for 2.6: "not this one - feel free to self audit tho". An independent read of everything since 2.5.3
-- found six things, each traced in the code and fixed:
--   1. Unlinked, with your bags on another character and the bank your own: the bank's bag strip showed that character's
--      saved bank bags, and each bank bag's own window listed their saved items over your live bank, where a click or the
--      item menu (Split Stack, Disenchant, Feed Pet, Destroy) reached your own slots. Frames/View.lua (View:Owner),
--      Frames/Bank.lua (Bank:FillBar), Core/Controller.lua (C:MoreKind), Frames/SectionsUI.lua (S:ControllerActions).
--   2. Clean Up from a bank window showing another character sorted your own bags and bank. View:CleanUp, the broom.
--   3. Travel Mode left an unlinked bank on another character with no picker to leave. View:ApplyTravel.
--   4. Linked, a pick on the bank's picker with your bags closed stayed for their next opening. The bank's OnHide.
--   5. The bag finder's record was dropped at every load, so its walk could run again each session. Core/Settings.lua.
--   6. A bag swapped for another of its size was refilled in place under its old name. View:LayoutSig.
-- And two it couldn't confirm, made safe: a bag's saved ID kept when the game doesn't answer at a save (Core/Scanner.lua),
-- and the game's bank window put back after a fight when the bank closes in one (Bank:Reveal).

local function deep(t) if type(t) ~= "table" then return t end local o = {}; for k, v in pairs(t) do o[k] = deep(v) end return o end
local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	local pad = o.pad and dofile("tests/controller.lua")(M, { on = true }) or nil
	for b, size in pairs({ [0] = 16, [1] = 6, [6] = 10, [7] = 12 }) do M.sizes[b] = size end
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 })
	-- your own bank bag 6, slot 1: Wool Cloth x3 (Alt1 has Silk Cloth x7 saved in that very bag and slot)
	M.put(6, 1, { id = 2592, name = "Wool Cloth", q = 1, count = 3, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 33 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = o.skin or "modern", view = "icons", grp = "type", bagBar = true, replaceBank = true } }, whatsNewSeen = "9.9.9", quickOffered = true }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	local settle = function() for _ = 1, 8 do M.runTimers() end end
	n.Window:Show(); settle()
	M.fire("BANKFRAME_OPENED"); settle()
	local V, B = n.Window.main, n.Window.bank
	n:SaveCache()
	local mine = BagSmithDB.cache[n:CharKey()]
	local keys = {}
	for i = 1, 2 do
		local a = deep(mine)
		a.name, a.guid = "Alt" .. i, "Player-1-ALT0000" .. i
		a.bank = { { bag = 6, slot = 1, itemID = 4306, name = "Silk Cloth", count = 7, quality = 1, classID = 7, subclassID = 5 } }
		a.bankBags = { ["6"] = { size = 10, free = 9, name = "Runecloth Bag", id = 14046 } }
		keys[i] = "Alt" .. i .. " - " .. mine.realm
		BagSmithDB.cache[keys[i]] = a
	end
	return n, M, V, B, keys, settle, pad
end
local function unlink(B, settle) B.charLink:GetScript("OnClick")(B.charLink); settle() end
local function pickOnBank(n, B, key, settle)
	n.Popups:ToggleCharacters(B); settle()
	local row
	for _, r in ipairs(n.Popups.chars.rows) do if r:IsShown() and r.key == key then row = r end end
	row:GetScript("OnClick")(row); settle()
end
local function strip(B)
	local live, alt = 0, 0
	for _, b in ipairs(B.bankBar.slots or {}) do if b:IsShown() then live = live + 1 end end
	for _, b in ipairs(B.bankBar.altSlots or {}) do if b:IsShown() then alt = alt + 1 end end
	return live, alt
end

------------------------------------------------------------------------
-- 1. Unlinked, your bags on another character, the bank your own: the bank's strip and its bags' windows stay yours
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, V, B, keys, settle = boot({ skin = skin })
	unlink(B, settle)
	n.ui.bankBagWindows = true; n:RefreshViews(true); settle()
	V:SetOwner(keys[1]); settle()
	check(V:Owner() == keys[1] and B:Owner() == nil and not B:IsCached(), skin .. ": (setup) unlinked, your bags on Alt1, the bank your own and live")
	local live, alt = strip(B)
	check(B.bankBar.altKey == nil and live > 0 and alt == 0, skin .. ": the bank's strip: your own bank bag slots, live (" .. live .. " live, " .. alt .. " saved)")
	local bv = rawget(n.Window.bankBagViews, 6)
	check(bv and bv:IsShown() and bv:Owner() == nil and not bv:IsCached(), skin .. ": your bank bag's own window: yours, live")
	local recs = bv:Records()
	check(#recs == 1 and recs[1].itemID == 2592 and recs[1].count == 3, skin .. ": it lists your Wool Cloth, not Alt1's saved Silk Cloth (" .. tostring(recs[1] and recs[1].name) .. ")")
	local cell
	for _, b in ipairs(bv.used or {}) do if b.rec and b.rec.itemID then cell = b end end
	check(cell and cell.rec.itemID == 2592 and cell.rec.count == 3, skin .. ": and its cell shows it")
	-- the bank on another character of its own: its bags' windows away (they are your live bank's), its strip theirs, read only
	pickOnBank(n, B, keys[2], settle)
	check(B:Owner() == keys[2] and V:Owner() == keys[1], skin .. ": (setup) the bank on Alt2 by its own picker, your bags still on Alt1")
	bv = rawget(n.Window.bankBagViews, 6)
	check(not (bv and bv:IsShown()), skin .. ": a bank on another character: no bank bag windows")
	check(B.bankBar.altKey == keys[2], skin .. ": and its strip is that character's saved bank bags")
	-- linked again: one choice for both, as since beta2
	B.charLink:GetScript("OnClick")(B.charLink); settle()
	check(n:BankFollowsBags() and B:Owner() == V:Owner(), skin .. ": linked again: the bank shows your bags' choice")
	check((n.errors or 0) == 0, skin .. ": no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end
-- the gamepad's item menu, and what it offers: a live item in your own slot only
do
	local n, M, V, B, keys, settle, pad = boot({ pad = true })
	local C, S = n.Controller, n.Sections
	unlink(B, settle)
	n.ui.bankBagWindows = true; n:RefreshViews(true); settle()
	V:SetOwner(keys[1]); settle()
	local bv = rawget(n.Window.bankBagViews, 6)
	local cell
	for _, b in ipairs(bv.used or {}) do if b.rec and b.rec.itemID then cell = b end end
	check(C:MoreKind(bv, cell) == "item", "your own bank bag's window: Y opens the item's menu, as before")
	local acts = S:ControllerActions(cell.rec, cell)
	check(#acts == 1 and acts[1].text == S.SPLIT, "and it offers Split Stack for your own stack of 3")
	-- a bag's window that is a saved view (none is shown as one any more: asked directly)
	bv.IsCached = function() return true end
	check(C:MoreKind(bv, cell) == nil, "a bag's window showing saved items: no item menu from the gamepad")
	bv.IsCached = nil
	-- a saved item of another character: its slot in your own bags holds something else, or nothing
	local saved = { bag = 6, slot = 1, itemID = 4306, name = "Silk Cloth", count = 7, quality = 1, classID = 7, subclassID = 5 }
	check(#S:ControllerActions(saved, cell) == 0, "a saved item whose slot holds another item of yours: no Split Stack, Disenchant or Feed Pet")
	check(#S:ControllerActions({ bag = 6, slot = 5, itemID = 4306, name = "Silk Cloth", count = 7 }, cell) == 0, "a saved item whose slot is empty for you: none")
	local global = { bag = 6, slot = 1, itemID = 2592, name = "Wool Cloth", count = 3, global = true }
	check(#S:ControllerActions(global, cell) == 0, "a Global Inventory row: none")
	-- Destroy and Split themselves refuse an item that isn't the one in the slot (as before)
	local picked = 0
	local realPick = C_Container.PickupContainerItem
	C_Container.PickupContainerItem = function(...) picked = picked + 1; return realPick(...) end
	check(S:DestroyFromMenu(saved) == false and picked == 0, "Destroy on a saved item of another character: nothing picked up, nothing destroyed")
	check(S:SplitFromMenu(saved, 1) == false, "Split Stack on it: refused")
	C_Container.PickupContainerItem = realPick
	check(pad ~= nil and (n.errors or 0) == 0, "no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end

------------------------------------------------------------------------
-- 2. Clean Up from a bank window showing another character: refused, and its broom greyed
------------------------------------------------------------------------
do
	local n, M, V, B, keys, settle = boot()
	local sorted, sortedBank = 0, 0
	C_Container.SortBags = function() sorted = sorted + 1 end
	C_Container.SortBankBags = function() sortedBank = sortedBank + 1 end
	local function plain(s) return (tostring(s):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
	local function said(at) local t = {}; for i = at, #M.log do t[#t + 1] = plain(M.log[i]) end; return table.concat(t, " // ") end
	-- your own bank: it sorts, as before
	B:CleanUp(); settle()
	check(sorted == 1 and sortedBank == 1, "your own bank's Clean Up sorts your bags and your bank (" .. sorted .. ", " .. sortedBank .. ")")
	check(B.btnCleanBank:IsEnabled(), "its broom is live")
	M.now = M.now + n.CLEANUP_SECONDS + 1; settle()
	-- the bank on another character (linked: picked on the bank's own picker)
	pickOnBank(n, B, keys[1], settle)
	check(B:Owner() == keys[1] and B:IsCached(), "(setup) the bank on Alt1, read only")
	local at = #M.log + 1
	B:CleanUp(); settle()
	check(sorted == 1 and sortedBank == 1, "its Clean Up sorts nothing of yours")
	check(said(at):find("You can only clean up your own bank.", 1, true), "and says why (" .. said(at) .. ")")
	check(not B.btnCleanBank:IsEnabled() and B.btnCleanBank.offReason == n.View.CLEAN_BANK_OTHER, "its broom is greyed, with its reason (" .. tostring(B.btnCleanBank.offReason) .. ")")
	check(n.View.CLEAN_BANK_OTHER == "Only for your own bank. This is another character's, as saved.", "the reason's words")
	-- back to your own: live again
	B.charReset:GetScript("OnClick")(B.charReset); settle()
	check(B:Owner() == nil and B.btnCleanBank:IsEnabled(), "back on your own bank: the broom live again")
	B:CleanUp(); settle()
	check(sorted == 2, "and it sorts")
	check((n.errors or 0) == 0, "no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end

------------------------------------------------------------------------
-- 3. Travel Mode: an unlinked bank comes back to your own, as your bags do
------------------------------------------------------------------------
do
	local n, M, V, B, keys, settle = boot()
	unlink(B, settle)
	pickOnBank(n, B, keys[1], settle)
	check(B:Owner() == keys[1] and V:Owner() == nil, "(setup) unlinked, the bank on Alt1")
	n.ui.travelHold = {}
	n:Set("travelMode", true, true); n:ApplyTravel(); n:RefreshViews(true); settle()
	check(V:TravelOn(), "(setup) Travel Mode on")
	check(B:Owner() == nil and not B:IsCached(), "Travel Mode: the bank shows your own again (its picker is hidden there)")
	local recs = B:Records()
	check(#recs == 1 and recs[1].itemID == 2592, "your own bank's items")
	check((n.errors or 0) == 0, "no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end

------------------------------------------------------------------------
-- 4. Linked: a pick on the bank's picker with your bags closed doesn't stay for their next opening
------------------------------------------------------------------------
do
	local n, M, V, B, keys, settle = boot()
	check(n:BankFollowsBags(), "(setup) linked, the default")
	V:Hide(); settle()
	check(not V:IsShown() and B:IsShown(), "(setup) your bags closed, the bank open")
	pickOnBank(n, B, keys[1], settle)
	check(n.ui.owner == keys[1] and B:Owner() == keys[1], "(setup) Alt1 picked on the bank's picker")
	M.fire("BANKFRAME_CLOSED"); settle()
	if B:IsShown() then B:Hide(); settle() end
	check(n.ui.owner == nil, "the bank closed: the choice is let go of")
	n.Window:Show(); settle()
	check(V:IsShown() and V:Owner() == nil and not V:IsCached(), "your bags open on your own character")
	-- with your bags open, the bank closing leaves their choice alone (they let go of it themselves when they close)
	local n2, M2, V2, B2, keys2, settle2 = boot()
	pickOnBank(n2, B2, keys2[1], settle2)
	B2:Hide(); settle2()
	check(V2:IsShown() and V2:Owner() == keys2[1], "your bags open: the bank window closing leaves their choice as it is")
	check((n.errors or 0) + (n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. The bag finder's record lasts past a login; damaged ones are dropped or trimmed
------------------------------------------------------------------------
do
	local function load(scan)
		package.loaded.mock = nil
		local M = require("mock")
		M.sizes[0] = 16
		_G.BagSmithCharDB = { version = 1, firstSeen = {} }
		_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type" } }, whatsNewSeen = "9.9.9", bagIDScan = scan }
		local n = M.loadAddon("BagSmith")
		M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
		return n, BagSmithDB.bagIDScan
	end
	local n, got = load({ build = "70009", missed = { ["Nobody's Pouch"] = true } })
	check(type(got) == "table" and got.build == "70009" and got.missed["Nobody's Pouch"] == true, "the record is there after a load")
	local _, num = load({ build = 70009, missed = {} })
	check(type(num) == "table" and num.build == "70009", "a build saved as a number: kept, as text")
	for name, bad in pairs({ ["not a table"] = "x", ["no build"] = { missed = {} }, ["missed not a table"] = { build = "1", missed = 3 }, ["a table for a build"] = { build = {}, missed = {} } }) do
		local _, g = load(bad)
		check(g == nil, name .. ": dropped")
	end
	local many = {}
	for i = 1, 500 do many["Bag " .. i] = true end
	many[42], many["A false one"], many[("x"):rep(200)] = true, false, true
	local _, trimmed = load({ build = "1", missed = many })
	local count, odd = 0, false
	for k, v in pairs(trimmed.missed) do count = count + 1; if type(k) ~= "string" or v ~= true or #k > 80 then odd = true end end
	check(count <= 200 and not odd, "a record grown out of hand: at most 200 names, each a short name marked true (" .. count .. ")")
	check((n.errors or 0) == 0, "no errors")
end
-- a bag's saved ID is kept when the game doesn't answer for it at a save
do
	local n, M, V, B, keys, settle = boot()
	local ids = { [1] = 4245 }
	local function inv(bag) local ok, i = pcall(C_Container.ContainerIDToInventoryID, bag); return ok and i or nil end
	local real = _G.GetInventoryItemID
	_G.GetInventoryItemID = function(unit, slot) for bag, id in pairs(ids) do if inv(bag) == slot then return id end end return nil end
	M.bagNames[1] = "Small Silk Pack"; n:Scan(); settle()
	n:SaveCache()
	local mine = BagSmithDB.cache[n:CharKey()]
	check(mine.bags["1"] and mine.bags["1"].id == 4245, "(setup) a bag's ID saved while the game answers (" .. tostring(mine.bags["1"] and mine.bags["1"].id) .. ")")
	_G.GetInventoryItemID = function() return nil end   -- (the game gone quiet, as it can at logout)
	n:SaveCache(true)
	check(BagSmithDB.cache[n:CharKey()].bags["1"].id == 4245, "saved again with no answer: the ID it had is kept")
	M.bagNames[1] = "Mooncloth Bag"; n:Scan(); settle()
	n:SaveCache(true)
	check(BagSmithDB.cache[n:CharKey()].bags["1"].name == "Mooncloth Bag" and BagSmithDB.cache[n:CharKey()].bags["1"].id == nil, "another bag in that slot, and no answer: the old bag's ID is not passed on")
	_G.GetInventoryItemID = real
	check((n.errors or 0) == 0, "no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end

------------------------------------------------------------------------
-- 6. A bag swapped for another of its size: a full layout, so its name is right
------------------------------------------------------------------------
for _, view in ipairs({ "icons", "list" }) do
	package.loaded.mock = nil
	local M = require("mock")
	M.sizes[0], M.sizes[1] = 16, 6
	M.bagNames[1] = "Mooncloth Bag"
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 })
	M.put(1, 1, { id = 2592, name = "Wool Cloth", q = 1, count = 4, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 33 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = view, grp = "bag", bagBar = true } }, whatsNewSeen = "9.9.9", quickOffered = true }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	n.Window:Show(); for _ = 1, 8 do M.runTimers() end
	local V = n.Window.main
	local function headers()
		local t = {}
		for _, b in ipairs(V.used or {}) do if b.laneId and not b.rec and b:IsShown() then t[#t + 1] = tostring(b.text:GetText()) end end
		return table.concat(t, " | ")
	end
	check(headers():find("Mooncloth Bag", 1, true) ~= nil, view .. ": (setup) By Bag, a section named for the bag (" .. headers() .. ")")
	-- a count changing alone is still refilled
	local refills = V.inPlaceRefills or 0
	M.bags[1][1].count = 6; n:Scan(); for _ = 1, 8 do M.runTimers() end
	check((V.inPlaceRefills or 0) == refills + 1, view .. ": a count changed: refilled in place, as before")
	-- the bag swapped for another of the same size, its items where they were
	refills = V.inPlaceRefills or 0
	M.bagNames[1] = "Traveler's Backpack"
	n:Scan(); for _ = 1, 8 do M.runTimers() end
	check((V.inPlaceRefills or 0) == refills and V.refillWhy == "moved", view .. ": the bag swapped for another of its size: a full layout (" .. tostring(V.refillWhy) .. ")")
	check(headers():find("Traveler's Backpack", 1, true) and not headers():find("Mooncloth Bag", 1, true), view .. ": its section carries the new bag's name (" .. headers() .. ")")
	check((n.errors or 0) == 0, view .. ": no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end

------------------------------------------------------------------------
-- 7. The bank closing in combat: the game's own bank window put back when the fight ends, its place and size kept
------------------------------------------------------------------------
do
	local n, M, V, B, keys, settle = boot()
	local BF = BankFrame
	BF.scaleNow = BF.scaleNow or 1
	BF.SetScale = function(self, s) self.scaleNow = s end
	BF.GetScale = function(self) return self.scaleNow end
	local Bank = n.Bank
	-- (by design since 2.7.2-beta3, a player's report through Shweep: Blizzard's own bags were drawn at three quarters
	-- beside BagSmith's bank window, because the game lays them out by its bank window's right edge: the hidden window
	-- is parked off the screen's bottom left now, its top right corner there; it was off the bottom right)
	local function away() local p, _, rp, x = BF:GetPoint(1); return p == "TOPRIGHT" and rp == "BOTTOMLEFT" and x == -Bank.AWAY end
	-- (boot opened the bank before these were in place: closed and opened again, so the conceal saves this place and size)
	M.fire("BANKFRAME_CLOSED"); settle()
	BF:ClearAllPoints(); BF:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116); BF:SetScale(0.9)
	M.fire("BANKFRAME_OPENED"); settle()
	-- (by design since 2.7.2-beta4, Shweep on beta3: "they are still smaller at bank if you use blizz bags and open bank",
	-- and of turning the shrink off by hand, "That command worked": the hidden window is no longer shrunk, because the
	-- game places it by its own scale and its bag layout then took it for standing right of everything; its scale is
	-- never touched now. It is still see-through, mouse off, and sent off the screen, on the next frame)
	check(Bank.concealed and away() and BF.scaleNow == 0.9, "(setup) at the bank: the game's window held off the screen, at its own size")
	-- the bank closes in combat: nothing moved now, the restore owed
	M.combat = true
	M.fire("BANKFRAME_CLOSED"); settle()
	check(Bank.concealed and Bank.revealOwed == true and away() and BF.scaleNow == 0.9, "the bank closed in combat: still held, the restore waiting")
	check(B:IsShown() and (n.errors or 0) == 0, "BagSmith's own bank window, which the game protects in combat: left as it is, no refused hide")
	check(type(Bank.savedPoints) == "table" and #Bank.savedPoints > 0 and Bank.savedScale == nil and BF.scaleNow == 0.9, "its own place still remembered, its size never touched")
	-- the fight ends: put back
	M.combat = false; M.fire("PLAYER_REGEN_ENABLED"); settle()
	local p, _, _, x, y = BF:GetPoint(1)
	check(not Bank.concealed and not Bank.revealOwed and p == "TOPLEFT" and x == 16 and y == -116 and BF.scaleNow == 0.9, "the fight over: back at its place and its size (" .. tostring(x) .. ", " .. tostring(y) .. ", " .. tostring(BF.scaleNow) .. ")")
	check(not B:IsShown(), "and BagSmith's bank window closes then")
	-- closed in combat, then the bank opened again before the fight ends: still concealed, nothing owed, the first place kept
	M.fire("BANKFRAME_OPENED"); settle()
	M.combat = true
	M.fire("BANKFRAME_CLOSED"); settle()
	M.fire("BANKFRAME_OPENED"); settle()
	check(Bank.concealed and not Bank.revealOwed and BF.scaleNow == 0.9, "opened again in the same fight: concealed, no restore owed, and its own size as it was")
	M.combat = false; M.fire("PLAYER_REGEN_ENABLED"); settle()
	check(Bank.concealed and away(), "the fight over with the bank open: still held")
	check(B:IsShown(), "and BagSmith's bank window stays open: you're at the bank")
	M.fire("BANKFRAME_CLOSED"); settle()
	p, _, _, x, y = BF:GetPoint(1)
	check(not Bank.concealed and x == 16 and y == -116 and BF.scaleNow == 0.9, "closed out of combat: back at its place and size")
	check((n.errors or 0) == 0, "no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end
