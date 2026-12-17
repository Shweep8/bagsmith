-- ======== 2.7.0-beta3: the chooser as the game's own bar: nested, round and square, the corner spots, the keyboard's frame ========
-- Shweep, on the mock and the notes before his first test of 2.7 (16 Dec):
--   "for the boxes can we change it to No Triggers | Hold Both LT and RT / Hold LT | Hold RT";
--   with a picture of the game's own gamepad bar, "some should be circles and some shouldbe squares based on position";
--   "how difficult would it be to stack the boxes one on top one on bottom and two side by side in middle to mimic the
--   real layout?"; "can it be a wider window and the buttons be more nested with each other like the real UI?";
--   "also could have small boxes in the two bottm corners for the LB + LT and RB + RT"; "maybe a pawprint then for the
--   graphic inside the left one?"; of claw marks for the right one and a list mark for classes without a pet, "yes I
--   like that!"; and "use the same frames for this per style as we use for the keyboard".
--   1. The four boxes: nested as the game's bar, and what each is called.
--   2. Square and round: the D-pad's buttons and the face buttons, in every box; their marks.
--   3. The two corner spots: the game's own, shown only while the game shows them; a pawprint, claw marks, a list mark.
--   4. The window's frame in each look, as the keyboard's.
--   5. The build.

local POTION, FROST_NOVA = 13446, 122
local FIRST = 181
local function storage(page, unit)
	if page < 1 or page > 3 or unit < 1 or unit > 32 or (unit >= 5 and unit <= 8) then return nil end
	local s = FIRST + 32 * (page - 1) + (unit - 1) - 4 * (page - 1)
	if unit >= 5 then s = s - 4 end
	return s
end
local function readAll(path) local f = assert(io.open(path, "rb")); local s = f:read("*a"); f:close(); return s end
local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	dofile("tests/layout.lua").install(M)   -- true places and sizes
	local pad = dofile("tests/controller.lua")(M, { on = true })
	_G.ContainerFrameCombinedBags = CreateFrame("Frame", "ContainerFrameCombinedBags", ContainerFrameContainer)
	ContainerFrameCombinedBags:Hide()
	_G.UIErrorsFrame = { AddMessage = function() end }
	M.sizes[0] = 16
	M.put(0, 1, { id = POTION, name = "Major Healing Potion", q = 1, count = 5, stack = 5, class = 0, subclass = 1, type = "Consumable", sub = "Potion", price = 1000 })
	M.bar = { page = 1, slots = {}, down = {} }
	local bar = M.bar
	_G.Constants = _G.Constants or {}
	Constants.GamepadActionBarConstants = { NUM_STANDARD_PAGES_PER_GAMEPAD_ACTION_BAR_PAGE_UNIT = 3 }
	_G.GamepadActionBarBindingUtil = { GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID = function(page, unit) return storage(page, unit) end }
	-- the game's two corner buttons: shown for a pet out, or a class with a list of its own there
	bar.left, bar.right = o.left, o.right
	_G.GamepadMainActionBarFrame = { PageUnit = { GetCurrentPage = function() return bar.page end,
		LeftClassAction = { IsShown = function() return bar.left and true or false end },
		RightClassAction = { IsShown = function() return bar.right and true or false end } } }
	_G.UnitClassBase = function() return o.class or "MAGE" end
	local clear0, info0 = ClearCursor, GetCursorInfo
	_G.ClearCursor = function() bar.cursor = nil; if clear0 then return clear0() end end
	_G.GetCursorInfo = function() if bar.cursor then return bar.cursor[1], bar.cursor[2] end if info0 then return info0() end end
	C_Item.PickupItem = function(id) bar.cursor = { "item", id } end
	_G.C_Spell = _G.C_Spell or {}
	C_Spell.PickupSpell = function(id) bar.cursor = { "spell", id } end
	C_Spell.GetSpellName = function(id) return id == FROST_NOVA and "Frost Nova" or nil end
	_G.GetActionInfo = function(slot) local a = bar.slots[slot]; if a then return a[1], a[2] end end
	_G.GetActionTexture = function(slot) local a = bar.slots[slot]; return a and ("icon-" .. a[1] .. "-" .. tostring(a[2])) or nil end
	_G.PlaceAction = function(slot) if not bar.cursor then return end bar.cursor, bar.slots[slot] = bar.slots[slot], bar.cursor end
	_G.PickupAction = function(slot) bar.cursor, bar.slots[slot] = bar.slots[slot], nil end
	C_Item.IsUsableItem = function() return true end
	C_Item.GetItemCount = function() return 5 end
	_G.IsKeyDown = function(key) return bar.down[key] and true or false end
	_G.GetBindingKey, _G.GetBindingText = o.keys, o.keyText
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = o.skin or "modern", view = "icons", grp = "type" } }, whatsNewSeen = "9.9.9", quickOffered = true }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	local settle = function() for _ = 1, 8 do M.runTimers() end end
	n.Window:Show(); settle()
	local V = n.Window.main
	local rec
	for _, b in ipairs(V.used or {}) do if b.rec and b.rec.itemID == POTION then rec = b.rec end end
	n.BindBar:Open(rec); settle()
	return n, M, n.BindBar, settle, pad
end
local function near(a, b) return a and b and math.abs(a - b) < 0.5 end

------------------------------------------------------------------------
-- 1. The four boxes
------------------------------------------------------------------------
do
	local n, M, B, settle, pad = boot()
	local f = B.frame
	check(B.st ~= nil and f:IsShown(), "(setup) the chooser is open")
	local none, lt, rt, both = f.sets[1], f.sets[2], f.sets[3], f.sets[4]
	check(none.head:GetText() == "No Triggers" and both.head:GetText() == "Hold Both LT and RT" and lt.head:GetText() == "Hold LT" and rt.head:GetText() == "Hold RT",
		"their names: No Triggers, Hold Both LT and RT, Hold LT, Hold RT (" .. table.concat({ none.head:GetText(), both.head:GetText(), lt.head:GetText(), rt.head:GetText() }, " | ") .. ")")
	-- nested as the game lays its bar out: no triggers top middle, the two triggers either side and a little lower, both
	-- at the bottom in the middle, between them
	local function mid(b) return (b:GetLeft() + b:GetRight()) / 2 end
	local centre = (f:GetLeft() + f:GetRight()) / 2
	check(near(mid(none), centre) and none:GetTop() > lt:GetTop() and none:GetTop() > both:GetTop(), "No Triggers on top, in the middle")
	check(near(lt:GetTop(), rt:GetTop()) and lt:GetRight() <= none:GetLeft() and rt:GetLeft() >= none:GetRight(), "Hold LT to its left and Hold RT to its right, level with each other")
	check(lt:GetTop() < none:GetTop() and lt:GetTop() > none:GetBottom(), "and nested beside it: starting lower than its top, higher than its bottom")
	check(near(mid(both), centre) and both:GetTop() <= none:GetBottom() and both:GetLeft() >= lt:GetRight() and both:GetRight() <= rt:GetLeft(), "Hold Both LT and RT at the bottom, in the middle, between the two")
	check(both:GetTop() > lt:GetBottom(), "nested too: it starts before the side boxes end")
	local boxes = { none, lt, rt, both }
	local clash = nil
	for a = 1, #boxes do
		for b = a + 1, #boxes do
			local A, Bx = boxes[a], boxes[b]
			if A:GetLeft() < Bx:GetRight() - 0.5 and Bx:GetLeft() < A:GetRight() - 0.5 and A:GetBottom() < Bx:GetTop() - 0.5 and Bx:GetBottom() < A:GetTop() - 0.5 then clash = a .. " and " .. b end
		end
		if boxes[a]:GetLeft() < f:GetLeft() or boxes[a]:GetRight() > f:GetRight() or boxes[a]:GetBottom() < f:GetBottom() or boxes[a]:GetTop() > f:GetTop() then clash = a .. " outside the window" end
	end
	check(clash == nil, "no box overlaps another, and all are inside the window (" .. tostring(clash) .. ")")
	check(near(none:GetWidth(), lt:GetWidth()) and near(lt:GetWidth(), both:GetWidth()), "all four the same width")
	check(f:GetWidth() > 700 and f:GetWidth() <= 800 and f:GetHeight() <= 480, "a wider window, and shorter than three rows would be: " .. f:GetWidth() .. " by " .. f:GetHeight())
	check(none.note == nil and both.note == nil and lt.note == nil and f.key and f.key.text:GetText() == "Reserved by the game", "the reserved four are explained by the key beside No Triggers")   -- (by design since 2.7.0-beta5: a key in the window, not words under them)
	-- the boxes still answer to their own triggers
	M.bar.down.PADLTRIGGER = true; pad.press("PADLTRIGGER")
	check(lt.lit == true and none.lit == false and both.lit == false, "holding LT lights the Hold LT box, wherever it sits")
	M.bar.down.PADRTRIGGER = true; pad.press("PADRTRIGGER")
	check(both.lit == true and lt.lit == false, "both held: the Hold Both box, top right")
	pad.press("PAD1"); pad.release("PAD1")
	check(M.bar.slots[storage(1, 32)] and M.bar.slots[storage(1, 32)][2] == POTION, "and LT + RT + A still goes on the bar's own button for it (the game's number, 208)")
	check(B.st.lines[1]:find("is on LT + RT + A.", 1, true) ~= nil, "said so: " .. tostring(B.st.lines[1]))
	check(both.lit == true and both:GetAlpha() == 1 and none:GetAlpha() < 1 and lt:GetAlpha() < 1, "the bottom box stands out for it")
	M.bar.down = {}; pad.release("PADLTRIGGER"); pad.release("PADRTRIGGER")
	pad.press("PAD1"); pad.release("PAD1"); settle()
	check(B.st == nil, "(closed)")
end
do
	-- the player's own names for the triggers go into the new name too
	local names = { PADLTRIGGER = "L2", PADRTRIGGER = "R2" }
	local n, M, B = boot({ keyText = function(key) return names[key] or key end })
	check(B.frame.sets[4].head:GetText() == "Hold Both L2 and R2" and B.frame.sets[2].head:GetText() == "Hold L2", "named with the player's own triggers: " .. tostring(B.frame.sets[4].head:GetText()))
	check(n.BindBar.WORDS.SET_PLAIN == "No Triggers" and n.BindBar.WORDS.SET_BOTH == "Hold Both %s and %s" and n.BindBar.WORDS.SET_HOLD == "Hold %s", "the words as Shweep gave them")
	B:Close()
end

------------------------------------------------------------------------
-- 2. Square and round
------------------------------------------------------------------------
do
	local n, M, B, settle, pad = boot()
	local f = B.frame
	local ok = true
	for set = 1, 4 do
		for i = 1, 8 do
			local sp = f.sets[set].spots[i]
			local round = i >= 5
			if sp.round ~= round then ok = false end
			if round and not (sp.bg.texture == B.DISC and sp.masked == true and sp.icon.mask ~= nil and #sp.ring == 1) then ok = false end
			if not round and not (sp.bg.texture ~= B.DISC and sp.masked == nil and sp.icon.mask == nil and #sp.ring == 4) then ok = false end
		end
	end
	check(ok, "in every box the D-pad's four buttons are square and the four face buttons round: a disc behind, the picture cut round, a round mark")
	check(B.DISC:find("ui%-disc%.tga$") ~= nil and readAll("BagSmith/Media/ui-disc.tga"):byte(3) ~= nil, "the disc is one BagSmith already ships")
	check(B.ROUND_MASK == "Interface\\CharacterFrame\\TempPortraitAlphaMask", "the round cut is the game's own mask, as the Classic look's portrait uses")
	-- the shape is by position, not by what the button holds
	M.bar.slots[storage(1, 13)] = { "spell", FROST_NOVA }   -- LT + X: a round button, taken
	M.bar.slots[storage(1, 9)] = { "spell", FROST_NOVA }    -- LT + D-pad Left: a square one, taken
	B:Draw()
	local x, left = f.sets[2].spots[5], f.sets[2].spots[1]
	check(x.state == "taken" and x.round == true and x.icon:IsShown() and left.state == "taken" and left.round == false, "taken or free, a face button stays round and a D-pad button square")
	check(f.sets[1].spots[5].state == "reserved" and f.sets[1].spots[5].round == true and f.sets[1].spots[5].lock:IsShown(), "the game's own four are round too, with their lock")
	-- a round button's mark is a ring round it
	M.bar.down.PADLTRIGGER = true
	pad.press("PAD4"); pad.release("PAD4")
	M.bar.down.PADLTRIGGER = nil
	local y = f.sets[2].spots[6]
	check(B.st.mode == "done" and y.mark == "new" and y.ring[1]:IsShown() and y.ring[1].texture == B.DISC, "the item placed on LT + Y: its round mark shows")
	check(y.ring[1]:GetWidth() > y:GetWidth() and near(y.ring[1]:GetWidth(), y:GetWidth() + 6), "a ring a little wider than the button, behind it")
	local shown = 0
	for i = 1, 8 do for _, t in ipairs(f.sets[2].spots[i].ring) do if t:IsShown() then shown = shown + 1 end end end
	check(shown == 1, "and no other button of the box is marked")
	pad.press("PAD3"); pad.release("PAD3")
	check(B.st.mode == "pick" and not y.ring[1]:IsShown(), "undone: the mark is gone")
	-- a square button's mark is its four edges, as before
	pad.press("PADDUP"); pad.release("PADDUP")
	local up = f.sets[1].spots[2]
	local edges = 0
	for _, t in ipairs(up.ring) do if t:IsShown() then edges = edges + 1 end end
	check(up.mark == "new" and edges == 4, "a square button's mark is its four edges, as before")
	pad.press("PAD1"); pad.release("PAD1"); settle()
end
do
	-- a client without masks: the picture stays square on its disc, and nothing breaks
	package.loaded.mock = nil
	local n, M, B, settle, pad = boot()
	B:Close(); settle()
	B.frame = nil
	local make = CreateFrame
	_G.CreateFrame = function(...) local fr = make(...); fr.CreateMaskTexture = nil; return fr end
	local rec = { itemID = POTION, name = "Major Healing Potion", bag = 0, slot = 1 }
	local ok, err = pcall(function() B:Open(rec); settle() end)
	_G.CreateFrame = make
	local sp = B.frame and B.frame.sets[2].spots[6]
	check(ok and B.st ~= nil and sp and sp.round == true and sp.masked == nil and sp.bg.texture == B.DISC, "a client without masks: still round behind, the picture uncut, no error (" .. tostring(err) .. ")")
	B:Close()
end
for _, skin in ipairs({ "modern", "classic" }) do
	local okBoot, err = pcall(function()
		local n, M, B, settle, pad = boot({ skin = skin })
		assert(B.st and B.frame:IsShown(), "not open")
		pad.press("PADDUP"); pad.release("PADDUP"); pad.press("PAD1"); pad.release("PAD1"); settle()
		assert(B.st == nil and (n.errors or 0) == 0, "not closed, or an error")
	end)
	check(okBoot, "the " .. skin .. " look: it opens, places and closes (" .. tostring(err) .. ")")
end

------------------------------------------------------------------------
-- 3. The two corner spots
------------------------------------------------------------------------
local MEDIA = "Interface\\AddOns\\BagSmith\\Media\\"
do
	-- a Hunter with a pet out: both, a pawprint and claw marks
	local n, M, B, settle, pad = boot({ class = "HUNTER", left = true, right = true })
	local f = B.frame
	local L, R = f.corners[1], f.corners[2]
	check(L:IsShown() and R:IsShown(), "a Hunter with a pet out: both corner spots show")
	check(L.head:GetText() == "LB + LT" and R.head:GetText() == "RB + RT", "named by their buttons: " .. tostring(L.head:GetText()) .. ", " .. tostring(R.head:GetText()))
	check(L.icon == MEDIA .. "ui-paw.tga" and L.spot.glyph.texture == MEDIA .. "ui-paw.tga", "the left one: a pawprint")
	check(R.icon == MEDIA .. "ui-claws.tga" and R.spot.glyph.texture == MEDIA .. "ui-claws.tga", "the right one: claw marks")
	check(L.own:GetText() == "The game's own" and R.own:GetText() == "The game's own" and L.spot.lock:IsShown() and R.spot.lock:IsShown(), "each says it is the game's own, with a lock")
	check(L:GetAlpha() < 1 and R:GetAlpha() < 1 and L.spot.bg.texture == B.DISC, "small and dimmed, round as the game's are")
	local lt, rt, both = f.sets[2], f.sets[3], f.sets[4]
	check(near(L:GetLeft(), lt:GetLeft()) and L:GetTop() <= lt:GetBottom() and L:GetRight() <= both:GetLeft() and L:GetBottom() >= f:GetBottom(), "the left one in the bottom left corner: under Hold LT, clear of the bottom box")
	check(near(R:GetRight(), rt:GetRight()) and R:GetTop() <= rt:GetBottom() and R:GetLeft() >= both:GetRight() and R:GetBottom() >= f:GetBottom(), "the right one in the bottom right corner: under Hold RT")
	check(L:GetWidth() < lt:GetWidth() / 2 and L:GetHeight() < lt:GetHeight(), "small boxes")
	-- nothing can be bound there: the shoulders still turn the page, and no press reaches them
	local before = 0
	for _ in pairs(M.bar.slots) do before = before + 1 end
	pad.press("PADLSHOULDER"); pad.release("PADLSHOULDER")
	local after = 0
	for _ in pairs(M.bar.slots) do after = after + 1 end
	check(B.st.page == 3 and after == before, "LB still turns the page there: the corner spots take nothing")
	-- the pet put away: the game hides its own, and the chooser's go with them
	M.bar.left, M.bar.right = false, false
	B:Draw()
	check(not L:IsShown() and not R:IsShown(), "the pet put away: both gone")
	B:Close()
end
for _, case in ipairs({
	{ "WARLOCK", true, true, "ui-paw.tga", "ui-claws.tga", "a Warlock with a pet: a pawprint and claw marks" },
	{ "DRUID", true, false, "ui-list.tga", nil, "a Druid: the left one alone, a list mark" },
	{ "PALADIN", true, false, "ui-list.tga", nil, "a Paladin: the left one alone, a list mark" },
	{ "WARRIOR", false, true, nil, "ui-list.tga", "a Warrior: the right one alone, a list mark" },
	{ "MAGE", false, false, nil, nil, "a Mage: neither" },
	{ "HUNTER", false, false, nil, nil, "a Hunter with no pet out: neither" },
}) do
	local n, M, B = boot({ class = case[1], left = case[2], right = case[3] })
	local L, R = B.frame.corners[1], B.frame.corners[2]
	check(L:IsShown() == case[2] and R:IsShown() == case[3]
		and (not case[4] or L.spot.glyph.texture == MEDIA .. case[4]) and (not case[5] or R.spot.glyph.texture == MEDIA .. case[5]), case[6])
	B:Close()
end
do
	-- a client whose bar has no such buttons, or none at all: no corner spots, no error
	local n, M, B, settle = boot({ class = "HUNTER", left = true, right = true })
	GamepadMainActionBarFrame.PageUnit.LeftClassAction, GamepadMainActionBarFrame.PageUnit.RightClassAction = nil, nil
	B:Draw()
	check(not B.frame.corners[1]:IsShown() and not B.frame.corners[2]:IsShown() and (n.errors or 0) == 0, "a bar without those two buttons: no corner spots, no error")
	-- only whether they show is asked of the game's buttons
	local src = readAll("BagSmith/Frames/BindBar.lua")
	local fn = src:sub((src:find("function B:CornerShown(c)", 1, true)), (src:find("function B:CornerIcon(c)", 1, true)))
	check(fn:find("pcall(b.IsShown, b)", 1, true) ~= nil and not fn:find("SetShown", 1, true) and not fn:find("b%.[%a_]+%s*=[^=]") and not fn:find(":Click", 1, true), "all that is asked of the game's two buttons is whether they show")
	local function tga(path) local d = readAll(path); return d:byte(3), d:byte(13) + d:byte(14) * 256, d:byte(15) + d:byte(16) * 256, d:byte(17) end
	for _, file in ipairs({ "ui-paw.tga", "ui-claws.tga" }) do
		local kind, w, h, bpp = tga("BagSmith/Media/" .. file)
		check(kind == 10 and w == 64 and h == 64 and bpp == 32, file .. ": a 64 px TGA with alpha, as BagSmith's other small pictures are")
	end
	B:Close()
end

------------------------------------------------------------------------
-- 4. The window's frame, as the keyboard's in each look
------------------------------------------------------------------------
do
	local n, M, B, settle, pad = boot({ skin = "modern" })
	local f = B.frame
	local kb = n.Controller:Keyboard()
	check(not (f.classicState and f.classicState.on) and not (kb.classicState and kb.classicState.on), "Modern: the flat panel, as the keyboard's")
	check(f.title:IsShown() and f.title:GetText() == "Bind to Action Bar" and near(f:GetHeight(), B.SIZE[2]), "its own title on the window")
	local top = f:GetTop() - f.sets[1]:GetTop()
	B:Close()
	local n2, M2, B2, settle2, pad2 = boot({ skin = "classic" })
	local f2 = B2.frame
	local st = f2.classicState
	local kb2 = n2.Controller:Keyboard()
	local kst = kb2.classicState
	check(st and st.on and st.chrome and st.chrome:IsShown(), "Classic: the game's window frame, as the bags and the keyboard wear it")
	check(kst and kst.on and kst.chrome and st.chrome ~= kst.chrome and tostring(st.chrome.template) == tostring(kst.chrome.template), "the very frame the keyboard wears in Classic")
	check(st.title and st.title:GetText() == "Bind to Action Bar" and not f2.title:IsShown(), "its title strip says Bind to Action Bar, and the window's own title is put away")
	check(near(f2:GetHeight(), B2.SIZE[2] + B2.CLASSIC_TOP) and near((f2:GetTop() - f2.sets[1]:GetTop()) - top, B2.CLASSIC_TOP) and B2.CLASSIC_TOP == n2.Controller.KB_CLASSIC_TOP,
		"everything sits under the strip, the keyboard's own measure lower, and the window is that much taller")
	check(f2.pips[1]:GetTop() <= f2:GetTop() - B2.CLASSIC_TOP, "the page marks under the strip too, clear of its X")
	local close = st.close and st.close:GetScript("OnClick")
	if close then close(st.close) end
	settle2()
	check(close ~= nil and B2.st == nil and not f2:IsShown() and n2.Controller.bindBar == nil, "its X closes the chooser, as B does")
	check((n.errors or 0) == 0 and (n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. The build
------------------------------------------------------------------------
do
	local toc = readAll("BagSmith/BagSmith.toc")
	check(toc:find("\n## Version: 2%.7%.0%-beta[3-9]") or toc:find("\n## Version: 2%.7%.0%-beta%d%d") or toc:find("\n## Version: 2%.7%.%d+\n") or toc:find("\n## Version: 2%.7%.[1-9]%d*%-beta%d+\n") or toc:find("## Version: 2%.[8-9]") or toc:find("## Version: [3-9]%."), "the version: 2.7.0-beta3 or later")   -- (by design since 2.7.1-beta1: a later patch's beta counts as later, and a patch's section sits above 2.7.0's in the changelog)
	local src = readAll("BagSmith/Frames/BindBar.lua")
	check(src:find("B.SET_PLACE = { { 1, 0 }, { 0, NEST_DROP }, { 2, NEST_DROP }, { 1, SET_H + SET_GAP } }", 1, true) ~= nil, "the boxes' places, in the one table")
	local log = readAll("BagSmith/CHANGELOG.md")
	check((log:sub(1, 9) == "## 2.7.0\n" or log:find("\n## 2.7.0\n", 1, true) ~= nil) and log:find("pick 'Bind\n  to Action Bar', then press the button you want it on.", 1, true) ~= nil, "the changelog is as it was: nothing there names the boxes")   -- (by design since 2.7.1-beta1: a later patch's beta counts as later, and a patch's section sits above 2.7.0's in the changelog)
end
