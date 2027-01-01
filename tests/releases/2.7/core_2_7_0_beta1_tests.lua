-- ======== 2.7.0-beta1: Bind to Action Bar, one press again for mouse and keyboard, and 2.7's card ========
-- Shweep: "let's make this 2.7 a special holiday surprise update for gamepad users"; "there will not be a 2.6.1 it will
-- all be 2.7 now"; the name, "Bind to Action Bar", and the words (docs: the private repo's 2.7 words) are his.
--   1. The entry: Y on an item you can use, with a gamepad; first in the list; greyed in combat.
--   2. The chooser: the page the bar shows, all of it; the window's keys put away; its own strip.
--   3. A free button: the item goes on at once, by the triggers held; where it went; the bar's numbers.
--   4. Undo, and Back to Bags.
--   5. A button that holds something: nothing changes until answered.
--   6. The four the game reserves; the pages; an item already on the bar.
--   7. The guard rails: combat, the game refusing, the item gone, the window closed.
--   8. The keys as bindings too, and both looks.
--   9. One press again for mouse and keyboard (the Controller UI off).
--  10. 2.7's card, the changelog, the W at 85%, and the build.

local MEDIA = "Interface\\AddOns\\BagSmith\\Media\\"
local POTION, CLOTH, HEARTH, MANA = 13446, 2589, 6948, 13444
local FROST_NOVA, BLINK = 122, 1953
local function readAll(path) local f = assert(io.open(path, "rb")); local s = f:read("*a"); f:close(); return s end
local function has(list, t) for _, x in ipairs(list) do if x == t then return true end end return false end
-- The game's gamepad action bar, as its own UI code has it (read 15 Dec, Gethe/wow-ui-source, branch forever): a page is
-- 32 buttons, set by set (1 to 8 no trigger, 9 to 16 the left, 17 to 24 the right, 25 to 32 both); 5 to 8 are the game's
-- own and have no storage; storage numbers skip them (28 a page). The first storage number is the one Shweep's game
-- showed: page 1's last button, 32, is 208.
local FIRST = 181
local function storage(page, unit)
	if page < 1 or page > 3 or unit < 1 or unit > 32 or (unit >= 5 and unit <= 8) then return nil end
	local s = FIRST + 32 * (page - 1) + (unit - 1) - 4 * (page - 1)
	if unit >= 5 then s = s - 4 end
	return s
end
check(storage(1, 32) == 208 and storage(1, 1) == 181 and storage(1, 9) == 185 and storage(2, 1) == 209 and storage(1, 5) == nil,
	"(setup) the stand-in's numbers are the game's: page 1's last button is 208, as Shweep's game printed")

local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	if o.layout then dofile("tests/layout.lua").install(M) end
	local pad = (o.pad ~= false) and dofile("tests/controller.lua")(M, { on = true }) or dofile("tests/controller.lua")(M, { uninstall = true })
	_G.ContainerFrameCombinedBags = CreateFrame("Frame", "ContainerFrameCombinedBags", ContainerFrameContainer)
	ContainerFrameCombinedBags:Hide()
	M.screen = {}
	_G.UIErrorsFrame = { AddMessage = function(_, msg, r, g, b) M.screen[#M.screen + 1] = { msg, r, g, b } end }
	M.sizes[0] = 16
	M.put(0, 1, { id = POTION, name = "Major Healing Potion", q = 1, count = 5, stack = 5, class = 0, subclass = 1, type = "Consumable", sub = "Potion", price = 1000 })
	M.put(0, 2, { id = CLOTH, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 })
	M.put(0, 3, { id = HEARTH, name = "Hearthstone", q = 1, count = 1, stack = 1, class = 15, subclass = 0, type = "Miscellaneous", sub = "Junk", price = 0 })
	M.put(0, 4, { id = MANA, name = "Major Mana Potion", q = 1, count = 3, stack = 5, class = 0, subclass = 1, type = "Consumable", sub = "Potion", price = 1000 })
	-- the game's bar
	M.bar = { page = o.page or 1, slots = {}, calls = {}, usable = { [POTION] = true, [HEARTH] = true, [MANA] = true }, down = {} }
	local bar = M.bar
	if o.bars ~= false then
		_G.Constants = _G.Constants or {}
		Constants.GamepadActionBarConstants = { NUM_STANDARD_PAGES_PER_GAMEPAD_ACTION_BAR_PAGE_UNIT = 3 }
		_G.GamepadActionBarBindingUtil = { GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID = function(page, unit) return storage(page, unit) end }
		_G.GamepadMainActionBarFrame = { PageUnit = { GetCurrentPage = function() return bar.page end } }
	else
		_G.GamepadActionBarBindingUtil, _G.GamepadMainActionBarFrame = nil, nil
	end
	-- the hand, and a button's action: the game's own swap (what was on the button comes into the hand)
	local clear0, info0 = ClearCursor, GetCursorInfo
	_G.ClearCursor = function() bar.cursor = nil; if clear0 then return clear0() end end
	_G.GetCursorInfo = function() if bar.cursor then return bar.cursor[1], bar.cursor[2] end if info0 then return info0() end end
	C_Item.PickupItem = function(id) bar.calls[#bar.calls + 1] = "pickup item " .. id; bar.cursor = { "item", id } end
	_G.C_Spell = _G.C_Spell or {}
	C_Spell.PickupSpell = function(id) bar.calls[#bar.calls + 1] = "pickup spell " .. id; bar.cursor = { "spell", id } end
	C_Spell.GetSpellName = function(id) return ({ [FROST_NOVA] = "Frost Nova", [BLINK] = "Blink" })[id] end
	_G.PickupMacro = function(i) bar.calls[#bar.calls + 1] = "pickup macro " .. i; bar.cursor = { "macro", i } end
	_G.GetMacroInfo = function(i) return "Macro " .. i, "macro-icon" end
	_G.GetActionInfo = function(slot) local a = bar.slots[slot]; if a then return a[1], a[2], a[3] end end
	_G.GetActionTexture = function(slot) local a = bar.slots[slot]; return a and ("icon-" .. a[1] .. "-" .. tostring(a[2])) or nil end
	_G.PlaceAction = function(slot)
		bar.calls[#bar.calls + 1] = "place " .. slot
		if M.combat or bar.refuse or not bar.cursor then return end
		bar.cursor, bar.slots[slot] = bar.slots[slot], bar.cursor
	end
	_G.PickupAction = function(slot)
		bar.calls[#bar.calls + 1] = "pickup action " .. slot
		if M.combat then return end
		bar.cursor, bar.slots[slot] = bar.slots[slot], nil
	end
	C_Item.IsUsableItem = function(id) return bar.usable[id] and true or false end
	C_Item.GetItemCount = function(id)
		local n = 0
		for _, slots in pairs(M.bags) do for _, it in pairs(slots) do if it.id == id then n = n + (it.count or 1) end end end
		return n
	end
	C_Item.GetItemNameByID = function(id) for _, slots in pairs(M.bags) do for _, it in pairs(slots) do if it.id == id then return it.name end end end end
	_G.IsKeyDown = function(key) return bar.down[key] and true or false end
	_G.GetBindingKey = o.keys
	_G.GetBindingText = o.keyText
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local prof = { skin = o.skin or "modern", view = "icons", grp = "type" }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = prof }, whatsNewSeen = o.seen or "9.9.9", quickOffered = true }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	local settle = function() for _ = 1, 8 do M.runTimers() end end
	n.Window:Show(); settle()
	return n, M, n.Window.main, settle, pad
end
local function itemBtn(V, id) for _, b in ipairs(V.used or {}) do if b.rec and b.rec.itemID == id and b:IsShown() then return b end end end
local function menuRow(n, text) for _, r in ipairs(n.menuFrame and n.menuFrame.rows or {}) do if r:IsShown() and r.text and r.text:GetText() == text then return r end end end
local function menuTexts(n) local t = {}; for _, r in ipairs(n.menuFrame and n.menuFrame.rows or {}) do if r:IsShown() and r.text then t[#t + 1] = tostring(r.text:GetText()) end end return t end
-- Y on an item: BagSmith's item menu
local function openMenu(n, M, V, pad, settle, id)
	local b = itemBtn(V, id)
	pad.select(V.frame, b); n.Controller:CursorChanged()
	pad.press("PAD4"); pad.release("PAD4"); settle()
	return b
end
-- the chooser, open on an item
local function openChooser(n, M, V, pad, settle, id)
	local b = openMenu(n, M, V, pad, settle, id or POTION)
	local row = menuRow(n, "Bind to Action Bar")
	if row then row:GetScript("OnClick")(row); settle() end
	return n.BindBar, b
end
local function tap(pad, key) pad.press(key); pad.release(key) end
local function held(M, pad, key) M.bar.down[key] = true; pad.press(key) end
local function let(M, pad, key) M.bar.down[key] = nil; pad.release(key) end
local function lines(B) return table.concat(B.st and B.st.lines or {}, " | ") end
local function slotsText(M) local t = {}; for s, a in pairs(M.bar.slots) do t[#t + 1] = s .. "=" .. a[1] .. ":" .. tostring(a[2]) end table.sort(t); return table.concat(t, ",") end
local function screen(M) local t = {}; for _, m in ipairs(M.screen) do t[#t + 1] = m[1] end return table.concat(t, " // ") end

------------------------------------------------------------------------
-- 1. The entry
------------------------------------------------------------------------
do
	local n, M, V, settle, pad = boot()
	local B, C = n.BindBar, n.Controller
	check(type(B) == "table" and n.filesRead["Frames/BindBar.lua"] == true, "the new file is read, and says so for the load check")
	check(has(n.LoadCheck.FILES, "Frames/BindBar.lua"), "it is on the load check's list: a game that was running when the update came is told to restart")
	openMenu(n, M, V, pad, settle, POTION)
	local texts = menuTexts(n)
	check(n.menuFrame and n.menuFrame:IsShown() and texts[1] == "Major Healing Potion" and texts[2] == "Bind to Action Bar",
		"Y on a potion: 'Bind to Action Bar' is the first entry, right under the item's name (" .. table.concat(texts, ", ") .. ")")
	n.menuFrame:Hide(); settle()
	openMenu(n, M, V, pad, settle, CLOTH)
	check(n.menuFrame:IsShown() and not menuRow(n, "Bind to Action Bar"), "not for an item that can't be used (cloth)")
	n.menuFrame:Hide(); settle()
	local rec = itemBtn(V, POTION).rec
	check(B:Offer(rec) == true, "(setup) offered for the potion")
	check(B:Offer({ itemID = POTION, bag = 0, slot = 1, global = true }) == false, "not for a Global Inventory row")
	check(B:Offer({ itemID = POTION, bag = 5, slot = 1 }) == false and B:Offer({ itemID = POTION, bag = -1, slot = 1 }) == false, "not for an item in the bank: the words say your bags")
	n.ui.owner = "Someone-Realm"
	check(B:Offer(rec) == false, "not while another character's bags show")
	n.ui.owner = nil
	C.enabled = false
	check(B:Offer(rec) == false, "not without a gamepad")
	C.enabled = true
	local keep = GamepadActionBarBindingUtil
	_G.GamepadActionBarBindingUtil = nil
	check(B:Available() == false and B:Offer(rec) == false, "not on a client without the gamepad's bars")
	_G.GamepadActionBarBindingUtil = keep
	M.combat = true
	local e = B:MenuEntry(rec)
	check(e and e.disabled == true and e.text == "Bind to Action Bar (not in combat)" and e.onClick == nil, "in combat: greyed, and it says why")
	check(B:Open(rec) == false and B.st == nil, "and it can't be opened in combat")
	M.combat = false
end

------------------------------------------------------------------------
-- 2. The chooser
------------------------------------------------------------------------
do
	local n, M, V, settle, pad = boot()
	local C = n.Controller
	M.bar.slots[storage(1, 1)] = { "spell", 116 }
	M.bar.slots[storage(1, 13)] = { "spell", FROST_NOVA, "spell" }
	M.bar.slots[storage(1, 17)] = { "item", MANA }
	M.bar.slots[storage(2, 9)] = { "spell", BLINK }
	local before = slotsText(M)
	local B, btn = openChooser(n, M, V, pad, settle)
	local f = B.frame
	check(B.st ~= nil and f and f:IsShown() and not n.menuFrame:IsShown(), "the entry opens the chooser, and the menu goes")
	check(C.bindBar == V and C.boundView == nil, "the window's keys are put away: the chooser has the gamepad")
	check(B.st.page == 1 and B.st.mode == "pick" and B.st.itemID == POTION, "on the page the bar shows, waiting for a button")
	check(slotsText(M) == before and #M.bar.calls == 0, "opening it changes nothing on the bar")
	local L = B.st.lines
	check(L[1]:find("Major Healing Potion", 1, true) and L[1]:find("5 in your bags", 1, true), "the item and how many: " .. tostring(L[1]))
	check(L[2] == "Press the button you want it on." and L[3] == "Hold LT, RT or both for more buttons." and L[4] == "", "the two lines: " .. lines(B))
	check(f.title:GetText() == "Bind to Action Bar" and f.pageWord:GetText() == "Page", "titled, and the pages named")
	check(f.sets[1].head:GetText() == "No Triggers" and f.sets[2].head:GetText() == "Hold LT" and f.sets[3].head:GetText() == "Hold RT" and f.sets[4].head:GetText() == "Hold Both LT and RT", "the four sets' names")   -- (by design since 2.7.0-beta3: Shweep's names, "No Triggers" and "Hold Both LT and RT")
	check(f.sets[1].free:GetText() == "3 free" and f.sets[2].free:GetText() == "7 free" and f.sets[3].free:GetText() == "7 free" and f.sets[4].free:GetText() == "8 free",
		"each set says how many are free: " .. f.sets[1].free:GetText() .. ", " .. f.sets[2].free:GetText() .. ", " .. f.sets[3].free:GetText() .. ", " .. f.sets[4].free:GetText())
	check(f.sets[1].note == nil and f.key and f.key.text:GetText() == "Reserved by the game", "the reserved four: a key beside the first set, a lock and \"Reserved by the game\"")   -- (by design since 2.7.0-beta5: Shweep, "a clearly seen key in the window would be better than the words under them"; it was "The game reserves these four" under the first set)
	local s1 = f.sets[1].spots
	check(s1[1].state == "taken" and s1[2].state == "free" and s1[5].state == "reserved" and s1[6].state == "reserved" and s1[7].state == "reserved" and s1[8].state == "reserved",
		"the first set: a spell on D-pad left, the rest of the D-pad free, the four face buttons reserved")
	check(s1[5].lock:IsShown() and not s1[1].lock:IsShown() and s1[1].icon:IsShown() and not s1[2].icon:IsShown(), "a lock on a reserved one, the picture on a taken one")
	check(s1[2].key:GetText() == "Up" and s1[1].tag:GetText() == "Left" and f.sets[2].spots[6].key:GetText() == "Y", "each button wears its own name")
	check(f.sets[3].spots[1].count:GetText() == "3", "an item on the bar shows how many you have")
	check(f.pips[1].on == true and f.pips[2].holds == true and f.pips[3].holds == false and f.pips[3].on == false, "the pages: this one lit, the second holding something, the third empty")
	-- the keys
	for _, key in ipairs({ "PADDLEFT", "PADDUP", "PADDRIGHT", "PADDDOWN", "PAD1", "PAD2", "PAD3", "PAD4", "PADLSHOULDER", "PADRSHOULDER" }) do
		local b = pad.bindings[key]
		check(b and b.owner == C.bbOwner and tostring(b.name):find("^BagSmithBindBarKey"), key .. " is bound to the chooser while it is open")
	end
	check(pad.bindings.PADLTRIGGER == nil or pad.bindings.PADLTRIGGER.owner ~= C.bbOwner, "the triggers are not bound: they are read as they are held")
	-- the game hands the bags the gamepad again a little late (as a menu's closing can): the keys and the strip stay the chooser's
	C:BindKeys(V); C:ShowPrompts(V)
	check(C.boundView == nil and not V.ctlPromptsShown and pad.bindings.PADLSHOULDER and pad.bindings.PADLSHOULDER.owner == C.bbOwner,
		"the bags offered their keys and strip again while it is open: they stay the chooser's")
	local strip = pad.prompts(f.ctlStrip)
	check(#strip == 2 and has(strip, "PADLSHOULDER/PADRSHOULDER Page") and has(strip, "PAD2 Back"), "its strip while picking: Page, Back (" .. table.concat(strip, ", ") .. ")")
	check(not V.ctlPromptsShown, "the window's own strip is put away")
	-- holding a trigger lights its set
	check(f.sets[2].lit == false and f.sets[1]:GetAlpha() == 1, "(setup) nothing held: no set stands out")
	held(M, pad, "PADLTRIGGER")
	check(f.sets[2].lit == true and f.sets[2]:GetAlpha() == 1 and f.sets[1]:GetAlpha() < 1 and f.sets[3]:GetAlpha() < 1 and f.sets[4]:GetAlpha() < 1, "holding LT lights the second set and dims the others")
	check(has(pad.kept, "down PADLTRIGGER"), "the trigger's press is the chooser's: it goes no further")
	held(M, pad, "PADRTRIGGER")
	check(f.sets[4].lit == true and f.sets[2].lit == false, "both held: the fourth")
	let(M, pad, "PADLTRIGGER")
	check(f.sets[3].lit == true, "the right alone: the third")
	let(M, pad, "PADRTRIGGER")
	check(f.sets[3].lit == false and f.sets[1]:GetAlpha() == 1, "let go: none again")
	-- the triggers as the game says they are (no press came through BagSmith): seen by the look it takes
	M.bar.down.PADLTRIGGER = true
	f:GetScript("OnUpdate")(f, 0.1)
	check(f.sets[2].lit == true, "a trigger the game says is down lights its set too")
	M.bar.down.PADLTRIGGER = nil
	f:GetScript("OnUpdate")(f, 0.1)
	check(f.sets[2].lit == false, "and up again")
	-- and by its press alone, on a client whose IsKeyDown doesn't see a press BagSmith kept
	pad.press("PADRTRIGGER")
	check(f.sets[3].lit == true, "a trigger's own press lights its set, whatever the game says of the key")
	pad.release("PADRTRIGGER")
	check(f.sets[3].lit == false, "and its release puts it out")
	-- which presses are the chooser's
	local kept = #pad.kept
	pad.press("PADBACK"); pad.release("PADBACK")
	check(has(pad.kept, "down PADBACK") and B.st ~= nil and B.st.mode == "pick", "View is kept from the game while the chooser is open (the bags' own search is put away), and does nothing")
	pad.press("PADSYSTEM"); pad.release("PADSYSTEM")
	check(not has(pad.kept, "down PADSYSTEM"), "a button the chooser has no use for goes on to the game as ever")
	check(slotsText(M) == before and #M.bar.calls == 0, "none of that changed the bar")
	tap(pad, "PAD2"); settle()
	check(B.st == nil and not f:IsShown(), "B on its own: Back, the chooser closes")
	check(C.bindBar == nil and C.boundView == V and V.ctlPromptsShown, "and the bags have their keys and strip again")
	check(pad.current == btn, "with the choice still on the item")
	check(pad.bindings.PADDUP == nil or pad.bindings.PADDUP.owner ~= C.bbOwner, "the chooser's bindings are gone")
end

------------------------------------------------------------------------
-- 3. A free button: the item goes on at once
------------------------------------------------------------------------
do
	local n, M, V, settle, pad = boot()
	local C = n.Controller
	local B = openChooser(n, M, V, pad, settle)
	local f = B.frame
	-- LT held, Y pressed: the second set's sixth button
	local drawn = f.ctlStrip.refreshes
	held(M, pad, "PADLTRIGGER")
	tap(pad, "PAD4")
	let(M, pad, "PADLTRIGGER")
	check(f.ctlStrip.refreshes > drawn, "its strip is brought up to date as what the buttons do changes")
	local slot = storage(1, 14)
	check(slotsText(M) == slot .. "=item:" .. POTION, "LT + Y: the potion is on that button, and nothing else changed (" .. slotsText(M) .. ")")
	check(table.concat(M.bar.calls, ", ") == "pickup item " .. POTION .. ", place " .. slot, "by three plain calls: the item picked up by its ID and placed (" .. table.concat(M.bar.calls, ", ") .. ")")
	check(M.bar.cursor == nil, "and nothing is left in the hand")
	check(B.st and B.st.mode == "done" and f:IsShown(), "the chooser stays, saying where it went")
	check(B.st.lines[1]:find("Done.", 1, true) and B.st.lines[1]:find("Major Healing Potion", 1, true) and B.st.lines[1]:find("is on LT + Y.", 1, true), "Done. Major Healing Potion is on LT + Y. (" .. B.st.lines[1] .. ")")
	check(B.st.lines[3] == "Hold LT and press Y to use it, any time." and B.st.lines[2] == "" and B.st.lines[4] == "", "and how to use it: " .. tostring(B.st.lines[3]))
	check(f.sets[2].spots[6].mark == "new" and f.sets[2].spots[6].state == "taken" and f.sets[2].lit == true and f.sets[1]:GetAlpha() < 1, "the button is marked, its set stands out")
	check(f.sets[2].free:GetText() == "7 free", "the set counts one fewer free")
	local strip = pad.prompts(f.ctlStrip)
	check(#strip == 2 and has(strip, "PAD1 Back to Bags") and has(strip, "PAD3 Undo"), "its strip now: Back to Bags, Undo (" .. table.concat(strip, ", ") .. ")")
	-- another press of a bar button does nothing now
	local calls = #M.bar.calls
	tap(pad, "PADDUP"); tap(pad, "PAD4"); tap(pad, "PADLSHOULDER")
	check(#M.bar.calls == calls and B.st.mode == "done" and B.st.page == 1, "other buttons do nothing while it says Done")
	tap(pad, "PAD1"); settle()
	check(B.st == nil and not f:IsShown() and C.boundView == V, "A: back to the bags")
	check(slotsText(M) == slot .. "=item:" .. POTION, "and the potion stays on the bar")
end
-- each set, by the triggers held; the numbers are the game's
for _, case in ipairs({
	{ {}, "PADDDOWN", 4, "D-pad Down", "Press D-pad Down to use it, any time." },
	{ { "PADLTRIGGER" }, "PADDLEFT", 9, "LT + D-pad Left", "Hold LT and press D-pad Left to use it, any time." },
	{ { "PADRTRIGGER" }, "PAD3", 21, "RT + X", "Hold RT and press X to use it, any time." },
	{ { "PADRTRIGGER" }, "PAD2", 23, "RT + B", "Hold RT and press B to use it, any time." },
	{ { "PADLTRIGGER", "PADRTRIGGER" }, "PAD1", 32, "LT + RT + A", "Hold LT and RT and press A to use it, any time." },
}) do
	local n, M, V, settle, pad = boot()
	local B = openChooser(n, M, V, pad, settle)
	for _, t in ipairs(case[1]) do held(M, pad, t) end
	tap(pad, case[2])
	local slot = storage(1, case[3])
	check(slotsText(M) == slot .. "=item:" .. POTION, case[4] .. ": button " .. case[3] .. " of the page, the game's number " .. slot .. " (" .. slotsText(M) .. ")")
	check(B.st.mode == "done" and B.st.lines[1]:find("is on " .. case[4] .. ".", 1, true) and B.st.lines[3] == case[5], case[4] .. ": said so (" .. lines(B) .. ")")
end
check(storage(1, 32) == 208, "both triggers and A on page 1 is 208: the button Shweep's test used")

------------------------------------------------------------------------
-- 4. Undo
------------------------------------------------------------------------
do
	local n, M, V, settle, pad = boot()
	local C = n.Controller
	local B = openChooser(n, M, V, pad, settle)
	local f = B.frame
	held(M, pad, "PADLTRIGGER"); tap(pad, "PAD4"); let(M, pad, "PADLTRIGGER")
	check(B:CanUndo() == true and slotsText(M) ~= "", "(setup) placed, and it can be undone")
	tap(pad, "PAD3")
	check(slotsText(M) == "" and M.bar.cursor == nil, "X: the button is free again, nothing in the hand")
	check(B.st and B.st.mode == "pick" and f:IsShown(), "and it is ready for another button")
	check(B.st.lines[4] == "Taken back. LT + Y is free again." and B.st.lines[2] == "Press the button you want it on.", "it says so: " .. lines(B))
	check(f.sets[2].spots[6].mark == nil and f.sets[2].spots[6].state == "free" and f.sets[2].free:GetText() == "8 free", "the button reads free again")
	check(has(pad.prompts(f.ctlStrip), "PAD2 Back") and not has(pad.prompts(f.ctlStrip), "PAD3 Undo"), "the strip is the picking one again")
	check(B:CanUndo() == false, "nothing more to undo")
	local calls = #M.bar.calls
	tap(pad, "PADDUP")
	check(B.st.mode == "done" and slotsText(M) == storage(1, 2) .. "=item:" .. POTION and #M.bar.calls > calls, "and the next press places it again")
end

------------------------------------------------------------------------
-- 5. A button that holds something
------------------------------------------------------------------------
do
	local n, M, V, settle, pad = boot()
	local C = n.Controller
	local nova = storage(1, 13)
	M.bar.slots[nova] = { "spell", FROST_NOVA, "spell" }
	local B = openChooser(n, M, V, pad, settle)
	local f = B.frame
	held(M, pad, "PADLTRIGGER"); tap(pad, "PAD3"); let(M, pad, "PADLTRIGGER")
	check(B.st.mode == "ask" and slotsText(M) == nova .. "=spell:" .. FROST_NOVA and #M.bar.calls == 0, "LT + X holds Frost Nova: nothing changes, it asks")
	check(B.st.lines[1] == "LT + X has Frost Nova on it." and B.st.lines[2] == "Replace it with Major Healing Potion?"
		and B.st.lines[3] == "Frost Nova stays in your spellbook, so you can put it back any time.", "the question: " .. lines(B))
	check(f.oldIcon:IsShown() and f.arrow:IsShown() and f.icon:IsShown(), "what is there, an arrow, the item")
	check(f.sets[2].spots[5].mark == "ask" and f.sets[2].lit == true, "the button asked about is marked")
	local strip = pad.prompts(f.ctlStrip)
	check(#strip == 2 and has(strip, "PAD1 Replace") and has(strip, "PAD2 Pick Another Button"), "its strip: Replace, Pick Another Button (" .. table.concat(strip, ", ") .. ")")
	-- other buttons do nothing while it asks
	tap(pad, "PADDUP"); tap(pad, "PAD3"); tap(pad, "PADRSHOULDER")
	check(B.st.mode == "ask" and #M.bar.calls == 0 and B.st.page == 1, "other buttons do nothing while it asks")
	-- B: pick another
	tap(pad, "PAD2")
	check(B.st.mode == "pick" and f:IsShown() and slotsText(M) == nova .. "=spell:" .. FROST_NOVA and #M.bar.calls == 0, "B: back to picking, the chooser still open, nothing changed")
	check(not f.oldIcon:IsShown() and f.sets[2].spots[5].mark == nil, "the question is gone")
	-- again, and A: replace
	held(M, pad, "PADLTRIGGER"); tap(pad, "PAD3"); let(M, pad, "PADLTRIGGER")
	tap(pad, "PAD1")
	check(B.st.mode == "done" and slotsText(M) == nova .. "=item:" .. POTION and M.bar.cursor == nil, "A: the potion is on LT + X, Frost Nova off it, nothing in the hand")
	check(B.st.lines[1]:find("is on LT + X.", 1, true) and B:CanUndo() == true, "Done, and it can be undone")
	-- Undo puts the spell back
	tap(pad, "PAD3")
	check(slotsText(M) == nova .. "=spell:" .. FROST_NOVA and M.bar.cursor == nil, "X: Frost Nova is back on the button (" .. slotsText(M) .. ")")
	check(B.st.mode == "pick" and B.st.lines[4] == "Taken back. Frost Nova is on LT + X again.", "and it says so: " .. tostring(B.st.lines[4]))
	check(has(M.bar.calls, "pickup spell " .. FROST_NOVA), "by picking the spell up again")
end
-- the reassurance, by what the button holds
for _, case in ipairs({
	{ { "item", MANA }, "LT + X has Major Mana Potion on it.", "Major Mana Potion stays in your bags, so you can put it back any time.", true },
	{ { "item", 99999 }, "LT + X has something on it.", "You can put it back any time.", true },
	{ { "macro", 7 }, "LT + X has Macro 7 on it.", "Your macro is still saved, so you can put it back any time.", true },
	{ { "equipmentset", "Tank" }, "LT + X has something on it.", "You can put it back any time.", false },
}) do
	local n, M, V, settle, pad = boot()
	local slot = storage(1, 13)
	M.bar.slots[slot] = case[1]
	local B = openChooser(n, M, V, pad, settle)
	held(M, pad, "PADLTRIGGER"); tap(pad, "PAD3"); let(M, pad, "PADLTRIGGER")
	check(B.st.mode == "ask" and B.st.lines[1] == case[2] and B.st.lines[3] == case[3], case[1][1] .. ": " .. lines(B))
	tap(pad, "PAD1")
	check(B.st.mode == "done" and M.bar.slots[slot][1] == "item" and M.bar.slots[slot][2] == POTION, case[1][1] .. ": replaced")
	check(B:CanUndo() == case[4] and has(pad.prompts(B.frame.ctlStrip), "PAD3 Undo") == case[4], case[1][1] .. ": Undo is " .. (case[4] and "offered" or "not offered: BagSmith couldn't put that back"))
	if case[4] then
		tap(pad, "PAD3")
		check(M.bar.slots[slot][1] == case[1][1] and M.bar.slots[slot][2] == case[1][2], case[1][1] .. ": Undo puts it back")
	else
		local calls = #M.bar.calls
		tap(pad, "PAD3")
		check(#M.bar.calls == calls and B.st.mode == "done", case[1][1] .. ": X does nothing then")
	end
end

------------------------------------------------------------------------
-- 6. The four the game reserves; the pages; an item already on the bar
------------------------------------------------------------------------
do
	local n, M, V, settle, pad = boot()
	local C = n.Controller
	local B = openChooser(n, M, V, pad, settle)
	local f = B.frame
	for _, key in ipairs({ "PAD3", "PAD4", "PAD1" }) do
		B.st.note = nil
		tap(pad, key)
		check(B.st and B.st.mode == "pick" and slotsText(M) == "" and #M.bar.calls == 0, key .. " on its own: nothing placed")
		check(B.st.lines[4] == "The game reserves these buttons for itself. Hold LT or RT and press again.", key .. " on its own: it says why (" .. tostring(B.st.lines[4]) .. ")")
	end
	check(#M.screen == 0, "and nothing is said in the middle of the screen for that")
	-- the pages
	M.bar.slots[storage(2, 2)] = { "spell", BLINK }
	tap(pad, "PADRSHOULDER")
	check(B.st.page == 2 and f.pips[2].on == true and f.pips[1].on == false and B.st.lines[4] == "", "RB: the second page, and the note is gone")
	check(f.sets[1].spots[2].state == "taken" and f.sets[1].free:GetText() == "3 free", "showing what that page holds")
	tap(pad, "PADRSHOULDER"); tap(pad, "PADRSHOULDER")
	check(B.st.page == 1, "RB past the last page comes round to the first")
	tap(pad, "PADLSHOULDER")
	check(B.st.page == 3, "LB from the first goes to the last")
	held(M, pad, "PADRTRIGGER"); tap(pad, "PADDUP"); let(M, pad, "PADRTRIGGER")
	check(slotsText(M):find(storage(3, 18) .. "=item:" .. POTION, 1, true) and M.bar.slots[storage(1, 18)] == nil, "a press there goes on that page's button (" .. slotsText(M) .. ")")
	tap(pad, "PAD1"); settle()
end
do
	-- it opens on the page the bar shows; an item already on the bar says where
	local n, M, V, settle, pad = boot({ page = 2 })
	M.bar.slots[storage(2, 18)] = { "item", POTION }
	local before = slotsText(M)
	local B = openChooser(n, M, V, pad, settle)
	local f = B.frame
	check(B.st.page == 2 and f.pips[2].on == true, "it opens on the page the bar is showing")
	check(B.st.lines[4] == "Already on RT + D-pad Up" and f.sets[3].spots[2].mark == "here", "the potion is on this page already: it says where, and marks it (" .. tostring(B.st.lines[4]) .. ")")
	tap(pad, "PADLSHOULDER")
	check(B.st.lines[4] == "" and f.sets[3].spots[2].mark == nil, "not on the first page: nothing said there")
	tap(pad, "PADRSHOULDER")
	-- pressing the button it is already on: nothing to do, nothing to undo
	held(M, pad, "PADRTRIGGER"); tap(pad, "PADDUP"); let(M, pad, "PADRTRIGGER")
	check(B.st.mode == "done" and slotsText(M) == before and #M.bar.calls == 0, "the button it is already on: Done, with nothing touched")
	check(B:CanUndo() == false and not has(pad.prompts(f.ctlStrip), "PAD3 Undo"), "and no Undo: nothing changed")
	tap(pad, "PAD2"); settle()
	check(B.st == nil, "B closes it from Done too")
	-- a special page (the game's own, past the three): the first
	M.bar.page = 4
	B = openChooser(n, M, V, pad, settle)
	check(B.st and B.st.page == 1, "the bar on a page of the game's own: the chooser opens on the first")
	tap(pad, "PAD2"); settle()
end

------------------------------------------------------------------------
-- 7. The guard rails
------------------------------------------------------------------------
do
	-- combat starts while it is open
	local n, M, V, settle, pad = boot()
	local C = n.Controller
	local B = openChooser(n, M, V, pad, settle)
	local f = B.frame
	pad.fight(true); settle()
	check(B.st == nil and not f:IsShown() and C.bindBar == nil, "combat starts: the chooser closes")
	check(screen(M):find("Combat started, so nothing was changed. Try again once combat ends.", 1, true) and slotsText(M) == "" and #M.bar.calls == 0, "it says so, and nothing was changed (" .. screen(M) .. ")")
	pad.fight(false); settle()
end
do
	-- the game refuses the placing
	local n, M, V, settle, pad = boot()
	local B = openChooser(n, M, V, pad, settle)
	M.bar.refuse = true
	tap(pad, "PADDUP")
	check(B.st and B.st.mode == "pick" and slotsText(M) == "" and M.bar.cursor == nil, "the game doesn't take it: still picking, the button as it was, nothing in the hand")
	check(B.st.lines[4] == "The game wouldn't put it there, so nothing was changed." and screen(M):find("The game wouldn't put it there, so nothing was changed.", 1, true), "it says so, in the chooser and on the screen")
	-- refused over a button that holds something: what was there stays
	local nova = storage(1, 13)
	M.bar.slots[nova] = { "spell", FROST_NOVA }
	held(M, pad, "PADLTRIGGER"); tap(pad, "PAD3"); let(M, pad, "PADLTRIGGER"); tap(pad, "PAD1")
	check(B.st.mode == "pick" and slotsText(M) == nova .. "=spell:" .. FROST_NOVA and M.bar.cursor == nil, "refused over Frost Nova: Frost Nova stays (" .. slotsText(M) .. ")")
	M.bar.refuse = nil
	tap(pad, "PAD2"); settle()
end
do
	-- the item gone meanwhile
	local n, M, V, settle, pad = boot()
	local B = openChooser(n, M, V, pad, settle)
	M.bags[0][1] = nil
	tap(pad, "PADDUP")
	check(B.st == nil and slotsText(M) == "" and #M.bar.calls == 0, "the potion is gone from the bags: the chooser closes, nothing placed")
	check(screen(M):find("That item is no longer in your bags.", 1, true), "and says so (" .. screen(M) .. ")")
end
do
	-- the bags closed under it; the Controller UI turned off; its own Hide
	local n, M, V, settle, pad = boot()
	local C = n.Controller
	local B = openChooser(n, M, V, pad, settle)
	local f = B.frame
	n.Window:Hide(); settle()
	check(B.st == nil and not f:IsShown() and C.bindBar == nil, "the bags close: the chooser closes with them")
	n.Window:Show(); settle()
	B = openChooser(n, M, V, pad, settle)
	check(B.st ~= nil and f:IsShown(), "(setup) open again")
	f:Hide(); settle()
	check(B.st == nil and C.bindBar == nil and C.boundView == V, "hidden by anything else (Escape): closed properly, the bags have the gamepad")
	B = openChooser(n, M, V, pad, settle)
	check(B:Open(itemBtn(V, HEARTH).rec) == false and B.st.itemID == POTION, "one at a time: a second can't open over it")
	C:Disable(); settle()
	check(B.st == nil and not f:IsShown(), "the Controller UI turned off: closed")
end
do
	-- a press while the chooser is closed does nothing; the window's own Back closes it
	local n, M, V, settle, pad = boot()
	local C = n.Controller
	local B = n.BindBar
	B:Key("PADDUP", true)
	check(B.st == nil and #M.bar.calls == 0, "its key handler does nothing while it is closed")
	B = openChooser(n, M, V, pad, settle)
	check(C:Back(V) == true and B.st == nil, "the window's own Back closes it (a client whose presses reach the game first)")
	B = openChooser(n, M, V, pad, settle)
	M.bar.slots[storage(1, 2)] = { "spell", BLINK }
	tap(pad, "PADDUP")
	check(B.st.mode == "ask" and C:Back(V) == true and B.st and B.st.mode == "pick", "and from the question it goes back to picking")
	tap(pad, "PAD2"); settle()
end

------------------------------------------------------------------------
-- 8. The keys as bindings too; the player's own keys; both looks
------------------------------------------------------------------------
do
	-- a client that gives frames no gamepad presses: the same keys, through their bindings
	local n, M, V, settle, pad = boot()
	local C = n.Controller
	local B = openChooser(n, M, V, pad, settle)
	C.catcher:Hide()
	local up = pad.bindings.PADDUP
	_G[up.name]:GetScript("OnClick")(_G[up.name], "LeftButton", false)
	check(slotsText(M) == "" and B.st.mode == "pick", "a key let go, alone, places nothing")
	M.bar.down.PADRTRIGGER = true   -- (the game says the trigger is down; no press came through BagSmith)
	local b = pad.bindings.PAD4
	_G[b.name]:GetScript("OnClick")(_G[b.name], "LeftButton", true)
	check(slotsText(M) == storage(1, 22) .. "=item:" .. POTION and B.st.mode == "done", "RT + Y through the key's binding: placed (" .. slotsText(M) .. ")")
	local calls = #M.bar.calls
	_G[b.name]:GetScript("OnClick")(_G[b.name], "LeftButton", false)
	check(#M.bar.calls == calls and B.st.mode == "done", "the key let go does nothing")
	M.bar.down.PADRTRIGGER = nil
	local a = pad.bindings.PAD1
	_G[a.name]:GetScript("OnClick")(_G[a.name], "LeftButton", true); settle()
	check(B.st == nil, "A through its binding: back to the bags")
end
do
	-- the player's own keys, and the game's own names for them
	local keys = { GAMEPADLEFTMOD = "PADLSHOULDER", GAMEPADRIGHTMOD = "PADRSHOULDER", GAMEPADACTIONBUTTON1 = "PADDLEFT", GAMEPADACTIONBUTTON2 = "PADDUP",
		GAMEPADACTIONBUTTON3 = "PADDRIGHT", GAMEPADACTIONBUTTON4 = "PADDDOWN", GAMEPADACTIONBUTTON5 = "PAD3", GAMEPADACTIONBUTTON6 = "PAD4",
		GAMEPADACTIONBUTTON7 = "PAD2", GAMEPADACTIONBUTTON8 = "PAD1" }
	local names = { PADLSHOULDER = "L1", PADRSHOULDER = "R1", PAD4 = "|A:Gamepad_Shp_Triangle_32:14:14|a", PADDUP = "A Very Long Name For Up" }
	local n, M, V, settle, pad = boot({ keys = function(name) return keys[name] end, keyText = function(key) return names[key] or key end })
	local B = openChooser(n, M, V, pad, settle)
	local f = B.frame
	check(B.st.keys.L == "PADLSHOULDER" and B.st.keys.R == "PADRSHOULDER", "the triggers are whatever the player has bound for the bars")
	check(f.sets[2].head:GetText() == "Hold L1" and B.st.lines[3] == "Hold L1, R1 or both for more buttons.", "named as the game names them: " .. tostring(B.st.lines[3]))
	check(f.sets[1].spots[6] and f.sets[2].spots[6].key:GetText() == "|A:Gamepad_Shp_Triangle_32:14:14|a", "a button the game shows as a picture wears the picture")
	check(f.sets[1].spots[2].key:GetText() == "Up", "a name too long for a button falls back to a plain one")
	held(M, pad, "PADLSHOULDER"); tap(pad, "PADDLEFT"); let(M, pad, "PADLSHOULDER")
	check(slotsText(M) == storage(1, 9) .. "=item:" .. POTION and B.st.lines[1]:find("is on L1 + D-pad Left.", 1, true), "held as the player holds it: " .. tostring(B.st.lines[1]))
	tap(pad, "PAD1"); settle()
end
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, V, settle, pad = boot({ skin = skin })
	local ok, err = pcall(function()
		local B = openChooser(n, M, V, pad, settle)
		assert(B.st and B.frame:IsShown(), "not open")
		local w, h = B.frame:GetWidth(), B.frame:GetHeight()
		assert(w == B.SIZE[1] and (h == B.SIZE[2] or h == B.SIZE[2] + B.CLASSIC_TOP) and w <= 800 and h <= 480, "size " .. tostring(w) .. "x" .. tostring(h))   -- (by design since 2.7.0-beta3: the wider window, its sets nested as the game's bar; in Classic the frame's title strip on top)
		tap(pad, "PADDUP"); tap(pad, "PAD3"); tap(pad, "PAD2"); settle()
		assert(B.st == nil, "not closed")
	end)
	check(ok, "the " .. skin .. " look: it opens, places, undoes and closes (" .. tostring(err) .. ")")
end
do
	-- what the file may call: nothing of the game's own bind screen, no hook, no field written on the game's tables
	local src = readAll("BagSmith/Frames/BindBar.lua")
	local code = src:gsub("%-%-%[%[.-%]%]", ""):gsub("%-%-[^\n]*", "")
	check(not code:find("GamepadActionBarEditFrame", 1, true) and not code:find("BindItem", 1, true) and not code:find("AssignActionToGamepadStandardSlot", 1, true),
		"the chooser never opens the game's own bind screen, nor calls its helper")
	check(not code:find("hooksecurefunc", 1, true) and not code:find("HookScript", 1, true), "it hooks nothing")
	check(not code:find("GamepadMainActionBarFrame[%.%w_]*%s*=[^=]") and not code:find("GamepadActionBarBindingUtil[%.%w_]*%s*=[^=]"), "it writes nothing on the game's frame or table")
	local menu = readAll("BagSmith/Frames/SectionsUI.lua"):gsub("%-%-[^\n]*", "")
	check(not menu:find("BindItem", 1, true) and menu:find("ns.BindBar:MenuEntry(rec, owner)", 1, true), "the item menu asks the chooser for its entry, and the game's BindItem is not called")
end

------------------------------------------------------------------------
-- 9. One press again for mouse and keyboard
------------------------------------------------------------------------
-- Shweep after 2.6.1-beta3: "yes bring back one press for mouse and keyboard, the change for controller worked perfectly
-- on beta3 no issue at all". With the Controller UI off the click opens Blizzard's bags itself (the game's OpenAllBags);
-- with it on BagSmith still opens nothing itself (the two steps: tests/releases/2.6/core_2_6_1_beta2_tests.lua).
-- (2.7.3-beta1, by design) One press still, but the game opens its own bags: BagSmith's call of the game's OpenAllBags
-- left its mark on the game's bag setup, and after a bank visit the game refused protected item uses (a player's
-- report and log; Shweep's try: "I did get: false BagSmith"). A mouse click is a secure button's now, pressing the
-- game's own bag bar buttons (tests/bagbar.lua). So here: the game's open-all is never called by BagSmith, the bags
-- open by the game's ToggleBag, nothing is remembered for the session, and the stronger /reload line is gone.
local function bootBags(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	local pad = o.pad and dofile("tests/controller.lua")(M, { on = true }) or dofile("tests/controller.lua")(M, { uninstall = true })
	_G.ContainerFrameCombinedBags = CreateFrame("Frame", "ContainerFrameCombinedBags", ContainerFrameContainer)
	ContainerFrameCombinedBags:Hide()
	M.screen = {}
	_G.UIErrorsFrame = { AddMessage = function(_, msg, r, g, b) M.screen[#M.screen + 1] = { msg, r, g, b } end }
	_G.GetBindingKey = nil
	M.put(0, 1, { id = CLOTH, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type" } }, whatsNewSeen = "9.9.9", quickOffered = true }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	local settle = function() for _ = 1, 8 do M.runTimers() end end
	-- the game's own bags, each call counted (opened/closed: its functions; shows/hides: its window's own code)
	M.game = { opened = 0, closed = 0, shows = 0, hides = 0, toggled = 0 }
	local open0, close0 = OpenAllBags, CloseAllBags
	-- (2.7.3-beta1) the game's ToggleBag, which its bag bar buttons call: the backpack's shows or hides the one window
	local toggle0 = ToggleBag
	_G.ToggleBag = function(bag, ...)
		M.game.toggled = M.game.toggled + 1
		local r = toggle0(bag, ...)
		if bag == 0 and not M.game.stuck then
			if ContainerFrameCombinedBags:IsShown() then ContainerFrameCombinedBags:Hide() else ContainerFrameCombinedBags:Show() end
		end
		return r
	end
	M.game.bar = dofile("tests/bagbar.lua")(M)
	_G.ContainerFrameSettingsManager = { IsUsingCombinedBags = function() return true end }   -- (this stand-in's game shows its bags as one window)
	_G.OpenAllBags = function(...) M.game.opened = M.game.opened + 1; local r = open0(...); if not M.game.stuck then ContainerFrameCombinedBags:Show() end; return r end
	_G.CloseAllBags = function(...) M.game.closed = M.game.closed + 1; local r = close0(...); ContainerFrameCombinedBags:Hide(); return r end
	ContainerFrameCombinedBags:SetScript("OnShow", function() M.game.shows = M.game.shows + 1 end)
	ContainerFrameCombinedBags:SetScript("OnHide", function() M.game.hides = M.game.hides + 1 end)
	M.faithfulVisibility = true
	UIParent:Show(); ContainerFrameContainer:Show()
	return n, M, n.Window.main, settle, pad
end
local function bagKey(M) M.blizOpen = ContainerFrameCombinedBags:IsShown(); ToggleAllBags() end
-- (2.7.3-beta1) a click of the mouse, as the game routes it (the secure button over the Blizzard's Bags button, where there is one)
local function click(b) require("mock").game.bar.mouseClick(b) end
local function said(M, from) local t = {}; for i = from, #M.log do t[#t + 1] = tostring(M.log[i]) end return table.concat(t, " // ") end
local function counts(M) return ("%d/%d/%d/%d"):format(M.game.opened, M.game.closed, M.game.shows, M.game.hides) end
do
	local n, M, V, settle = bootBags()
	local H, CB = n.Hooks, ContainerFrameCombinedBags
	n.Window:Show(); settle()
	check(n.Window:IsShown() and not CB:IsVisible() and counts(M) == "0/0/0/0", "(setup) BagSmith's bags open, none of Blizzard's")
	local at = #M.log + 1
	click(V.btnBlizzard)
	check(CB:IsVisible() and not n.Window:IsShown() and H.visiting == true, "the click: Blizzard's bags are open, BagSmith's shut, in that one press")
	check(counts(M) == "0/0/1/0" and M.game.toggled == 2 and table.concat(M.game.bar.clicks, ",") == "MainMenuBarBackpackButton,CharacterReagentBag0Slot", "(2.7.3-beta1) by the game's own bag bar buttons, each pressed once; BagSmith calls the game's OpenAllBags no more (" .. counts(M) .. ", " .. M.game.toggled .. ")")
	check(CB:GetParent() ~= H.parked, "its window in its own place")
	settle()
	check(CB:IsVisible() and H.visiting == true and #M.screen == 0 and not said(M, at):find("standing aside", 1, true), "frames later: still open, and nothing was said (there is no second step to explain)")
	check(H.openedThem == nil, "(2.7.3-beta1) and there is nothing to remember for the session: the game opened them itself")
	bagKey(M); settle()
	check(not CB:IsVisible() and H.visiting == false and not n.Window:IsShown() and CB:GetParent() == H.parked, "the bag key closes them: the visit is over, and that press doesn't open BagSmith")
	bagKey(M); settle()
	check(n.Window:IsShown() and not CB:IsVisible(), "the next press of the bag key opens BagSmith's bags, as ever")
	-- a second time (the game counts its own bags open, unseen, since the bag key opened BagSmith's)
	local toggled, opened = M.game.toggled, M.game.opened   -- (opened: the bag key's own open-all, the game's, is counted too)
	click(V.btnBlizzard); settle()
	check(CB:IsVisible() and not n.Window:IsShown() and M.game.toggled == toggled + 2 and M.game.opened == opened, "a second time: the same, by the game's bag buttons again and no open-all of BagSmith's")
	n.Window:Show(); settle()
	check(n.Window:IsShown() and CB:IsVisible() and H.visiting == true, "BagSmith's bags opened beside them: both stay, BagSmith never closes Blizzard's")
	bagKey(M); settle()
	check(not CB:IsVisible() and H.visiting == false, "(closed by the player: over)")
	-- in combat: refused, nothing called
	local before = counts(M)
	M.combat = true
	local at2 = #M.log + 1
	click(V.btnBlizzard); settle()
	check(counts(M) == before and H.visiting == false and said(M, at2):find("BagSmith can't step aside in combat. Try again once combat ends.", 1, true) ~= nil, "in combat: refused with its words, nothing called")
	M.combat = false; M.fire("PLAYER_REGEN_ENABLED"); settle()
	check((n.errors or 0) == 0, "no errors")
end
do
	-- the game brings nothing onto the screen (it counts one of its bags open): the two steps, said
	local n, M, V, settle = bootBags()
	local H, CB = n.Hooks, ContainerFrameCombinedBags
	n.Window:Show(); settle()
	M.game.stuck = true
	local at = #M.log + 1
	click(V.btnBlizzard)
	check(H.visiting == true and not n.Window:IsShown() and not CB:IsVisible() and #M.screen == 0, "(setup) the click's own opening brought nothing onto the screen")
	settle()
	check(said(M, at):find("BagSmith is standing aside. Press your bag key (B) and Blizzard's bags will open. BagSmith is back when you close them.", 1, true) ~= nil
		and #M.screen == 1 and M.screen[1][1] == "Press your bag key (B) for Blizzard's bags", "a frame later it says the next press is the player's, in chat and across the screen")
	check(H.visiting == true, "still standing aside, not given up")
	M.game.stuck = nil
	bagKey(M); settle()
	check(CB:IsVisible() and H.visiting == true, "and the bag key opens them")
	bagKey(M); settle()
	check(H.visiting == false, "(over)")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- (2.7.3-beta1, by design) the Controller UI turned on later in a session where a click opened them: 2.7.0 said a
	-- stronger /reload line then, for the marks its own call had left. The call is gone, and the line with it: turning
	-- the Controller UI on says what it has always said, once.
	local n, M, V, settle = bootBags()
	local H, C = n.Hooks, n.Controller
	check(H.VISIT_RELOAD == nil and H.ControllerTurnedOn == nil, "the stronger /reload line and its asking are gone")
	local MILD = n.Buttons.RELOAD_NOTE   -- (2.5.0-beta9: what turning it on mid-session has said since then)
	n.Window:Show(); settle()
	click(V.btnBlizzard); settle(); bagKey(M); settle()
	local at = #M.log + 1
	C:Enable(); settle()
	check(said(M, at):find(MILD, 1, true) ~= nil and not said(M, at):find("after BagSmith opened Blizzard's bags", 1, true), "turned on after a click opened them: only the line it has always said")
	C:Disable(); settle()
	at = #M.log + 1
	C:Enable(); settle()
	check(not said(M, at):find("/reload", 1, true), "once: not again")
	C:Disable(); settle()
	-- with no such click before: the same line
	local n2, M2 = bootBags()
	local at2 = #M2.log + 1
	n2.Controller:Enable(); settle()
	check(said(M2, at2):find(MILD, 1, true) ~= nil, "turned on with no such click before: the same line")
	n2.Controller:Disable()
end
do
	-- the Controller UI on: BagSmith opens nothing itself (a mouse click is the two steps; A is the gamepad's one press)
	local n, M, V, settle, pad = bootBags({ pad = true })
	local H, CB = n.Hooks, ContainerFrameCombinedBags
	n.Window:Show(); settle()
	local at = #M.log + 1
	click(V.btnBlizzard); settle()
	check(counts(M) == "0/0/0/0" and H.visiting == true and not n.Window:IsShown() and not CB:IsVisible(), "the Controller UI on: the click calls nothing of the game's (" .. counts(M) .. ")")
	check(said(M, at):find("BagSmith is standing aside.", 1, true) ~= nil and #M.screen == 1 and H.openedThem == nil, "it says the next press is the player's, and has nothing to remember")
	bagKey(M); settle(); bagKey(M); settle()
	check(H.visiting == false, "(over)")
	check(n.View.BlizzardTip() == n.View.BLIZZARD_BAGS_SUB, "and the mouse's tip there is the two steps")
	check((n.errors or 0) == 0, "no errors")
end
do
	local n, M, V, settle = bootBags()
	check(n.View.BlizzardTip() == "Opens Blizzard's bags. BagSmith is back when you close them." and V.btnBlizzard.tipSub() == n.View.BlizzardTip(), "the tip, for everyone: Opens Blizzard's bags. BagSmith is back when you close them.")
end

------------------------------------------------------------------------
-- 10. 2.7's card, the changelog, the W, and the build
------------------------------------------------------------------------
do
	local n = bootBags()
	local WN = n.WhatsNew
	local e = (function(W) for _, x in ipairs(W.ENTRIES) do if x.v == "2.7.0" then return x end end return { items = {} } end)(WN)   -- (by design since 2.7.2-beta3, Shweep: "let's have a card now for this in what's new w/ everything in this patch": 2.7.2's card is the first entry now, an update under 2.7's tab; 2.7's own is found by its version)
	check(e.v == "2.7.0" and e.heading == "A Holiday Gift - One More Update", "the card's heading is Shweep's: A Holiday Gift - One More Update")
	check(e.opens == nil, "a new release, opening by itself as each does: it carries no update's own flag")
	for _, x in ipairs(WN.ENTRIES) do check(x.v ~= "2.6.1", "no 2.6.1 card: " .. x.v) end
	check(WN.ENTRIES[6].v == "2.6.0" and WN.ENTRIES[5] == e, "2.6's card follows")   -- (by design since 2.7.4-beta1: three places down)   -- (by design since 2.7.3-beta2: two places down, under the updates' cards)   -- (by design since 2.7.2-beta3: one place down, under the update's card)   -- (by design since 2.7.5: four places down)
	check(e.art.file == MEDIA .. "ui-blizzard-bags-large.tga" and e.art.caption == "The new 'Blizzard's Bags' button, at the top right of your bags beside 'Global Inventory'.", "the button's picture, and where it is")
	check(#e.items == 6
		and e.items[1] == "|cfffac775Bind to Action Bar:|r with a gamepad, press Y on something you can use and pick 'Bind to Action Bar'. Press the button you want it on, and it's there."
		and e.items[2] == "|cfffac775See Before You Choose:|r the chooser shows your whole bar, so free buttons are easy to find. It asks before replacing anything, and X takes back the last change."
		and e.items[3] == "|cfffac775A Button for Blizzard's Bags:|r for the few other things only Blizzard's bags can do, click the new button at the top right of your bags and Blizzard's own bags open this once. Close them and BagSmith is back, with 'Open with the Bag Keybind' left just as you set it. To hide the button, turn on 'Hide the Blizzard's Bags Button' in Settings > General.",
		"its first three items, word for word, the third ending with how to hide the button")   -- (by design since 2.7.0-beta8: Shweep, "yes can fold 4 into 3" and "keep the new ones": hiding the button is the button's own last sentence, and three items follow it; six in all)
	check(e.note == "Why a button for Blizzard's bags? Blizzard blocks addons from starting certain actions, so there are still a few things BagSmith's bags can't do for you. The button is there for those times. And since Blizzard was blocking us from using their Bind to Action Bar UI, we just shrugged and built our own. Think of this update as a holiday gift for everyone who plays with a gamepad, and the 'real' final update before the holiday break. Happy holidays!",
		"the note, word for word, with Shweep's ending")
	check(e.remind.before == "2.6.0" and e.remind.text == "|cfffac775New to 2.6?|r Click the 2.6 tab above for everything else that's new, like seeing the bags your alts have equipped.", "the pointer to 2.6's card, for someone coming from before it")
	local all = e.heading .. " " .. table.concat(e.items, " ") .. " " .. e.note .. " " .. e.art.caption
	check(not all:find("\226\128\148", 1, true) and not all:find("\226\128\147", 1, true) and not all:find("add%-on") and not all:find("in a fight", 1, true) and not all:find("Gamepad", 1, true),
		"no long dashes, and the words players know")
	-- the chooser's words, as settled
	local W = n.BindBar.WORDS
	check(W.ENTRY == "Bind to Action Bar" and W.TITLE == "Bind to Action Bar" and W.KEY_LOCK == "Reserved by the game" and W.RESERVED == nil
		and W.RESERVED_PRESS == "The game reserves these buttons for itself. Hold %s or %s and press again." and W.PICK_ANOTHER == "Pick Another Button"
		and W.TO_BAGS == "Back to Bags" and W.UNDO == "Undo" and W.REPLACE == "Replace" and W.COMBAT == "Combat started, so nothing was changed. Try again once combat ends."
		and W.GONE == "That item is no longer in your bags." and W.REFUSED == "The game wouldn't put it there, so nothing was changed.", "the chooser's words are the ones Shweep settled")
	local words = {}
	for _, v in pairs(W) do words[#words + 1] = tostring(v) end
	local allW = table.concat(words, " ")
	check(not allW:find("\226\128\148", 1, true) and not allW:find("add%-on") and not allW:find("in a fight", 1, true) and not allW:find("Gamepad", 1, true) and not allW:find("controller", 1, true), "and in the words players know")
end
do
	local log = readAll("BagSmith/CHANGELOG.md")
	local sec = log:sub((log:sub(1, 9) == "## 2.7.0\n" and 1) or ((log:find("\n## 2.7.0\n", 1, true) or 0) + 1), (log:find("\n## 2.6.0\n", 1, true)))   -- (by design since 2.7.1-beta2: 2.7.0's own section, from its heading; a patch's section now sits above it with headings and words of its own)
	local flat = sec:gsub("\n  ", " ")
	check((log:sub(1, 9) == "## 2.7.0\n" or log:find("\n## 2.7.0\n", 1, true) ~= nil) and not log:find("## 2.6.1", 1, true), "the changelog opens with 2.7.0, and has no 2.6.1")   -- (by design since 2.7.1-beta1: a later patch's beta counts as later, and a patch's section sits above 2.7.0's in the changelog)
	check(flat:find("\nNew:\n- With a gamepad, put anything you can use on your action bar without leaving BagSmith: press Y on it and pick 'Bind to Action Bar', then press the button you want it on. You see your whole bar while you choose, it asks before replacing anything, and X takes back the last change. It can't be used in combat.\n", 1, true) ~= nil,
		"New: Bind to Action Bar, in Shweep's words")
	check(flat:find("\n- A button for Blizzard's bags, at the top right of your bags beside 'Global Inventory'. Click it and Blizzard's own bags open this once, for the few things only they can do. Close them and BagSmith is back, and 'Open with the Bag Keybind' stays just as you set it. It can't be used in combat. To hide the button, turn on 'Hide the Blizzard's Bags Button' in Settings > General.\n", 1, true) ~= nil,
		"and the Blizzard's Bags button, one press")
	for line in sec:gmatch("[^\n]+") do if #line > 116 then check(false, "a changelog line too long: " .. line) end end
	check(not sec:find("\226\128\148", 1, true) and not sec:find("add%-on") and not sec:find("in a fight", 1, true) and not sec:find("Gamepad", 1, true), "in the words players know")
	-- the W a shade darker again: 85%, the infinity at full
	local function levels(path)
		local d = readAll(path)
		local w, h = d:byte(13) + d:byte(14) * 256, d:byte(15) + d:byte(16) * 256
		local i, n, seen, grey, lo, hi = 19, 0, {}, true, 255, 0
		while n < w * h do
			local head = d:byte(i); i = i + 1
			local count = head % 128 + 1
			local packets = head >= 128 and 1 or count
			for _ = 1, packets do
				local b, g, r, a = d:byte(i, i + 3); i = i + 4
				if a == 255 then seen[r] = true; lo, hi = math.min(lo, r), math.max(hi, r) end
				if a > 0 and (r ~= g or g ~= b) then grey = false end
			end
			n = n + count
		end
		return seen, grey, lo, hi, w, h
	end
	for file, size in pairs({ ["ui-blizzard-bags.tga"] = 32, ["ui-blizzard-bags-large.tga"] = 64 }) do
		local seen, grey, lo, hi, w, h = levels("BagSmith/Media/" .. file)
		check(w == size and h == size and grey and seen[217] and seen[255] and lo == 217 and hi == 255 and not seen[242],
			file .. ": " .. size .. " px, the W at 85% (217), the infinity at full (255) (" .. lo .. " to " .. hi .. ")")
	end
	local toc = readAll("BagSmith/BagSmith.toc")
	check(toc:find("\n## Version: 2%.7%.0%-beta[1-9]") or toc:find("\n## Version: 2%.7%.%d+\n") or toc:find("\n## Version: 2%.7%.[1-9]%d*%-beta%d+\n") or toc:find("## Version: 2%.[8-9]") or toc:find("## Version: [3-9]%."), "the version: 2.7.0-beta1 or later")   -- (by design since 2.7.1-beta1: a later patch's beta counts as later, and a patch's section sits above 2.7.0's in the changelog)
	check(toc:find("\nCore\\Controller.lua\nFrames\\BindBar.lua\n", 1, true) ~= nil, "the new file is listed, after the gamepad's own")
	check(readAll("BagSmith/Frames/BindBar.lua"):find('ns.filesRead["Frames/BindBar.lua"] = true', 1, true) ~= nil, "and marks itself read")
end
