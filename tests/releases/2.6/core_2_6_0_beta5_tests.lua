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
