-- ======== 2.7.0-beta5: another addon's loot window in front of the bags; the chooser's key for the lock, brighter box headers ========
-- Shweep, 16 Dec, on the betas in the game:
--   "also loot window works, but something like FlareUI's loot window doesn't - if you have any ideas for other's loot
--   windows", and what his game said of FlareUI's with the pointer on it: "FlareUI_LootWindow HIGH 1 false" (its name,
--   the bags' own layer, the very bottom of it, not a window the game brings forward on a click);
--   of the chooser, in both looks: "The way we display the explanation for locked ones, I kind of feel like a clearly
--   seen key in the window would be better than the words under them"; "also each boxes header kinda blends into the
--   card, maybe pure white font or an off-white?"; "modern too".
--   1. FlareUI's loot window: brought in front of the bags, and their inner frames, while loot is open.
--   2. Whatever its Raise does: checked, and set just above if it wasn't enough; never again and again.
--   3. Other addons' loot windows, found by their name; what is passed over.
--   4. A window made late; a window that was no loot window; a client that can't say who made a frame.
--   5. The game's own loot window: as before.
--   6. The chooser: a key for the lock beside the top box, no words under the four, four boxes of one height.
--   7. The chooser: box headers in the look's off-white.
--   8. The build.

local MEDIA = "Interface\\AddOns\\BagSmith\\Media\\"
local POTION, FROST_NOVA = 13446, 122
local function readAll(path) local f = assert(io.open(path, "rb")); local s = f:read("*a"); f:close(); return s end
local function near(a, b, by) return math.abs((a or -999) - b) <= (by or 0.01) end

-- (By design since 2.7.0-beta6: sections 1 to 5, the loot window, are gone from this set. beta5 brought another addon's
-- loot window forward with its own Raise and, at need, set its level; in the game FlareUI's stayed behind the bags all
-- the same (Shweep: "FlareUI Loot window is still behind the Bag window"), so that way was taken out and BagSmith steps
-- its own windows back instead. What is checked of loot windows that are not the game's is in
-- core_2_7_0_beta6_tests.lua; the game's own is in core_2_7_0_beta2_tests.lua as ever.)

------------------------------------------------------------------------
-- The chooser's world
------------------------------------------------------------------------
local FIRST = 181
local function storage(page, unit)
	if page < 1 or page > 3 or unit < 1 or unit > 32 or (unit >= 5 and unit <= 8) then return nil end
	local s = FIRST + 32 * (page - 1) + (unit - 1) - 4 * (page - 1)
	if unit >= 5 then s = s - 4 end
	return s
end
local function bootChooser(o)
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
	for unit, a in pairs(o.bar or {}) do bar.slots[storage(1, unit)] = a end
	_G.Constants = _G.Constants or {}
	Constants.GamepadActionBarConstants = { NUM_STANDARD_PAGES_PER_GAMEPAD_ACTION_BAR_PAGE_UNIT = 3 }
	_G.GamepadActionBarBindingUtil = { GetGamepadStorageSlotIndexFromPageAndPageUnitSlotID = function(page, unit) return storage(page, unit) end }
	bar.left = o.left
	_G.GamepadMainActionBarFrame = { PageUnit = { GetCurrentPage = function() return bar.page end,
		LeftClassAction = { IsShown = function() return bar.left and true or false end },
		RightClassAction = { IsShown = function() return false end } } }
	_G.UnitClassBase = function() return o.class or "MAGE" end
	local clear0, info0 = ClearCursor, GetCursorInfo
	_G.ClearCursor = function() bar.cursor = nil; if clear0 then return clear0() end end
	_G.GetCursorInfo = function() if bar.cursor then return bar.cursor[1], bar.cursor[2] end if info0 then return info0() end end
	C_Item.PickupItem = function(id) bar.cursor = { "item", id } end
	_G.C_Spell = _G.C_Spell or {}
	C_Spell.GetSpellName = function(id) return id == FROST_NOVA and "Frost Nova" or nil end
	_G.GetActionInfo = function(slot) local a = bar.slots[slot]; if a then return a[1], a[2] end end
	_G.GetActionTexture = function(slot) local a = bar.slots[slot]; return a and ("icon-" .. a[1] .. "-" .. tostring(a[2])) or nil end
	_G.PlaceAction = function(slot) if not bar.cursor then return end bar.cursor, bar.slots[slot] = bar.slots[slot], bar.cursor end
	_G.PickupAction = function(slot) bar.cursor, bar.slots[slot] = bar.slots[slot], nil end
	C_Spell.PickupSpell = function(id) bar.cursor = { "spell", id } end
	C_Item.IsUsableItem = function() return true end
	C_Item.GetItemCount = function() return 5 end
	_G.IsKeyDown = function(key) return bar.down[key] and true or false end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = o.skin or "modern", view = "icons", grp = "type" } }, whatsNewSeen = "9.9.9", quickOffered = true }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	local settle = function() for _ = 1, 8 do M.runTimers() end end
	n.Window:Show(); settle()
	local V = n.Window.main
	local btn
	for _, b in ipairs(V.used or {}) do if b.rec and b.rec.itemID == POTION and b:IsShown() then btn = b end end
	n.BindBar:Open(btn.rec, V); settle()
	return n, M, n.BindBar, settle, pad
end
local function rgb(c) return c[1], c[2], c[3] end
local function colorIs(fs, c) local r, g, b = fs:GetTextColor(); return near(r, c[1]) and near(g, c[2]) and near(b, c[3]) end

------------------------------------------------------------------------
-- 6. A key for the lock beside the top box; no words under the four; four boxes of one height
------------------------------------------------------------------------
for _, skin in ipairs({ "classic", "modern" }) do
	local n, M, B, settle, pad = bootChooser({ skin = skin })
	local f, W = B.frame, B.WORDS
	local s = n.Skins:Current()
	local none, lt, rt, both = f.sets[1], f.sets[2], f.sets[3], f.sets[4]
	check(f.key and f.key:IsShown() and f.key.text:GetText() == "Reserved by the game" and W.KEY_LOCK == "Reserved by the game", skin .. ": the window has a key: \"Reserved by the game\"")
	check(f.key.lock:IsShown() and f.key.lock.texture == MEDIA .. "ui-lock.tga" and none.spots[5].lock.texture == f.key.lock.texture and none.spots[5].lock:IsShown(),
		skin .. ": beside a lock, the very one the locked buttons wear")
	local lr, lg, lb = f.key.lock:GetVertexColor()
	check(colorIs(f.key.text, s.text) and near(lr, s.text[1]) and near(lg, s.text[2]) and near(lb, s.text[3]) and near(f.key:GetAlpha(), 1),
		skin .. ": clearly seen: its lock and its words in the look's off-white, not the grey of a quiet line")
	check(f.key.lock:GetWidth() >= 14 and f.key.lock:GetWidth() > none.spots[5].lock:GetWidth(), skin .. ": its lock larger than the ones on the buttons")
	-- where: right of the top box, over the right-hand box, level with the top box's first locked button
	check(f.key:GetLeft() > none:GetRight() and f.key:GetLeft() - none:GetRight() < 30, skin .. ": it sits just right of the top box (" .. (f.key:GetLeft() - none:GetRight()) .. " from it)")
	check(f.key:GetBottom() > rt:GetTop() and f.key:GetTop() < none:GetTop(), skin .. ": in the room over the right-hand box, clear of it")
	local up = none.spots[6]   -- the top box's upper face button: the first of the locked four
	local keyMid, upMid = (f.key:GetTop() + f.key:GetBottom()) / 2, (up:GetTop() + up:GetBottom()) / 2
	check(up.state == "reserved" and near(keyMid, upMid, 1), skin .. ": level with the top box's first locked button, so it reads as that box's key")
	check(f.key:GetRight() <= f:GetRight() and f.key:GetLeft() >= rt:GetLeft(), skin .. ": inside the window, in the right-hand column")
	local words = f.key.text:GetStringWidth()
	check(f.key.lock:GetWidth() + 7 + words <= rt:GetWidth(), skin .. ": lock and words fit the column")
	-- the words under the four are gone, and the top box needs no room for them
	check(none.note == nil and W.RESERVED == nil, skin .. ": no words under the locked four any more")
	check(near(none:GetHeight(), lt:GetHeight()) and near(lt:GetHeight(), rt:GetHeight()) and near(rt:GetHeight(), both:GetHeight()), skin .. ": all four boxes one height")
	local mid = (none:GetTop() + both:GetBottom()) / 2
	check(near((lt:GetTop() + lt:GetBottom()) / 2, mid, 0.5) and near((rt:GetTop() + rt:GetBottom()) / 2, mid, 0.5), skin .. ": the side boxes sit exactly half way down")
	check(near(both:GetTop(), none:GetBottom() - 8, 0.5), skin .. ": the bottom box right under the top one")
	check(near(f:GetHeight(), B.SIZE[2] + (skin == "classic" and B.CLASSIC_TOP or 0)) and B.SIZE[2] < 432, skin .. ": the window a little shorter for it (" .. B.SIZE[2] .. ", it was 432)")
	-- the locked four still locked, and a press on one still says why
	for i = 5, 8 do check(none.spots[i].state == "reserved" and none.spots[i].lock:IsShown(), skin .. ": button " .. i .. " of the top box still wears its lock") end
	pad.press("PAD3"); pad.release("PAD3"); settle()
	check(B.st and B.st.lines and B.st.lines[4] == W.RESERVED_PRESS:format(B:KeyLabel(B.st.keys.L), B:KeyLabel(B.st.keys.R)) and next(M.bar.slots) == nil,
		skin .. ": X with no trigger: nothing placed, and the line that says the game reserves these buttons, as before")
	-- the key keeps its place and its light whatever is held
	M.bar.down.PADLTRIGGER = true; pad.press("PADLTRIGGER"); B:Lights()
	check(near(none:GetAlpha(), 0.4) and near(f.key:GetAlpha(), 1) and f.key:IsShown(), skin .. ": LT held: the top box dims, the key stays as it is")
	M.bar.down.PADLTRIGGER = nil; pad.release("PADLTRIGGER"); B:Lights()
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 7. Box headers in the look's off-white
------------------------------------------------------------------------
for _, skin in ipairs({ "classic", "modern" }) do
	-- the bar: the fourth box full, the others with room
	local barNow = {}
	for i = 1, 8 do barNow[24 + i] = { "spell", FROST_NOVA } end
	local n, M, B, settle, pad = bootChooser({ skin = skin, bar = barNow, class = "DRUID", left = true })
	local f = B.frame
	local s = n.Skins:Current()
	local ar, ag, ab = n.Skins:Accent()
	check(not near(s.text[1], s.muted[1]) and s.text[1] > s.muted[1], "(setup) " .. skin .. ": the look's off-white is brighter than its grey")
	for set, box in ipairs(f.sets) do
		check(colorIs(box.head, s.text), skin .. ": box " .. set .. "'s name (" .. tostring(box.head:GetText()) .. ") in off-white")
	end
	check(f.sets[1].head:GetText() == "No Triggers" and f.sets[4].head:GetText():find("^Hold Both"), skin .. ": the names are as they were")
	check(f.sets[1].freeCount == 4 and colorIs(f.sets[1].free, s.text) and f.sets[1].free:GetText() == "4 free", skin .. ": a box with room: its count in off-white too")
	check(f.sets[4].freeCount == 0 and f.sets[4].free:GetText() == "full" and colorIs(f.sets[4].free, s.muted), skin .. ": a full box: \"full\" stays quiet")
	-- held: the lit box's name in the accent, as before; let go: off-white again
	M.bar.down.PADRTRIGGER = true; pad.press("PADRTRIGGER"); B:Lights()
	check(colorIs(f.sets[3].head, { ar, ag, ab }) and colorIs(f.sets[2].head, s.text) and near(f.sets[2]:GetAlpha(), 0.4), skin .. ": RT held: its box's name in the accent, the others off-white and dimmed")
	M.bar.down.PADRTRIGGER = nil; pad.release("PADRTRIGGER"); B:Lights()
	check(colorIs(f.sets[3].head, s.text) and near(f.sets[2]:GetAlpha(), 1), skin .. ": let go: off-white again")
	-- the corner spot's name follows
	local corner = f.corners[1]
	check(corner:IsShown() and colorIs(corner.head, s.text) and colorIs(corner.own, s.muted), skin .. ": a corner spot's name off-white too, its \"The game's own\" quiet as before")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 8. The build
------------------------------------------------------------------------
do
	local toc = readAll("BagSmith/BagSmith.toc")
	check(toc:find("\n## Version: 2%.7%.0%-beta[5-9]") or toc:find("\n## Version: 2%.7%.0%-beta%d%d") or toc:find("\n## Version: 2%.7%.%d+\n") or toc:find("\n## Version: 2%.7%.[1-9]%d*%-beta%d+\n") or toc:find("## Version: 2%.[8-9]") or toc:find("## Version: [3-9]%."), "the version: 2.7.0-beta5 or later")   -- (by design since 2.7.1-beta1: a later patch's beta counts as later, and a patch's section sits above 2.7.0's in the changelog)
	local log = readAll("BagSmith/CHANGELOG.md")
	local top = log:sub(1, (log:find("\n## 2%.6%.0\n") or #log))
	local flat = top:gsub("\n  ", " ")
	check((top:find("^## 2%.7%.0\n") or top:find("\n## 2%.7%.0\n")) and flat:find("\n- The loot window now stays in front of your bags, whether it is the game's own or another addon's.", 1, true) ~= nil,   -- (by design since 2.7.1-beta1: a later patch's beta counts as later, and a patch's section sits above 2.7.0's in the changelog)
		"the changelog's loot line says another addon's loot window is kept in front too")   -- (by design since 2.7.0-beta6: the line reworded for any loot window)
	check(not top:find("\226\128\148", 1, true), "no em dash in it")
end
