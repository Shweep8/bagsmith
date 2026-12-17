-- ======== 2.7.0-beta6: any other loot window in front (the bags step back), direct disenchants counted, BagSmith closes for Blizzard's bags with a gamepad ========
-- Shweep, 16 Dec, on beta5 in the game and after:
--   "also FlareUI Loot window is still behind the Bag window"; "games is still working fine and coming up in front";
--   "and again ideally want any loot window to show above". beta5 raised the other addon's window and, at need, set
--   its level; that did not work in the game, so it is gone: BagSmith steps its OWN windows back a layer while loot is
--   open in a window that isn't the game's, and puts them back when loot closes.
--   "yes count direct disenchants too": a Disenchant cast that didn't start from the Helper's own button.
--   "w/ controller UI, can we also close BagSmith when a player clicks the use Blizz Bags button like keyboard/mouse
--   do?": in the game BagSmith's bags stayed open beside Blizzard's after that press.
--   1. FlareUI's loot window on the screen: the bags step back at once, and come back when loot closes.
--   2. Any other loot window: after a moment with the game's own nowhere to be seen. Auto loot: nothing moves.
--   3. The game's own loot window: as before, and the bags stay where they are.
--   4. Found by name; a loot window on a lower layer; combat; the gamepad's glow; a client that can't say who made a frame.
--   5. A disenchant cast outside the Helper: counted by the piece the cast locked.
--   6. By the name of the cast's target; sure or nothing; the Helper's own button as ever.
--   7. With a gamepad, BagSmith's bags close when its button opens Blizzard's, whichever has its turn first.
--   8. The build.

local function readAll(path) local f = assert(io.open(path, "rb")); local s = f:read("*a"); f:close(); return s end
local function deep(t) if type(t) ~= "table" then return t end local c = {}; for k, v in pairs(t) do c[k] = deep(v) end; return c end

------------------------------------------------------------------------
-- The loot window's world
------------------------------------------------------------------------
-- every call that would change another addon's window, counted
local CHANGERS = { "Raise", "Lower", "SetFrameLevel", "SetFrameStrata", "SetParent", "SetPoint", "ClearAllPoints", "SetAlpha", "SetScale",
	"SetScript", "HookScript", "SetToplevel", "EnableMouse", "SetSize", "SetWidth", "SetHeight", "SetShown" }
local function addonWindow(M, name, by, o)
	o = o or {}
	local f = CreateFrame("Frame", name, o.parent or UIParent)
	f:SetFrameStrata(o.strata or "HIGH"); f:SetFrameLevel(o.level or 1); f:SetSize(180, 240)
	f:Hide()
	if by then M.madeBy[name] = by end
	local rec = { calls = {} }
	M.other[f] = rec
	for _, m in ipairs(CHANGERS) do
		local orig = f[m]
		f[m] = function(self, ...) rec.calls[#rec.calls + 1] = m; if orig then return orig(self, ...) end end
	end
	return f, rec
end
local function bootLoot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	local pad = o.pad and dofile("tests/controller.lua")(M, { on = true }) or dofile("tests/controller.lua")(M, { uninstall = true })
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type" } }, whatsNewSeen = "9.9.9", quickOffered = true }
	M.other, M.madeBy = {}, {}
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
	-- the game's own loot window: there, and put away by an addon that shows the loot itself
	local L = CreateFrame("Frame", "LootFrame", UIParent)
	L:SetFrameStrata("HIGH"); L:SetFrameLevel(5); L:SetSize(180, 240); L:Hide()
	_G.LootFrame = L
	M.gameRaises = 0
	local n = M.loadAddon("BagSmith")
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
	V.frame:SetFrameLevel(20)
	-- BagSmith's own windows: every change of layer counted, and the order they were brought to the front in
	M.moves = {}
	for _, w in ipairs(n.LootFront:Windows()) do
		local set, raise = w.SetFrameStrata, w.Raise
		w.SetFrameStrata = function(self, s) M.moves[#M.moves + 1] = { self, s }; return set(self, s) end
		w.Raise = function(self) M.moves[#M.moves + 1] = { self, "raise" }; return raise(self) end
	end
	return n, M, V, settle, pad
end
local function openLoot(M, settle, windows) for _, f in ipairs(windows or {}) do f:Show() end M.fire("LOOT_OPENED", false, false); settle() end
local function closeLoot(M, settle, windows) M.fire("LOOT_CLOSED"); for _, f in ipairs(windows or {}) do f:Hide() end settle() end
local function tick(n, times)
	for _ = 1, times or 1 do
		local t = n.LootFront.ticker
		local s = t and t:GetScript("OnUpdate")
		if s then s(t, 0.1) end
	end
end
local function calls(rec) return #rec.calls == 0 and "none" or table.concat(rec.calls, ", ") end
local function layerMoves(M, w) local t = {}; for _, m in ipairs(M.moves) do if m[1] == w then t[#t + 1] = m[2] end end return table.concat(t, " ") end

------------------------------------------------------------------------
-- 1. FlareUI's loot window on the screen
------------------------------------------------------------------------
do
	local n, M, V, settle = bootLoot()
	local LF = n.LootFront
	local F, rec = addonWindow(M, "FlareUI_LootWindow", "FlareUI")
	check(LF.KNOWN[1] == "FlareUI_LootWindow", "FlareUI's loot window is known by the name Shweep's game gave")
	check(F:GetFrameStrata() == "HIGH" and V.frame:GetFrameStrata() == "HIGH" and F:GetFrameLevel() == 1 and V.frame:GetFrameLevel() == 20,
		"(setup) as his game said: on the bags' own layer, at the very bottom of it, under the bags")
	check(LF:LookOthers() == false and layerMoves(M, V.frame) == "", "no loot open: nothing moves")
	openLoot(M, settle, { F })
	check(V.frame:GetFrameStrata() == "MEDIUM", "loot opens in FlareUI's window: the bags step back one layer at once, so anything on their old layer is in front of them")
	check(layerMoves(M, V.frame) == "MEDIUM raise", "to the front of that layer, so they stay over the game's bars and frames there (" .. layerMoves(M, V.frame) .. ")")
	check(F:GetFrameStrata() == "HIGH" and F:GetFrameLevel() == 1 and calls(rec) == "none", "nothing at all is done to FlareUI's window: not raised, no level, no layer (" .. calls(rec) .. ")")
	check(V.frame:IsShown() and F:IsShown(), "both stay on the screen")
	V.frame:SetFrameLevel(77)   -- (as the game leaves a window it has brought to the front of a layer)
	tick(n, 5)
	check(layerMoves(M, V.frame) == "MEDIUM raise", "stepped back once: nothing more on the looks that follow")
	-- whatever FlareUI does with its own level, the bags are a layer under it
	F:SetFrameLevel(1); rec.calls = {}
	tick(n, 3)
	check(V.frame:GetFrameStrata() == "MEDIUM" and calls(rec) == "none", "FlareUI putting its window's level back changes nothing: the bags are a layer below whatever its level is")
	closeLoot(M, settle, { F })
	check(V.frame:GetFrameStrata() == "HIGH" and V.frame:GetFrameLevel() == 20 and LF.stepped == nil, "loot closed: the bags are back on their own layer, at their own level")
	check(LF.watching == false and LF.ticker:GetScript("OnUpdate") == nil and LF.others == nil, "and BagSmith stops looking")
	tick(n, 3)
	check(V.frame:GetFrameStrata() == "HIGH", "nothing more afterwards")
	-- the next loot: the same
	openLoot(M, settle, { F })
	check(V.frame:GetFrameStrata() == "MEDIUM", "the next loot: back a layer again")
	closeLoot(M, settle, { F })
	check(V.frame:GetFrameStrata() == "HIGH" and (n.errors or 0) == 0, "and forward again; no errors")
end
do
	-- every window of BagSmith's on that layer, in its own order; one opened during the loot too
	local n, M, V, settle = bootLoot()
	local LF = n.LootFront
	local F = addonWindow(M, "FlareUI_LootWindow", "FlareUI")
	local drawer = n.Drawer and n.Drawer.frame
	if not drawer and n.Drawer and n.Drawer.Create then n.Drawer:Create(); drawer = n.Drawer.frame end
	check(drawer ~= nil, "(setup) the Currency Drawer is one of BagSmith's windows on that layer")
	if drawer then
		local set, raise = drawer.SetFrameStrata, drawer.Raise
		drawer.SetFrameStrata = function(self, s) M.moves[#M.moves + 1] = { self, s }; return set(self, s) end
		drawer.Raise = function(self) M.moves[#M.moves + 1] = { self, "raise" }; return raise(self) end
		drawer:Show(); drawer:SetFrameLevel(10)   -- behind the bags
		openLoot(M, settle, { F })
		check(V.frame:GetFrameStrata() == "MEDIUM" and drawer:GetFrameStrata() == "MEDIUM", "the bags and the Currency Drawer both step back")
		local order = {}
		for _, m in ipairs(M.moves) do if m[2] == "raise" then order[#order + 1] = m[1] end end
		check(order[1] == drawer and order[2] == V.frame, "in their own order: the one that was in front is brought to the front last, so it is in front again")
		closeLoot(M, settle, { F })
		check(V.frame:GetFrameStrata() == "HIGH" and drawer:GetFrameStrata() == "HIGH" and V.frame:GetFrameLevel() == 20 and drawer:GetFrameLevel() == 10, "and both come back as they were")
		-- a window not on the screen is left alone; opened during the loot, it steps back on the next look
		drawer:Hide(); M.moves = {}
		openLoot(M, settle, { F })
		check(layerMoves(M, drawer) == "" and drawer:GetFrameStrata() == "HIGH", "a window that isn't on the screen is left alone")
		drawer:Show(); tick(n)
		check(drawer:GetFrameStrata() == "MEDIUM", "opened while loot is open: it steps back on the next look")
		closeLoot(M, settle, { F })
		check(drawer:GetFrameStrata() == "HIGH", "and comes back with the rest")
	end
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. Any other loot window; auto loot
------------------------------------------------------------------------
do
	local n, M, V, settle = bootLoot()
	local LF = n.LootFront
	-- loot is open, the game's own loot window is put away, and nothing by a name BagSmith could know is on the screen
	local odd, ro = addonWindow(M, "SomeUIPickupPanel", "SomeUI")
	openLoot(M, settle, { odd })
	check(V.frame:GetFrameStrata() == "HIGH" and LF.others[odd] == nil, "a loot window BagSmith can't know by name: nothing moves at once")
	tick(n)
	check(V.frame:GetFrameStrata() == "HIGH", "nor a tenth of a second in")
	tick(n)
	check(V.frame:GetFrameStrata() == "MEDIUM" and LF.STEP_AFTER == 0.2, "loot still open a moment later, with no loot window of the game's to be seen: the bags step back, whatever is showing the loot")
	check(calls(ro) == "none", "and that window is not touched")
	closeLoot(M, settle, { odd })
	check(V.frame:GetFrameStrata() == "HIGH", "back when loot closes")
	-- auto loot: over before the moment has passed
	M.moves = {}
	M.fire("LOOT_OPENED", false, false); settle(); tick(n)
	M.fire("LOOT_CLOSED"); settle()
	check(layerMoves(M, V.frame) == "", "loot taken at once: over before the moment has passed, and the bags never move")
	-- the game says it is taking the loot by itself (auto loot): a slow one moves nothing; loot left open (full bags) does
	M.fire("LOOT_OPENED", true, false); settle(); tick(n, 8)
	check(layerMoves(M, V.frame) == "" and LF.auto == true, "auto loot, even a slow one of most of a second: the bags never move")
	tick(n, 2)
	check(V.frame:GetFrameStrata() == "MEDIUM" and LF.STEP_AFTER_AUTO == 1, "auto loot still open after a second (full bags, so a loot window is up): the bags step back")
	M.fire("LOOT_CLOSED"); settle()
	check(V.frame:GetFrameStrata() == "HIGH", "(back)")
	M.moves = {}
	-- the game's own loot window shown, but not to be seen (an addon left it shown and faded out)
	LootFrame.GetEffectiveAlpha = function() return 0 end
	openLoot(M, settle, { LootFrame }); tick(n, 2)
	check(V.frame:GetFrameStrata() == "MEDIUM", "the game's own loot window shown but faded out of sight counts as not there")
	closeLoot(M, settle, { LootFrame })
	LootFrame.GetEffectiveAlpha = nil
	check(V.frame:GetFrameStrata() == "HIGH" and (n.errors or 0) == 0, "back again; no errors")
end

------------------------------------------------------------------------
-- 3. The game's own loot window
------------------------------------------------------------------------
do
	local n, M, V, settle = bootLoot()
	local LF = n.LootFront
	local F, rec = addonWindow(M, "FlareUI_LootWindow", "FlareUI")
	openLoot(M, settle, { LootFrame })
	check(M.gameRaises == 1 and LootFrame:GetFrameLevel() > V.frame:GetFrameLevel(), "the game's own loot window showing: brought in front with its own Raise, as since beta2")
	tick(n, 6)
	check(V.frame:GetFrameStrata() == "HIGH" and layerMoves(M, V.frame) == "", "and the bags stay on their own layer however long loot is open")
	V.frame:SetFrameLevel(LootFrame:GetFrameLevel() + 3); tick(n)
	check(M.gameRaises == 2 and V.frame:GetFrameStrata() == "HIGH", "the bags clicked: the game's window is raised again, as before")
	check(calls(rec) == "none", "FlareUI's window, not on the screen, is not touched")
	closeLoot(M, settle, { LootFrame })
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. Found by name; a lower layer; combat; the gamepad's glow; a client that can't say who made a frame
------------------------------------------------------------------------
do
	local n, M, V, settle = bootLoot()
	local LF = n.LootFront
	local A, ra = addonWindow(M, "SomeUILootFrame", "SomeUI", { level = 2 })
	local game = addonWindow(M, "GroupLootContainer", nil, { level = 2 })       -- the game's own
	local own = addonWindow(M, "BagSmithLootThing", nil, { level = 2 })         -- BagSmith's own
	local holder = CreateFrame("Frame", "SomeUIHolder", UIParent); holder:Show()
	local child = addonWindow(M, "SomeUILootInner", "SomeUI", { parent = holder })
	local forbidden = CreateFrame("Frame", nil, UIParent)
	forbidden.IsForbidden = function() return true end
	forbidden.GetName = function() error("forbidden") end
	openLoot(M, settle, { A, game, own, child })
	check(LF.others[A] == "named" and V.frame:GetFrameStrata() == "MEDIUM", "another addon's window with \"loot\" in its name, on the screen: found by its name, and the bags step back at once")
	check(LF.others[game] == nil and LF.others[own] == nil and LF.others[child] == nil, "the game's own windows, BagSmith's own, and a frame inside another window are not taken for loot windows")
	check(calls(ra) == "none" and (n.errors or 0) == 0, "nothing is done to it, and a frame the game forbids addons to touch is stepped over")
	closeLoot(M, settle, { A, game, own, child })
	check(V.frame:GetFrameStrata() == "HIGH", "(back)")
	-- a loot window on a lower layer than the bags': one layer under its own
	local low, rl = addonWindow(M, "LowUILootWindow", "LowUI", { strata = "MEDIUM", level = 3 })
	openLoot(M, settle, { low })
	check(V.frame:GetFrameStrata() == "LOW" and calls(rl) == "none", "a loot window found by name on the layer below the bags': the bags go one layer under that")
	closeLoot(M, settle, { low })
	check(V.frame:GetFrameStrata() == "HIGH", "and back to their own")
	-- one on a layer above the bags' is in front already
	local high = addonWindow(M, "HighUILootWindow", "HighUI", { strata = "DIALOG" })
	M.moves = {}
	openLoot(M, settle, { high }); tick(n, 5)
	check(layerMoves(M, V.frame) == "", "a loot window found by name on a layer above the bags': in front already, nothing moves")
	closeLoot(M, settle, { high })
	-- two at once: under the lower of them
	openLoot(M, settle, { A, low })
	check(V.frame:GetFrameStrata() == "LOW", "two loot windows on the screen: under the lower one")
	closeLoot(M, settle, { A, low })
	-- a window made after loot opened: found half a second in (the bags have stepped back by then, on the moment's rule)
	openLoot(M, settle, {})
	local late = addonWindow(M, "LateUILootWindow", "LateUI", { strata = "MEDIUM" })
	late:Show()
	tick(n, 4)
	check(LF.others[late] == nil and V.frame:GetFrameStrata() == "MEDIUM", "(setup) a window made after loot opened isn't known yet; the bags are one layer back")
	tick(n)
	check(LF.others[late] == "named" and V.frame:GetFrameStrata() == "LOW", "BagSmith looks again half a second in: found, and the bags go under its layer")
	closeLoot(M, settle, { late })
	check(V.frame:GetFrameStrata() == "HIGH" and V.frame:GetFrameLevel() == 20, "back to their own layer and level from wherever they were")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- combat: a window the game protects is not moved in combat, and is put back once combat is over
	local n, M, V, settle = bootLoot()
	local LF = n.LootFront
	local F = addonWindow(M, "FlareUI_LootWindow", "FlareUI")
	V.frame.IsProtected = function() return true end
	M.combat = true
	openLoot(M, settle, { F }); tick(n, 3)
	check(V.frame:GetFrameStrata() == "HIGH" and layerMoves(M, V.frame) == "", "in combat a window the game protects is left where it is")
	M.combat = false; tick(n)
	check(V.frame:GetFrameStrata() == "MEDIUM", "combat over, loot still open: it steps back")
	M.combat = true
	closeLoot(M, settle, { F })
	check(V.frame:GetFrameStrata() == "MEDIUM" and LF.stepped ~= nil, "loot closes in combat: it can't be put back yet")
	M.combat = false; M.fire("PLAYER_REGEN_ENABLED"); settle()
	check(V.frame:GetFrameStrata() == "HIGH" and LF.stepped == nil, "combat ends: back on its own layer")
	-- a window the game doesn't protect (the bags on this game) moves in combat as out of it
	V.frame.IsProtected = function() return false end
	M.combat = true
	openLoot(M, settle, { F })
	check(V.frame:GetFrameStrata() == "MEDIUM", "a window the game doesn't protect steps back in combat too")
	closeLoot(M, settle, { F })
	check(V.frame:GetFrameStrata() == "HIGH", "and comes back in combat")
	M.combat = false
	check((n.errors or 0) == 0, "no errors")
end
do
	-- with a gamepad: the glow round the bags is on its window's layer, and follows it
	local n, M, V, settle, pad = bootLoot({ pad = true })
	local F = addonWindow(M, "FlareUI_LootWindow", "FlareUI")
	local glow
	for _, g in pairs(V.ctlGlows or {}) do if g then glow = g end end
	check(glow ~= nil and V.ctlSetup == true, "(setup) the bags have the gamepad's glow")
	if glow then
		openLoot(M, settle, { F })
		check(V.frame:GetFrameStrata() == "MEDIUM" and glow:GetFrameStrata() == "MEDIUM", "the bags step back and their glow goes with them")
		closeLoot(M, settle, { F })
		check(V.frame:GetFrameStrata() == "HIGH" and glow:GetFrameStrata() == "HIGH", "and comes back with them")
	end
	check((n.errors or 0) == 0, "no errors")
end
do
	-- a client that can't say who made a frame: the window known by name still counts at once; the rest by the moment's rule
	local n, M, V, settle = bootLoot({ says = false })
	local LF = n.LootFront
	local F = addonWindow(M, "FlareUI_LootWindow", "FlareUI")
	local A = addonWindow(M, "SomeUILootFrame", "SomeUI")
	check(LF:MadeByAddon("SomeUILootFrame") == nil, "(setup) this client has no way to say who made a frame")
	openLoot(M, settle, { F })
	check(V.frame:GetFrameStrata() == "MEDIUM" and LF.others[F] == "known", "FlareUI's, known by name: the bags step back at once")
	closeLoot(M, settle, { F })
	openLoot(M, settle, { A })
	check(LF.others[A] == nil and V.frame:GetFrameStrata() == "HIGH", "nothing is guessed at by name alone")
	tick(n, 2)
	check(V.frame:GetFrameStrata() == "MEDIUM", "and the moment's rule still steps the bags back")
	closeLoot(M, settle, { A })
	check(V.frame:GetFrameStrata() == "HIGH" and (n.errors or 0) == 0, "back; no errors")
end

------------------------------------------------------------------------
-- The Disenchant Helper's world (the fixtures are the 1.11 sets')
------------------------------------------------------------------------
local DEID = 13262
local MATNAMES = { [10940] = "Strange Dust", [11083] = "Soul Dust", [10938] = "Lesser Magic Essence", [10939] = "Greater Magic Essence", [10998] = "Lesser Astral Essence", [11082] = "Greater Astral Essence", [10978] = "Small Glimmering Shard" }
local PRICES = { [7001] = 1500, [7002] = 600, [10940] = 120, [10938] = 300, [10939] = 500, [10998] = 400, [11083] = 150, [11082] = 900, [10978] = 800 }
local BOOTS = { id = 7001, name = "Sturdy Boots", q = 2, count = 1, class = 4, subclass = 1, price = 452, ilvl = 23, equip = "INVTYPE_FEET" }
local DAGGER = { id = 7002, name = "Worn Dagger", q = 2, count = 1, class = 2, subclass = 15, price = 800, ilvl = 33, equip = "INVTYPE_WEAPON" }
local CLOTH = { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, price = 13 }
local TWIN = { id = 7003, name = "Worn Dagger", q = 2, count = 1, class = 2, subclass = 15, price = 900, ilvl = 45, equip = "INVTYPE_WEAPON" }   -- another kind under the same name
local function hBoot(stock, opts)
	opts = opts or {}
	package.loaded.mock = nil
	local M = require("mock")
	dofile("tests/controller.lua")(M, { uninstall = true })
	stock(M)
	_G.ItemTreeAPI = nil
	_G.PawnShouldItemLinkHaveUpgradeArrow, _G.PawnCommon = nil, nil
	M.removeEquipmentSets()
	_G.BIND_TRADE_TIME_REMAINING = nil
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local prof = { skin = "modern", deEnabled = true }
	for k, v in pairs(opts.prof or {}) do prof[k] = v end
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = prof }, whatsNewSeen = "9.9.9", quickOffered = true }
	_G.GuildBankFrame, _G.MailFrame = nil, nil
	_G.IsSpellKnown = function(id) return id == DEID end
	_G.GetNumSkillLines = function() return 2 end
	_G.GetSkillLineInfo = function(i) if i == 1 then return "Professions", true end return "Enchanting", false, nil, 300 end
	_G.GetSpellInfo = function(id) if id == DEID then return "Disenchant" end end
	_G.RegisterStateDriver = function() end
	_G.UnregisterStateDriver = function() end
	_G.GetMoneyString = function(c) return ("%dg %ds %dc"):format(math.floor(c / 10000), math.floor(c / 100) % 100, c % 100) end
	_G.LOOT_ITEM_SELF = "You receive loot: %s."; _G.LOOT_ITEM_SELF_MULTIPLE = "You receive loot: %sx%d."
	_G.LOOT_ITEM_PUSHED_SELF = "You receive item: %s."; _G.LOOT_ITEM_PUSHED_SELF_MULTIPLE = "You receive item: %sx%d."
	_G.issecretvalue = opts.secret
	C_Container.GetContainerItemPurchaseInfo = nil
	local realInfo = C_Item.GetItemInfo
	C_Item.GetItemInfo = function(link) local id = tonumber(tostring(link):match("item:(%d+)")) or link; if MATNAMES[id] then return MATNAMES[id], nil, id == 10978 and 3 or 1 end return realInfo(link) end
	_G.Auctionator = { API = { v1 = {
		GetAuctionPriceByItemLink = function(_, link) local id = tonumber(link:match("item:(%d+)")); return id and PRICES[id] end,
		GetAuctionPriceByItemID = function(_, id) return PRICES[id] end,
		GetAuctionAgeByItemLink = function() return nil end,
	} } }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	for _ = 1, 10 do M.runTimers() end
	local DE = n.Disenchant
	if opts.show ~= false then DE:Show(); M.runTimers() end
	return n, M, DE
end
local function pump(M) for _ = 1, 20 do M.runTimers() end end
local function put(M, slot, item) M.put(0, slot, deep(item)) end
local function recOf(n, id, slot) for _, r in ipairs(n.items) do if r.itemID == id and (not slot or r.slot == slot) then return r end end end
local function lootLine(M, id, count)
	M.fire("CHAT_MSG_LOOT", ("You receive loot: |cffffffff|Hitem:%d:0:0:0:0:0:0:0|h[mat]|h|r%s."):format(id, count > 1 and ("x" .. count) or ""))
end
local function lock(M, bag, slot, on) M.bags[bag][slot].locked = on and true or nil end
-- A Disenchant cast outside the Helper, as the game runs it. o.target: the name the game gives; o.lock: { bag, slot } the
-- piece the game locks; o.lockLate: the lock only after the cast started; o.loot: materials; o.gone: the slot emptied.
local function castDirect(M, o)
	local at = o.lock
	if at and not o.lockLate then lock(M, at[1], at[2], true); M.fire("ITEM_LOCK_CHANGED", at[1], at[2]) end
	M.fire("UNIT_SPELLCAST_SENT", "player", o.target or "", "cast", DEID)
	M.fire("UNIT_SPELLCAST_START", "player", "cast", DEID)
	if at and o.lockLate then lock(M, at[1], at[2], true); M.fire("ITEM_LOCK_CHANGED", at[1], at[2]) end
	if o.fail then M.fire(o.fail, "player", "cast", DEID); if at then lock(M, at[1], at[2], false) end return end
	M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", DEID)
	for _, l in ipairs(o.loot or {}) do lootLine(M, l[1], l[2]) end
	local gone = o.gone or at
	if gone then M.bags[gone[1]][gone[2]] = nil end
	M.fire("BAG_UPDATE_DELAYED"); M.fire("LOOT_CLOSED"); pump(M)
end
-- the same piece through the Helper's own button
local function castHelper(M, DE, loot)
	local b, e = DE:Button(), DE.current
	b:GetScript("PreClick")(b)
	M.fire("UNIT_SPELLCAST_SENT", "player", e.name, "cast", DEID)
	M.fire("UNIT_SPELLCAST_START", "player", "cast", DEID)
	M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", DEID)
	for _, l in ipairs(loot or {}) do lootLine(M, l[1], l[2]) end
	M.bags[e.bag][e.slot] = nil; M.fire("BAG_UPDATE_DELAYED"); M.fire("LOOT_CLOSED"); pump(M)
end
local function logText(DE)
	local t = {}
	for key, e in pairs(DE:Log()) do
		local mats = {}
		for id, total in pairs(type(e) == "table" and e.mats or {}) do mats[#mats + 1] = id .. "=" .. total end
		table.sort(mats)
		t[#t + 1] = tostring(key) .. " n=" .. tostring(type(e) == "table" and e.n) .. " [" .. table.concat(mats, ",") .. "]"
	end
	table.sort(t)
	return table.concat(t, " | ")
end
local function statText(st) return ("n=%d cn=%d vendor=%d ah=%d alt=%d"):format(st.n or 0, st.cn or 0, st.vendor or 0, st.ah or 0, st.alt or 0) end

------------------------------------------------------------------------
-- 5. A disenchant cast outside the Helper: counted by the piece the cast locked
------------------------------------------------------------------------
do
	-- the same dagger, once through the Helper's own button and once straight from the bags: the same records
	local function stock(M) put(M, 1, BOOTS); put(M, 2, DAGGER); put(M, 3, CLOTH) end
	local nH, MH, DEH = hBoot(stock)
	for _, e in ipairs(DEH.entries or {}) do if e.itemID == 7002 then DEH:Select(e) end end
	check(DEH.current and DEH.current.itemID == 7002, "(setup) the Helper has the dagger on its button")
	local heldH, seenH = DEH.current, nil
	local noteH = DEH.NoteDisenchanted
	DEH.NoteDisenchanted = function(self, e, c) seenH = e; return noteH(self, e, c) end
	castHelper(MH, DEH, { { 10998, 2 } })
	DEH.NoteDisenchanted = noteH
	check(seenH == heldH and seenH.direct == nil, "a cast from the Helper's own button, with no lock seen: the Helper's own entry as ever, not one made up from the target's name")
	local wantLog, wantStats, wantPlay = logText(DEH), statText(DEH:Stats()), statText(DEH.play)
	check(wantLog ~= "" and DEH:Stats().n == 1, "(setup) through the Helper's button: counted (" .. wantLog .. "; " .. wantStats .. ")")

	local n, M, DE = hBoot(stock)
	check(logText(DE) == "" and DE:Stats().n == 0, "(setup) a fresh Helper, nothing counted")
	castDirect(M, { target = "Worn Dagger", lock = { 0, 2 }, loot = { { 10998, 2 } } })
	check(logText(DE) == wantLog, "a Disenchant cast straight on the dagger in the bags: learned exactly as the Helper's own cast is (" .. logText(DE) .. ")")
	check(statText(DE:Stats()) == wantStats and statText(DE.play) == wantPlay, "and counted the same in Results, all time and this session (" .. statText(DE:Stats()) .. ")")
	check((DE.session and DE.session.done or 0) == 1, "it is one disenchant done this session")
	check(DE.castingEntry == nil and DE.direct == nil, "and nothing is left over for the next cast")
	check(recOf(n, 7002) == nil and recOf(n, 7001) ~= nil, "(the dagger is gone from the bags, the boots are still there)")
	-- the lock arriving a moment after the cast started
	castDirect(M, { target = "", lock = { 0, 1 }, lockLate = true, loot = { { 10940, 2 } } })
	check(DE:Stats().n == 2 and (DE.session.done or 0) == 2, "the game locking the piece a moment after the cast started: counted all the same")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- what is not a disenchant's piece, and a cast that never finished
	local n, M, DE = hBoot(function(M) put(M, 1, BOOTS); put(M, 2, DAGGER); put(M, 3, CLOTH) end)
	castDirect(M, { target = "", lock = { 0, 3 }, gone = { 0, 3 } })
	check(DE:Stats().n == 0 and logText(DE) == "", "a locked stack of cloth is no disenchant's piece: nothing counted")
	put(M, 3, CLOTH); M.fire("BAG_UPDATE_DELAYED"); pump(M)
	castDirect(M, { target = "Worn Dagger", lock = { 0, 2 }, fail = "UNIT_SPELLCAST_INTERRUPTED" })
	check(DE:Stats().n == 0 and DE.direct == nil and DE.castingEntry == nil, "a cast that was interrupted: nothing counted, nothing left over")
	castDirect(M, { target = "Worn Dagger", lock = { 0, 2 }, fail = "UNIT_SPELLCAST_FAILED" })
	castDirect(M, { target = "Worn Dagger", lock = { 0, 2 }, fail = "UNIT_SPELLCAST_FAILED_QUIET" })
	check(DE:Stats().n == 0 and DE.direct == nil, "nor one that failed, with a word or without")
	-- two pieces locked at once: which is the cast's can't be told by the lock
	lock(M, 0, 1, true)
	castDirect(M, { target = "", lock = { 0, 2 }, gone = { 0, 2 } })
	check(DE:Stats().n == 0, "two pieces of gear locked at once and no name to go by: not counted, rather than guessed")
	lock(M, 0, 1, false)
	-- a cast sent long ago that never ended, then a success out of nowhere
	put(M, 2, DAGGER); M.fire("BAG_UPDATE_DELAYED"); pump(M)
	lock(M, 0, 2, true)
	M.fire("UNIT_SPELLCAST_SENT", "player", "Worn Dagger", "cast", DEID)
	M.gameTime = M.gameTime + 60
	M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", DEID); pump(M)
	check(DE:Stats().n == 0, "a cast sent a minute ago is not taken for the one that just succeeded")
	lock(M, 0, 2, false)
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 6. By the name of the cast's target; sure or nothing; the Helper's own button as ever
------------------------------------------------------------------------
do
	local n, M, DE = hBoot(function(M) put(M, 1, BOOTS); put(M, 2, DAGGER); put(M, 3, CLOTH) end)
	castDirect(M, { target = "Worn Dagger", gone = { 0, 2 }, loot = { { 10998, 1 } } })
	check(DE:Stats().n == 1 and logText(DE):find("n=1", 1, true) ~= nil, "no lock seen, but the game names the cast's target and one piece of gear in the bags has that name: counted")
	castDirect(M, { target = "Burt Lazlo" })
	castDirect(M, { target = "" })
	castDirect(M, { target = "Linen Cloth" })
	check(DE:Stats().n == 1, "a name that is no gear of yours (a creature's, none at all, a stack of cloth): not counted")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- two kinds under one name: not sure; several copies of one kind: counted, without claiming which copy
	local n, M, DE = hBoot(function(M) put(M, 1, DAGGER); put(M, 2, TWIN) end)
	castDirect(M, { target = "Worn Dagger", gone = { 0, 1 } })
	check(DE:Stats().n == 0, "two different pieces under the same name: not counted, rather than filed under the wrong one")
	local n2, M2, DE2 = hBoot(function(M) put(M, 1, DAGGER); put(M, 2, DAGGER) end)
	check(DE2:NamedPiece("Worn Dagger") ~= nil and DE2:NamedPiece("Worn Dagger").guid == nil and recOf(n2, 7002).guid ~= nil,
		"several copies of one piece: counted by name, and which copy it was is not claimed (the loot window's own word on its source is not held against the cast)")
	castDirect(M2, { target = "Worn Dagger", gone = { 0, 1 }, loot = { { 10998, 1 } } })
	check(DE2:Stats().n == 1, "and so it is counted")
	check((n.errors or 0) == 0 and (n2.errors or 0) == 0, "no errors")
end
do
	-- the Helper's own button: its own entry, counted once
	local n, M, DE = hBoot(function(M) put(M, 1, BOOTS); put(M, 2, DAGGER) end)
	for _, e in ipairs(DE.entries or {}) do if e.itemID == 7002 then DE:Select(e) end end
	local held = DE.current
	local b = DE:Button()
	b:GetScript("PreClick")(b)
	check(DE.castingEntry == held, "(setup) the Helper's button pressed on the dagger")
	M.fire("UNIT_SPELLCAST_SENT", "player", "Worn Dagger", "cast", DEID)
	lock(M, 0, 2, true); M.fire("ITEM_LOCK_CHANGED", 0, 2)   -- the game locks the piece as the cast begins
	M.fire("UNIT_SPELLCAST_START", "player", "cast", DEID)
	check(DE.direct and DE.direct.entry and DE.direct.entry.bag == 0 and DE.direct.entry.slot == 2, "(setup) the locked piece is seen: the very one the Helper's button holds")
	local seen
	local note0 = DE.NoteDisenchanted
	DE.NoteDisenchanted = function(self, e, c) seen = e; return note0(self, e, c) end
	M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", DEID)
	DE.NoteDisenchanted = note0
	check(seen == held and seen.direct == nil and DE:Stats().n == 1, "a cast from the Helper's own button, its piece locked as any cast's is: the Helper's own entry, counted once")
	M.bags[0][2] = nil; M.fire("BAG_UPDATE_DELAYED"); M.fire("LOOT_CLOSED"); pump(M)
	-- a press of the Helper's button whose cast never began, then a cast straight on another piece
	put(M, 2, DAGGER); M.fire("BAG_UPDATE_DELAYED"); pump(M)
	for _, e in ipairs(DE.entries or {}) do if e.itemID == 7001 then DE:Select(e) end end
	check(DE.current and DE.current.itemID == 7001, "(setup) the boots on the Helper's button")
	b:GetScript("PreClick")(b)
	check(DE.castingEntry == DE.current, "(setup) its button pressed, and no cast began")
	local before = logText(DE)
	local seen2
	DE.NoteDisenchanted = function(self, e, c) seen2 = e; return note0(self, e, c) end
	castDirect(M, { target = "Worn Dagger", lock = { 0, 2 }, loot = { { 10998, 1 } } })
	DE.NoteDisenchanted = note0
	check(seen2 ~= nil and seen2.itemID == 7002 and seen2.direct == "lock", "a cast then made straight on the dagger is the dagger's, not the piece the Helper's button holds")
	check(DE:Stats().n == 2 and recOf(n, 7001) ~= nil, "counted once, and the boots are still in the bags")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- the Helper off: nothing is counted; a name the game won't let an addon read is not used
	local n, M, DE = hBoot(function(M) put(M, 1, BOOTS); put(M, 2, DAGGER) end, { prof = { deEnabled = false }, show = false })
	castDirect(M, { target = "Worn Dagger", lock = { 0, 2 } })
	check(DE:Stats().n == 0 and DE.direct == nil, "with the Disenchant Helper turned off in Settings nothing is counted")
	local n2, M2, DE2 = hBoot(function(M) put(M, 1, BOOTS); put(M, 2, DAGGER) end, { secret = function(v) return v == "Worn Dagger" end })
	castDirect(M2, { target = "Worn Dagger", gone = { 0, 2 } })
	check(DE2:Stats().n == 0, "a target's name the game won't let an addon read is not used")
	castDirect(M2, { target = "Sturdy Boots", lock = { 0, 1 }, loot = { { 10940, 2 } } })
	check(DE2:Stats().n == 1, "(and the lock still tells)")
	check((n.errors or 0) == 0 and (n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 7. With a gamepad, BagSmith's bags close when its button opens Blizzard's
------------------------------------------------------------------------
do
	local function boot(gameFirst)
		package.loaded.mock = nil
		local M = require("mock")
		dofile("tests/layout.lua").install(M)
		local pad = dofile("tests/controller.lua")(M, { on = true })
		_G.ContainerFrameCombinedBags = CreateFrame("Frame", "ContainerFrameCombinedBags", ContainerFrameContainer)
		ContainerFrameCombinedBags:Hide()
		M.screen = {}
		_G.UIErrorsFrame = { AddMessage = function(_, msg) M.screen[#M.screen + 1] = msg end }
		M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 })
		_G.BagSmithCharDB = { version = 1, firstSeen = {} }
		_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type" } }, whatsNewSeen = "9.9.9", quickOffered = true }
		local n = M.loadAddon("BagSmith")
		M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
		local settle = function() for _ = 1, 8 do M.runTimers() end end
		local open0, close0 = OpenAllBags, CloseAllBags
		_G.OpenAllBags = function(...) local r = open0(...); ContainerFrameCombinedBags:Show(); return r end
		_G.CloseAllBags = function(...) local r = close0(...); ContainerFrameCombinedBags:Hide(); return r end
		-- the game's own handling of its bag window as it comes onto the screen: it gives it the gamepad. gameFirst: that
		-- happens in the window's own show code, before any watch an addon put on it later has its turn
		if gameFirst then
			ContainerFrameCombinedBags:SetScript("OnShow", function(self) if self:IsVisible() then GamepadMode.FrameControlsManager:FrameShown(self) end end)
		end
		M.faithfulVisibility = true
		UIParent:Show(); ContainerFrameContainer:Show()
		return n, M, n.Window.main, settle, pad
	end
	local function bagKey(M) M.blizOpen = ContainerFrameCombinedBags:IsShown(); ToggleAllBags() end
	local function openBags(n, M, settle)
		bagKey(M); settle()
		if not n.Window:IsShown() then bagKey(M); settle() end
		n.Window:Hide(); settle(); n.Window:Show(); settle()
	end
	-- A on the gamepad while BagSmith stands ready: the game's own bag command
	local function pressA(n, M, pad, gameFirst)
		local b = pad.bindings[n.Controller.KEY_SELECT]
		if not (b and b.cmd == "OPENALLBAGS") then return false end
		bagKey(M)
		if not gameFirst and ContainerFrameCombinedBags:IsVisible() then GamepadMode.FrameControlsManager:FrameShown(ContainerFrameCombinedBags) end
		return true
	end
	for _, gameFirst in ipairs({ true, false }) do
		local way = gameFirst and "the game gives its window the gamepad before BagSmith's watch has its turn" or "BagSmith's watch has its turn first"
		local n, M, V, settle, pad = boot(gameFirst)
		local C, H, CB = n.Controller, n.Hooks, ContainerFrameCombinedBags
		openBags(n, M, settle)
		pad.select(V.frame, V.btnBlizzard); settle()
		check(H.armed == true and H.visiting == true and n.Window:IsShown(), "(setup, " .. way .. ") the gamepad on the 'Blizzard's Bags' button: BagSmith stands ready, its own bags open")
		local screen = #M.screen
		check(pressA(n, M, pad, gameFirst), "A is the game's own bag command")
		check(CB:IsVisible() and pad.focused == CB, "one press: Blizzard's bags are open and have the gamepad")
		check(H.armed == false and n.Window:IsShown(), "BagSmith has let go, and its own bags are still there in that press (they go a frame later, outside the game's opening)")
		settle()
		check(not n.Window:IsShown(), way .. ": a frame later BagSmith's own bags are closed, as with mouse and keyboard")
		check(H.visiting == true and H.armed == false and H.readyOpened == nil, "it is a visit, and nothing is left waiting")
		check(#M.screen == screen, "nothing needed saying")
		-- Blizzard's bags closed again: BagSmith is back on the next press
		bagKey(M); settle()
		check(not CB:IsVisible() and H.visiting == false, "Blizzard's bags closed: the visit is over")
		bagKey(M); settle()
		check(n.Window:IsShown() and not CB:IsVisible(), "and the next press opens BagSmith")
		check((n.errors or 0) == 0, "no errors")
	end
	-- letting go with nothing opened (the choice moves off the button): BagSmith's bags stay open
	local n, M, V, settle, pad = boot(true)
	local H = n.Hooks
	openBags(n, M, settle)
	pad.select(V.frame, V.btnBlizzard); settle()
	check(H.armed == true, "(setup) standing ready")
	local other
	for _, b in ipairs(V.used or {}) do if b.rec and b:IsShown() then other = b end end
	pad.select(V.frame, other); n.Controller:CursorChanged(); settle()
	check(H.armed == false and H.visiting == false and H.readyOpened == nil and n.Window:IsShown(), "the choice moved off the button with nothing opened: BagSmith stands in again, its bags still open")
	-- closing BagSmith's own bags while standing ready: nothing is left waiting
	pad.select(V.frame, V.btnBlizzard); settle()
	n.Window:Hide(); settle()
	check(H.armed == false and H.visiting == false and H.readyOpened == nil, "BagSmith's bags closed while standing ready: let go, nothing waiting")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 8. The build
------------------------------------------------------------------------
do
	local toc = readAll("BagSmith/BagSmith.toc")
	check(toc:find("\n## Version: 2%.7%.0%-beta[6-9]") or toc:find("\n## Version: 2%.7%.0%-beta%d%d") or toc:find("\n## Version: 2%.7%.%d+\n") or toc:find("\n## Version: 2%.7%.[1-9]%d*%-beta%d+\n") or toc:find("## Version: 2%.[8-9]") or toc:find("## Version: [3-9]%."), "the version: 2.7.0-beta6 or later")   -- (by design since 2.7.1-beta1: a later patch's beta counts as later, and a patch's section sits above 2.7.0's in the changelog)
	local src = readAll("BagSmith/Frames/Window.lua")
	local at = src:find("-- Any other loot window, in front of BagSmith's windows too (2.7.0-beta6; beta5's way is gone)", 1, true)
	check(at ~= nil, "the part for any other loot window is in Frames/Window.lua, after the game's")
	local code = (src:sub(at or 1)):gsub("%-%-[^\n]*", "")
	check(not code:find("hooksecurefunc", 1, true) and not code:find("HookScript", 1, true) and not code:find("f.Raise", 1, true) and not code:find("f.SetFrameLevel", 1, true)
		and not code:find("f:SetFrameStrata", 1, true) and not code:find("f:Raise", 1, true) and not code:find("f:SetFrameLevel", 1, true),
		"beta5's way is gone: nothing of another addon's window is raised, given a level, moved between layers or hooked")
	local log = readAll("BagSmith/CHANGELOG.md")
	local top = log:sub(1, (log:find("\n## 2%.6%.0\n") or #log))
	local flat = top:gsub("\n  ", " ")
	check((top:find("^## 2%.7%.0\n") or top:find("\n## 2%.7%.0\n")) and flat:find("\n- The loot window now stays in front of your bags, whether it is the game's own or another addon's. If the two share a spot on your screen, your loot is always in plain view.\n", 1, true) ~= nil,   -- (by design since 2.7.1-beta1: a later patch's beta counts as later, and a patch's section sits above 2.7.0's in the changelog)
		"the changelog: the loot window stays in front, the game's own or another addon's")
	check(flat:find("\n- The Disenchant Helper now counts every disenchant, not only the ones started with its 'Disenchant' button. Disenchant something straight from your bags and it still learns from the result.\n", 1, true) ~= nil,
		"the changelog: the Disenchant Helper counts every disenchant")
	check(not top:find("\226\128\148", 1, true), "no em dash in it")
end
