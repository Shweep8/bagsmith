-- ======== 2.6.0-beta5: the bank tab's placeholder by item ID; the bag finder looks further ========
-- Shweep: "#6 should be in next beta - thought it was done at same time as other one" (Library Books went by ID in
-- beta1, the bank tab's placeholder stayed by its name), and his /run at the bank: "1 242709 [Character Bank Tab Bag
-- (DNT)]". Core/Init.lua: ns.BANK_TAB_BAG_IDS, asked first in ns:BagName; the name's (DNT) or words kept as the fallback.
-- Frames/BagBar.lua: BB.LEARN_MAX_ID 400000 (ForeverDB lists items to about 280000).

local function boot()
	package.loaded.mock = nil
	local M = require("mock")
	for b, size in pairs({ [0] = 16, [1] = 6, [6] = 10, [7] = 12, [8] = 14 }) do M.sizes[b] = size end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type" } }, whatsNewSeen = "9.9.9" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	return n, M
end

do
	local n, M = boot()
	-- the bank's bag slots: 6 the placeholder under another language's name, 7 a real bag, 8 an older placeholder by name
	local ids = { [6] = 242709, [7] = 4245, [8] = 999999 }
	M.bagNames[6], M.bagNames[7], M.bagNames[8] = "Bolsa de pesta\195\177a del banco", "Small Silk Pack", "Account Bank Tab Bag (DNT)"
	_G.GetInventoryItemID = function(_, inv) return ids[inv - 19] end
	check(n.BANK_TAB_BAG_IDS[242709] == true, "the placeholder's item ID, from the game")
	check(n:BagName(6) == "Default", "the placeholder by its ID, whatever its name says (" .. tostring(n:BagName(6)) .. ")")
	check(n:BagName(7) == "Small Silk Pack", "a real bag: its name")
	check(n:BagName(8) == "Default", "a placeholder not on the list: still by its (DNT) name")
	check(n:BagItemID(6) == nil and n:BagItemID(7) == 4245, "saved bag IDs: none for the placeholder, a real bag's own")
	_G.GetInventoryItemID = nil
	check(n:BagName(6) == "Bolsa de pesta\195\177a del banco", "a client that can't say an ID: its name, as before")
	check(n.BagBar.LEARN_MAX_ID >= 400000, "the bag finder looks as far as Forever's items go and further")
	check((n.errors or 0) == 0, "no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end

------------------------------------------------------------------------
-- 2. The game's own bank window, hidden behind BagSmith's: nothing in it takes the mouse
------------------------------------------------------------------------
-- (Shweep at the bank: "when I'm at bank and I move my cursor out into the top left area of screen I see tool tips and
-- if I click i even grab items ... this is BAD! we can't have that")
do
	local n, M = boot()
	-- the mock's frames: give these the game's mouse, wheel and scale
	local function real(f, mouse, wheel)
		f.mouseOn, f.wheelOn, f.scaleNow = mouse, wheel, 1
		f.EnableMouse = function(self, on) self.mouseOn = on and true or false end
		f.IsMouseEnabled = function(self) return self.mouseOn == true end
		f.EnableMouseWheel = function(self, on) self.wheelOn = on and true or false end
		f.IsMouseWheelEnabled = function(self) return self.wheelOn == true end
		f.SetScale = function(self, s) self.scaleNow = s end
		f.GetScale = function(self) return self.scaleNow end
		return f
	end
	local BF = real(BankFrame, true, false)
	real(BankFrame.BankPanel, false, false)
	local scroll = real(CreateFrame("Frame", nil, BankFrame.BankPanel), false, true)
	local slots = {}
	for i = 1, 3 do slots[i] = real(CreateFrame("Button", nil, scroll), true, false) end
	local buy = real(BankFrame.BankPanel.PurchaseButton, true, false)
	BF:ClearAllPoints(); BF:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)   -- (the game's place for it)
	-- (by design since 2.7.2-beta3, a player's report through Shweep: Blizzard's own bags were drawn at three quarters
	-- beside BagSmith's bank window, because the game lays them out by its bank window's right edge: the hidden window
	-- is parked off the screen's bottom left now, its top right corner there; it was off the bottom right)
	local function away() local p, _, rp, x = BF:GetPoint(1); return p == "TOPRIGHT" and rp == "BOTTOMLEFT" and x == -n.Bank.AWAY end
	local function anyMouse() for _, s in ipairs(slots) do if s.mouseOn then return true end end return buy.mouseOn end
	M.fire("BANKFRAME_OPENED"); M.runTimers(); M.runTimers()
	check(n.Bank.concealed and away(), "at the bank: the game's bank window off the screen")
	-- (by design since 2.7.2-beta4, Shweep on beta3: "they are still smaller at bank if you use blizz bags and open bank",
	-- and of turning the shrink off by hand, "That command worked": the hidden window is no longer shrunk, because the
	-- game places it by its own scale and its bag layout then took it for standing right of everything; its scale is
	-- never touched now. It is still see-through, mouse off, and sent off the screen, on the next frame)
	check(BF.scaleNow == 1 and n.Bank.TINY == nil and (BF.alpha or BF:GetAlpha()) == 0, "its size left as the game has it, and see-through")
	check(not anyMouse() and not BF.mouseOn and not scroll.wheelOn, "nothing in it takes the mouse (its slots, its buy button) or the wheel")
	-- the game's layout puts it back at its place: off the screen again a moment later
	BF:ClearAllPoints(); BF:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116); BF:SetScale(1)
	for _ = 1, 15 do M.tick() end
	check(away() and BF.scaleNow == 1, "the game put it back: off the screen again a moment later, its size untouched")
	-- a slot the game makes later, or turns back on: off on the next walk
	local late = real(CreateFrame("Button", nil, scroll), true, false)
	slots[1].mouseOn = true
	for _ = 1, 70 do M.tick() end
	check(not late.mouseOn and not slots[1].mouseOn, "a slot made later, or turned back on: the mouse off again")
	-- in combat it isn't moved (it can't be), and is once combat ends
	BF:ClearAllPoints(); BF:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116)
	M.combat = true
	for _ = 1, 15 do M.tick() end
	check(not away(), "in combat: left alone")
	M.combat = false
	for _ = 1, 15 do M.tick() end
	check(away(), "after combat: off the screen again")
	-- leaving the bank: as the game had it
	M.fire("BANKFRAME_CLOSED"); M.runTimers()
	local p, _, _, x, y = BF:GetPoint(1)
	check(not n.Bank.concealed and p == "TOPLEFT" and x == 16 and y == -116 and BF.scaleNow == 1 and BF:GetAlpha() == 1, "the bank closed: the game's window back at its place and size")
	check(slots[2].mouseOn and slots[3].mouseOn and buy.mouseOn and late.mouseOn and scroll.wheelOn and BF.mouseOn, "its parts take the mouse and the wheel again")
	check(not n.Bank.watch:GetScript("OnUpdate"), "and nothing watches it any more")
	-- BagSmith not standing in for the bank: never touched
	n.db.replaceBank = false
	M.fire("BANKFRAME_OPENED"); M.runTimers()
	check(not n.Bank.concealed and BF.scaleNow == 1 and slots[2].mouseOn, "with the game's own bank in use: left as it is")
	M.fire("BANKFRAME_CLOSED"); M.runTimers()
	check((n.errors or 0) == 0, "no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end

------------------------------------------------------------------------
-- 3. Faster after a loot: the layout kept when nothing moves, drawn as a full layout would draw it
------------------------------------------------------------------------
-- (the whole window compared piece by piece, under a spread of settings and a run of changes: the two refill sets,
-- core_2_6_0_beta5_refill_a_tests.lua and _b_tests.lua, with tests/refill.lua)
-- (Shweep: "want to get something in 2.6 - any ideas that don't degrade functionality?", then "yes add all three perf
-- ideas to beta5 - but first check that nothing it changes was a fix for something that broke before")
local ITEMS = {
	{ bag = 0, slot = 1, it = { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 } },
	{ bag = 0, slot = 2, it = { id = 2592, name = "Wool Cloth", q = 1, count = 8, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 33 } },
	{ bag = 0, slot = 3, it = { id = 858, name = "Lesser Healing Potion", q = 1, count = 4, class = 0, subclass = 1, type = "Consumable", sub = "Potion", price = 5 } },
	{ bag = 0, slot = 4, it = { id = 117, name = "Tough Jerky", q = 1, count = 10, class = 0, subclass = 5, type = "Consumable", sub = "Food & Drink", price = 6 } },
	{ bag = 1, slot = 1, it = { id = 25, name = "Worn Shortsword", q = 1, count = 1, class = 2, subclass = 7, type = "Weapon", sub = "One-Handed Swords", price = 7, equip = "INVTYPE_WEAPON" } },
}
local function bootList(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	M.sizes[0], M.sizes[1] = 16, 6
	for _, e in ipairs(ITEMS) do local c = {}; for k, v in pairs(e.it) do c[k] = v end; M.put(e.bag, e.slot, c) end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = o.skin or "modern", view = o.view or "icons", grp = "type", sort = o.sort } }, whatsNewSeen = "9.9.9" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	n.Window:Show(); for _ = 1, 6 do M.runTimers() end
	local V = n.Window.main
	local layouts = 0
	local real = n.View.Layout
	n.View.Layout = function(self, ...) if self == V then layouts = layouts + 1 end return real(self, ...) end
	return n, M, V, function() return layouts end
end
local function fs(f) return f and f.IsShown and f:IsShown() and tostring(f:GetText()) or "-" end
-- what the window shows: every row's item and count, every section's name, count and values, the gold
local function picture(n, V)
	local rows = {}
	for _, b in ipairs(V.used or {}) do
		local r = b.rec
		if b:IsShown() and r then rows[#rows + 1] = ("%s:%s:%s:%s:%s"):format(tostring(r.bag), tostring(r.slot), tostring(r.itemID), tostring(r.count), tostring(b.Count and b.Count:GetText())) end
	end
	table.sort(rows)
	local heads = {}
	for _, i in ipairs(V.headerInfos or {}) do
		local h = i.h
		heads[#heads + 1] = table.concat({ fs(h.text), fs(h.count), fs(h.sub), fs(h.vAmt), fs(h.aAmt), (h.valCoin and h.valCoin:IsShown()) and tostring(h.valCoin.v) or "-" }, "|")
	end
	table.sort(heads)
	return table.concat(rows, " ") .. " // " .. table.concat(heads, " ; ") .. " // " .. tostring(V.moneyText:GetText())
end
local function setCount(M, bag, slot, count) M.bags[bag][slot].count = count end
for _, o in ipairs({ { skin = "modern", view = "icons" }, { skin = "classic", view = "icons" }, { skin = "modern", view = "list" } }) do
	local tag = o.skin .. " " .. o.view
	local n, M, V, layouts = bootList(o)
	check(V.layoutSig ~= nil and V.headerInfos ~= nil, tag .. ": (setup) a full layout, remembered")
	-- a stack used up a little (a potion drunk): nothing moves
	local before, refills = layouts(), V.inPlaceRefills or 0
	setCount(M, 0, 3, 2); n:Scan(); M.runTimers()
	check(layouts() == before and (V.inPlaceRefills or 0) == refills + 1, tag .. ": a potion drunk: refilled in place, no full layout")
	local quick = picture(n, V)
	check(quick:find(":858:2:", 1, true) ~= nil, tag .. ": its row shows 2")
	V:Refresh(true); M.runTimers()
	check(picture(n, V) == quick, tag .. ": the same as a full layout draws it, rows, sections' values and gold (" .. quick .. ")")
	-- cloth looted onto its stack, cloth first in Recent Items (farming): nothing moves after the first
	setCount(M, 0, 1, 7); n:Scan(); M.runTimers()
	before = layouts()
	setCount(M, 0, 1, 9); n:Scan(); M.runTimers()
	check(layouts() == before, tag .. ": more cloth on the stack already first in Recent Items: refilled in place")
	quick = picture(n, V)
	V:Refresh(true); M.runTimers()
	check(picture(n, V) == quick, tag .. ": more cloth on the same stack: drawn as a full layout would")
	-- something new, something gone: a full layout, as before
	before = layouts()
	M.put(1, 2, { id = 2770, name = "Copper Ore", q = 1, count = 3, class = 7, subclass = 7, type = "Trade Goods", sub = "Metal & Stone", price = 5 })
	n:Scan(); M.runTimers()
	check(layouts() == before + 1, tag .. ": a new item: a full layout")
	before = layouts()
	M.bags[0][4] = nil; n:Scan(); M.runTimers()
	check(layouts() == before + 1, tag .. ": an item gone: a full layout")
	check((n.errors or 0) == 0, tag .. ": no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end
-- sorted by something a count can change (a column) or by time: a full layout
do
	local n, M, V, layouts = bootList({ view = "list" })
	n:SortByColumn(V.st, "c"); V:Refresh(true); M.runTimers()
	local before = layouts()
	setCount(M, 0, 3, 1); n:Scan(); M.runTimers()
	check(layouts() == before + 1, "sorted by the Qty column: a count changed means a full layout")
	local n2, M2, V2, layouts2 = bootList({ sort = "newest" })
	setCount(M2, 0, 1, 6); n2:Scan(); M2.runTimers()   -- (more: a fresh time)
	before = layouts2()
	M2.now = M2.now + 30
	setCount(M2, 0, 1, 7); n2:Scan(); M2.runTimers()
	check(layouts2() == before + 1, "sorted by Newest: a stack's new time means a full layout")
	check((n.errors or 0) + (n2.errors or 0) == 0, "no errors")
end
-- the pointer over the window: rows still hold still for what moves (1.5.0), and what doesn't move is refilled
do
	local n, M, V, layouts = bootList()
	V.frame.IsMouseOver = function() return true end
	local before = layouts()
	M.bags[0][2] = nil; n:Scan(); M.runTimers()
	check(layouts() == before and V.held, "pointer over the window, an item gone: the rows hold still (a gap), as before")
	V.frame.IsMouseOver = function() return false end
	for _ = 1, 3 do M.tick() end
	check(not V.held and layouts() == before + 1, "the pointer leaves: tidied up with a full layout, as before")
	-- under the pointer a change that moves nothing is the pointer's own refill too, held as ever (not the new one)
	V.frame.IsMouseOver = function() return true end
	local refills = V.inPlaceRefills or 0
	before = layouts()
	setCount(M, 0, 3, 3); n:Scan(); M.runTimers()
	check(V.held and layouts() == before and (V.inPlaceRefills or 0) == refills, "pointer over the window, a count changed: held as it always was, the new refill not used")
	V.frame.IsMouseOver = function() return false end
	for _ = 1, 3 do M.tick() end
	check((n.errors or 0) == 0, "no errors")
end
-- a row that isn't as the last layout left it (blanked by hand here): the next redraw is a full layout, which puts it right
do
	local n, M, V, layouts = bootList()
	local row
	for _, b in ipairs(V.used) do if b:IsShown() and b.rec and b.rec.itemID == 858 then row = b end end
	n.Buttons:Blank(row, { empty = true, bag = 0, slot = 3 })
	local before, refills = layouts(), V.inPlaceRefills or 0
	n:Scan(); M.runTimers()
	local back
	for _, b in ipairs(V.used) do if b:IsShown() and b.rec and b.rec.itemID == 858 then back = b end end
	check(back ~= nil and back.filled and layouts() == before + 1 and (V.inPlaceRefills or 0) == refills, "a row blanked since the last layout: laid out in full, its item back")
	-- and a row hidden since
	for _, b in ipairs(V.used) do if b:IsShown() and b.rec and b.rec.itemID == 117 then row = b end end
	row:Hide()
	before = layouts()
	n:Scan(); M.runTimers()
	check(row:IsShown() and layouts() == before + 1, "a row hidden since the last layout: laid out in full, shown again")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. /bs perf, honest: the reading alone, a full drawing, the refill when nothing moves, the borders settling
------------------------------------------------------------------------
do
	local n, M, V, layouts = bootList()
	local ms = 0
	_G.debugprofilestop = function() ms = ms + 1; return ms end
	local function plain(s) return (tostring(s):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
	local function said(at) local t = {}; for i = at, #M.log do t[#t + 1] = plain(M.log[i]) end; return table.concat(t, " // ") end
	local draws = 0
	local realRefresh = n.RefreshViews
	n.RefreshViews = function(...) draws = draws + 1; return realRefresh(...) end
	local at, laid = #M.log + 1, layouts()
	SlashCmdList.BAGSMITH("perf")
	local out = said(at)
	check(out:find("Reading your bags: [%d%.]+ ms %(5 items%)%."), "the reading (" .. out .. ")")
	check(layouts() - laid == 6, "timed on its own: six full layouts in all, the five drawings and the one at the end, none inside the reading (" .. (layouts() - laid) .. ")")
	check(out:find("Drawing your bags window in full: [%d%.]+ ms on average, [%d%.]+ ms at most %(5 times%)%."), "a full drawing, five times")
	check(out:find("Redrawing it when nothing moves %(a stack growing%): [%d%.]+ ms on average %(5 times%)%."), "the refill when nothing moves, five times")
	check(out:find("After any redraw, the item borders settle: [%d%.]+ ms on each of the next 4 frames%."), "and the borders settling after a redraw")
	check(draws == 1, "the windows are asked to redraw once, at the end, from what was read: not by the reading itself (" .. draws .. ")")
	n.RefreshViews = realRefresh
	-- sorted by a column: no refill in place, and it says so
	n:SortByColumn(V.st, "n"); V:Refresh(true); M.runTimers()
	at = #M.log + 1
	SlashCmdList.BAGSMITH("perf")
	-- (by design since 2.6.0-beta6: each reason has its own line; core_2_6_0_beta6_tests.lua)
	check(said(at):find("Redrawing it when nothing moves: not used while your bags are sorted by a column", 1, true), "a list sorted by a column: it says the refill isn't used there")
	_G.debugprofilestop = nil
	check((n.errors or 0) == 0, "no errors (" .. table.concat(n.errorLog or {}, " || ") .. ")")
end

------------------------------------------------------------------------
-- 5. The 2.6 What's New card
------------------------------------------------------------------------
-- (drafted for Shweep to keep, change or strike, in the voice of 2.5's: the names a player picks or presses in single
-- quotes, no dashes, the Settings paths and gold titles unquoted)
do
	local n, M = boot()
	n.version = "2.6.0"   -- (the mock's own is 0.1.0, older than every card)
	local WN = n.WhatsNew
	local card = (function() for _, x in ipairs(WN.ENTRIES) do if x.v == "2.6.0" then return x end end return { items = {} } end)()   -- (by design since 2.6.1-beta1: found by its version: 2.6.1's update is above it in the list)
	-- (by design since 2.6.0-beta6: the card in Shweep's own words, five items, /bs perf left to the changelog;
	-- core_2_6_0_beta6_tests.lua has its wording)
	check(card.v == "2.6.0" and card.heading == "BagSmith 2.6" and #card.items == 5, "the 2.6 card leads, five items")
	local items = table.concat(card.items, "\n")
	local titles = {}
	for t in items:gmatch("|cfffac775(.-):|r") do titles[#titles + 1] = t end
	-- (by design since 2.6.0-beta7: the first item's title says it is the bags themselves; core_2_6_0_beta7_tests.lua)
	check(table.concat(titles, " | ") == "See the Bags Your Alts Have Equipped | A Character Picker on Your Bank | Library Books in Any Language | A Cleaner Gamepad Highlight | Less Redrawing",
		"its titles (" .. table.concat(titles, " | ") .. ")")
	check(items:find("on the 'Bank' tab", 1, true) and items:find("'Library Books' section now holds", 1, true), "the names a player picks, in single quotes")
	check(not items:find("\226\128\148") and not items:find("\226\128\147") and not items:find("in a fight", 1, true), "no dashes, no \"in a fight\"")
	BagSmithDB.whatsNewSeen = "2.5.0"
	check(WN:Pending(), "it is waiting for someone who saw 2.5's")
	BagSmithDB.whatsNewSeen = "2.6.0"
	check(not WN:Pending(), "and not for someone who has seen it")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 6. The build
------------------------------------------------------------------------
do
	local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
	local toc = slurp("BagSmith/BagSmith.toc")
	check(toc:find("\n## Version: 2%.6%.0%-beta5\n") or toc:find("\n## Version: 2%.6%.0%-beta[6-9]") or toc:find("\n## Version: 2%.6%.0%-beta%d%d") or toc:find("\n## Version: 2%.6%.%d+\n") or toc:find("\n## Version: 2%.6%.[1-9]%d*%-beta%d+\n") or toc:find("## Version: 2%.[7-9]") or toc:find("## Version: [3-9]%."), "the version: 2.6.0-beta5 or later")   -- (by design since 2.6.1-beta1: a patch's own betas (2.6.1-beta1) are later too)
	local log = slurp("BagSmith/CHANGELOG.md")
	local sec = log:match("## 2%.6%.0\n(.-)\n## 2%.5%.3\n") or ""
	check(sec:find("Less redrawing", 1, true) and sec:find("settle its item", 1, true), "the changelog tells of less redrawing and what /bs perf times")
	check(log:find("\n## 2%.5%.3\n") and log:find("top left", 1, true), "2.5.3's section, merged in")
	local long = 0
	for line in (sec .. "\n"):gmatch("(.-)\n") do if #line > 116 then long = long + 1 end end
	check(long == 0 and not sec:find("\226\128\148", 1, true), "no line longer than 116, no dashes")
end
