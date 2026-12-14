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
	local function away() local p, _, _, x = BF:GetPoint(1); return p == "TOPLEFT" and x == n.Bank.AWAY end
	local function anyMouse() for _, s in ipairs(slots) do if s.mouseOn then return true end end return buy.mouseOn end
	M.fire("BANKFRAME_OPENED"); M.runTimers(); M.runTimers()
	check(n.Bank.concealed and away(), "at the bank: the game's bank window off the screen")
	check(BF.scaleNow == n.Bank.TINY and (BF.alpha or BF:GetAlpha()) == 0, "shrunk to almost nothing, and see-through")
	check(not anyMouse() and not BF.mouseOn and not scroll.wheelOn, "nothing in it takes the mouse (its slots, its buy button) or the wheel")
	-- the game's layout puts it back at its place: off the screen again a moment later
	BF:ClearAllPoints(); BF:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 16, -116); BF:SetScale(1)
	for _ = 1, 15 do M.tick() end
	check(away() and BF.scaleNow == n.Bank.TINY, "the game put it back: off the screen and shrunk again a moment later")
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
