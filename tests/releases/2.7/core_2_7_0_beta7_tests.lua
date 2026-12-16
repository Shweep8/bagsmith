-- ======== 2.7.0-beta7: a disenchant cast outside the Helper is told by its own loot ========
-- Shweep on beta6 in the game (16 Dec): "FlareUI loot window is in front now" and "DE results tho don't seem to be
-- capturing DE's done outside the helper". beta6 told the cast's piece by the lock the game puts on it, or by the name
-- the game gives for the cast's target; in his game neither happens. What his game does give, and the Helper has read
-- for its own casts since 1.8.0, is the loot's own word on which item it came from (GetLootSourceInfo: the piece's own
-- ID). So a cast with no lock and no name waits for its loot, and is counted then, from the moment it succeeded.
--   1. No lock, no name: the loot says which piece; counted exactly as the Helper's own cast is.
--   2. Whatever word of the cast came or didn't; the piece gone from the bags before its loot shows.
--   3. Loot that isn't the cast's; loot that comes too late; a new cast; the Helper off.
--   4. A client that gives no source for loot: the one piece that left its slot.
--   5. The Helper's own button, and beta6's lock and name, as they were.
--   6. The build.

local function readAll(path) local f = assert(io.open(path, "rb")); local s = f:read("*a"); f:close(); return s end
local function deep(t) if type(t) ~= "table" then return t end local c = {}; for k, v in pairs(t) do c[k] = deep(v) end; return c end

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
	-- each piece's own ID as the game spells it ("Item-...": Shweep's /bs debug on Forever, 1.8.0-beta17), not the stand-in's
	local guid0 = C_Item.GetItemGUID
	C_Item.GetItemGUID = function(loc) local g = guid0(loc); return g and ("Item-6796-0-40000000" .. tostring(g):upper()) or nil end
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

-- The loot the game shows: slots of { id, qty }, every slot's source the same (a GUID, or none readable)
local function window(source, slots, o)
	o = o or {}
	_G.GetNumLootItems = function() return #slots end
	_G.GetLootSlotInfo = function(i) return nil, nil, slots[i][2] end
	_G.GetLootSlotLink = function(i) return ("|Hitem:%d:0:0:0:0:0:0:0|h[mat]|h"):format(slots[i][1]) end
	if o.noSource then _G.GetLootSourceInfo = nil
	else _G.GetLootSourceInfo = function(i) local s = type(source) == "table" and source[i] or source; return s, slots[i][2] end end
	_G.IsFishingLoot = function() return o.fishing and true or false end
end
local function noWindow() _G.GetNumLootItems, _G.GetLootSlotInfo, _G.GetLootSlotLink, _G.GetLootSourceInfo = nil, nil, nil, nil end
-- A Disenchant cast outside the Helper in a game that neither locks the piece nor names it. o.at: { bag, slot } of the
-- piece; o.words: which of the cast's events come ("sent", "start"; the success always does); o.early: the piece is
-- gone from the bags, and the bags read again, before the cast succeeds; o.loot: its materials; o.source: what the
-- loot says it came from (default: the piece's own ID); o.before: a function run between the success and its loot.
local function castDirect(n, M, o)
	local at = o.at
	local rec
	for _, r in ipairs(n.items) do if r.bag == at[1] and r.slot == at[2] then rec = r end end
	local guid = rec and rec.guid
	local words = o.words or { sent = true, start = true }
	if words.sent then M.fire("UNIT_SPELLCAST_SENT", "player", o.target or "", "cast", DEID) end
	if words.start then M.fire("UNIT_SPELLCAST_START", "player", "cast", DEID) end
	if o.early then M.bags[at[1]][at[2]] = nil; M.fire("BAG_UPDATE_DELAYED"); pump(M) end
	M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", DEID)
	if not o.early then M.bags[at[1]][at[2]] = nil end
	if o.before then o.before(guid) end
	if o.loot ~= false then
		local source = o.source
		if source == nil then source = guid end
		window(source, o.loot or { { 10998, 2 } }, o.window)
		M.fire("LOOT_READY", false); M.fire("LOOT_OPENED", false, true)
		for _, l in ipairs(o.loot or { { 10998, 2 } }) do lootLine(M, l[1], l[2]) end
	end
	M.fire("BAG_UPDATE_DELAYED"); M.fire("LOOT_CLOSED"); noWindow(); pump(M)
	return guid
end
-- the same through the Helper's own button, with the same kind of loot window
local function castHelper(M, DE, loot)
	local b, e = DE:Button(), DE.current
	local guid = e.rec.guid
	b:GetScript("PreClick")(b)
	M.fire("UNIT_SPELLCAST_SENT", "player", "", "cast", DEID)
	M.fire("UNIT_SPELLCAST_START", "player", "cast", DEID)
	M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", DEID)
	M.bags[e.bag][e.slot] = nil
	window(guid, loot)
	M.fire("LOOT_READY", false); M.fire("LOOT_OPENED", false, true)
	for _, l in ipairs(loot) do lootLine(M, l[1], l[2]) end
	M.fire("BAG_UPDATE_DELAYED"); M.fire("LOOT_CLOSED"); noWindow(); pump(M)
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
local function statText(st)
	local mats = {}
	for id, total in pairs(st.mats or {}) do mats[#mats + 1] = id .. "=" .. total end
	table.sort(mats)
	return ("n=%d cn=%d vendor=%d ah=%d alt=%d mats[%s]"):format(st.n or 0, st.cn or 0, st.vendor or 0, st.ah or 0, st.alt or 0, table.concat(mats, ","))
end
local function stock(M) put(M, 1, BOOTS); put(M, 2, DAGGER); put(M, 3, CLOTH) end
local LOOT = { { 10998, 2 } }

------------------------------------------------------------------------
-- 1. No lock, no name: the loot says which piece
------------------------------------------------------------------------
do
	local nH, MH, DEH = hBoot(stock)
	for _, e in ipairs(DEH.entries or {}) do if e.itemID == 7002 then DEH:Select(e) end end
	castHelper(MH, DEH, LOOT)
	local wantLog, wantStats, wantPlay = logText(DEH), statText(DEH:Stats()), statText(DEH.play)
	check(DEH:Stats().n == 1 and wantLog:find("10998=2", 1, true) ~= nil, "(setup) through the Helper's own button: counted, its materials with it (" .. wantLog .. "; " .. wantStats .. ")")

	local n, M, DE = hBoot(stock)
	check(recOf(n, 7002).guid ~= nil and logText(DE) == "", "(setup) a fresh Helper; the dagger in the bags has its own ID")
	local seen
	local note0 = DE.NoteDisenchanted
	DE.NoteDisenchanted = function(self, e, c) seen = e; return note0(self, e, c) end
	local guid = castDirect(n, M, { at = { 0, 2 }, loot = LOOT })
	DE.NoteDisenchanted = note0
	check(DE:Stats().n == 1, "a Disenchant cast straight on the dagger, in a game that neither locks the piece nor names it: counted")
	check(seen and seen.direct == "loot" and seen.itemID == 7002 and seen.rec.guid == guid, "told by its own loot: the loot's source is the dagger's own ID")
	check(logText(DE) == wantLog, "learned exactly as the Helper's own cast is, materials and all (" .. logText(DE) .. ")")
	check(statText(DE:Stats()) == wantStats and statText(DE.play) == wantPlay, "and the same in Results, all time and this session (" .. statText(DE:Stats()) .. ")")
	check((DE.session and DE.session.done or 0) == 1, "one disenchant done this session")
	check(DE.directWait == nil and DE.direct == nil and DE.castingEntry == nil and DE.castOpen == nil, "nothing is left over for the next cast")
	-- the boots next, to see it was no accident
	castDirect(n, M, { at = { 0, 1 }, loot = { { 10940, 2 } } })
	check(DE:Stats().n == 2 and logText(DE):find("10940=2", 1, true) ~= nil, "and the next piece the same way")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- counted from the moment the cast succeeded, its loot once
	local n, M, DE = hBoot(stock)
	local at, open
	local count0 = DE.CountCast
	DE.CountCast = function(self, e, when) at = when; local r = count0(self, e, when); open = self.castOpen and self.castOpen.at; return r end
	local succeeded
	castDirect(n, M, { at = { 0, 2 }, loot = LOOT, before = function() succeeded = DE.directWait and DE.directWait.at end })
	DE.CountCast = count0
	check(succeeded ~= nil and at == succeeded and open == succeeded, "the cast is counted from the moment it succeeded, not from when its loot showed")
	check(logText(DE):find("10998=2", 1, true) ~= nil and not logText(DE):find("10998=4", 1, true), "its loot is counted once, though the game shows the window twice and says it in chat too")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. Whatever word of the cast came; the piece gone before its loot shows
------------------------------------------------------------------------
for _, case in ipairs({
	{ "no word of the cast but its success", {} },
	{ "only the word that it was sent", { sent = true } },
	{ "only the word that it started", { start = true } },
}) do
	local n, M, DE = hBoot(stock)
	castDirect(n, M, { at = { 0, 2 }, words = case[2], loot = LOOT })
	check(DE:Stats().n == 1 and logText(DE):find("10998=2", 1, true) ~= nil, case[1] .. ": counted all the same")
	check((n.errors or 0) == 0, case[1] .. ": no errors")
end
do
	local n, M, DE = hBoot(stock)
	castDirect(n, M, { at = { 0, 2 }, early = true, loot = LOOT })
	check(DE:Stats().n == 1, "the piece gone from the bags, and the bags read again, before the cast succeeded: it was noted as the cast began, and is counted")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. Loot that isn't the cast's; too late; a new cast; the Helper off
------------------------------------------------------------------------
do
	local n, M, DE = hBoot(stock)
	castDirect(n, M, { at = { 0, 2 }, source = "Creature-0-1-2-3-4-0000000001", loot = LOOT })
	check(DE:Stats().n == 0 and logText(DE) == "", "loot from a creature after the cast: not the cast's, nothing counted")
	put(M, 2, DAGGER); M.fire("BAG_UPDATE_DELAYED"); pump(M)
	castDirect(n, M, { at = { 0, 2 }, source = "Item-6796-0-4000000000000999", loot = LOOT })
	check(DE:Stats().n == 0, "loot from another item (a clam, a lockbox): not the cast's")
	-- a lockbox in your own bags, opened right after the cast: it is in the bags, but it is no gear, so it was never noted
	put(M, 2, DAGGER); put(M, 5, { id = 4632, name = "Ornate Bronze Lockbox", q = 2, count = 1, class = 15, subclass = 0, price = 100 })
	M.fire("BAG_UPDATE_DELAYED"); pump(M)
	local box = recOf(n, 4632).guid
	castDirect(n, M, { at = { 0, 2 }, source = box, loot = LOOT })
	check(box ~= nil and DE:Stats().n == 0 and logText(DE) == "", "loot from a lockbox in your own bags after the cast: not the cast's (only gear is noted for it)")
	M.bags[0][5] = nil
	put(M, 2, DAGGER); M.fire("BAG_UPDATE_DELAYED"); pump(M)
	local dagger = recOf(n, 7002).guid
	castDirect(n, M, { at = { 0, 2 }, source = { "Item-6796-0-4000000000000999", dagger }, loot = { { 10998, 1 }, { 10940, 1 } } })
	check(DE:Stats().n == 0, "loot whose slots come from two different items, the dagger one of them: not counted")
	put(M, 2, DAGGER); M.fire("BAG_UPDATE_DELAYED"); pump(M)
	castDirect(n, M, { at = { 0, 2 }, loot = LOOT, window = { fishing = true } })
	check(DE:Stats().n == 0, "fishing loot: not counted")
	-- a creature's loot first, then the cast's own: the wait goes on until the right loot shows
	put(M, 2, DAGGER); M.fire("BAG_UPDATE_DELAYED"); pump(M)
	castDirect(n, M, { at = { 0, 2 }, loot = LOOT, before = function()
		window("Creature-0-1-2-3-4-0000000001", { { 2589, 1 } })
		M.fire("LOOT_READY", false); M.fire("LOOT_OPENED", false, false); M.fire("LOOT_CLOSED")
	end })
	check(DE:Stats().n == 1, "a creature's loot first, then the cast's own a moment later: the cast's own is waited for, and counted")
	-- loot that comes too late
	put(M, 2, DAGGER); M.fire("BAG_UPDATE_DELAYED"); pump(M)
	castDirect(n, M, { at = { 0, 2 }, loot = LOOT, before = function() M.gameTime = M.gameTime + 30 end })
	check(DE:Stats().n == 1 and DE.directWait == nil, "loot that shows half a minute after the cast: not the cast's, and the wait is over")
	-- a new cast while an earlier one waits
	put(M, 2, DAGGER); M.fire("BAG_UPDATE_DELAYED"); pump(M)
	castDirect(n, M, { at = { 0, 2 }, loot = false })
	check(DE.directWait ~= nil, "(setup) a cast whose loot hasn't shown yet is waiting")
	M.fire("UNIT_SPELLCAST_SENT", "player", "", "cast", DEID)
	check(DE.directWait == nil, "a new Disenchant cast sent: the earlier one waits no more")
	M.fire("UNIT_SPELLCAST_INTERRUPTED", "player", "cast", DEID)
	check(DE:Stats().n == 1 and (n.errors or 0) == 0, "nothing more counted; no errors")
end
do
	local n, M, DE = hBoot(stock, { prof = { deEnabled = false }, show = false })
	castDirect(n, M, { at = { 0, 2 }, loot = LOOT })
	check(DE:Stats().n == 0 and DE.directWait == nil, "with the Disenchant Helper turned off in Settings nothing waits and nothing is counted")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. A client that gives no source for loot: the one piece that left its slot
------------------------------------------------------------------------
do
	local n, M, DE = hBoot(stock)
	local seen
	local note0 = DE.NoteDisenchanted
	DE.NoteDisenchanted = function(self, e, c) seen = e; return note0(self, e, c) end
	castDirect(n, M, { at = { 0, 2 }, loot = LOOT, window = { noSource = true } })
	check(DE:Stats().n == 1 and seen and seen.direct == "gone" and seen.itemID == 7002, "no source to be read for the loot, enchanting materials in it, and one piece of gear gone from its slot: that piece is the cast's")
	-- the loot isn't materials: not a disenchant's by its look
	put(M, 2, DAGGER); M.fire("BAG_UPDATE_DELAYED"); pump(M)
	castDirect(n, M, { at = { 0, 2 }, loot = { { 2589, 3 } }, window = { noSource = true } })
	check(DE:Stats().n == 1, "loot that isn't enchanting materials, with no source to read: not counted")
	-- two pieces gone at once: not sure
	put(M, 2, DAGGER); M.fire("BAG_UPDATE_DELAYED"); pump(M)
	castDirect(n, M, { at = { 0, 2 }, loot = LOOT, window = { noSource = true }, before = function() M.bags[0][1] = nil end })
	DE.NoteDisenchanted = note0
	check(DE:Stats().n == 1, "two pieces of gear gone from their slots: not counted, rather than guessed")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. The Helper's own button, and beta6's lock and name, as they were
------------------------------------------------------------------------
do
	local n, M, DE = hBoot(stock)
	for _, e in ipairs(DE.entries or {}) do if e.itemID == 7002 then DE:Select(e) end end
	local held, seen, times = DE.current, nil, 0
	local note0 = DE.NoteDisenchanted
	DE.NoteDisenchanted = function(self, e, c) seen = e; times = times + 1; return note0(self, e, c) end
	castHelper(M, DE, LOOT)
	check(seen == held and seen.direct == nil and times == 1 and DE:Stats().n == 1 and DE.directWait == nil, "the Helper's own button: its own entry, counted once at the cast's success, with nothing waiting for the loot")
	-- beta6's ways still tell at once where a game gives them
	M.bags[0][1].locked = true; M.fire("ITEM_LOCK_CHANGED", 0, 1)
	M.fire("UNIT_SPELLCAST_SENT", "player", "", "cast", DEID); M.fire("UNIT_SPELLCAST_START", "player", "cast", DEID)
	M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", DEID)
	check(seen.direct == "lock" and times == 2 and DE.directWait == nil, "a game that locks the piece: told by the lock at the cast's success, as in beta6")
	M.bags[0][1] = nil; M.fire("BAG_UPDATE_DELAYED"); M.fire("LOOT_CLOSED"); pump(M)
	put(M, 2, DAGGER); M.fire("BAG_UPDATE_DELAYED"); pump(M)
	M.fire("UNIT_SPELLCAST_SENT", "player", "Worn Dagger", "cast", DEID); M.fire("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", DEID)
	DE.NoteDisenchanted = note0
	check(seen.direct == "name" and times == 3 and DE.directWait == nil, "a game that names the piece: told by the name, as in beta6")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 6. The build
------------------------------------------------------------------------
do
	local toc = readAll("BagSmith/BagSmith.toc")
	check(toc:find("\n## Version: 2%.7%.0%-beta[7-9]") or toc:find("\n## Version: 2%.7%.0%-beta%d%d") or toc:find("\n## Version: 2%.7%.%d+\n") or toc:find("\n## Version: 2%.7%.[1-9]%d*%-beta%d+\n") or toc:find("## Version: 2%.[8-9]") or toc:find("## Version: [3-9]%."), "the version: 2.7.0-beta7 or later")   -- (by design since 2.7.1-beta1: a later patch's beta counts as later, and a patch's section sits above 2.7.0's in the changelog)
	local src = readAll("BagSmith/Core/Disenchant.lua")
	check(src:find("function DE:DirectFromLoot()", 1, true) and src:find("function DE:CountCast(e, at)", 1, true) and src:find("function DE:DirectSnap(d)", 1, true), "the loot's own word is in Core/Disenchant.lua")
	local at = src:find("-- A disenchant cast outside the Helper's own button (2.7.0-beta6)", 1, true)
	local stop = src:find("-- The window\n", at or 1, true)
	local code = (src:sub(at or 1, (stop or #src))):gsub("%-%-[^\n]*", "")
	check(not code:find("hooksecurefunc", 1, true) and not code:find("HookScript", 1, true) and not code:find("CastSpell", 1, true) and not code:find("UseContainerItem", 1, true)
		and not code:find("SetAttribute", 1, true), "nothing is cast, hooked or changed for it: the game's events and the loot window are only read")
end
