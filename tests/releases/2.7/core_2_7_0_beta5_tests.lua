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

------------------------------------------------------------------------
-- The loot window's world
------------------------------------------------------------------------
-- another addon's window: a frame of its own under UIParent, made by that addon (the game says who made a named frame)
local function addonWindow(M, name, by, o)
	o = o or {}
	local f = CreateFrame("Frame", name, o.parent or UIParent)
	f:SetFrameStrata(o.strata or "HIGH"); f:SetFrameLevel(o.level or 1); f:SetSize(o.w or 180, o.h or 240)
	f:Hide()
	if by then M.madeBy[name] = by end
	local rec = { raises = 0, sets = 0, mode = o.raise or "full" }
	M.other[f] = rec
	local setLevel = f.SetFrameLevel
	local inRaise = false
	f.SetFrameLevel = function(self, l)
		if not inRaise then rec.sets = rec.sets + 1; if rec.stuck then return end end
		return setLevel(self, l)
	end
	-- Raise, three ways: "full" above every frame on its layer, inner frames too; "weak" above the windows themselves
	-- only (as a window the game brings forward by itself is); "none" nothing at all
	f.Raise = function(self)
		rec.raises = rec.raises + 1
		if rec.mode == "none" then return end
		local n = M.addon
		local top = self:GetFrameLevel()
		for _, w in ipairs(n.LootFront:Windows()) do
			if w:IsShown() and w:GetFrameStrata() == self:GetFrameStrata() then
				top = math.max(top, w:GetFrameLevel() + (rec.mode == "full" and (M.inner[w] or 0) or 0))
			end
		end
		inRaise = true; setLevel(self, top + 1); inRaise = false
	end
	return f, rec
end
local function bootLoot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	dofile("tests/controller.lua")(M, { uninstall = true })
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type" } }, whatsNewSeen = "9.9.9", quickOffered = true }
	M.other, M.madeBy, M.inner = {}, {}, {}
	if o.says ~= false then
		_G.issecurevariable = function(name)
			if type(name) == "string" and name:find("^BagSmith") then return false, "BagSmith" end
			local by = M.madeBy[name]
			if by then return false, by end
			return true
		end
	else
		_G.issecurevariable = nil
	end
	-- the game's own loot window: there, and put away by the addon that shows the loot itself
	local L = CreateFrame("Frame", "LootFrame", UIParent)
	L:SetFrameStrata("HIGH"); L:SetFrameLevel(5); L:SetSize(180, 240); L:Hide()
	_G.LootFrame = L
	M.gameRaises = 0
	local n = M.loadAddon("BagSmith")
	M.addon = n
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	local settle = function() for _ = 1, 8 do M.runTimers() end end
	L.Raise = function(self)
		M.gameRaises = M.gameRaises + 1
		local top = self:GetFrameLevel()
		for _, w in ipairs(n.LootFront:Windows()) do
			if w:IsShown() and w:GetFrameStrata() == self:GetFrameStrata() then top = math.max(top, w:GetFrameLevel()) end
		end
		self:SetFrameLevel(top + 1)
	end
	n.Window:Show(); settle()
	local V = n.Window.main
	-- the bags: clicked last, with an item's button seven levels above the window (inner frames are on its layer)
	local inner = CreateFrame("Frame", nil, V.frame); inner:SetFrameStrata("HIGH"); inner:Show()
	M.setBags = function(level, depth)
		V.frame:SetFrameLevel(level); inner:SetFrameLevel(level + (depth or 7)); M.inner[V.frame] = depth or 7
	end
	M.setBags(20)
	return n, M, V, settle
end
local function openLoot(M, settle, windows) for _, f in ipairs(windows or {}) do f:Show() end M.fire("LOOT_OPENED", false, false); settle() end
local function closeLoot(M, windows) M.fire("LOOT_CLOSED"); for _, f in ipairs(windows or {}) do f:Hide() end end
local function tick(n, times)
	for _ = 1, times or 1 do
		local t = n.LootFront.ticker
		local s = t and t:GetScript("OnUpdate")
		if s then s(t, 0.1) end
	end
end
local function bagsTop(V, M) return V.frame:GetFrameLevel() + M.inner[V.frame] end

------------------------------------------------------------------------
-- 1. FlareUI's loot window
------------------------------------------------------------------------
do
	local n, M, V, settle = bootLoot()
	local LF = n.LootFront
	local F, rec = addonWindow(M, "FlareUI_LootWindow", "FlareUI")
	check(LF.KNOWN[1] == "FlareUI_LootWindow" and #LF.KNOWN == 1, "FlareUI's loot window is known by the name Shweep's game gave")
	check(F:GetFrameStrata() == "HIGH" and V.frame:GetFrameStrata() == "HIGH" and F:GetFrameLevel() == 1 and F.toplevel ~= true,
		"(setup) as his game said: on the bags' own layer, at the very bottom of it, not a window the game brings forward by itself")
	local keys0 = {}
	for k in pairs(F) do keys0[k] = true end
	check(LF:CheckOthers() == false and rec.raises == 0, "no loot open: nothing to do")
	openLoot(M, settle, { F })
	check(rec.raises == 1 and F:GetFrameLevel() > bagsTop(V, M), "loot opens in FlareUI's window, behind the bags: it is brought in front, over the bags' inner frames too (" .. F:GetFrameLevel() .. " over " .. bagsTop(V, M) .. ")")
	check(rec.sets == 0, "its own Raise was enough: nothing else was done to it")
	check(M.gameRaises == 0 and not LootFrame:IsShown(), "the game's own loot window, put away, is left alone")
	tick(n, 3)
	check(rec.raises == 1 and rec.sets == 0, "in front already: left alone on the next looks")
	-- the bags clicked: in front of everything on the layer again
	M.setBags(40)
	check(F:GetFrameLevel() <= bagsTop(V, M), "(setup) a click in the bags brings them over it")
	tick(n)
	check(rec.raises == 2 and F:GetFrameLevel() > bagsTop(V, M), "on the next look it is in front again")
	-- the bags fill as you loot: an inner frame higher above its window than it was
	M.setBags(40, 15)
	M.gameTime = M.gameTime + 5
	check(F:GetFrameLevel() <= bagsTop(V, M), "(setup) the bags' highest inner frame is over it now")
	tick(n)
	check(rec.raises == 3 and F:GetFrameLevel() > bagsTop(V, M), "the bags are measured again a moment later: it is in front of that too")
	-- nothing else written on the other addon's frame
	local added = {}
	for k in pairs(F) do if not keys0[k] then added[#added + 1] = tostring(k) end end
	check(#added == 0, "nothing is written on FlareUI's frame (" .. (#added == 0 and "no new field" or table.concat(added, ", ")) .. ")")
	-- loot closed
	closeLoot(M, { F }); settle()
	check(LF.watching == false and LF.ticker:GetScript("OnUpdate") == nil and LF.others == nil, "loot closed: BagSmith stops looking")
	M.setBags(60); tick(n, 3)
	check(rec.raises == 3, "and does nothing more")
	-- loot that never showed in the window (auto loot): nothing
	openLoot(M, settle, {})
	check(rec.raises == 3 and rec.sets == 0, "loot opened and taken at once, the window never shown: nothing called")
	closeLoot(M, {}); settle()
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. Whatever its Raise does
------------------------------------------------------------------------
for _, case in ipairs({ { "weak", "Raise lifts it over the bags' window but not over an item's button" }, { "none", "Raise does nothing for it" } }) do
	local n, M, V, settle = bootLoot()
	local F, rec = addonWindow(M, "FlareUI_LootWindow", "FlareUI", { raise = case[1] })
	openLoot(M, settle, { F })
	check(rec.raises == 1 and rec.sets == 1 and F:GetFrameLevel() == bagsTop(V, M) + 1,
		case[2] .. ": checked against the bags' inner frames, and its level set just above them (" .. F:GetFrameLevel() .. ", the bags' highest " .. bagsTop(V, M) .. ")")
	tick(n, 4)
	check(rec.raises == 1 and rec.sets == 1, case[1] .. ": then left alone")
	M.setBags(50); tick(n)
	check(rec.raises == 2 and rec.sets == 2 and F:GetFrameLevel() == bagsTop(V, M) + 1, case[1] .. ": the bags clicked: in front again the same way")
	closeLoot(M, { F }); settle()
	check((n.errors or 0) == 0, case[1] .. ": no errors")
end
do
	-- a window nothing can bring forward: tried once, not again and again
	local n, M, V, settle = bootLoot()
	local F, rec = addonWindow(M, "FlareUI_LootWindow", "FlareUI", { raise = "none" })
	rec.stuck = true
	openLoot(M, settle, { F })
	check(rec.raises == 1 and rec.sets == 1 and F:GetFrameLevel() == 1, "(setup) a window that stays where it is whatever is asked")
	tick(n, 6)
	check(rec.raises == 1 and rec.sets == 1, "it is not asked again and again")
	M.setBags(45); tick(n, 2)
	check(rec.raises == 2 and rec.sets == 2, "only when something has moved is it tried once more")
	-- the level never past the game's own range
	rec.stuck = nil
	M.setBags(n.LootFront.LEVEL_MAX + 50); tick(n)
	check(F:GetFrameLevel() <= n.LootFront.LEVEL_MAX, "a level is never set past " .. n.LootFront.LEVEL_MAX)
	closeLoot(M, { F }); settle()
	-- a protected window in combat is left alone
	local n2, M2, V2, settle2 = bootLoot()
	local F2, rec2 = addonWindow(M2, "FlareUI_LootWindow", "FlareUI")
	F2.IsProtected = function() return true end
	M2.combat = true
	openLoot(M2, settle2, { F2 })
	check(rec2.raises == 0 and rec2.sets == 0, "in combat a protected window is left alone")
	M2.combat = false; tick(n2)
	check(rec2.raises == 1, "and brought forward once combat is over")
	closeLoot(M2, { F2 }); settle2()
	check((n.errors or 0) == 0 and (n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. Other addons' loot windows, found by their name; what is passed over
------------------------------------------------------------------------
do
	local n, M, V, settle = bootLoot()
	local LF = n.LootFront
	local A, ra = addonWindow(M, "SomeUILootFrame", "SomeUI", { level = 2 })
	local game, rg = addonWindow(M, "GroupLootContainer", nil, { level = 2 })                    -- the game's own (nobody's mark on it)
	local own, ro = addonWindow(M, "BagSmithLootThing", nil, { level = 2 })                      -- BagSmith's own
	local big, rb = addonWindow(M, "SomeUILootOverlay", "SomeUI", { level = 2, w = 1900, h = 400 })   -- covers the screen
	local tall, rt = addonWindow(M, "SomeUILootColumn", "SomeUI", { level = 2, w = 100, h = 1000 })   -- as tall as the screen
	local ghost, rgh = addonWindow(M, "SomeUILootGhost", "SomeUI", { level = 2 })
	ghost.GetEffectiveAlpha = function() return 0 end                                           -- on the screen, not to be seen
	local hidden, rh = addonWindow(M, "SomeUILootHidden", "SomeUI", { level = 2 })
	local holder = CreateFrame("Frame", "SomeUIHolder", UIParent); holder:Show()
	local child, rc = addonWindow(M, "SomeUILootInner", "SomeUI", { level = 2, parent = holder })   -- not a window of its own
	local plain, rp = addonWindow(M, "SomeUIBagFrame", "SomeUI", { level = 2 })                 -- no "loot" in its name
	local stale, rs = addonWindow(M, "SomeUILootOld", "SomeUI", { level = 2 })
	_G.SomeUILootOld = CreateFrame("Frame", nil, UIParent)                                      -- the name is another frame's now
	-- a frame the game forbids addons to touch, among UIParent's children
	local forbidden = CreateFrame("Frame", nil, UIParent)
	forbidden.IsForbidden = function() return true end
	forbidden.GetName = function() error("forbidden") end
	openLoot(M, settle, { A, game, own, big, tall, ghost, child, plain, stale })
	check(ra.raises == 1 and A:GetFrameLevel() > bagsTop(V, M), "another addon's window with \"loot\" in its name, on the screen while loot is open: brought in front as FlareUI's is")
	check(LF.others and LF.others[A] == "named", "found by its name")
	check(rg.raises == 0 and rg.sets == 0, "the game's own windows with \"loot\" in their names (its roll windows) are not BagSmith's business")
	check(ro.raises == 0, "nor BagSmith's own")
	check(rb.raises == 0 and rt.raises == 0, "a frame too big to be a loot window is left alone (raised over the bags it would take their clicks)")
	check(rgh.raises == 0, "one that can't be seen is left alone")
	check(rh.raises == 0, "one that isn't on the screen is left alone")
	check(rc.raises == 0 and not LF.others[child], "a frame inside another addon's window is not looked for")
	check(rp.raises == 0 and not LF.others[plain], "a window without \"loot\" in its name is not looked for")
	check(rs.raises == 0 and not LF.others[stale], "a frame whose name belongs to another frame by now is passed over")
	check((n.errors or 0) == 0, "a frame the game forbids addons to touch, in the way: stepped over, no error")
	-- shown later in the same loot: brought in front then
	hidden:Show(); tick(n)
	check(rh.raises == 1, "a known candidate shown a moment later is brought in front on the next look")
	closeLoot(M, { A, game, own, big, tall, ghost, child, plain, stale, hidden }); settle()
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. Made late; no loot window after all; a client that can't say who made a frame
------------------------------------------------------------------------
do
	local n, M, V, settle = bootLoot()
	local LF = n.LootFront
	openLoot(M, settle, {})
	-- the addon makes its window a moment after loot opened
	local late, rl = addonWindow(M, "LateUILootWindow", "LateUI", { level = 3 })
	late:Show()
	tick(n, 4)
	check(rl.raises == 0, "(setup) a window made after loot opened isn't known yet")
	tick(n)
	check(rl.raises == 1 and late:GetFrameLevel() > bagsTop(V, M), "BagSmith looks again half a second in: found, and brought in front")
	closeLoot(M, { late }); settle()
	-- a window with "loot" in its name that stays on the screen: not a loot window
	local log, rlog = addonWindow(M, "SomeUILootLog", "SomeUI", { level = 2 })
	local F, rf = addonWindow(M, "FlareUI_LootWindow", "FlareUI")
	log:Show()
	openLoot(M, settle, { F })
	check(rlog.raises == 1 and rf.raises == 1, "(setup) the first loot: both are brought in front, the loot log too")
	-- loot closes; FlareUI's window fades a little longer, the log stays
	M.fire("LOOT_CLOSED")
	check(LF.notLoot[log] == nil, "not judged at once")
	settle()
	check(LF.notLoot[log] == true, "still on the screen a while after loot closed: no loot window, by BagSmith's book")
	check(LF.notLoot[F] == nil, "a window known by name is never struck off, however long it stays (FlareUI's)")
	F:Hide()
	M.setBags(30)
	openLoot(M, settle, { F })
	check(rlog.raises == 1 and rf.raises == 2, "the next loot: the log is left alone, FlareUI's is brought in front")
	-- loot closed and opened again at once (the next corpse): nothing is judged in between
	local other, ro = addonWindow(M, "OtherUILootFrame", "OtherUI", { level = 2 })
	other:Show(); tick(n, 5)
	check(ro.raises == 1, "(setup) another window found in this loot")
	M.fire("LOOT_CLOSED")
	M.fire("LOOT_OPENED", false, false)
	settle()
	check(LF.notLoot[other] == nil, "loot opened again before the wait was over: the window is not judged")
	closeLoot(M, { F, other }); settle()
	check((n.errors or 0) == 0, "no errors")
end
do
	-- a client that can't say who made a frame: the named ones only
	local n, M, V, settle = bootLoot({ says = false })
	local F, rf = addonWindow(M, "FlareUI_LootWindow", "FlareUI")
	local A, ra = addonWindow(M, "SomeUILootFrame", "SomeUI", { level = 2 })
	check(n.LootFront:MadeByAddon("SomeUILootFrame") == nil, "(setup) this client has no way to say who made a frame")
	openLoot(M, settle, { F, A })
	check(rf.raises == 1 and F:GetFrameLevel() > bagsTop(V, M), "FlareUI's, known by name, is still brought in front")
	check(ra.raises == 0 and ra.sets == 0, "nothing is guessed at by name alone")
	closeLoot(M, { F, A }); settle()
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. The game's own loot window: as before
------------------------------------------------------------------------
do
	local n, M, V, settle = bootLoot()
	local F, rf = addonWindow(M, "FlareUI_LootWindow", "FlareUI")
	LootFrame:SetFrameLevel(5)
	openLoot(M, settle, { LootFrame })
	check(M.gameRaises == 1 and LootFrame:GetFrameLevel() > V.frame:GetFrameLevel(), "the game's own loot window showing: brought in front with its own Raise, as in beta2")
	check(rf.raises == 0 and rf.sets == 0, "FlareUI's window, not on the screen, is not touched")
	local setsOnGame = 0
	local set0 = LootFrame.SetFrameLevel
	LootFrame.SetFrameLevel = function(self, l) setsOnGame = setsOnGame + 1; return set0(self, l) end
	local raise0 = LootFrame.Raise
	LootFrame.Raise = function(self) M.gameRaises = M.gameRaises + 1 end   -- (a client where it changes nothing)
	M.setBags(70); tick(n, 3)
	check(setsOnGame == 0, "no level is ever set on the game's own frame, whatever its Raise does")
	LootFrame.Raise, LootFrame.SetFrameLevel = raise0, set0
	closeLoot(M, { LootFrame }); settle()
	check((n.errors or 0) == 0, "no errors")
end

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
	check(toc:find("\n## Version: 2%.7%.0%-beta[5-9]") or toc:find("\n## Version: 2%.7%.0%-beta%d%d") or toc:find("\n## Version: 2%.7%.%d+\n") or toc:find("## Version: 2%.[8-9]") or toc:find("## Version: [3-9]%."), "the version: 2.7.0-beta5 or later")
	local src = readAll("BagSmith/Frames/Window.lua")
	local at = src:find("-- Another addon's loot window, in front of BagSmith's windows too (2.7.0-beta5)", 1, true)
	check(at ~= nil, "the part for another addon's loot window is in Frames/Window.lua, after the game's")
	local code = (src:sub(at or 1)):gsub("%-%-[^\n]*", "")
	check(not code:find("hooksecurefunc", 1, true) and not code:find("HookScript", 1, true) and not code:find("SetFrameStrata", 1, true) and not code:find("SetParent", 1, true)
		and not code:find(":Hide()", 1, true) and not code:find("SetPoint", 1, true) and not code:find("SetAlpha", 1, true),
		"nothing of another addon's window is hooked, moved, hidden, faded or put on another layer")
	local sets = select(2, code:gsub("SetFrameLevel", ""))
	check(sets == 2, "its level is the one thing set, in one place (" .. sets .. " mentions: the check that it can be, and the call)")
	local log = readAll("BagSmith/CHANGELOG.md")
	local top = log:sub(1, (log:find("\n## 2%.6%.0\n") or #log))
	local flat = top:gsub("\n  ", " ")
	check(top:find("^## 2%.7%.0\n") and flat:find("\n- The game's loot window now stays in front of your bags. If the two share a spot on your screen, your loot is always in plain view. A loot window from another addon is kept in front too, FlareUI's for one.\n", 1, true) ~= nil,
		"the changelog's loot line says another addon's loot window is kept in front too")
	check(not top:find("\226\128\148", 1, true), "no em dash in it")
end
