-- ======== 2.0.0-beta13 (Shweep, 30 Nov) ========
-- His first look at beta12's bag sorting menus in the game:
--   * "if I set an assignment to a bag and then uncheck that - it seems to be there when I go back and look". The
--     game answers late. Asked in the game to flip a flag and read it back at once and a second later, it said (his
--     paste): "was true right after true / a second later false". beta12 drew the menu again at once from the old
--     answer and never again when the reply came, so the menu was one step behind on every click: an unticked kind
--     still looked ticked, and the click that followed put it back.
--   * "also we could use some boxes to check in those menus for this, otherwise it's not a good UX".
-- So: what is asked here counts until the game answers (or a short wait ends), the open Sorting menu is drawn again
-- when it does, and every choice in those menus has a box to tick.
-- The mock's game answers late now, as his does: what is asked waits until M.bagReply().
--
--   1. His report, click by click.
--   2. What was asked counts wherever a bag's choices are read.
--   3. Several asked before any answer; a click taken back before its answer.
--   4. A choice the game does not take comes back by itself.
--   5. Only the Sorting menu is drawn again, only while it is open, and where it was.
--   6. The backpack's own two choices.
--   7. Junk selling right after a tick.
--   8. Boxes to tick.
--   9. A client without the timer; what Set answers; the version.
local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
local function boot(skin, profile, o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	if o.stock then o.stock(M) end
	if o.before then o.before(M) end
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.0.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	return n, M, n.BagSorting
end
local function open(n, M) ToggleAllBags(); M.runTimers(); return n.Window.main end
local F = { sort = 1, equipment = 2, consumables = 4, profession = 8, junk = 16, quest = 32, sellJunk = 64, reagents = 128 }
-- the menu as words: a heading in brackets, a ticked row starred
local function menu(n)
	if not n.menuFrame or not n.menuFrame:IsShown() then return "(closed)" end
	local t = {}
	for _, it in ipairs(n.menuFrame.items) do t[#t + 1] = (it.title and ("[" .. it.text .. "]") or it.text) .. (it.checked and "*" or "") end
	return table.concat(t, " | ")
end
-- the drawn row that says this
local function row(n, text)
	for _, r in ipairs(n.menuFrame.rows) do if r:IsShown() and r.text.text == text then return r end end
end
-- is the row that says this drawn with its tick (what a player sees)
local function ticked(n, text) local r = row(n, text); return (r and r.check:IsShown()) and true or false end
-- a click on the menu's row that says this (the row itself, as a player clicks it)
local function pick(n, M, text)
	local r = row(n, text)
	if not (r and r.fn) then return false end
	r:GetScript("OnClick")(r); M.runTimers()
	return true
end
local function game(M, bag, flag) return (M.bagFlags[bag] and M.bagFlags[bag][flag]) and true or false end
local function asks(M) local t = {}; for _, a in ipairs(M.bagAsks) do t[#t + 1] = a[1] .. ":" .. a[2] .. (a[3] and "+" or "-") end; return table.concat(t, " ") end
-- the waits for an answer that are still running (the mock's timers that have not been called off)
local function waits(M, BS) local c = 0; for _, t in ipairs(M.newTimers or {}) do if t.secs == BS.WAIT and not t.cancelled then c = c + 1 end end; return c end

------------------------------------------------------------------------
-- 1. His report, click by click
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, BS = boot(skin)
	local V = open(n, M)
	local broom = V.btnClean
	-- "if I set an assignment to a bag": Equipment, on bag 1
	BS:Menu(1, broom)
	check(not ticked(n, "Equipment") and not game(M, 1, F.equipment), skin .. ": (setup) bag 1 is assigned to nothing")
	check(pick(n, M, "Equipment") and asks(M) == "1:2+", skin .. ": Equipment clicked: the game is asked to assign it (" .. asks(M) .. ")")
	check(not game(M, 1, F.equipment), skin .. ": (the game has not answered: asked now, it still says no)")
	check(ticked(n, "Equipment") and n.menuFrame:IsShown() and BS:Has(1, "equipment"), skin .. ": the menu shows the tick at once, without waiting for the answer")
	M.bagReply(); M.runTimers()
	check(game(M, 1, F.equipment) and ticked(n, "Equipment") and n.menuFrame:IsShown(), skin .. ": the answer comes: assigned, and the menu shows it")
	-- "and then uncheck that"
	check(pick(n, M, "Equipment") and asks(M) == "1:2-", skin .. ": clicked again: the game is asked to take it off (" .. asks(M) .. ")")
	check(game(M, 1, F.equipment), skin .. ": (the game has not answered: asked now, it still says yes)")
	check(not ticked(n, "Equipment") and n.menuFrame:IsShown() and not BS:Has(1, "equipment"), skin .. ": the menu shows it off at once (beta12 still showed the tick here, which invited the click that put it back)")
	M.bagReply(); M.runTimers()
	check(not game(M, 1, F.equipment) and not ticked(n, "Equipment"), skin .. ": the answer comes: off, and the menu still shows it off")
	-- "it seems to be there when I go back and look"
	n.menuFrame:Hide()
	BS:Menu(1, broom)
	check(not ticked(n, "Equipment") and menu(n):find("Equipment%*") == nil and not game(M, 1, F.equipment) and asks(M) == "", skin .. ": he goes back and looks: it is off, in the menu and in the game")
	-- and the other way round: on, away, back: on
	pick(n, M, "Equipment"); M.bagReply(); M.runTimers()
	n.menuFrame:Hide(); BS:Menu(1, broom)
	check(ticked(n, "Equipment") and game(M, 1, F.equipment), skin .. ": set again, away and back: on")
	-- what the menu shows never differs from what the game ends up with, however often it is clicked
	local agree = true
	for i = 1, 7 do
		pick(n, M, "Junk")
		local shown = ticked(n, "Junk")
		M.bagReply(); M.runTimers()
		if shown ~= game(M, 1, F.junk) or ticked(n, "Junk") ~= game(M, 1, F.junk) then agree = false end
	end
	check(agree and game(M, 1, F.junk), skin .. ": seven clicks, an answer after each: what the menu showed at each click is what the game then had")
	n.menuFrame:Hide()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 2. What was asked counts wherever a bag's choices are read
------------------------------------------------------------------------
do
	local n, M, BS = boot("modern", { bagBar = true })
	local V = open(n, M)
	local broom = V.btnClean
	local realAtlas = C_Texture.GetAtlasInfo
	C_Texture.GetAtlasInfo = function(name) return { width = 16 } end   -- (this client has the game's small pictures)
	BS:Menu(1, broom)
	pick(n, M, "Junk"); pick(n, M, "Cleanup")
	check(asks(M) == "1:16+ 1:1+" and not game(M, 1, F.junk) and not game(M, 1, F.sort), "(setup) Junk and Cleanup asked for bag 1, neither answered: " .. asks(M))
	check(BS:Waiting(1) == true and BS:Waiting(2) == false, "bag 1 is waiting for the game, bag 2 is not")
	check(BS:Has(1, "junk") and BS:Has(1, "cleanup") and not BS:Has(1, "equipment") and not BS:Has(2, "junk"), "asked of BagSmith meanwhile, they are on (and nothing else is)")
	check(table.concat((BS:Kinds(1)), ",") == "Junk" and table.concat(BS:Ignores(1), ",") == "Cleanup", "as words: Junk; Cleanup")
	check(table.concat(BS:TipLines(1), " // ") == "Assigned To: Junk // Ignore this bag: Cleanup", "as a tooltip's lines: " .. table.concat(BS:TipLines(1), " // "))
	check(BS:Atlas(1) == "bags-icon-junk", "as the bag's small picture: " .. tostring(BS:Atlas(1)))
	-- the list says so too
	n.menuFrame:Hide()
	broom:GetScript("OnClick")(broom, "RightButton"); M.runTimers()
	check(menu(n):find("Bag 1: Linen Bag  (Junk, Ignore this bag: Cleanup)", 1, true) ~= nil, "the Sorting list says it beside the bag: " .. menu(n))
	n.menuFrame:Hide()
	-- the answers come: nothing is waited for any more (on the game's report alone, before anything reads the bag
	-- again), and nothing changes for the reader
	check(waits(M, BS) == 2, "(two waits are running, one for each choice asked: " .. waits(M, BS) .. ")")
	M.bagReply(); M.runTimers()
	check(BS:Waiting(1) == false and waits(M, BS) == 0, "the answers come: nothing is waited for, and the waits are called off")
	check(game(M, 1, F.junk) and game(M, 1, F.sort) and BS:Has(1, "junk") and BS:Has(1, "cleanup"), "and what is read is the same, now the game's own word")
	-- taken off again: off at once for every reader
	BS:Set(1, "junk", false)
	check(game(M, 1, F.junk) and not BS:Has(1, "junk") and #(BS:Kinds(1)) == 0 and BS:Atlas(1) == nil and BS:TipLines(1)[1] == "Ignore this bag: Cleanup", "taken off: off at once for every reader, before the game says so")
	M.bagReply(); M.runTimers()
	check(not game(M, 1, F.junk) and not BS:Has(1, "junk") and BS:Waiting(1) == false, "and off when it has")
	C_Texture.GetAtlasInfo = realAtlas
	-- asking for what the game already has is not waited for
	M.bagFlags[2] = { [F.quest] = true }
	check(BS:Set(2, "quest", true) == true and BS:Waiting(2) == false and BS:Has(2, "quest"), "asked for what the game already has: nothing to wait for")
	M.bagReply(); M.runTimers()
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. Several asked before any answer; a click taken back before its answer
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, BS = boot(skin)
	local V = open(n, M)
	local broom = V.btnClean
	BS:Menu(1, broom)
	check(pick(n, M, "Equipment") and pick(n, M, "Junk") and pick(n, M, "Reagents") and asks(M) == "1:2+ 1:16+ 1:128+", skin .. ": three kinds clicked one after another, no answer yet: " .. asks(M))
	check(ticked(n, "Equipment") and ticked(n, "Junk") and ticked(n, "Reagents") and not ticked(n, "Consumables") and (M.bagFlags[1] == nil or next(M.bagFlags[1]) == nil), skin .. ": all three show ticked, though the game has none yet")
	-- the first answer comes alone: the other two must not fall back to unticked while theirs are on the way
	M.bagReply(nil, 1); M.runTimers()
	check(game(M, 1, F.equipment) and not game(M, 1, F.junk) and not game(M, 1, F.reagents), skin .. ": (the first answer has come, the other two have not)")
	check(ticked(n, "Equipment") and ticked(n, "Junk") and ticked(n, "Reagents") and BS:Waiting(1) == true, skin .. ": all three still show ticked: an answer for one does not untick the others")
	M.bagReply(); M.runTimers()
	check(game(M, 1, F.junk) and game(M, 1, F.reagents) and ticked(n, "Junk") and ticked(n, "Reagents") and BS:Waiting(1) == false, skin .. ": the rest come: all three are the game's")
	-- a click taken back before its answer: on, then off again at once
	check(pick(n, M, "Consumables") and ticked(n, "Consumables") and pick(n, M, "Consumables") and not ticked(n, "Consumables") and asks(M) == "1:4+ 1:4-", skin .. ": Consumables on and off again before any answer: asked for both, in order, and shown off: " .. asks(M))
	M.bagReply(nil, 1); M.runTimers()
	check(game(M, 1, F.consumables) and not ticked(n, "Consumables") and not BS:Has(1, "consumables"), skin .. ": the first answer (on) comes: still shown off, since off was asked last")
	M.bagReply(); M.runTimers()
	check(not game(M, 1, F.consumables) and not ticked(n, "Consumables") and BS:Waiting(1) == false, skin .. ": the second (off) comes: off, and settled")
	n.menuFrame:Hide()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 4. A choice the game does not take comes back by itself
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, BS = boot(skin)
	local V = open(n, M)
	local broom = V.btnClean
	check(BS.WAIT == 2, skin .. ": the wait for an answer is two seconds")
	BS:Menu(3, broom)
	local at = n.menuFrame.points[1]
	local x0, y0 = at[4], at[5]
	-- the game answers, and its answer is no
	local refreshes = 0
	local realRefresh = n.RefreshViews
	n.RefreshViews = function(...) refreshes = refreshes + 1; return realRefresh(...) end
	pick(n, M, "Consumables")
	check(ticked(n, "Consumables") and waits(M, BS) == 1, skin .. ": (setup) Consumables clicked on bag 3: shown ticked at once, one wait running")
	refreshes = 0
	M.bagReply(function() return true end); M.runTimers()
	check(not game(M, 3, F.consumables) and ticked(n, "Consumables") and BS:Waiting(3) == true and waits(M, BS) == 1, skin .. ": an answer that is not the one asked for is still waited on, for the rest of the wait")
	check(refreshes >= 1, skin .. ": (the game's report has the windows catch up)")
	refreshes = 0
	M.elapse(); M.runTimers()
	check(refreshes >= 1, skin .. ": the wait's end has the windows catch up, as well as the menu")
	n.RefreshViews = realRefresh
	check(not ticked(n, "Consumables") and n.menuFrame:IsShown() and not BS:Has(3, "consumables") and BS:Waiting(3) == false, skin .. ": the wait ends: the tick goes back by itself, and the menu is still open")
	check(n.menuFrame.points[1][4] == x0 and n.menuFrame.points[1][5] == y0 and n.menuFrame.owner == broom, skin .. ": (where it was, and still the broom's)")
	-- the game says nothing at all
	local realSet = C_Container.SetBagSlotFlag
	C_Container.SetBagSlotFlag = function() end
	pick(n, M, "Junk")
	check(ticked(n, "Junk") and BS:Waiting(3) == true, skin .. ": a game that says nothing: shown ticked while waited on")
	M.elapse(); M.runTimers()
	check(not ticked(n, "Junk") and BS:Waiting(3) == false and n.menuFrame:IsShown(), skin .. ": and unticked again when the wait ends")
	C_Container.SetBagSlotFlag = realSet
	-- once the game has answered, the wait's end draws nothing again
	pick(n, M, "Reagents"); M.bagReply(); M.runTimers()
	local drawn = n.menuFrame.items
	M.elapse(); M.runTimers()
	check(n.menuFrame.items == drawn and ticked(n, "Reagents") and game(M, 3, F.reagents), skin .. ": answered in time: the wait's end changes nothing and draws nothing again")
	-- a newer ask for the same choice starts the wait again: one wait, never three
	pick(n, M, "Quest Items")
	local first
	for _, t in ipairs(M.newTimers) do if t.secs == BS.WAIT and not t.cancelled then first = t end end
	pick(n, M, "Quest Items"); pick(n, M, "Quest Items")
	check(first ~= nil and first.cancelled == true and waits(M, BS) == 1, skin .. ": clicked three times: the first wait is called off, and one is running (" .. waits(M, BS) .. ")")
	M.bagReply(); M.runTimers()
	drawn = n.menuFrame.items
	M.elapse(); M.runTimers()
	check(game(M, 3, F.quest) and ticked(n, "Quest Items") and n.menuFrame.items == drawn and BS:Waiting(3) == false, skin .. ": clicked three times and answered: on, with no older wait left to undo it")
	n.menuFrame:Hide()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 5. Only the Sorting menu is drawn again, only while it is open, and where it was
------------------------------------------------------------------------
do
	local n, M, BS = boot("modern", nil, { stock = function(MM)
		MM.put(1, 1, { id = 7073, name = "Broken Fang", q = 0, count = 3, class = 15, subclass = 0, price = 6 }) end })
	local V = open(n, M)
	local broom = V.btnClean
	-- the menu was closed before the answer came: it stays closed
	BS:Menu(1, broom); pick(n, M, "Junk")
	n.menuFrame:Hide()
	M.bagReply(); M.runTimers()
	check(menu(n) == "(closed)" and game(M, 1, F.junk), "closed before the answer came: it is not opened again")
	M.elapse(); M.runTimers()
	check(menu(n) == "(closed)", "(nor by the wait's end)")
	-- another menu is open when the answer comes: it is left alone
	BS:Menu(1, broom); pick(n, M, "Reagents")
	n.Sections:SectionMenu("TradeGoods", V.frame); M.runTimers()
	local other = menu(n)
	check(other:find("Pin Section", 1, true) ~= nil, "(setup) a section's menu is open instead: " .. other)
	M.bagReply(); M.runTimers()
	check(menu(n) == other and game(M, 1, F.reagents), "the answer comes: the other menu is left alone")
	M.elapse(); M.runTimers()
	check(menu(n) == other, "(and by the wait's end)")
	n.menuFrame:Hide()
	-- the list is open when an answer comes: drawn again as the list, where it was
	broom:GetScript("OnClick")(broom, "RightButton"); M.runTimers()
	local at = n.menuFrame.points[1]
	local x0, y0 = at[4], at[5]
	local realCursor = GetCursorPosition
	_G.GetCursorPosition = function() return 640, 480 end
	pick(n, M, "Bag 2: Linen Bag"); pick(n, M, "Equipment"); pick(n, M, "Back")
	check(menu(n):find("^%[Sorting%]") ~= nil and menu(n):find("Bag 2: Linen Bag  (Equipment)", 1, true) ~= nil and not game(M, 2, F.equipment), "back at the list before the answer: it says Equipment beside bag 2 already")
	local drawn = n.menuFrame.items
	M.bagReply(); M.runTimers()
	check(n.menuFrame.items ~= drawn and menu(n):find("^%[Sorting%]") ~= nil and menu(n):find("Bag 2: Linen Bag  (Equipment)", 1, true) ~= nil, "the answer comes: the list is drawn again, as the list")
	check(n.menuFrame.points[1][4] == x0 and n.menuFrame.points[1][5] == y0 and #n.menuFrame.points == 1 and n.menuFrame.owner == broom, "where it was (the pointer has moved on), and still the broom's")
	-- a change made on the game's side (its own bag menu, another addon) shows in the open menu at once
	M.bagFlags[3] = { [F.sellJunk] = true }
	M.fire("BAG_SLOT_FLAGS_UPDATED", 3); M.runTimers()
	check(menu(n):find("Bag 3: Small Brown Pouch  (Ignore this bag: Sell Junk)", 1, true) ~= nil, "a change made elsewhere shows in the open list: " .. menu(n))
	check(pick(n, M, "Bag 3: Small Brown Pouch  (Ignore this bag: Sell Junk)") and ticked(n, "Sell Junk") and not ticked(n, "Cleanup"), "(setup) bag 3's menu, Sell Junk ticked")
	M.bagFlags[3] = { [F.sort] = true }
	M.fire("BAG_SLOT_FLAGS_UPDATED", 3); M.runTimers()
	check(not ticked(n, "Sell Junk") and ticked(n, "Cleanup") and menu(n):find("| Back$") ~= nil, "and in an open bag's menu, which keeps its Back")
	check(n.menuFrame.points[1][4] == x0 and n.menuFrame.points[1][5] == y0 and n.menuFrame.owner == broom, "(where it was)")
	-- an answer for another bag draws this bag's menu again too (harmless), and keeps it this bag's
	M.fire("BAG_SLOT_FLAGS_UPDATED", 1); M.runTimers()
	check(menu(n):find("^%[Bag 3: Small Brown Pouch%]") ~= nil, "an answer about another bag leaves this bag's menu this bag's")
	_G.GetCursorPosition = realCursor
	-- the bag has no choices any more when the answer comes (another character's bags are shown): the menu goes
	n.ui.owner = "Someone - Realm"
	M.fire("BAG_SLOT_FLAGS_UPDATED", 3); M.runTimers()
	check(menu(n) == "(closed)", "the bags shown are another character's by the time the answer comes: the menu goes")
	n.ui.owner = nil
	-- the windows catch up as well: a By Bag heading's menu and the bag bar read the same word
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 6. The backpack's own two choices
------------------------------------------------------------------------
do
	local n, M, BS = boot("modern")
	local V = open(n, M)
	local broom = V.btnClean
	-- a game that answers these at once (the mock's): on at once, nothing waited for
	BS:Menu(0, broom)
	check(pick(n, M, "Cleanup") and M.backpackFlags.cleanup == true and ticked(n, "Cleanup") and BS:Waiting(0) == false, "the backpack's Cleanup, answered at once: ticked, nothing waited for")
	check(pick(n, M, "Cleanup") and M.backpackFlags.cleanup == nil and not ticked(n, "Cleanup") and BS:Waiting(0) == false, "and off again")
	-- a game that answers these late too, and sends no word when it does
	local late = {}
	local realSet = C_Container.SetBackpackSellJunkDisabled
	C_Container.SetBackpackSellJunkDisabled = function(on) late[#late + 1] = on end
	check(pick(n, M, "Sell Junk") and ticked(n, "Sell Junk") and M.backpackFlags.sellJunk == nil and BS:Waiting(0) == true and BS:Has(0, "sellJunk") and BS:KeepsJunk(0), "the backpack's Sell Junk on a game that answers late: ticked at once, and junk selling goes by it")
	M.backpackFlags.sellJunk = late[1] or nil   -- (the game has it now, and says nothing)
	check(BS:Has(0, "sellJunk") and BS:Waiting(0) == false, "once the game has it, the next reader finds nothing left to wait for")
	M.elapse(); M.runTimers()
	check(ticked(n, "Sell Junk") and M.backpackFlags.sellJunk == true, "and the wait's end leaves it ticked")
	-- one it never takes
	late = {}
	check(pick(n, M, "Sell Junk") and not ticked(n, "Sell Junk") and BS:Waiting(0) == true, "(setup) asked to take it off again, the game silent")
	M.elapse(); M.runTimers()
	check(ticked(n, "Sell Junk") and BS:Waiting(0) == false and n.menuFrame:IsShown(), "the game never takes it off: the tick comes back when the wait ends")
	C_Container.SetBackpackSellJunkDisabled = realSet
	n.menuFrame:Hide()
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 7. Junk selling right after a tick
------------------------------------------------------------------------
do
	local n, M, BS = boot("modern", { autoSellJunk = true }, { stock = function(MM)
		MM.put(0, 2, { id = 4001, name = "Grey Stone", q = 0, count = 1, class = 15, subclass = 0, price = 10 })
		MM.put(1, 1, { id = 4002, name = "Broken Fang", q = 0, count = 3, class = 15, subclass = 0, price = 6 })
	end })
	local V = open(n, M)
	_G.MerchantFrame = _G.MerchantFrame or CreateFrame("Frame", "MerchantFrame", UIParent)
	MerchantFrame:Show()
	n:Scan(); M.runTimers()
	local function names(list) local t = {}; for _, r in ipairs(list) do t[#t + 1] = r.name end; table.sort(t); return table.concat(t, ",") end
	BS:Menu(1, V.btnClean)
	pick(n, M, "Sell Junk")
	local ready, _, _, kept = n.Junk:Sellables("all")
	-- (by design since 2.0.0-beta24: kept with its own reason while the game hasn't answered, "still being set to ignore
	-- Sell Junk"; it was kept as a bag that ignores Sell Junk, kept.by.bagKeeps)
	check(not game(M, 1, F.sellJunk) and names(ready) == "Grey Stone" and kept.total == 1 and kept.by.bagWaiting and kept.by.bagWaiting[1] == "Broken Fang", "Sell Junk ticked for bag 1 and a sale at once, before the game answers: its junk is kept: " .. names(ready))
	M.bagReply(); M.runTimers()
	pick(n, M, "Sell Junk")
	ready, _, _, kept = n.Junk:Sellables("all")
	-- (by design since 2.0.0-beta23, the 2.0.0-beta22 audit's BS20-01: this check endorsed the fault. A request to stop
	-- ignoring a bag sells nothing until the game's own reading says so; it said "unticked and a sale at once: its junk
	-- sells, though the game still says to keep it", Broken Fang in the sale)
	check(game(M, 1, F.sellJunk) and names(ready) == "Grey Stone" and kept.total == 1 and kept.by.bagKeeps[1] == "Broken Fang", "unticked and a sale at once: its junk stays until the game says the bag no longer ignores Sell Junk: " .. names(ready))
	M.bagReply(); M.runTimers()
	ready, _, _, kept = n.Junk:Sellables("all")
	check(not game(M, 1, F.sellJunk) and names(ready) == "Broken Fang,Grey Stone" and kept.total == 0, "the game answers (no longer ignored): now its junk sells: " .. names(ready))
	n.menuFrame:Hide()
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 8. Boxes to tick
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	-- a client whose menus have the game's own box and tick (Forever's)
	local n, M, BS = boot(skin, nil, { before = function()
		local real = C_Texture.GetAtlasInfo
		C_Texture.GetAtlasInfo = function(name) if name == "common-dropdown-ticksquare" or name == "common-dropdown-icon-checkmark-yellow" then return { width = 16 } end return real(name) end
	end })
	local V = open(n, M)
	local broom = V.btnClean
	M.bagFlags[1] = { [F.junk] = true }
	broom:GetScript("OnClick")(broom, "RightButton"); M.runTimers()
	-- the list's rows open a bag: nothing to tick there
	local anyBox = false
	for _, r in ipairs(n.menuFrame.rows) do if r:IsShown() and (r.boxed or (r.box and r.box:IsShown())) then anyBox = true end end
	check(not anyBox, skin .. ": the Sorting list has no boxes: its rows open a bag")
	check(pick(n, M, "Bag 1: Linen Bag  (Junk)"), skin .. ": (setup) bag 1's menu, from the list")
	-- every choice has a box, ticked or empty; headings and Back have none
	local boxes, wrong = 0, {}
	for _, r in ipairs(n.menuFrame.rows) do
		if r:IsShown() then
			local label = r.text.text
			local choice = r.fn ~= nil and label ~= "Back"
			if choice then
				boxes = boxes + 1
				if not (r.boxed and r.box and r.box:IsShown()) then wrong[#wrong + 1] = label .. " has no box" end
				if r.check:IsShown() ~= (label == "Junk") then wrong[#wrong + 1] = label .. " tick" end
			elseif r.boxed or (r.box and r.box:IsShown()) then wrong[#wrong + 1] = label .. " has a box" end
		end
	end
	check(boxes == 8 and #wrong == 0, skin .. ": each of the eight choices has a box, Junk's ticked and the rest empty; the headings and Back have none (" .. table.concat(wrong, "; ") .. ")")
	-- the game's own art, the box left of the words and the tick in it
	local r = row(n, "Junk")
	check(r.box.atlas == "common-dropdown-ticksquare" and r.check.atlas == "common-dropdown-icon-checkmark-yellow", skin .. ": the game's own menu box and tick: " .. tostring(r.box.atlas) .. ", " .. tostring(r.check.atlas))
	check(r.box.w == 14 and r.box.h == 14 and r.box.points[1][1] == "LEFT" and r.box.points[1][#r.box.points[1] - 1] == 4 and r.text.points[1][1] == "LEFT" and r.text.points[1][#r.text.points[1] - 1] == 22, skin .. ": the box sits left of the words, which stay where every menu's are")
	check(r.check.points[1][1] == "CENTER" and r.check.points[1][2] == r.box and r.check.w == 14, skin .. ": the tick sits in the box")
	-- a click ticks the box, and the row keeps it
	pick(n, M, "Equipment")
	check(ticked(n, "Equipment") and row(n, "Equipment").box:IsShown() and ticked(n, "Junk"), skin .. ": a click ticks its box")
	M.bagReply(); M.runTimers()
	n.menuFrame:Hide()
	-- the backpack's two, and a bag's menu opened by itself
	BS:Menu(0, broom)
	check(row(n, "Cleanup").boxed and row(n, "Sell Junk").boxed and row(n, "Cleanup").box:IsShown() and not ticked(n, "Cleanup"), skin .. ": the backpack's two choices have boxes too")
	n.menuFrame:Hide()
	-- a menu whose toggles ask for no box, drawn on the same rows, used again, is as such menus always were
	-- (by design since 2.0.0-beta14: this was a section's own menu, whose Show at Vendor and Show at Auction House
	-- were plain ticks until beta14 gave them boxes at his word; a menu made here, with plain ticks, stands for the
	-- kind of menu the check is about)
	n.ShowMenu({ { text = "Heading", title = true }, { text = "On", checked = true, onClick = function() end }, { text = "Off", checked = false, onClick = function() end },
		{ text = "An Action", onClick = function() end }, { text = "Another", checked = true, onClick = function() end }, { text = "One More", onClick = function() end },
		{ text = "And This", checked = true, onClick = function() end }, { text = "Last", onClick = function() end } }, broom)
	local leftover, tickHome = false, true
	for _, rr in ipairs(n.menuFrame.rows) do
		if rr:IsShown() then
			if rr.boxed or (rr.box and rr.box:IsShown()) then leftover = true end
			local p = rr.check.points[1]
			if not (p and p[1] == "LEFT" and p[#p - 1] == 6) then tickHome = false end
			if rr.check:IsShown() and not rr.radio and not (rr.check.texture == "Interface\\Buttons\\UI-CheckBox-Check" and rr.check.w == 12) then tickHome = false end
		end
	end
	check(not leftover and tickHome and row(n, "On").check:IsShown() and not row(n, "Off").check:IsShown(), skin .. ": a menu with plain ticks, drawn on the same rows, has no box left over and its ticks where they were")
	-- a pick-one list keeps its round marks
	n.ShowMenu({ { text = "One", radio = true, checked = true, onClick = function() end }, { text = "Two", radio = true, onClick = function() end }, { text = "Plain", checked = true, onClick = function() end } }, broom)
	local one, plainRow = row(n, "One"), row(n, "Plain")
	check(one.radio and not one.boxed and not (one.box and one.box:IsShown()) and one.check.texture == "Interface\\Buttons\\UI-RadioButton", skin .. ": a pick-one list keeps its round marks")
	check(not plainRow.boxed and plainRow.check:IsShown() and plainRow.check.texture == "Interface\\Buttons\\UI-CheckBox-Check", skin .. ": a toggle that asks for no box keeps its plain tick")
	-- a box on a pick-one row is not drawn (round marks win)
	n.ShowMenu({ { text = "Both", radio = true, box = true, checked = true, onClick = function() end } }, broom)
	check(row(n, "Both").radio and not row(n, "Both").boxed, skin .. ": (a row cannot be both)")
	n.menuFrame:Hide()
	check((n.errors or 0) == 0, skin .. ": no errors")
end
-- a client without the game's menu art: the old checkbox, a little larger since its picture has a margin
do
	local n, M, BS = boot("modern")
	local V = open(n, M)
	M.bagFlags[1] = { [F.junk] = true }
	BS:Menu(1, V.btnClean)
	local r, e = row(n, "Junk"), row(n, "Equipment")
	check(r.boxed and r.box:IsShown() and r.box.texture == "Interface\\Buttons\\UI-CheckBox-Up" and r.box.atlas == nil and r.box.w == 20 and r.box.h == 20, "a client without the game's menu art: the old checkbox: " .. tostring(r.box.texture))
	check(r.check:IsShown() and r.check.texture == "Interface\\Buttons\\UI-CheckBox-Check" and r.check.atlas == nil and r.check.w == 20 and not e.check:IsShown() and e.box:IsShown(), "and its tick, in the box; an empty box where off")
	check(r.box.points[1][#r.box.points[1] - 1] == 1, "(set a little further left, so the box it draws lines up)")
	n.menuFrame:Hide()
	check((n.errors or 0) == 0, "no errors")
	-- the game's tick without the game's box: the old pair, not one of each
	local real = C_Texture.GetAtlasInfo
	C_Texture.GetAtlasInfo = function(name) if name == "common-dropdown-icon-checkmark-yellow" then return { width = 16 } end return real(name) end
	local box, tick = n.MenuBoxArt()
	check(box == nil and tick == nil, "a client with the game's tick but not its box: the old checkbox and its own tick, not one of each")
	C_Texture.GetAtlasInfo = function(name) if name == "common-dropdown-ticksquare" then return { width = 16 } end return real(name) end
	box, tick = n.MenuBoxArt()
	check(box == "common-dropdown-ticksquare" and tick == nil, "the game's box without its tick: the box, with the old tick in it")
	-- a client that throws when asked about art, or has no such call at all
	C_Texture.GetAtlasInfo = function() error("no") end
	box, tick = n.MenuBoxArt()
	check(box == nil and tick == nil, "a client that throws when asked: the old checkbox")
	local realC = C_Texture
	_G.C_Texture = nil
	check(BS:Menu(2, V.btnClean) and row(n, "Cleanup").box.texture == "Interface\\Buttons\\UI-CheckBox-Up", "a client with no such call: the old checkbox, and the menu opens")
	_G.C_Texture = realC
	C_Texture.GetAtlasInfo = real
	n.menuFrame:Hide()
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 9. A client without the timer; what Set answers; the version
------------------------------------------------------------------------
do
	-- without the timer nothing could end a wait, so nothing is waited for: the game's word as it stands, as in beta12
	local n, M, BS = boot("modern")
	local V = open(n, M)
	local realNew = C_Timer.NewTimer
	C_Timer.NewTimer = nil
	check(BS:Set(1, "junk", true) == true and BS:Waiting(1) == false and not BS:Has(1, "junk"), "a client without the timer: asked, and nothing waited for")
	M.bagReply(); M.runTimers()
	check(BS:Has(1, "junk"), "(the game's word when it comes)")
	C_Timer.NewTimer = realNew
	-- asked for what the game already has, with nothing open to read the bag afterwards: nothing is waited for
	M.bagFlags[3] = { [F.quest] = true }
	check(BS:Set(3, "quest", true) == true and BS:Waiting(3) == false, "asked for what the game already has, with no menu and no bag bar to read it back: nothing is waited for")
	M.bagReply(); M.runTimers()
	-- the same thing asked twice before any answer: on, and settled once the answers are in
	BS:Set(3, "junk", true); BS:Set(3, "junk", true)
	check(BS:Has(3, "junk") and BS:Waiting(3) == true, "(the same thing asked twice: on, and waited for)")
	M.bagReply(); M.runTimers()
	check(game(M, 3, F.junk) and BS:Has(3, "junk") and BS:Waiting(3) == false, "and settled when its answers are in")
	-- Set answers whether the game was asked
	check(BS:Set(1, "equipment", true) == true and BS:Set(0, "equipment", true) == false and BS:Set(4, "cleanup", true) == false and BS:Set(1, "nothing", true) == false and BS:Set(5, "junk", true) == false, "Set answers whether the game was asked: not for a choice the bag does not have")
	check(BS:Waiting(0) == false and BS:Waiting(4) == false and BS:Waiting(5) == false, "(and nothing is waited for then)")
	M.bagReply(); M.runTimers()
	-- a client whose flags lack the one a choice needs: not asked
	local realFlag = Enum.BagSlotFlags.DisableAutoSort
	Enum.BagSlotFlags.DisableAutoSort = nil
	local before = #M.bagAsks
	check(BS:Set(1, "cleanup", true) == false and #M.bagAsks == before and BS:Waiting(1) == false and not BS:Has(1, "cleanup"), "a client whose flags lack Cleanup's: not asked, not waited for")
	Enum.BagSlotFlags.DisableAutoSort = realFlag
	-- a call the game throws out is not waited for either
	local realSet = C_Container.SetBagSlotFlag
	C_Container.SetBagSlotFlag = function() error("blocked") end
	check(BS:Set(2, "junk", true) == false and BS:Waiting(2) == false and not BS:Has(2, "junk"), "a call the game throws out: not asked, not waited for, not shown")
	C_Container.SetBagSlotFlag = realSet
	M.bagReply(); M.runTimers()
	-- another character's bags shown while an answer is on its way: nothing is read as set, and nothing breaks
	BS:Set(2, "reagents", true)
	n.ui.owner = "Someone - Realm"
	check(#BS:TipLines(2) == 0 and #(BS:Kinds(2)) == 0, "another character's bags shown meanwhile: nothing is said of the bag")
	n.ui.owner = nil
	M.bagReply(); M.runTimers(); M.elapse(); M.runTimers()
	check(BS:Has(2, "reagents") and BS:Waiting(2) == false, "(and the answer is taken when it comes)")
	check((n.errors or 0) == 0, "no errors")

	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("## Version: ([^\r\n]+)")
	local beta = tonumber(ver and ver:match("^2%.0%.0%-beta(%d+)$"))
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	local final = ver and (ver:match("^2%.%d+%.%d+$") or ver:match("^[3-9]%.")) and true or false
	final = final or (ver and ("\n## Version: " .. ver):find("\n## Version: 2%.0%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: 2%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: [3-9]%.")) and true or false
	check((beta and beta >= 13) or final, "the TOC is at 2.0.0-beta13 or later (the exact version is pinned in tests/run.lua)")
	local log = slurp("BagSmith/CHANGELOG.md")
	local a = log:find("## 2.0.0", 1, true)
	local b = log:find("\n## ", a + 5, true)
	local sec = log:sub(a, b)
	local entries = select(2, sec:gsub("\n%- ", ""))
	-- (by design since 2.0.0-beta14: 26. beta13's mend added none, which is what this was about; beta14 added one
	-- under Changed, menus showing what kind of choice a row is)
	-- (by design since 2.0.0-beta16: one more under New, No Tabs, and one more under Fixed, Full-Width Pinned in All: 28, thirteen new, three fixed)
	-- (by design since 2.0.0-beta17: one more under New, the restart reminder: 29 entries, fourteen new. The section also
	-- opens with a Heads up list of three lines, Shweep: "the idea is a good idea to add to our 2.0 notes", which a count
	-- of every "- " line takes in: 32 lines)
	-- (by design since 2.0.0-beta18: two more under Changed, the Sections choice All called Combined and the icon buttons for
	-- Merge Stacks and List / Icons, and a fourth Heads up line, the rename: 31 entries, fourteen changed; 35 "- " lines)
	-- (by design since 2.0.0-beta24: one more under Fixed, the pouch's retry, the beta23 re-audit's BS23-03, a fault 1.12.3
	-- had too: 36 "- " lines)
	-- (by design since 2.0.0-beta26: a fifth Heads up line, the new look of tabs with names, Shweep: "the new tabs we have for icons, I want to use that with names"; 37 "- " lines)
	-- (by design since 2.0.0-beta28: two more under New, Collapsible Tabs and Hide Tabs in Travel Mode, and two more under Changed, greyed choices saying why and Tabs Remember Their Setup: 36 entries, sixteen new, sixteen changed; 41 "- " lines)
	-- (by design since 2.0.0-beta31: three more under New, TradeSkillMaster prices, price sources from other addons (BagSmith.API 1.3) and what plugins can do on Settings > Plugins: 39 entries, nineteen new; 44 "- " lines)
	-- (by design since 2.0.0-beta35, Shweep: "including your optional suggestions": two more under New, Quick Setup's Helpers step and one window at a time)
	check(entries == 46, "the 2.0.0 changelog has the entries beta12 left, beta14's one, beta16's two, beta17's one, beta18's two, beta24's one, beta28's four, beta31's three and its five Heads up lines: a fault mended within a beta added none (" .. entries .. ")")
	check(not sec:find("\226\128\148", 1, true), "(no em dash in it)")
end
