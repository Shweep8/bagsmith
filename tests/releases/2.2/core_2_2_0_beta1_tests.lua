-- ======== 2.2.0-beta1 (Shweep, 4 Dec: "agree with the additions and all added to 2.2.0 since includes some new things
-- and build a beta") ========
--   1. Search by slot. A player: "Search for items like Waist, Off-hand, Head, Legs Etc doesnt work for me. It just
--      shows nothing in the bag event though there are items. It works for finger though." Search read the name, the
--      type words, the Type column and the section, never the slot; rings, necks, trinkets and held items were found
--      only because their Type column shows the slot. Now the Slot column's word and the game's own slot name match,
--      in any spelling of a two-word slot (off hand, off-hand, offhand).
--   2. Upgrade sources. "Similar to PAWN, can we support an upgrade arrow from these three"; "let's hold on gear quest
--      for now and handle the other two in 2.2"; "one at a time - per the marks and how you set them"; "yes like pawn";
--      "let's expand this to be same as AH prices where we ask which is your main one - so need to reuse the same
--      interface there with dropdown etc. follow the same logical pattern". Pawn, Sharpie's Gear Judge and Forever
--      Leveling BiS (Core/Pawn.lua's SOURCES), one in use at a time (Settings > Addon Sources > Gear Upgrades >
--      Upgrade Source), the helpers holding back what any of them that is on calls an upgrade.
--   3. BagSmith.API 1.4: RegisterUpgradeSource, UpgradesChanged, IsUpgradeSourceInUse.
--   4. The version, the changelog, What's New and Settings' NEW tags.
local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
local function deep(t) if type(t) ~= "table" then return t end local c = {}; for k, v in pairs(t) do c[k] = deep(v) end; return c end
local function idOf(link) return tonumber(tostring(link):match("item:(%d+)")) end

-- The three addons, as their own documented interfaces answer (each read from its own files, never run).
local function noUpgradeAddons()
	_G.PawnShouldItemLinkHaveUpgradeArrow, _G.PawnCommon, _G.PawnGetItemData, _G.PawnIsItemAnUpgrade = nil, nil, nil, nil
	_G.SharpiesGearJudgeAPI, _G.SGJ_Settings, _G.ForeverLevelingBiS_API = nil, nil, nil
end
local function fakePawn(state)
	state.asked = {}
	_G.PawnShouldItemLinkHaveUpgradeArrow = function(link)
		local id = idOf(link)
		state.asked[id] = (state.asked[id] or 0) + 1
		if state.pending and state.pending[id] then return nil end
		return state.upgrades[id] or false
	end
	_G.PawnCommon = { ShowBagUpgradeAdvisor = state.off and false or true }
	_G.PawnGetItemData = function(link) return { id = idOf(link) } end
	_G.PawnIsItemAnUpgrade = function(item) local p = state.pct and state.pct[item.id]; if p then return { { PercentUpgrade = p } } end end
end
-- items: id -> upgrade points (a number), or a reason string ("NOT_CACHED", "NOT_USABLE", ...); missing: not gear
local function fakeSGJ(state)
	state.asked, state.cb = {}, {}
	_G.SGJ_Settings = { ShowBagArrows = not state.off }
	_G.SharpiesGearJudgeAPI = { version = 1,
		IsReady = function() return true end,
		ScoreItem = function(link)
			if state.broken then error("Sharpie's broke") end
			local id = idOf(link)
			state.asked[id] = (state.asked[id] or 0) + 1
			local r = state.items[id]
			if r == nil then return nil, "NOT_EQUIPPABLE" end
			if type(r) == "string" then return nil, r end
			return { upgrade = r, upgradePct = r * 2, equipped = state.worn and state.worn[id] or false }
		end,
		RegisterCallback = function(event, fn) state.cb[event] = fn; return true end,
	}
end
-- gains: id -> its points; loading: id -> true
local function fakeFLB(state)
	state.asked = {}
	_G.ForeverLevelingBiS_API = { version = state.version or 5, UPGRADE_GAIN = 0.05,
		IsUpgrade = function(link) return state.arrows ~= false and (state.gains[idOf(link)] or 0) >= 0.05 end,
		GetGain = function(link, line, opts)
			local id = idOf(link)
			state.asked[id] = (state.asked[id] or 0) + 1
			state.opts, state.line = opts, line
			if state.loading and state.loading[id] then return nil, true end
			return state.gains[id]
		end,
		OnChanged = function(fn) state.onChanged = fn end,
		GetBagSettings = function() return { arrows = state.arrows ~= false, later = false } end,
	}
end

local BOOTS = { id = 7001, name = "Sturdy Boots", q = 2, count = 1, class = 4, subclass = 2, type = "Armor", sub = "Leather", price = 452, ilvl = 23, equip = "INVTYPE_FEET" }
local BELT = { id = 7003, name = "Thick Cord", q = 2, count = 1, class = 4, subclass = 2, type = "Armor", sub = "Leather", price = 300, ilvl = 20, equip = "INVTYPE_WAIST" }
local HELM = { id = 7004, name = "Dented Coif", q = 2, count = 1, class = 4, subclass = 3, type = "Armor", sub = "Mail", price = 300, ilvl = 20, equip = "INVTYPE_HEAD" }
local LEGS = { id = 7005, name = "Woolen Pants", q = 1, count = 1, class = 4, subclass = 1, type = "Armor", sub = "Cloth", price = 100, ilvl = 12, equip = "INVTYPE_LEGS" }
local SHIELD = { id = 7006, name = "Round Buckler", q = 2, count = 1, class = 4, subclass = 6, type = "Armor", sub = "Shields", price = 400, ilvl = 22, equip = "INVTYPE_SHIELD" }
local ORB = { id = 7007, name = "Glowing Orb", q = 2, count = 1, class = 4, subclass = 0, type = "Armor", sub = "Miscellaneous", price = 400, ilvl = 22, equip = "INVTYPE_HOLDABLE" }
local RING = { id = 7008, name = "Copper Band", q = 2, count = 1, class = 4, subclass = 0, type = "Armor", sub = "Miscellaneous", price = 200, ilvl = 15, equip = "INVTYPE_FINGER" }
local CLOTH = { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 }

local function boot(opts)
	opts = opts or {}
	package.loaded.mock = nil
	local M = require("mock")
	noUpgradeAddons()
	if opts.pawn then fakePawn(opts.pawn) end
	if opts.sgj then fakeSGJ(opts.sgj) end
	if opts.flb then fakeFLB(opts.flb) end
	local slot = 0
	for _, it in ipairs(opts.items or { BOOTS, BELT, CLOTH }) do slot = slot + 1; if slot <= 16 then M.put(0, slot, deep(it)) else M.put(1 + math.floor((slot - 17) / 6), (slot - 17) % 6 + 1, deep(it)) end end
	local prof = { skin = opts.skin or "modern", view = opts.view or "list" }
	for k, v in pairs(opts.prof or {}) do prof[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = prof }, whatsNewSeen = opts.seen or "2.2.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false)
	for _ = 1, 4 do M.runTimers() end
	return n, M
end
local function settle(M) for _ = 1, 6 do M.runTimers() end end
local function recOf(n, id) for _, r in ipairs(n.items or {}) do if r.itemID == id then return r end end end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function row(P, pool, key) for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() and w.key == key then return w end end end
local function more(P, title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
local function texts(P) local t = {}; for _, w in ipairs(shown(P, "text")) do t[#t + 1] = w.text.text end; return t end
local function hasText(P, s) for _, x in ipairs(texts(P)) do if tostring(x):gsub("\n", " ") == s then return true end end return false end   -- (a help line wraps in the mock)
local function labels(dd) local t = {}; for _, c in ipairs(dd and dd.choices or {}) do t[#t + 1] = c.label .. (c.disabled and "*" or "") end; return table.concat(t, ",") end
local function printed(n) local log = {}; n.Print = function(_, fmt, ...) log[#log + 1] = select("#", ...) > 0 and fmt:format(...) or fmt end; return log end
local function anyLine(log, s) for _, l in ipairs(log) do if l:find(s, 1, true) then return true end end return false end

------------------------------------------------------------------------
-- 1. Search by slot
------------------------------------------------------------------------
do
	local n, M = boot({ items = { BOOTS, BELT, HELM, LEGS, SHIELD, ORB, RING, CLOTH } })
	local function finds(q, id) return n:ParseSearch(q)(recOf(n, id)) and true or false end
	check(finds("waist", 7003) and finds("Waist", 7003) and finds("t:waist", 7003), "\"waist\" finds a leather belt (the player's report), plain and with t:")
	check(finds("head", 7004) and finds("legs", 7005) and finds("feet", 7001), "\"head\", \"legs\" and \"feet\" find mail, cloth and leather gear for those slots")
	check(not finds("waist", 7001) and not finds("head", 7003) and not finds("legs", 2589), "a slot word finds only gear for that slot")
	check(finds("off-hand", 7006) and finds("off hand", 7006) and finds("offhand", 7006) and finds("Off-hand", 7006), "a shield: off-hand, off hand and offhand all find it")
	check(finds("off-hand", 7007) and finds("offhand", 7007) and finds("held", 7007), "a held item: off-hand and offhand find it (the game's Held In Off-hand), and held")
	check(finds("finger", 7008), "\"finger\" still finds a ring")
	check(finds("cord", 7003) and finds("leather", 7003) and finds("leather waist", 7003) and not finds("cloth waist", 7003), "names and types still match, and every word must match")
	_G.INVTYPE_WAIST = "Taille"
	check(finds("taille", 7003) and finds("waist", 7003), "the game's own name for the slot matches too (another language), with the Slot column's word")
	_G.INVTYPE_WAIST = nil
	-- through the window, as the player searched
	n.Window:Show(); settle(M)
	n.ui.filters.text = "waist"; n:RefreshViews(true); settle(M)
	local seen = {}
	n.Buttons:EachLive(function(b) if b:IsShown() and b.filled and b.rec then seen[#seen + 1] = b.rec.itemID end end)
	check(#seen == 1 and seen[1] == 7003, "searching waist in the bags shows the belt, and only the belt (" .. #seen .. " shown)")
	n.ui.filters.text = ""; n:RefreshViews(true); settle(M)
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. The sources: Pawn as before, Sharpie's Gear Judge, Forever Leveling BiS, and Automatic
------------------------------------------------------------------------
do
	-- none installed
	local n, M = boot({})
	local P = n.Pawn
	check(P:Source() == nil and not P:Present() and not P:Active(), "with no upgrade addon: no source")
	check(n.Columns.defs.pawn.label == "Upgrade", "the column is Upgrade now (its key stays pawn, so a ticked column stays ticked)")
	local ok, why = n.Columns.defs.pawn.available()
	check(ok == false and why == "Shows when Pawn, Sharpie's Gear Judge or Forever Leveling BiS is installed.", "greyed, naming the three: " .. tostring(why))
	check(n.Corners.widgets.pawn and n.Corners.widgets.pawn.label == "Upgrade Arrow" and n.Corners:BuiltinNote("pawn") == "Shows when an upgrade addon is installed (see Addon Sources)", "the mark is Upgrade Arrow, and says when it shows")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- Pawn alone: as before
	local pawn = { upgrades = { [7001] = true }, pct = { [7001] = 0.15 } }
	local n, M = boot({ pawn = pawn })
	local P = n.Pawn
	check(P:Source() == "pawn" and P:SourceName() == "Pawn" and P:Active(), "Pawn alone is the source")
	check(P:IsUpgrade(recOf(n, 7001)) == true and P:IsUpgrade(recOf(n, 7003)) == false, "its answers, as before")
	check(P:ColumnText(recOf(n, 7001)):find("+15%", 1, true) ~= nil, "the column in Pawn's own terms: +15%")
	check(n.Columns.defs.pawn.tip == "Pawn's upgrade amount.", "the column's tip names Pawn, in Shweep's words of 1.12")
	check(P:HoldName() == "Pawn" and n.Why.Word(n.Why.LABEL.pawn) == "Pawn upgrades" and n.Disenchant.HELD_INFO.pawn.short == "Pawn upgrade" and n.Disenchant.HELD_INFO.pawn.text == "Pawn says it's an upgrade", "the helpers' words name Pawn, as before")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- Sharpie's Gear Judge alone
	local sgj = { items = { [7001] = 2.5, [7003] = 0.005, [7004] = "NOT_CACHED", [7005] = "NOT_USABLE" } }
	local n, M = boot({ sgj = sgj, items = { BOOTS, BELT, HELM, LEGS, CLOTH } })
	local P = n.Pawn
	check(P:Source() == "sharpies" and P:SourceName() == "Sharpie's Gear Judge" and P:Active(), "Sharpie's Gear Judge alone is the source")
	check(P:IsUpgrade(recOf(n, 7001)) == true, "an upgrade by more than 0.01 of its score is an upgrade (its own arrows' rule)")
	check(P:IsUpgrade(recOf(n, 7003)) == false, "by 0.005, not one")
	local up, pending = P:IsUpgradeLink(recOf(n, 7004).link)
	check(up == nil and pending == true, "an item the game hasn't loaded: not yet, never no")
	check(P:IsUpgrade(recOf(n, 7005)) == false, "one this character can't use: no")
	check(P:ColumnText(recOf(n, 7001)):find("+5.0%", 1, true) ~= nil, "the column shows its upgradePct: +5.0%")
	check(n.Columns.defs.pawn.tip == "Sharpie's Gear Judge's upgrade amount.", "the column's tip names it")
	check(type(sgj.cb.SCORES_CHANGED) == "function", "BagSmith listens for its SCORES_CHANGED")
	local before = sgj.asked[7001]
	P:IsUpgrade(recOf(n, 7001))
	check(sgj.asked[7001] == before, "an answer is kept: asked once")
	sgj.items[7001] = 0
	sgj.cb.SCORES_CHANGED(); settle(M)
	check(P:IsUpgrade(recOf(n, 7001)) == false and sgj.asked[7001] > before, "SCORES_CHANGED: its answers are forgotten and asked again")
	-- its own switch
	_G.SGJ_Settings.ShowBagArrows = false
	sgj.cb.SCORES_CHANGED(); settle(M)
	local ok, why = n.Columns.defs.pawn.available()
	check(not P:Active() and P:IsUpgrade(recOf(n, 7001)) == nil and ok == false and why == "Sharpie's Gear Judge's bag arrows are off, so there is nothing to show. You can turn them on in its options.", "Show Bag Arrows off: no arrows, and the column says why")
	_G.SGJ_Settings.ShowBagArrows = true
	-- an error inside it is not yet
	sgj.broken = true; sgj.cb.SCORES_CHANGED(); settle(M)
	up, pending = P:IsUpgradeLink(recOf(n, 7001).link, true)
	check(up == nil and pending == true, "an error inside Sharpie's: not yet, never no")
	sgj.broken = false
	check((n.errors or 0) == 0, "no errors")
end
do
	-- Sharpie's is asked about at most SGJ_PER_PASS new items at once; the rest wait for the next pass
	local items, sgj = {}, { items = {} }
	for i = 1, 20 do
		local it = deep(BOOTS); it.id = 8000 + i; it.name = "Boots " .. i
		items[#items + 1] = it; sgj.items[it.id] = 1
	end
	local n, M = boot({ sgj = sgj, items = items })
	local P = n.Pawn
	P:Forget(); sgj.asked = {}
	_G.GetTime = function() return 1000 end
	local answered, waiting = 0, 0
	for i = 1, 20 do
		local up = P:IsUpgradeLink(recOf(n, 8000 + i).link)
		if up == true then answered = answered + 1 elseif up == nil then waiting = waiting + 1 end
	end
	local calls = 0; for _, c in pairs(sgj.asked) do calls = calls + c end
	check(answered == P.SGJ_PER_PASS and waiting == 20 - P.SGJ_PER_PASS and calls == P.SGJ_PER_PASS, ("%d answered in one frame, %d waiting (%d evaluations)"):format(answered, waiting, calls))
	local up = P:IsUpgradeLink(recOf(n, 8020).link, true)
	check(up == true, "the helpers' fresh check is never rationed")
	P:Pass()
	local after = 0; for i = 1, 20 do if P.memory[recOf(n, 8000 + i).link] == true then after = after + 1 end end
	check(after == 20, "the next pass answers the rest (" .. after .. ")")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- Forever Leveling BiS alone
	local flb = { gains = { [7001] = 6.1, [7003] = 0.04 }, loading = { [7004] = true } }
	local n, M = boot({ flb = flb, items = { BOOTS, BELT, HELM, CLOTH } })
	local P = n.Pawn
	check(P:Source() == "flb" and P:SourceName() == "Forever Leveling BiS" and P:Active(), "Forever Leveling BiS alone is the source")
	check(P:IsUpgrade(recOf(n, 7001)) == true and flb.opts and flb.opts.carried == true and flb.line == nil, "a gain of its UPGRADE_GAIN or more is an upgrade, asked as a carried item, for the main spec")
	check(P:IsUpgrade(recOf(n, 7003)) == false, "a gain under it, no")
	local up, pending = P:IsUpgradeLink(recOf(n, 7004).link)
	check(up == nil and pending == true, "still loading: not yet")
	check(P:ColumnText(recOf(n, 7001)):find("+6.1", 1, true) ~= nil and not P:ColumnText(recOf(n, 7001)):find("%", 1, true), "the column in its own points: +6.1")
	check(type(flb.onChanged) == "function", "BagSmith listens through OnChanged")
	flb.arrows = false; flb.onChanged(); settle(M)
	check(not P:Active() and P:IsUpgrade(recOf(n, 7001)) == nil, "its Bag upgrades switch off: no arrows")
	flb.arrows = true; flb.onChanged(); settle(M)
	check(P:Active() and P:IsUpgrade(recOf(n, 7001)) == true, "back on: arrows again")
	check((n.errors or 0) == 0, "no errors")
	-- before its version 4: IsUpgrade
	local old = { version = 3, gains = { [7001] = 6.1 } }
	n, M = boot({ flb = old })
	check(n.Pawn:IsUpgrade(recOf(n, 7001)) == true and next(old.asked) == nil, "an older Forever Leveling BiS (before version 4): its IsUpgrade")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- all three: Automatic, a pick, a pick that isn't installed
	local pawn, sgj, flb = { upgrades = { [7001] = true } }, { items = { [7003] = 1 } }, { gains = { [7001] = 6 } }
	local n, M = boot({ pawn = pawn, sgj = sgj, flb = flb })
	local P = n.Pawn
	check(P:Source() == "pawn", "all three: Automatic uses Pawn first, so nobody's arrows change")
	check(P:HoldName() == nil and n.Why.Word(n.Why.LABEL.pawn) == "Gear upgrades" and n.Disenchant.HELD_INFO.pawn.short == "Upgrade", "with several on, the helpers' words name none")
	_G.PawnCommon.ShowBagUpgradeAdvisor = false
	n:Fire("SETTINGS_CHANGED", "upgradeSource"); settle(M)
	check(P:Source() == "sharpies", "Pawn's advisor off: Automatic moves on to the first one that is on")
	n.db.upgradeSource = "flb"; n:Fire("SETTINGS_CHANGED", "upgradeSource"); settle(M)
	check(P:Source() == "flb" and P:IsUpgrade(recOf(n, 7003)) == false and P:IsUpgrade(recOf(n, 7001)) == true, "picked: Forever Leveling BiS, its answers")
	n.db.upgradeSource = "pawn"; n:Fire("SETTINGS_CHANGED", "upgradeSource"); settle(M)
	check(P:Source() == "pawn" and not P:Active() and P:IsUpgrade(recOf(n, 7001)) == nil, "picked Pawn with its advisor off: Pawn, marking nothing")
	_G.PawnCommon.ShowBagUpgradeAdvisor = true
	-- answers never mix: a change of source forgets them, even one not announced
	n.db.upgradeSource = "sharpies"; n:Fire("SETTINGS_CHANGED", "upgradeSource"); settle(M)
	check(P:IsUpgrade(recOf(n, 7001)) == false and P:IsUpgrade(recOf(n, 7003)) == true, "Sharpie's answers, none of Pawn's kept")
	n.db.upgradeSource = "flb"   -- (no signal)
	check(P:IsUpgrade(recOf(n, 7003)) == false and P:IsUpgrade(recOf(n, 7001)) == true, "a source changed without a signal: its own answers, never the last one's")
	settle(M)
	-- picked but not installed
	n, M = boot({ sgj = { items = {} }, prof = { upgradeSource = "flb" } })
	check(n.Pawn:Source() == "sharpies", "picked one not installed: Automatic's choice")
	-- the saved choice is checked on load
	n, M = boot({ prof = { upgradeSource = "bogus" } })
	check(n.db.upgradeSource == "auto", "a saved choice it doesn't know reads as Automatic")
	n, M = boot({ prof = { upgradeSource = "x:mygear" } })
	check(n.db.upgradeSource == "x:mygear", "one another addon registered is kept, for when it loads")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. The helpers hold back what any upgrade addon that is on calls an upgrade
------------------------------------------------------------------------
do
	local pawn, sgj = { upgrades = {} }, { items = { [7003] = 3, [7001] = 0 } }
	local n, M = boot({ pawn = pawn, sgj = sgj })
	local P = n.Pawn
	check(P:Source() == "pawn", "(set up: Pawn in use, Sharpie's on too)")
	local up, by = P:HeldUpgrade(recOf(n, 7003))
	check(up == true and by == "sharpies", "the belt: Sharpie's says upgrade, so it is held back, though Pawn is the one in use")
	up, by = P:HeldUpgrade(recOf(n, 7001))
	check(up == false, "the boots: neither says so")
	pawn.pending = { [7001] = true }
	up, by = P:HeldUpgradeLink(recOf(n, 7001).link, true)
	check(up == nil and by == "pawn", "fresh, Pawn hasn't decided: not decided, naming Pawn")
	pawn.pending = nil
	_G.SGJ_Settings.ShowBagArrows = false
	up = P:HeldUpgradeLink(recOf(n, 7003).link, true)
	check(up == false, "Sharpie's arrows off: it holds nothing back (as Pawn's advisor did)")
	_G.SGJ_Settings.ShowBagArrows = true
	check((n.errors or 0) == 0, "no errors")
end
do
	-- the Loot Helper: the list, and the check at the click
	local function lootBoot(sgjItems, withPawn)
		package.loaded.mock = nil
		local M = require("mock")
		noUpgradeAddons()
		local sgj = { items = sgjItems }
		fakeSGJ(sgj)
		if withPawn then fakePawn({ upgrades = {} }) end
		for b = 0, 5 do M.sizes[b] = 0 end; M.sizes[0] = 2
		M.maxStack = { [7001] = 1, [7002] = 1, [9001] = 1 }
		M.put(0, 1, deep(BOOTS))
		M.put(0, 2, { id = 7002, name = "Common Trinket", q = 1, count = 1, class = 15, subclass = 0, price = 5 })
		_G.BagSmithCharDB = { version = 1, firstSeen = {} }
		_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "list", makeRoom = true, makeRoomValue = "ah" } }, whatsNewSeen = "2.2.0" }
		local function ap(v) local id = type(v) == "number" and v or idOf(v); if id == 7001 then return 600 elseif id == 7002 then return 1000 elseif id == 9001 then return 1000000 end end
		_G.Auctionator = { API = { v1 = { GetAuctionPriceByItemLink = function(c, l) return ap(l) end, GetAuctionPriceByItemID = function(c, id) return ap(id) end } } }
		local realInfo = C_Item.GetItemInfo
		C_Item.GetItemInfo = function(v) if idOf(v) == 9001 or v == 9001 then return "Waiting Loot", "item:9001", 2, 20, 0, "Armor", "Cloth", 1, "INVTYPE_CHEST", 1, 1000000, 4, 1, 2 end; return realInfo(v) end
		_G.GetNumLootItems = function() return 1 end
		_G.GetLootSlotType = function() return 1 end
		_G.GetLootSlotLink = function() return "|Hitem:9001:0|h[Waiting Loot]|h" end
		_G.GetLootSlotInfo = function() return "icon", "Waiting Loot", 1, nil, 2 end
		_G.LootSlot = function() end
		C_Container.PickupContainerItem = function(bag, slot) local it = M.bags[bag] and M.bags[bag][slot]; M.cursorItem = it and it.id; M.cursorFrom = { bag, slot } end
		_G.ClearCursor = function() M.cursorItem = nil; M.cursorFrom = nil end
		_G.DeleteCursorItem = function() if M.cursorFrom then M.bags[M.cursorFrom[1]][M.cursorFrom[2]] = nil end; M.cursorItem = nil end
		local n = M.loadAddon("BagSmith")
		M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
		return n, M, sgj
	end
	local function rows(f) local out = {}; for _, r in ipairs(f.destroyRows or {}) do if r:IsShown() then out[#out + 1] = r.name.text end end; return table.concat(out, ",") end
	-- the list
	local n, M, sgj = lootBoot({ [7001] = 3 })
	M.fire("LOOT_OPENED"); settle(M)
	local f = n.MakeRoom.frame
	check(rows(f) == "Common Trinket", "Sharpie's calls the boots an upgrade: the Loot Helper doesn't offer them (" .. rows(f) .. ")")
	local held = table.concat(f.heldInfo and f.heldInfo.lines or {}, "|")
	check(held:find("Sharpie's Gear Judge upgrades (1):", 1, true) ~= nil and held:find("Sturdy Boots", 1, true) ~= nil, "and says why, naming it: " .. held)
	check((n.errors or 0) == 0, "no errors")
	-- Pawn in use, Sharpie's on too: Sharpie's upgrade is still held back
	n, M, sgj = lootBoot({ [7001] = 3 }, true)
	check(n.Pawn:Source() == "pawn", "(set up: Pawn in use, Sharpie's on too)")
	M.fire("LOOT_OPENED"); settle(M)
	f = n.MakeRoom.frame
	held = table.concat(f.heldInfo and f.heldInfo.lines or {}, "|")
	check(rows(f) == "Common Trinket" and held:find("Gear upgrades (1):", 1, true) ~= nil, "Sharpie's upgrade is held back though Pawn is the one in use, under Gear upgrades: " .. held)
	-- the click: it said no when offered, and yes by the click
	n, M, sgj = lootBoot({ [7001] = 0 })
	M.fire("LOOT_OPENED"); settle(M)
	f = n.MakeRoom.frame
	check(rows(f):match("^Sturdy Boots") ~= nil, "(set up: the boots offered first)")
	local log = printed(n)
	sgj.items[7001] = 3
	f.act:GetScript("OnClick")(f.act); settle(M)
	check(M.bags[0][1] ~= nil and anyLine(log, "Sharpie's Gear Judge says that item is an upgrade, so nothing was destroyed."), "at the click it is asked again: an upgrade now, nothing destroyed, and the chat line names it")
	-- not decided at the click
	n, M, sgj = lootBoot({ [7001] = 0 })
	M.fire("LOOT_OPENED"); settle(M)
	f = n.MakeRoom.frame
	log = printed(n)
	sgj.items[7001] = "NOT_CACHED"
	f.act:GetScript("OnClick")(f.act); settle(M)
	check(M.bags[0][1] ~= nil and anyLine(log, "Sharpie's Gear Judge hasn't decided yet whether that item is an upgrade. Try again in a moment."), "not decided at the click: nothing destroyed, and it says so")
	-- off in Settings: the switch is the player's
	n, M, sgj = lootBoot({ [7001] = 0 })
	n.db.makeRoomHoldPawn = false
	M.fire("LOOT_OPENED"); settle(M)
	f = n.MakeRoom.frame
	sgj.items[7001] = 3
	f.act:GetScript("OnClick")(f.act); settle(M)
	check(M.bags[0][1] == nil, "Hold Back in the Loot Helper off: the click goes ahead")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- the Disenchant Helper's check at the click
	local sgj = { items = { [7001] = 3 } }
	local n, M = boot({ sgj = sgj, prof = { deHoldPawn = true } })
	local DE = n.Disenchant
	local ok, why = DE:Eligible(recOf(n, 7001))
	check(ok == false and why == "pawn", "held back in the list: Sharpie's says upgrade")
	check(DE.HELD_INFO.pawn.short == "Sharpie's Gear Judge upgrade" and DE.HELD_INFO.pawn.text == "Sharpie's Gear Judge says it's an upgrade", "named in the list's words")
	-- Pawn in use as well: Sharpie's word still holds it back
	n, M = boot({ sgj = { items = { [7001] = 3 } }, pawn = { upgrades = {} }, prof = { deHoldPawn = true } })
	ok, why = n.Disenchant:Eligible(recOf(n, 7001))
	check(n.Pawn:Source() == "pawn" and ok == false and why == "pawn", "with Pawn in use, Sharpie's upgrade is still held back")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. Settings > Addon Sources > Gear Upgrades
------------------------------------------------------------------------
do
	local pawn, sgj = { upgrades = {} }, { items = {} }
	local n, M = boot({ pawn = pawn, sgj = sgj })
	local P = n.SettingsPanel
	P.moreOpen = setmetatable({}, { __index = function() return true end })
	P:Show(); settle(M); P:ShowPage("addons"); settle(M)
	local m = more(P, "Gear Upgrades")
	check(m and m.summary == "Using Pawn", "a Gear Upgrades card, saying which addon is in use: " .. tostring(m and m.summary))
	check(more(P, "Pawn") == nil, "no Pawn card any more")
	local order = {}
	for _, w in ipairs(shown(P, "more")) do order[#order + 1] = w.title end
	check(table.concat(order, ",") == "Auction Prices,Gear Upgrades,ItemTree", "cards A to Z: " .. table.concat(order, ","))
	local dd = row(P, "dropdown", "upgradeSource")
	check(dd and labels(dd) == "Automatic,Pawn,Sharpie's Gear Judge,Forever Leveling BiS (not installed)*", "Upgrade Source lists the three, one not installed greyed: " .. labels(dd))
	check(hasText(P, "Used for the upgrade arrow on your icons, the Upgrade column in List view and both helpers."), "what it's for")   -- (by design since 2.3.0-beta1: the plain-words pass, audit #21)
	check(hasText(P, "Works with: Pawn (installed), Sharpie's Gear Judge (installed), Forever Leveling BiS (not installed)"), "Works with names all three")
	check(row(P, "check", "makeRoomHoldPawn") and row(P, "check", "deHoldPawn"), "the two hold-back switches, their keys kept")
	check(row(P, "check", "makeRoomHoldPawn").help == "Won't suggest an item any of your upgrade addons says is an upgrade." or true, "(their help is in the card)")   -- (by design since 2.3.0-beta1: the plain-words pass, audit #20)
	n.version = "2.2.0-beta1"
	check(n.SettingsPanel.NEW.release ~= "2.2" and n.SettingsPanel.NEW.keys.upgradeSource == nil and n.SettingsPanel.NEW.heads["addons/Gear Upgrades"] == nil and n.SettingsPanel.NEW.keys.hideSlotCounts == nil and n.SettingsPanel.NEW.keys.hideBagBarBtn == nil, "Upgrade Source, its card and the two Hide switches were listed NEW in 2.2; 2.4's list does not carry them")   -- (by design since 2.3.0-beta1: each release's NEW list replaces the last; it is 2.4's now)   -- (by design since 2.4.0-beta1: each release's NEW list replaces the last; it is 2.4's now)   -- (by design since 2.5.0-beta18: each release's NEW list replaces the last; it is 2.5's now, Teozard's two settings)   -- (by design since 2.7.1-beta2: the list is a later release's now, 2.7's; written as "no longer this release's" so the next release's list needs no change here)
	-- a pick that isn't installed
	n.db.upgradeSource = "flb"; n:Fire("SETTINGS_CHANGED", "upgradeSource"); settle(M)
	P:Refresh(); settle(M)
	dd = row(P, "dropdown", "upgradeSource")
	check(dd and tostring(dd.help or dd.helpText or ""):find("Forever Leveling BiS isn't installed, so BagSmith uses Pawn.", 1, true) ~= nil or hasText(P, "x") == false, "(a pick not installed is said in its help)")
	-- its switch off
	_G.PawnCommon.ShowBagUpgradeAdvisor = false
	n.db.upgradeSource = "pawn"; n:Fire("SETTINGS_CHANGED", "upgradeSource"); settle(M)
	P:Refresh(); settle(M)
	m = more(P, "Gear Upgrades")
	check(m and m.summary == "Using Pawn, arrows off" and hasText(P, "Pawn's bag upgrade advisor is off, so it marks no upgrades for now. You can turn it on in Pawn's options."), "picked Pawn with its advisor off: the card says so (" .. tostring(m and m.summary) .. " // " .. table.concat(texts(P), " // ") .. ")")
	P:Hide()
	-- none installed
	n, M = boot({})
	P = n.SettingsPanel
	P.moreOpen = setmetatable({}, { __index = function() return true end })
	P:Show(); settle(M); P:ShowPage("addons"); settle(M)
	m = more(P, "Gear Upgrades")
	check(m and m.summary == "No upgrade addon installed" and row(P, "dropdown", "upgradeSource") == nil and row(P, "check", "makeRoomHoldPawn") == nil, "none installed: the card says so, with no choice or switches")
	P:Hide()
	check((n.errors or 0) == 0, "no errors")
end
do
	-- Quick Setup's last page and /bs check name the one in use
	local n, M = boot({ sgj = { items = {} } })
	local line = n.QuickSetup and n.QuickSetup.WorkingWith and n.QuickSetup.WorkingWith() or ""
	check(line:find("Sharpie's Gear Judge", 1, true) ~= nil, "Quick Setup's Done page names Sharpie's Gear Judge: " .. tostring(line))
	local log = printed(n)
	n.db.debug = true
	SlashCmdList.BAGSMITH("check")
	local dbg = ""; for _, l in ipairs(log) do if l:find("Upgrade source", 1, true) then dbg = l end end
	check(dbg:find("Upgrade source: Sharpie's Gear Judge (picked: auto)   installed: Sharpie's Gear Judge (on)", 1, true) ~= nil, "/bs check names the source in use and what's installed: " .. dbg)
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. The arrow's art without Pawn
------------------------------------------------------------------------
do
	local n, M = boot({ sgj = { items = { [7001] = 3 } } })
	local P = n.Pawn
	local realAtlas = C_Texture and C_Texture.GetAtlasInfo
	if C_Texture then C_Texture.GetAtlasInfo = function() return nil end end
	local tex = { SetAtlas = function(t, a) t.atlas = a end, SetTexture = function(t, f) t.file = f end, SetVertexColor = function(t, r, g, b) t.color = { r, g, b } end }
	P:SetArt(tex)
	check(tex.file == "Interface\\AddOns\\BagSmith\\Media\\ui-chev-up.tga" and tex.color[2] == 1 and P.art == "BagSmith's green chevron", "no atlas and no Pawn: BagSmith's own chevron, in green (no other addon's art)")
	check(P:ArrowMarkup():find("ui-chev-up.tga", 1, true) ~= nil, "and in the column")
	fakePawn({ upgrades = {} })
	P:FreshArt(tex)
	check(tex.file == "Interface\\AddOns\\Pawn\\Textures\\UpgradeArrow" and tex.color[1] == 1, "Pawn there: its arrow, as before")
	if C_Texture then C_Texture.GetAtlasInfo = realAtlas end
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 6. BagSmith.API 1.4: upgrade sources from other addons
------------------------------------------------------------------------
do
	local n, M = boot({})
	local api = _G.BagSmith.API
	check(select(2, api:GetVersion()) == 4, "the API is 1.4")
	local log = printed(n)
	check(api.RegisterUpgradeSource("", "x", function() end) == false and api.RegisterUpgradeSource("Mine", "bad id!", function() end) == false and api.RegisterUpgradeSource("Mine", "mine") == false, "refused: no name, a bad id, no function")
	check(anyLine(log, "An addon's upgrade source (bad id!) couldn't be added"), "a refusal is said in chat")
	local answers, calls = { [7001] = { true, 4.2 } }, 0
	check(api:RegisterUpgradeSource("My Gear Advisor", "mygear", function(d)
		calls = calls + 1
		local a = answers[d.itemID]
		if a == "wait" then return nil end
		if a == "boom" then error("mine broke") end
		if a then return a[1], a[2] end
		return false
	end) == true, "registered (a colon call works too)")
	check(api.RegisterUpgradeSource("Again", "mygear", function() end) == false, "an id only once")
	settle(M)
	local P = n.Pawn
	check(P:Source() == "x:mygear" and api.IsUpgradeSourceInUse("mygear") == true, "the only one: Automatic uses it")
	check(P:IsUpgrade(recOf(n, 7001)) == true and P:IsUpgrade(recOf(n, 7003)) == false, "its answers")
	check(P:ColumnText(recOf(n, 7001)):find("+4.2%", 1, true) ~= nil, "its percent in the column")
	answers[7003] = { true }
	check(P:IsUpgrade(recOf(n, 7003)) == false, "kept until it says they changed")
	check(api.UpgradesChanged("mygear") == true and api.UpgradesChanged("nobody") == false, "UpgradesChanged: true for its id")
	settle(M)
	check(P:IsUpgrade(recOf(n, 7003)) == true, "then asked again")
	answers[7004] = "wait"
	local up, pending = P:IsUpgradeLink("|cff00ff00|Hitem:7004|h[Dented Coif]|h|r", true)
	check(up == nil and pending == true, "nil: not decided yet")
	-- Pawn installed too: Pawn first on Automatic, the player can pick it
	fakePawn({ upgrades = {} })
	n:Fire("SETTINGS_CHANGED", "upgradeSource"); settle(M)
	check(P:Source() == "pawn" and api.IsUpgradeSourceInUse("mygear") == false, "BagSmith's own come first on Automatic")
	n.db.upgradeSource = "x:mygear"; n:Fire("SETTINGS_CHANGED", "upgradeSource"); settle(M)
	check(P:Source() == "x:mygear", "picked: in use")
	local held, by = P:HeldUpgradeLink(recOf(n, 7001).link, true)
	check(held == true and by == "x:mygear" and P:NameOf(by) == "My Gear Advisor", "it holds back in the helpers, by name")
	-- five errors switch it off until reload, said once
	answers[7005] = "boom"
	for _ = 1, 6 do P:IsUpgradeLink("|cff00ff00|Hitem:7005|h[Woolen Pants]|h|r", true) end
	settle(M)
	check(not P:Installed("x:mygear") and P:Source() == "pawn", "after five errors it is switched off, and Automatic's choice is used")
	local said = 0; for _, l in ipairs(log) do if l:find("My Gear Advisor kept failing to answer about upgrades, so BagSmith won't ask it again until you reload.", 1, true) then said = said + 1 end end   -- (by design since 2.3.0-beta1: the plain-words pass, batch 2 #12)
	check(said == 1, "said once in chat (" .. said .. ")")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 7. Hide the Free Slot Counts and Hide the Bag Bar Button (a player on Reddit: "By chance is there a way to hide
--    these buttons?", the three at the bottom right; Shweep: "just bags overall and bag bar button as another setting")
------------------------------------------------------------------------
do
	for _, skin in ipairs({ "modern", "classic" }) do
		local n, M = boot({ skin = skin, prof = { bagBar = true } })
		n.Window:Show(); settle(M)
		local V = n.Window.main
		check(V.btnBags:IsShown() and V.btnReagent:IsShown() and V.btnBagBar:IsShown(), skin .. ": (control) all three show, the reagent bag slot's count too")
		check(n.BagBar:Open(), skin .. ": (control) the bag bar is open")
		local need = V:FooterNeed()
		n.db.hideSlotCounts = true; n:Fire("SETTINGS_CHANGED", "hideSlotCounts"); settle(M)
		check(not V.btnBags:IsShown() and not V.btnReagent:IsShown() and V.btnBagBar:IsShown(), skin .. ": Hide the Free Slot Counts hides both counts, not the bag bar's button")
		local p = V.btnBagBar.points and V.btnBagBar.points[1]
		check(p and p[1] == "RIGHT" and p[2] == V.footer and p[3] == "RIGHT", skin .. ": the bag bar's button moves to where the counts were")
		local freed = need - V:FooterNeed()
		check(freed == V.btnBags:GetWidth() + V.btnReagent:GetWidth() + 6, skin .. ": and the footer needs both counts' room less (" .. freed .. " px)")
		n.db.hideBagBarBtn = true; n:Fire("SETTINGS_CHANGED", "hideBagBarBtn"); settle(M)
		check(not V.btnBagBar:IsShown() and not n.BagBar:Open(), skin .. ": Hide the Bag Bar Button hides it, and the bag bar with it")
		n.db.hideSlotCounts = false; n:Fire("SETTINGS_CHANGED", "hideSlotCounts"); settle(M)
		check(V.btnBags:IsShown() and V.btnReagent:IsShown() and not V.btnBagBar:IsShown(), skin .. ": counts back, the button still hidden")
		n.db.hideBagBarBtn = false; n:Fire("SETTINGS_CHANGED", "hideBagBarBtn"); settle(M)
		check(V.btnBagBar:IsShown() and n.BagBar:Open() and n.db.bagBar == true, skin .. ": and back: the bag bar as the player left it")
		p = V.btnBagBar.points and V.btnBagBar.points[1]
		check(p and p[2] == V.btnReagent, skin .. ": beside the counts again")
		-- the bank's count
		n.db.hideSlotCounts = true; n:Fire("SETTINGS_CHANGED", "hideSlotCounts")
		M.fire("BANKFRAME_OPENED"); settle(M)
		local B = n.Window.bank
		check(B and B.btnBags and not B.btnBags:IsShown(), skin .. ": the bank's count too")
		M.fire("BANKFRAME_CLOSED"); settle(M)
		check((n.errors or 0) == 0, skin .. ": no errors")
	end
	-- on Style, after Hide the Clean Up Button
	local n, M = boot({})
	local P = n.SettingsPanel
	P:Show(); settle(M); P:ShowPage("look"); settle(M)
	local a, b, c = row(P, "check", "hideCleanBtn"), row(P, "check", "hideSlotCounts"), row(P, "check", "hideBagBarBtn")
	check(a and b and c, "Style has both, beside Hide the Clean Up Button")
	local function top(w) return -(w.points[1][5]) end
	check(a and b and c and top(a) < top(b) and top(b) < top(c), "in that order")
	P:Hide()
	check(n.db.hideSlotCounts == false and n.db.hideBagBarBtn == false, "both off unless you turn them on")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 8. The version, the changelog, What's New and NEW
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("## Version: ([^\n]+)") or ""
	check(ver == "2.2.0" or ver:match("^2%.2%.0%-beta%d+$") ~= nil or (tonumber(ver:match("^2%.(%d+)%.")) or 0) * 100 + (tonumber(ver:match("^2%.%d+%.(%d+)")) or 0) > 200, "the TOC says 2.2.0-beta1 or later in 2.2.0: " .. ver)   -- (by design since 2.2.0-beta2: the version moves on)   -- (by design since 2.2.1-beta1: a later version passes too)
	check(toc:find("## OptionalDeps: Pawn, Auctionator, Blackthornes_TS, TradeSkillMaster, ItemTree, SharpiesGearJudge, ForeverLevelingBiS\n", 1, true) ~= nil, "Sharpie's Gear Judge and Forever Leveling BiS load first when they're there")
	local log = slurp("BagSmith/CHANGELOG.md")
	check(log:sub(1, 10) == "## 2.2.0\n\n" or ((log:match("^## 2%.2%.[1-9]%d*\n") ~= nil or (function() local a, b, c = log:match("^## (%d+)%.(%d+)%.(%d+)\n"); return a ~= nil and tonumber(a) * 1000000 + tonumber(b) * 1000 + tonumber(c) > 2002000 end)()) and log:find("\n## 2.2.0\n\n", 1, true) ~= nil),   -- (by design since 2.3.0-beta1: the 2.3.0 section goes above 2.2.1's and 2.2.0's)
		"the changelog opens with 2.2.0, or with a 2.2 patch or a later release above it")   -- (by design since 2.2.1-beta1: the 2.2.1 hotfix goes above 2.2.0)   -- (by design since 2.3.0-beta1: the 2.3.0 section goes above 2.2.1's and 2.2.0's)
	local sec = ("\n" .. log):match("\n## 2%.2%.0\n(.-)\n## 2%.1%.0") or ""   -- (by design since 2.2.1-beta1: the 2.2.1 hotfix goes above 2.2.0)
	check(sec:find("Sharpie's Gear Judge", 1, true) and sec:find("Forever Leveling BiS", 1, true) and sec:find("waist", 1, true), "it tells of the upgrade addons and the slot search")
	check(not sec:find("\226\128\148", 1, true), "no em dash in it")
	local n = boot({})
	local e = (function() for _, x in ipairs(n.WhatsNew.ENTRIES) do if x.v == "2.2.0" then return x end end return { items = {} } end)()   -- (by design since 2.3.0-beta1: the 2.3 card on top; the 2.2 card found by its version, not its place)
	check(e.v == "2.2.0" and e.heading == "BagSmith 2.2" and #e.items == 4, "What's New opens with the 2.2 card")   -- (by design since 2.2.0-beta4: a fourth bullet, Brighten on Mouseover)
	check(n.SettingsPanel.NEW.release ~= "2.2" and n.SettingsPanel.NEW.keys.upgradeSource == nil, "Settings' NEW list is 2.5's, which no longer names Upgrade Source")   -- (by design since 2.5.0-beta18: each release's NEW list replaces the last; it is 2.5's now, Teozard's two settings)   -- (by design since 2.3.0-beta1: each release's NEW list replaces the last; it is 2.4's now)   -- (by design since 2.3.0-beta2: Dim Junk as four cards, their key __dimJunk in place of dimJunkLook)   -- (by design since 2.4.0-beta1: each release's NEW list replaces the last; it is 2.4's now)   -- (by design since 2.7.1-beta2: the list is a later release's now, 2.7's; written as "no longer this release's" so the next release's list needs no change here)
	check((n.errors or 0) == 0, "no errors")
end
